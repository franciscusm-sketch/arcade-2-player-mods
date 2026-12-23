#include "ScrollSmoother.hh"

#include "RawFrame.hh"

#include <algorithm>
#include <cassert>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <tuple>
#include <utility>

namespace openmsx {

// Assumed time (in frames) between jumps when we have nothing to measure yet.
static constexpr float DEFAULT_INTERVAL = 12.0f;
// When there's no jump for this long, then the movement has stopped.
static constexpr int MAX_INTERVAL = 40;
static constexpr int MAX_SCROLL_INTERVAL = 100;
// Never show something further than this from its real position.
static constexpr float MAX_LAG = 24.0f;
// An object that didn't move for this long becomes part of the background.
static constexpr int ABSORB_TIME = 64;
// Fewer tiles than this could be a fragment of an object.
static constexpr size_t SMALL = 4;
// A jump may take the MSX more than one frame, wait at most this long for it.
static constexpr int MAX_DEFER = 3;
// After smooth scrolling is seen, leave the picture alone for this long.
static constexpr int FINE_TIME = 150;

[[nodiscard]] static bool equalCell(const uint32_t* a, int strideA,
                                    const uint32_t* b, int strideB)
{
	for (int i = 0; i < 8; ++i) {
		if (memcmp(a, b, 8 * sizeof(uint32_t)) != 0) return false;
		a += strideA;
		b += strideB;
	}
	return true;
}

// 'delta' is how far the real position moved.
void ScrollSmoother::Axis::jump(int delta, int now, float slack, int maxInterval,
                                float defaultInterval)
{
	if (delta == 0) return;
	int elapsed = now - lastMove;
	if (elapsed <= maxInterval) {
		interval = (interval == 0.0f || std::abs(interval - float(elapsed)) > 0.5f * interval)
		         ? float(elapsed)
		         : 0.75f * interval + 0.25f * float(elapsed);
	}
	lastMove = now;
	pos = std::clamp(pos - float(delta), -MAX_LAG, MAX_LAG);
	speed = -pos / ((interval != 0.0f ? interval : defaultInterval) + slack);
}

void ScrollSmoother::Axis::advance()
{
	if (speed == 0.0f) return;
	if (std::abs(pos) <= std::abs(speed)) {
		pos = speed = 0.0f;
	} else {
		pos += speed;
	}
}

void ScrollSmoother::Motion::jump(Vec delta, int now, float slack, int maxInterval,
                                  float defaultInterval)
{
	x.jump(delta.x, now, slack, maxInterval, defaultInterval);
	y.jump(delta.y, now, slack, maxInterval, defaultInterval);
}

ScrollSmoother::Vec ScrollSmoother::Motion::offset() const
{
	return {int(std::lround(x.pos)), int(std::lround(y.pos))};
}

bool ScrollSmoother::Part::knows(uint32_t hash) const
{
	return std::ranges::contains(looks, hash);
}

void ScrollSmoother::Part::see(uint32_t hash)
{
	auto it = std::ranges::find(looks, hash);
	if (it == looks.end()) --it;
	std::shift_right(looks.begin(), it + 1, 1);
	looks[0] = hash;
}

ScrollSmoother::ScrollSmoother()
	: background(size_t(WIDTH) * HEIGHT)
	, sprites(size_t(SPRITE_W) * HEIGHT)
	, content(size_t(WIDTH) * HEIGHT)
	, map(size_t(MAP_W) * MAP_H)
	, pending(size_t(WIDTH) * HEIGHT)
	, scratch(size_t(MAP_W) * MAP_H)
	, spriteLabels(size_t(SPRITE_W) * HEIGHT)
{
	reset();
	beginCapture();
}

void ScrollSmoother::reset()
{
	numRows = 0;
	lastScroll = {};
	scrollMotion = {};
	lineMoved.fill(-1000);
	lastFineScroll = -1000;
	lastStars = -1000;
	blobs.clear();
	objects.clear();
}

void ScrollSmoother::beginCapture()
{
	captured.fill(0);
	if (spritesUsed) {
		std::ranges::fill(sprites, 0);
		spritesUsed = false;
	}
}

void ScrollSmoother::captureBackground(
	int y, int x, std::span<const Pixel> pixels, int left)
{
	assert(0 <= y && y < HEIGHT);
	int num = std::min(int(pixels.size()), WIDTH - x);
	if (x < 0 || num <= 0) return;
	std::ranges::copy(pixels.first(num), &background[size_t(y) * WIDTH + x]);
	captured[y] += num;
	lineLeft[y] = left;
}

std::span<ScrollSmoother::Pixel> ScrollSmoother::getSpriteLine(int y)
{
	assert(0 <= y && y < HEIGHT);
	spritesUsed = true;
	return std::span{sprites}.subspan(size_t(y) * SPRITE_W, SPRITE_W);
}

// Take the current picture as the new starting point: all is background.
void ScrollSmoother::restart()
{
	deferred = 0;
	auto lines = numRows * CELL;
	std::copy_n(newPtr(0, 0), size_t(lines) * WIDTH, content.data());
	// Extend the edges into the margins.
	for (int y = -MARGIN; y < HEIGHT + MARGIN; ++y) {
		const auto* src = contentPtr(0, std::clamp(y, 0, lines - 1));
		auto* dst = mapPtr(0, y);
		std::copy_n(src, WIDTH, dst);
		std::fill_n(dst - MARGIN, MARGIN, src[0]);
		std::fill_n(dst + WIDTH, MARGIN, src[WIDTH - 1]);
	}
	std::ranges::fill(cells, Cell{});
	objects.clear();
	calcHashes(hashes);
	scrollMotion.stop();
	findBlankColor();
}

// The color of (large) empty areas. Is transparent for tile based objects.
void ScrollSmoother::findBlankColor()
{
	std::array<std::pair<Pixel, int>, 16> counts = {};
	int total = 0;
	for (int y = 4; y < numRows * CELL; y += CELL) {
		for (int x = 4; x < WIDTH; x += CELL) {
			++total;
			Pixel p = *contentPtr(x, y);
			for (auto& [color, count] : counts) {
				if (count == 0) color = p;
				if (color == p) { ++count; break; }
			}
		}
	}
	auto it = std::ranges::max_element(counts, {}, &std::pair<Pixel, int>::second);
	blank = it->first;
	haveBlank = it->second * 5 > total;
}

// More than e.g. a star?
bool ScrollSmoother::isSolid(const Pixel* p, int stride) const
{
	if (!haveBlank) return true;
	int count = 0;
	for (int y = 0; y < CELL; ++y, p += stride) {
		for (int x = 0; x < CELL; ++x) count += p[x] != blank;
	}
	return count > 6;
}

bool ScrollSmoother::isBlank(int col, int row) const
{
	if (!haveBlank) return false;
	const auto* p = newPtr(col * CELL, row * CELL);
	for (int y = 0; y < CELL; ++y, p += WIDTH) {
		for (int x = 0; x < CELL; ++x) {
			if (p[x] != blank) return false;
		}
	}
	return true;
}

// Did the background, as we know it, move?
ScrollSmoother::Vec ScrollSmoother::detectScroll(int& contradictions)
{
	contradictions = 0; // tiles that don't (yet) agree with the result
	std::array<bool, COLS * MAX_ROWS> same;
	std::array<bool, COLS * MAX_ROWS> votes;
	// Stars change all the time, often at their own speed. When there's also
	// something more solid to look at, then that's more important.
	std::array<bool, COLS * MAX_ROWS> solid;
	int solidChanged = 0;
	int sparseChanged = 0;
	for (int r = 0; r < numRows; ++r) {
		for (int c = 0; c < COLS; ++c) {
			int i = r * COLS + c;
			votes[i] = !cells[i].fixed;
			const auto* p = newPtr(c * CELL, r * CELL);
			// Objects can also be terrain that wasn't recognized as such.
			same[i] = votes[i] && (cells[i].object >= 0
				? equalCell(p, WIDTH, contentPtr(c * CELL, r * CELL), WIDTH)
				: equalCell(p, WIDTH, mapPtr(c * CELL, r * CELL), MAP_W));
			solid[i] = isSolid(p, WIDTH) ||
			           isSolid(mapPtr(c * CELL, r * CELL), MAP_W);
			if (votes[i] && !same[i]) ++(solid[i] ? solidChanged : sparseChanged);
		}
	}
	evidence = 0;
	if (sparseChanged >= 8) lastStars = frameCount;
	static constexpr int FULL = 4; // weight of one tile
	int sparse = (solidChanged >= 8) ? 1 : FULL;
	int changed = solidChanged * FULL + sparseChanged * sparse;
	if (changed < 4 * FULL) return {};
	contradictions = changed / FULL;

	bool active = lastScroll && (frameCount - scrollMotion.lastMove()) < 100;
	Vec best;
	int bestScore = 0;
	auto test = [&](Vec s) {
		if (!s) return;
		int pro = 0;
		int contra = 0;
		int strong = 0;
		int terrain = 0;
		int numSolid = 0;
		uint32_t spreadX = 0;
		uint32_t spreadY = 0;
		for (int r = 0; r < numRows; ++r) {
			int y = r * CELL - s.y;
			if (y < 0 || y > (numRows - 1) * CELL) continue;
			for (int c = 0; c < COLS; ++c) {
				int i = r * COLS + c;
				int x = c * CELL - s.x;
				if (!votes[i] || x < 0 || x > WIDTH - CELL) continue;
				const auto* p = newPtr(c * CELL, r * CELL);
				bool moved = equalCell(p, WIDTH, mapPtr(x, y), MAP_W);
				int s2 = ((y + CELL / 2) / CELL) * COLS + (x + CELL / 2) / CELL;
				if (!moved && !same[i]) {
					moved = (cells[s2].object >= 0) &&
					        equalCell(p, WIDTH, contentPtr(x, y), WIDTH);
				}
				if (moved && !same[i]) {
					pro += solid[i] ? FULL : sparse;
					numSolid += solid[i];
					terrain += solid[i] && (cells[s2].object < 0 ||
					                        !objects[cells[s2].object].mobile);
					spreadX |= 1 << (c / 4);
					spreadY |= 1 << (r / 4);
				} else if (!moved && same[i]) {
					int w = solid[i] ? FULL : sparse;
					contra += w;
					if (frameCount - lineMoved[s.x ? r : c] < 300) strong += w;
				}
			}
		}
		bool known = active && s == lastScroll;
		int spread = std::popcount(s.x ? spreadX : spreadY);
		// Otherwise it could be a row of enemies.
		int wide = s.x ? 6 : 5;
		if (pro <= bestScore) return;
		if (pro * 2 < changed) return;    // must explain most changes
		if (pro * 4 < contra) return;     // most of the picture didn't move
		if (pro < strong) return; // it did follow earlier scrolls
		if (pro < contra && spread < wide) return;
		if (!known && (pro < 8 * FULL || spread < wide)) return;
		best = s;
		bestScore = pro;
		contradictions = (contra + (changed - pro)) / FULL;
		// When this much moves together it's terrain, even if we initially
		// took it for an object.
		evidence = (numSolid >= 30 && spread >= wide) ? numSolid : terrain;
	};
	test(lastScroll); // on equal score, prefer to continue as before
	for (int d = 1; d <= 16; ++d) {
		test({-d, 0});
		test({ d, 0});
		test({0,  d});
		test({0, -d});
	}
	return best;
}

// The background moved, but some tiles did not.
void ScrollSmoother::markFixed(Vec scroll)
{
	std::array<int, MAX_ROWS> rowFixed = {};
	std::array<bool, MAX_ROWS> rowMoves = {};
	std::array<int, COLS> colFixed = {};
	std::array<bool, COLS> colMoves = {};
	for (int r = 0; r < numRows; ++r) {
		for (int c = 0; c < COLS; ++c) {
			auto& cell = cells[r * COLS + c];
			cell.stays = false;
			int x = c * CELL - scroll.x;
			int y = r * CELL - scroll.y;
			const auto* p = newPtr(c * CELL, r * CELL);
			bool same = equalCell(p, WIDTH, contentPtr(c * CELL, r * CELL), WIDTH);
			bool visible = 0 <= x && x <= WIDTH - CELL &&
			               0 <= y && y <= (numRows - 1) * CELL;
			bool moved = visible && equalCell(p, WIDTH, mapPtr(x, y), MAP_W);
			if (same && !moved) {
				// If it's not fixed, then the old content of this
				// position must have arrived somewhere else. This also
				// works at the edges and for repeated textures.
				int dx = c * CELL + scroll.x;
				int dy = r * CELL + scroll.y;
				if (0 <= dx && dx <= WIDTH - CELL &&
				    0 <= dy && dy <= (numRows - 1) * CELL) {
					moved = equalCell(newPtr(dx, dy), WIDTH,
					                  contentPtr(c * CELL, r * CELL), WIDTH);
					if (moved) continue; // can't tell
				} else if (!visible || isBlank(c, r)) {
					continue;
				}
			}
			if (same && !moved) {
				// Could be a coincidence, only believe it when it
				// happens more than once.
				if (++cell.still >= 3) cell.fixed = true;
				cell.stays = true;
				++rowFixed[r];
				++colFixed[c];
			} else if (moved && !same) {
				cell.still = 0;
				cell.fixed = false;
				rowMoves[r] = colMoves[c] = true;
				lineMoved[scroll.x ? r : c] = frameCount;
			}
		}
	}
	// Also the empty parts of a panel. A panel at the end of the scroll
	// direction must be big, otherwise it could be just an empty area.
	int minRow = scroll.x ? 4 : COLS / 3;
	int minCol = scroll.y ? 4 : numRows / 3;
	for (int r = 0; r < numRows; ++r) {
		for (int c = 0; c < COLS; ++c) {
			if ((rowFixed[r] >= minRow && !rowMoves[r]) ||
			    (colFixed[c] >= minCol && !colMoves[c])) {
				auto& cell = cells[r * COLS + c];
				cell.fixed = true;
			}
		}
	}
}

void ScrollSmoother::shiftMap(Vec s)
{
	std::ranges::copy(map, scratch.begin());
	for (int y = 0; y < MAP_H; ++y) {
		int sy = y - s.y;
		if (sy < 0 || sy >= MAP_H) continue;
		int x0 = std::max(0, s.x);
		int x1 = MAP_W + std::min(0, s.x);
		std::copy_n(&scratch[size_t(sy) * MAP_W + x0 - s.x], x1 - x0,
		            &map[size_t(y) * MAP_W + x0]);
	}
}

void ScrollSmoother::setMapCell(int col, int row)
{
	const auto* src = newPtr(col * CELL, row * CELL);
	auto* dst = mapPtr(col * CELL, row * CELL);
	for (int y = 0; y < CELL; ++y, src += WIDTH, dst += MAP_W) {
		std::copy_n(src, CELL, dst);
	}
}

// Look at the new picture. Returns false if it's better to ignore it for now,
// because it's only partly updated.
bool ScrollSmoother::analyse()
{
	int contradictions = 0;
	Vec scroll = detectScroll(contradictions);
	auto num = size_t(numRows) * CELL * WIDTH;
	bool complete = deferred && std::equal(pending.begin(), pending.begin() + num, newPtr(0, 0));
	// Don't add delays when the game itself already scrolls smoothly.
	auto coarse = [](Vec v) { return std::max(std::abs(v.x), std::abs(v.y)) > 2; };
	bool recentCoarse = coarse(lastScroll) &&
	                    (frameCount - scrollMotion.lastMove()) <= MAX_SCROLL_INTERVAL;
	starry = frameCount - lastStars < FINE_TIME;
	if (scroll && evidence < 6) {
		// Only stars or objects. Those can have their own speed, so don't
		// consider that the background.
		if (starry || !coarse(scroll)) {
			scroll = {};
			contradictions = 0;
		}
	} else if (scroll) {
		lastFineScroll = coarse(scroll) ? -1000 : frameCount;
	}
	fine = frameCount - lastFineScroll < FINE_TIME;
	if (fine) {
		// The background is already smooth, leave that alone.
		// There can still be tile based objects in front of it.
		lastScroll = {};
		deferred = 0;
		scrollMotion.stop();
		commit({});
		return true;
	}
	int limit = scroll ? 2 : (recentCoarse ? 32 : 1000);
	if (contradictions >= limit && deferred < MAX_DEFER && !complete) {
		++deferred;
		std::copy_n(newPtr(0, 0), num, pending.begin());
		return false;
	}
	if (!scroll && frameCount - scrollMotion.lastMove() > 2 * MAX_SCROLL_INTERVAL) {
		// Only meaningful while scrolling, could be from another screen.
		for (auto& c : cells) {
			c.fixed = false;
			c.still = 0;
		}
	}
	if (scroll) markFixed(scroll);
	commit(scroll);
	deferred = 0;
	return true;
}

void ScrollSmoother::commit(Vec scroll)
{
	if (scroll) {
		shiftMap(scroll);
		lastScroll = scroll;
		scrollMotion.jump(scroll, frameCount - deferred, 1.0f + float(deferred),
		                  MAX_SCROLL_INTERVAL, DEFAULT_INTERVAL);
	}

	std::vector<int> candidates;
	int lines = numRows * CELL;
	for (int r = 0; r < numRows; ++r) {
		for (int c = 0; c < COLS; ++c) {
			int i = r * COLS + c;
			if (cells[i].fixed) continue;
			if (equalCell(newPtr(c * CELL, r * CELL), WIDTH,
			              mapPtr(c * CELL, r * CELL), MAP_W)) {
				continue; // just background
			}
			// Part that only now scrolled into view?
			bool fresh = false;
			if (scroll) {
				int x = c * CELL - scroll.x;
				int y = r * CELL - scroll.y;
				fresh = x < 0 || x > WIDTH - CELL ||
				        y < 0 || y > lines - CELL;
				if (!fresh) {
					// Came from below a fixed part?
					int sc = (x + CELL / 2) / CELL;
					int sr = (y + CELL / 2) / CELL;
					const auto& src = cells[sr * COLS + sc];
					fresh = src.fixed;
				}
			}
			if (fresh || isBlank(c, r)) {
				setMapCell(c, r);
				continue;
			}
			if (fine && haveBlank) {
				// Possibly it's (part of) the smooth background, then
				// what we remember is outdated.
				auto* dst = mapPtr(c * CELL, r * CELL);
				for (int y = 0; y < CELL; ++y, dst += MAP_W) {
					std::fill_n(dst, CELL, blank);
				}
			}
			candidates.push_back(i);
		}
	}

	if (int(candidates.size()) * 5 > numRows * COLS * 2) {
		restart(); // completely different picture
		return;
	}
	trackObjects(scroll, candidates);
	std::copy_n(newPtr(0, 0), size_t(lines) * WIDTH, content.data());
}

void ScrollSmoother::calcHashes(Hashes& result) const
{
	for (int r = 0; r < numRows; ++r) {
		for (int c = 0; c < COLS; ++c) {
			const auto* p = newPtr(c * CELL, r * CELL);
			uint32_t h = 1;
			for (int y = 0; y < CELL; ++y, p += WIDTH) {
				for (int x = 0; x < CELL; ++x) {
					h = (h ^ p[x]) * 0x9E3779B1u;
					h ^= h >> 15;
				}
			}
			result[r * COLS + c] = h | 1; // never 0
		}
	}
}

// Search the objects of the previous picture in the new one. They keep their
// identity, so also their rhythm, even when they're part of a group of
// identical objects that touch each other or when they're animated.
//
// 'candidates' are the tiles that are not background.
void ScrollSmoother::trackObjects(Vec scroll, const std::vector<int>& candidates)
{
	enum State : uint8_t { NONE, FREE, TAKEN };
	std::array<State, COLS * MAX_ROWS> state = {};
	for (int i : candidates) state[i] = FREE;

	Hashes oldHashes = hashes;
	calcHashes(hashes);
	std::array<bool, COLS * MAX_ROWS> wasObject;
	for (int i = 0; i < numRows * COLS; ++i) wasObject[i] = cells[i].object >= 0;
	for (auto& c : cells) c.object = -1;

	// All in tiles. Tile based objects are always aligned on tiles.
	Vec base = {int(std::lround(float(scroll.x) / CELL)),
	            int(std::lround(float(scroll.y) / CELL))};
	int now = frameCount - deferred;

	auto index = [&](int col, int row) {
		return (0 <= col && col < COLS && 0 <= row && row < numRows)
		     ? row * COLS + col : -1;
	};
	// Possible steps, relative to the background, smallest first.
	static const auto allSteps = [] {
		std::vector<Vec> result;
		for (int d = 0; d <= 3 * 3 + 2 * 2; ++d) {
			for (int y = -2; y <= 2; ++y) {
				for (int x = -3; x <= 3; ++x) {
					if (x * x + y * y == d) result.push_back({x, y});
				}
			}
		}
		return result;
	}();
	auto maxStep = [&](const Object& o) {
		// Big things don't take big steps, except if we've seen it before.
		int seen = std::max(std::abs(o.lastStep.x), std::abs(o.lastStep.y));
		int limit = o.parts.size() <= 3 ? 3 : 1;
		return std::max(seen, limit);
	};

	struct Guess {
		float score = -1.0f;
		Vec step;
	};
	auto evaluate = [&](const Object& o) {
		Guess best;
		int limit = maxStep(o);
		for (const auto& step : allSteps) {
			bool still = step == Vec{-base.x, -base.y}; // not on screen
			if (std::max(std::abs(step.x), std::abs(step.y)) > limit && !still) continue;
			float sum = 0.0f;
			float total = 0.0f;
			int numKnown = 0;
			for (const auto& p : o.parts) {
				int i = index(p.col + base.x + step.x, p.row + base.y + step.y);
				bool known = i >= 0 && state[i] == FREE && p.knows(hashes[i]);
				if (p.missing) {
					// only counts when it's back
					if (known) { sum += 0.5f; total += 0.5f; }
					continue;
				}
				total += 1.0f;
				numKnown += known;
				if (i < 0) {
					sum += 0.3f;
				} else if (known) {
					sum += (p.looks[0] == hashes[i]) ? 1.0f : 0.95f;
				} else if (state[i] == FREE) {
					sum += step ? 0.25f : 0.35f; // new look?
				} else if (state[i] == TAKEN) {
					sum -= 0.3f; // behind another object?
				} else {
					sum -= 0.6f;
				}
			}
			if (total == 0.0f) continue;
			// Only a change of look is no evidence for movement.
			if (step && numKnown == 0 && total < 4.0f) continue;
			if (step && fine && (total < 3.0f || float(numKnown) < 0.75f * total)) continue;
			int ax = std::abs(step.x);
			int ay = std::abs(step.y);
			int big = std::max(ax, ay);
			float score = sum / total
			            - 0.04f * float(big * big) - 0.02f * float(std::min(ax, ay));
			if (step == o.lastStep) score += 0.02f;
			// In a row of identical objects each one could just as well
			// be its neighbour. But things rarely turn around, and when
			// we don't know yet they likely move like the others.
			int dirX = o.direction.x ? o.direction.x : swarm.x;
			if (step.x * dirX < 0) score -= 0.15f;
			if (step.y * o.direction.y < 0) score -= 0.03f;
			if (score > best.score) best = {score, step};
		}
		return best;
	};

	// Fast and small, those really are separate objects.
	auto isBullet = [](const Object& o) {
		return o.parts.size() < SMALL && o.mobile &&
		       std::max(std::abs(o.lastStep.x), std::abs(o.lastStep.y)) >= 2;
	};

	std::vector<Object> old;
	std::swap(old, objects);
	std::vector<Guess> guesses;
	for (const auto& o : old) guesses.push_back(evaluate(o));

	// Start with the ones we're most sure about.
	while (!old.empty()) {
		size_t n = 0;
		for (size_t k = 1; k < old.size(); ++k) {
			if (guesses[k].score > guesses[n].score) n = k;
		}
		auto guess = guesses[n];
		if (guess.score < 0.15f) break; // the rest is gone
		auto o = std::move(old[n]);
		old.erase(old.begin() + ptrdiff_t(n));
		guesses.erase(guesses.begin() + ptrdiff_t(n));

		// When some parts clearly went another way, then these were
		// actually multiple objects.
		Object other;
		auto isKnown = [&](const Part& p, Vec step) {
			int i = index(p.col + base.x + step.x, p.row + base.y + step.y);
			return i >= 0 && state[i] == FREE && p.knows(hashes[i]);
		};
		auto numKnown = std::ranges::count_if(o.parts, [&](auto& p) {
			return isKnown(p, guess.step); });
		if (numKnown > 0) {
			// They must go the same way, and there must be enough of
			// them. Otherwise it's more likely just an animation.
			auto wentTo = [&](const Part& p, Vec step) {
				return !p.missing && !isKnown(p, guess.step) && isKnown(p, step);
			};
			Vec bestStep;
			ptrdiff_t bestCount = 0;
			for (const auto& step : allSteps) {
				if (std::max(std::abs(step.x), std::abs(step.y)) > 1) break;
				if (step == guess.step) continue;
				auto count = std::ranges::count_if(o.parts, [&](auto& p) {
					return wentTo(p, step); });
				if (count > bestCount) {
					bestCount = count;
					bestStep = step;
				}
			}
			auto unexplained = std::ranges::count_if(o.parts, [&](auto& p) {
				return !p.missing && !isKnown(p, guess.step); });
			if (bestCount >= 3 && bestCount * 4 >= unexplained * 3) {
				std::erase_if(o.parts, [&](const Part& p) {
					if (!wentTo(p, bestStep)) return false;
					other.parts.push_back(p);
					return true;
				});
			}
		}
		if (!other.parts.empty()) {
			other.motion = o.motion;
			other.born = o.born;
			other.mobile = o.mobile;
			other.lastStep = o.lastStep;
			other.direction = o.direction;
		}

		auto numVisible = std::ranges::count_if(o.parts, [](auto& p) { return !p.missing; });
		auto numRecognized = std::ranges::count_if(o.parts, [&](auto& p) {
			return !p.missing && isKnown(p, guess.step); });
		// (small ones are simple enough to follow individually)
		if (numVisible >= 6 && numRecognized * 4 < numVisible * 3) o.lastDoubt = frameCount;

		for (auto& p : o.parts) {
			p.col += base.x + guess.step.x;
			p.row += base.y + guess.step.y;
			int i = index(p.col, p.row);
			if (i >= 0 && state[i] == FREE && p.knows(hashes[i])) {
				state[i] = TAKEN;
				cells[i].object = int(objects.size());
				p.see(hashes[i]);
				p.missing = 0;
			} else {
				++p.missing; // possibly only for now, see below
			}
		}
		if (guess.step) {
			o.mobile = true;
			o.lastStep = guess.step;
			if (guess.step.x) {
				o.direction.x = (guess.step.x < 0) ? -1 : 1;
				if (o.parts.size() > 3) swarm.x = o.direction.x; // not bullets
			}
			if (guess.step.y) o.direction.y = (guess.step.y < 0) ? -1 : 1;
			// (when the scroll is not a multiple of 8, the object
			// moved a bit more or less than the background did)
			Vec delta = {(base.x + guess.step.x) * CELL - scroll.x,
			             (base.y + guess.step.y) * CELL - scroll.y};
			o.motion.jump(delta, now, 1.0f, MAX_INTERVAL, typicalInterval);
			for (auto* a : {&o.motion.x, &o.motion.y}) {
				if (a->lastMove == now && a->interval >= 3.0f) {
					typicalInterval += 0.1f * (a->interval - typicalInterval);
				}
			}
		}
		objects.push_back(std::move(o));

		if (!other.parts.empty()) {
			old.push_back(std::move(other));
			guesses.emplace_back();
		}
		for (size_t k = 0; k < old.size(); ++k) guesses[k] = evaluate(old[k]);
	}

	// Tiles that have a new look.
	for (int n = 0; n < int(objects.size()); ++n) {
		for (auto& p : objects[n].parts) {
			if (!p.missing) continue;
			int i = index(p.col, p.row);
			if (i >= 0 && state[i] == FREE) {
				state[i] = TAKEN;
				cells[i].object = n;
				p.see(hashes[i]);
				p.missing = 0;
			}
		}
	}

	// What's left is new.
	auto isStar = [&](int i) {
		return !isSolid(newPtr((i % COLS) * CELL, (i / COLS) * CELL), WIDTH);
	};
	std::vector<int> group;
	for (int start : candidates) {
		if (state[start] != FREE) continue;
		// Something tiny that's next to an object can be a part of it, but
		// in front of stars that's not likely.
		bool star = starry && isStar(start);
		group.assign(1, start);
		state[start] = TAKEN;
		for (size_t n = 0; n < group.size(); ++n) {
			int c = group[n] % COLS;
			int r = group[n] / COLS;
			for (int y = r - 1; y <= r + 1; ++y) {
				for (int x = c - 1; x <= c + 1; ++x) {
					int j = index(x, y);
					if (j >= 0 && state[j] == FREE && !(starry && (star || isStar(j)))) {
						state[j] = TAKEN;
						group.push_back(j);
					}
				}
			}
		}

		// Extra tiles of an existing object? E.g. because it's animated
		// or still entering the screen.
		int owner = -1;
		for (int i : group) {
			if (star) break;
			int c = i % COLS;
			int r = i / COLS;
			bool edge = c == 0 || c == COLS - 1 || r == 0 || r == numRows - 1;
			for (auto [dx, dy] : {std::pair{-1, 0}, {1, 0}, {0, -1}, {0, 1}}) {
				int j = index(c + dx, r + dy);
				if (j < 0) continue;
				int k = cells[j].object;
				if (k < 0 || isBullet(objects[k])) continue;
				if (group.size() < SMALL ||
				    (edge && objects[k].parts.size() < 12 &&
				     frameCount - objects[k].born < MAX_INTERVAL)) {
					if (owner < 0 || objects[k].parts.size() > objects[owner].parts.size()) {
						owner = k;
					}
				}
			}
		}
		bool grow = owner >= 0;
		if (!grow) {
			owner = int(objects.size());
			auto& o = objects.emplace_back();
			o.born = frameCount;
			// Maybe it was considered part of the background till now?
			for (const auto& step : allSteps) {
				if (!step) continue;
				if (fine && group.size() < 3) break;
				if (std::max(std::abs(step.x), std::abs(step.y)) >
				    (group.size() <= 3 ? 2 : 1)) continue;
				auto num = std::ranges::count_if(group, [&](int i) {
					int sc = i % COLS - base.x - step.x;
					int sr = i / COLS - base.y - step.y;
					int s = index(sc, sr);
					if (s < 0 || wasObject[s] || oldHashes[s] != hashes[i]) return false;
					int t = index(sc + base.x, sr + base.y);
					return t < 0 || hashes[t] != oldHashes[s]; // did it leave?
				});
				if (num * 4 >= int(group.size()) * 3) {
					o.mobile = true;
					o.lastStep = step;
					o.motion.jump({(base.x + step.x) * CELL - scroll.x,
					               (base.y + step.y) * CELL - scroll.y},
					              now, 1.0f, MAX_INTERVAL, typicalInterval);
					break;
				}
			}
		}
		for (int i : group) {
			cells[i].object = owner;
			auto& p = objects[owner].parts.emplace_back();
			p.col = i % COLS;
			p.row = i / COLS;
			p.see(hashes[i]);
		}
	}

	// Repair objects that fell apart: small fragments join what they touch.
	for (int n = 0; n < int(objects.size()); ++n) {
		auto& o = objects[n];
		auto visible = size_t(std::ranges::count_if(o.parts, [](auto& p) { return !p.missing; }));
		if (visible == 0 || visible >= SMALL || isBullet(o)) continue;
		if (starry && std::ranges::all_of(o.parts, [&](auto& p) {
			return p.missing || isStar(p.row * COLS + p.col); })) continue;
		int owner = -1;
		for (const auto& p : o.parts) {
			if (p.missing) continue;
			for (auto [dx, dy] : {std::pair{-1, 0}, {1, 0}, {0, -1}, {0, 1}}) {
				int j = index(p.col + dx, p.row + dy);
				if (j < 0) continue;
				int k = cells[j].object;
				if (k < 0 || k == n || isBullet(objects[k])) continue;
				if (owner < 0 || objects[k].parts.size() > objects[owner].parts.size()) {
					owner = k;
				}
			}
		}
		if (owner < 0) continue;
		for (auto& p : o.parts) {
			if (p.missing) continue;
			cells[p.row * COLS + p.col].object = owner;
			objects[owner].parts.push_back(p);
		}
		o.parts.clear();
	}

	for (auto& o : objects) {
		// There can only be one part per position.
		std::ranges::stable_sort(o.parts, {}, [](const Part& p) {
			return std::tuple(p.row, p.col, p.missing); });
		auto [first, last] = std::ranges::unique(o.parts, {}, [](const Part& p) {
			return std::pair(p.row, p.col); });
		o.parts.erase(first, last);
		std::erase_if(o.parts, [](const Part& p) { return p.missing > 12; });
		// Not moving? Then it's part of the background.
		if (frameCount - std::max(o.born, o.motion.lastMove()) > ABSORB_TIME) {
			for (const auto& p : o.parts) {
				if (p.missing) continue;
				setMapCell(p.col, p.row);
				cells[p.row * COLS + p.col].object = -1;
			}
			o.parts.clear();
		}
	}
	// Which objects touch each other? See alignObjects().
	for (int n = 0; n < int(objects.size()); ++n) objects[n].cluster = n;
	auto touch = [&](int i, int j) {
		int a = cells[i].object;
		int b = cells[j].object;
		if (a < 0 || b < 0 || a == b) return;
		if (isBullet(objects[a]) || isBullet(objects[b])) return;
		int from = objects[a].cluster;
		int to = objects[b].cluster;
		if (from == to) return;
		for (auto& o : objects) if (o.cluster == from) o.cluster = to;
	};
	for (int r = 0; r < numRows; ++r) {
		for (int c = 0; c < COLS; ++c) {
			if (c + 1 < COLS) touch(r * COLS + c, r * COLS + c + 1);
			if (r + 1 < numRows) touch(r * COLS + c, (r + 1) * COLS + c);
		}
	}

	// Remove empty objects.
	std::vector<int> renumber;
	int count = 0;
	for (const auto& o : objects) renumber.push_back(o.parts.empty() ? -1 : count++);
	std::erase_if(objects, [](const Object& o) { return o.parts.empty(); });
	for (auto& c : cells) if (c.object >= 0) c.object = renumber[c.object];
}

// When objects overlap the MSX has to draw combined tiles. Then we can't always
// tell what belongs to which object. In that case gradually let them move as one
// thing, that looks better than all parts going their own way.
void ScrollSmoother::alignObjects()
{
	static constexpr int DOUBT_TIME = 24;
	static constexpr float MAX_ADJUST = 1.0f; // pixels per frame
	for (size_t n = 0; n < objects.size(); ++n) {
		int cluster = objects[n].cluster;
		bool first = true;
		bool doubt = false;
		int count = 0;
		float total = 0.0f;
		float x = 0.0f, y = 0.0f;
		for (size_t k = 0; k < objects.size(); ++k) {
			const auto& o = objects[k];
			if (o.cluster != cluster) continue;
			if (k < n) first = false;
			++count;
			doubt |= frameCount - o.lastDoubt < DOUBT_TIME;
			auto w = float(o.parts.size());
			total += w;
			x += w * o.motion.x.pos;
			y += w * o.motion.y.pos;
		}
		if (!first || !doubt || count < 2) continue;
		x /= total;
		y /= total;
		for (auto& o : objects) {
			if (o.cluster != cluster) continue;
			auto adjust = [](Axis& a, float goal) {
				a.pos += std::clamp(goal - a.pos, -MAX_ADJUST, MAX_ADJUST);
				if (a.speed == 0.0f || a.pos * a.speed > 0.0f) a.speed = -a.pos / 8.0f;
			};
			adjust(o.motion.x, x);
			adjust(o.motion.y, y);
		}
	}
}

void ScrollSmoother::compose(RawFrame& frame)
{
	int lines = numRows * CELL;
	Vec scroll = config.background ? scrollMotion.offset() : Vec{};

	auto objectOffset = [&](const Cell& cell) -> Vec {
		const auto& o = objects[cell.object];
		if (!config.tiles) return o.mobile ? Vec{} : scroll;
		float x = o.motion.x.pos;
		float y = o.motion.y.pos;
		if (config.background) {
			x += scrollMotion.x.pos;
			y += scrollMotion.y.pos;
		}
		return {int(std::lround(x)), int(std::lround(y))};
	};

	if (!config.background && !config.tiles) {
		// Only sprites. Draw them again on the unmodified background.
		if (!spritesUsed) return;
		for (int y = 0; y < HEIGHT; ++y) {
			if (captured[y] && frame.getLineWidthDirect(y) != SPRITE_W) return;
		}
		for (int y = top; y < HEIGHT; ++y) {
			if (captured[y] != WIDTH) continue;
			std::copy_n(&background[size_t(y) * WIDTH], WIDTH,
			            &frame.getLineDirect(y)[lineLeft[y]]);
		}
		drawSprites(frame);
		return;
	}

	bool needed = bool(scroll) || deferred;
	for (int i = 0; !needed && i < numRows * COLS; ++i) {
		needed = (cells[i].object >= 0) && bool(objectOffset(cells[i]));
	}
	bool smoothSprites = config.sprites && spritesUsed;
	if (!needed && !smoothSprites) return;

	for (int y = 0; y < lines; ++y) {
		if (frame.getLineWidthDirect(top + y) != SPRITE_W) return;
	}
	auto dstLine = [&](int y) {
		return frame.getLineDirect(top + y).subspan(lineLeft[top + y], WIDTH);
	};

	for (int y = 0; y < lines; ++y) {
		std::copy_n(mapPtr(-scroll.x, y - scroll.y), WIDTH, dstLine(y).begin());
	}
	for (int i = 0; i < numRows * COLS; ++i) {
		const auto& cell = cells[i];
		if (cell.object < 0) continue;
		int cx = (i % COLS) * CELL;
		int cy = (i / COLS) * CELL;
		Vec o = objectOffset(cell);
		bool opaque = !o && !scroll; // exactly like the original
		for (int y = 0; y < CELL; ++y) {
			int dy = cy + y + o.y;
			if (dy < 0 || dy >= lines) continue;
			auto dst = dstLine(dy);
			const auto* src = contentPtr(cx, cy + y);
			for (int x = 0; x < CELL; ++x) {
				int dx = cx + x + o.x;
				if (dx < 0 || dx >= WIDTH) continue;
				if (haveBlank && !opaque && src[x] == blank) continue;
				dst[dx] = src[x];
			}
		}
	}
	for (int i = 0; i < numRows * COLS; ++i) {
		if (!cells[i].fixed) continue;
		int cx = (i % COLS) * CELL;
		int cy = (i / COLS) * CELL;
		for (int y = 0; y < CELL; ++y) {
			std::copy_n(contentPtr(cx, cy + y), CELL, &dstLine(cy + y)[cx]);
		}
	}
	if (spritesUsed) drawSprites(frame);
}

// Group touching sprites and search them in the previous frame.
void ScrollSmoother::trackSprites()
{
	std::swap(blobs, prevBlobs);
	blobs.clear();
	if (!spritesUsed) return;

	std::ranges::fill(spriteLabels, 0);
	for (int start = 0; start < SPRITE_W * HEIGHT; ++start) {
		if (!sprites[start] || spriteLabels[start]) continue;
		SpriteBlob b = {SPRITE_W, HEIGHT, 0, 0, 0, {}, false};
		int label = int(blobs.size()) + 1;
		stack.assign(1, start);
		spriteLabels[start] = label;
		while (!stack.empty()) {
			int p = stack.back();
			stack.pop_back();
			int x = p % SPRITE_W;
			int y = p / SPRITE_W;
			b.x0 = std::min(b.x0, x); b.x1 = std::max(b.x1, x);
			b.y0 = std::min(b.y0, y); b.y1 = std::max(b.y1, y);
			++b.area;
			// Small gaps are allowed.
			for (int ny = std::max(0, y - 2); ny <= std::min(HEIGHT - 1, y + 2); ++ny) {
				for (int nx = std::max(0, x - 2); nx <= std::min(SPRITE_W - 1, x + 2); ++nx) {
					int q = ny * SPRITE_W + nx;
					if (sprites[q] && !spriteLabels[q]) {
						spriteLabels[q] = label;
						stack.push_back(q);
					}
				}
			}
		}
		blobs.push_back(b);
	}

	for (auto& b : blobs) {
		SpriteBlob* best = nullptr;
		int bestDist = 20 * 20 + 1;
		for (auto& p : prevBlobs) {
			if (p.matched) continue;
			if (b.area * 4 < p.area * 3 || p.area * 4 < b.area * 3) continue;
			int dx = (b.x0 + b.x1 - p.x0 - p.x1) / 2;
			int dy = (b.y0 + b.y1 - p.y0 - p.y1) / 2;
			int dist = dx * dx + dy * dy;
			if (dist < bestDist) {
				bestDist = dist;
				best = &p;
			}
		}
		if (!best) continue;
		best->matched = true;
		b.motion = best->motion;
		// Same size: exact. Otherwise it was animated, then use the center.
		bool same = (b.x1 - b.x0 == best->x1 - best->x0) &&
		            (b.y1 - b.y0 == best->y1 - best->y0);
		Vec d = same
			? Vec{b.x0 - best->x0, b.y0 - best->y0}
			: Vec{(b.x0 + b.x1 - best->x0 - best->x1) / 2,
			      (b.y0 + b.y1 - best->y0 - best->y1) / 2};
		if (d) {
			bool known = frameCount - b.motion.lastMove() <= MAX_INTERVAL;
			b.motion.jump(d, frameCount, 0.0f, MAX_INTERVAL, DEFAULT_INTERVAL);
			if (!known && std::max(std::abs(d.x), std::abs(d.y)) <= 2) {
				// slow or just started, don't add lag
				b.motion.stop();
			}
		}
	}
}

void ScrollSmoother::drawSprites(RawFrame& frame)
{
	for (int y = 0; y < HEIGHT; ++y) {
		if (captured[y] == 0) continue;
		const auto* src = &sprites[size_t(y) * SPRITE_W];
		const auto* labels = &spriteLabels[size_t(y) * SPRITE_W];
		for (int x = 0; x < SPRITE_W; ++x) {
			if (!src[x]) continue;
			Vec o;
			if (config.sprites) o = blobs[labels[x] - 1].motion.offset();
			int dx = x + o.x;
			int dy = y + o.y;
			if (dy < top || dy >= HEIGHT || captured[dy] == 0) continue;
			if (dx < lineLeft[dy] || dx >= lineLeft[dy] + WIDTH) continue;
			frame.getLineDirect(dy)[dx] = src[x];
		}
	}
}

void ScrollSmoother::finishFrame(RawFrame& frame)
{
	++frameCount;

	// Locate the display area, we only handle completely captured lines.
	int first = 0;
	while (first < HEIGHT && captured[first] == 0) ++first;
	int last = first;
	while (last < HEIGHT && captured[last] == WIDTH) ++last;
	int newRows = (last - first) / CELL;

	if (newRows != numRows || first != top) {
		// Different screen layout, nothing to compare with.
		reset();
		top = first;
		numRows = newRows;
		std::ranges::fill(cells, Cell{});
		if (numRows) restart();
	} else if (numRows) {
		if (!std::equal(newPtr(0, 0), newPtr(0, 0) + size_t(numRows) * CELL * WIDTH,
		                content.data())) {
			(void)analyse();
		} else {
			deferred = 0;
		}
		scrollMotion.advance();
		for (auto& o : objects) o.motion.advance();
		alignObjects();
		if (config.sprites) {
			trackSprites();
			for (auto& b : blobs) b.motion.advance();
		}
		compose(frame);
	}
	beginCapture();
}

} // namespace openmsx
