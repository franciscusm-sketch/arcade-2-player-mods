#ifndef SCROLLSMOOTHER_HH
#define SCROLLSMOOTHER_HH

#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <span>
#include <vector>

namespace openmsx {

class RawFrame;

/** Makes coarse movement (e.g. 8 pixels at a time, because the game is tile
  * based) look smooth. This is an enhancement: a real MSX does not do this.
  *
  * It only looks at (and changes) the rendered picture, the emulated machine
  * is not influenced in any way. So it doesn't need any knowledge about the
  * game that is running. The picture is split in layers:
  *  - background: everything that scrolls together. A clean copy is kept,
  *    including what's hidden behind objects or just scrolled out of view.
  *  - fixed: tiles that don't scroll, e.g. a score panel.
  *  - objects: tiles that move on their own, e.g. enemies.
  *  - sprites: the actual VDP sprites.
  * When something jumps to a new position, it's drawn with an offset, so that
  * it seems to stay where it was. That offset is then gradually reduced to
  * zero in the time till the next expected jump.
  *
  * Smoothing can be enabled per layer.
  */
class ScrollSmoother
{
public:
	using Pixel = uint32_t;
	static constexpr int WIDTH = 256;
	static constexpr int HEIGHT = 240; // same as RawFrame

	struct Config {
		bool background = false;
		bool tiles = false;
		bool sprites = false;
		[[nodiscard]] bool any() const { return background || tiles || sprites; }
		[[nodiscard]] bool operator==(const Config&) const = default;
	};

	ScrollSmoother();

	/** Forget everything. Must be called when frames were not captured. */
	void reset();

	[[nodiscard]] const Config& getConfig() const { return config; }
	void setConfig(const Config& config_) { config = config_; }

	/** Capture (a part of) a background line, without sprites.
	  * @param y Line in the RawFrame
	  * @param x Position in the display area [0..256)
	  * @param pixels The rendered pixels
	  * @param left Position of the display area in the RawFrame
	  */
	void captureBackground(int y, int x, std::span<const Pixel> pixels, int left);

	/** Buffer (one RawFrame line of 320 pixels) to draw the sprites in. */
	[[nodiscard]] std::span<Pixel> getSpriteLine(int y);

	/** The frame is complete: detect movement and adjust the frame. */
	void finishFrame(RawFrame& frame);

private:
	static constexpr int CELL = 8;
	static constexpr int COLS = WIDTH / CELL;
	static constexpr int MAX_ROWS = HEIGHT / CELL;
	static constexpr int MARGIN = 32; // size of the history, on each side
	static constexpr int MAP_W = MARGIN + WIDTH + MARGIN;
	static constexpr int MAP_H = MARGIN + HEIGHT + MARGIN;
	static constexpr int SPRITE_W = 320;

	struct Vec {
		int x = 0;
		int y = 0;
		[[nodiscard]] bool operator==(const Vec&) const = default;
		[[nodiscard]] explicit operator bool() const { return x || y; }
	};

	/** Something that moves in jumps but is shown moving gradually.
	  * Horizontal and vertical movement often have a different rhythm. */
	struct Axis {
		float pos = 0.0f;   // shown position - real position
		float speed = 0.0f; // change per frame
		int lastMove = -1000;  // frame number
		float interval = 0.0f; // time between moves, 0 -> not yet known

		void jump(int delta, int now, float slack, int maxInterval, float defaultInterval);
		void advance();
		void stop() { pos = speed = 0.0f; }
	};
	struct Motion {
		Axis x;
		Axis y;

		void jump(Vec delta, int now, float slack, int maxInterval, float defaultInterval);
		void advance() { x.advance(); y.advance(); }
		void stop() { x.stop(); y.stop(); }
		[[nodiscard]] int lastMove() const { return std::max(x.lastMove, y.lastMove); }
		[[nodiscard]] Vec offset() const;
	};

	/** Part of an object: one tile. */
	struct Part {
		int col = 0; // position on screen
		int row = 0;
		std::array<uint32_t, 6> looks = {}; // recently seen tiles, last one first
		int missing = 0; // for how many pictures was this part not visible?

		[[nodiscard]] bool knows(uint32_t hash) const;
		void see(uint32_t hash);
	};
	/** Something that's made of tiles and that moves on its own. */
	struct Object {
		Motion motion; // relative to the background
		std::vector<Part> parts;
		Vec direction; // sign of the last horizontal and vertical step
		Vec lastStep;  // in tiles, relative to the background
		int born = 0;  // frame number
		int lastDoubt = -1000; // frame number, when was it hard to recognize?
		int cluster = -1; // same number -> objects touch each other
		bool mobile = false; // did it ever move?
	};

	struct Cell {
		int object = -1; // index in objects
		int still = 0;   // #times this position did not scroll along
		bool fixed = false;
		bool stays = false; // did not move in the current scroll
	};
	using Cells = std::array<Cell, COLS * MAX_ROWS>;
	using Hashes = std::array<uint32_t, COLS * MAX_ROWS>;

	struct SpriteBlob {
		int x0, y0, x1, y1; // bounding box (inclusive)
		int area;
		Motion motion;
		bool matched;
	};

	// addressing
	[[nodiscard]] Pixel* mapPtr(int x, int y) {
		return &map[size_t(y + MARGIN) * MAP_W + size_t(x + MARGIN)];
	}
	[[nodiscard]] const Pixel* contentPtr(int x, int y) const {
		return &content[size_t(y) * WIDTH + x];
	}
	[[nodiscard]] const Pixel* newPtr(int x, int y) const {
		return &background[size_t(top + y) * WIDTH + x];
	}

	void beginCapture();
	void restart();
	[[nodiscard]] bool isBlank(int col, int row) const;
	[[nodiscard]] bool isSolid(const Pixel* p, int stride) const;
	void findBlankColor();
	[[nodiscard]] bool analyse();
	[[nodiscard]] Vec detectScroll(int& contradictions);
	void markFixed(Vec scroll);
	void shiftMap(Vec scroll);
	void commit(Vec scroll);
	void trackObjects(Vec scroll, const std::vector<int>& candidates);
	void calcHashes(Hashes& hashes) const;
	void setMapCell(int col, int row);
	void alignObjects();
	void compose(RawFrame& frame);
	void trackSprites();
	void drawSprites(RawFrame& frame);

private:
	Config config;

	// Current frame.
	std::vector<Pixel> background; // WIDTH x HEIGHT
	std::vector<Pixel> sprites;    // SPRITE_W x HEIGHT, 0 -> no sprite
	std::array<int, HEIGHT> captured; // number of captured pixels per line
	std::array<int, HEIGHT> lineLeft;
	bool spritesUsed = false;

	std::vector<Pixel> content; // last accepted background, starts at 'top'
	std::vector<Pixel> map;     // clean background, MAP_W x MAP_H
	std::vector<Pixel> pending; // incomplete picture, see 'deferred'
	std::vector<Pixel> scratch;
	Cells cells;
	Hashes hashes; // of the tiles in 'content'
	std::vector<Object> objects;
	Vec swarm; // direction of the last object that moved horizontally
	float typicalInterval = 8.0f; // time between moves of objects
	int top = 0;     // first line of the display area
	int numRows = 0; // 0 -> no valid previous frame
	int frameCount = 0;
	int deferred = 0; // number of frames we're waiting for a complete picture

	Pixel blank = 0;
	bool haveBlank = false;

	Vec lastScroll;
	int evidence = 0; // number of tiles that confirm the last detected scroll
	int lastFineScroll = -1000; // frame number
	int lastStars = -1000; // frame number
	bool starry = false; // are there moving or twinkling stars?
	bool fine = false; // does the game itself scroll smoothly?
	std::array<int, COLS> lineMoved; // frame number, per row (or column)
	Motion scrollMotion;

	std::vector<int> spriteLabels; // SPRITE_W x HEIGHT, index in blobs + 1
	std::vector<SpriteBlob> blobs;
	std::vector<SpriteBlob> prevBlobs;
	std::vector<int> stack;
};

} // namespace openmsx

#endif
