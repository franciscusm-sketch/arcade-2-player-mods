/* Piezas del decorado (experimental). Muchos juegos montan sus pantallas repitiendo unas pocas piezas: plantas, muros, puertas.
 * Se reconocen porque sus bytes salen de direcciones seguidas de memoria. Se exportan en hojas, se redibujan una vez,
 * y con ellas se monta el paisaje de todas las pantallas, también de las que aún no se han visitado. */
(function (root) {
'use strict';
const W = 32;
// modo 'trazos': piezas grandes guardadas línea a línea (Sabre Wulf). Modo 'bloques': montadas con celdas de 8x8 seguidas (Phantomas, Ghosts'n Goblins)
function createTiles(grid, mode = 'trazos') {
  const loose = mode === 'losetas', cells = loose || mode === 'bloques', LIST = loose ? 'loose' : cells ? 'blocks' : 'tiles', MAGIC = loose ? 0x1c3a9 : cells ? 0x1c3a8 : 0x1c3a7;
  const K = root.ZXHD.K, PAL = root.ZXDeclash.PAL, { TOP, SQ, SW, pack, strip, unstrip, num, findGrid, margin, either, cellName } = grid;
  const T = {}; let pieces = [], at = new Map(), arts = new Map(), tick = 0, dirty = true, shownMap = null, nextId = 1, room = null, since = 0;
  T.reset = () => { pieces = []; at = new Map(); flips.fill(0); before.fill(-1); freq.clear(); arts = new Map(); tick = 0; dirty = true; shownMap = null; nextId = 1; };
  const seen = new Uint8Array(6144), st = new Int16Array(6144);
  const col = a => a & 64 ? a & 127 : a & 63;
  let Map_ = null; const mixes = (S, p) => S.merge(p) > .5 && !(Map_ && Map_.whole(p)); // rutina que mezcla: de sprites
  // Trozos de pantalla cuyos bytes vienen de direcciones seguidas. El salto de una línea a la siguiente es fijo en cada pieza
  function groups(S) {
    seen.fill(0); const cnt = [0, 0, 0]; for (let j = tick % 7; j < 6143; j += 7) { const d = Math.abs(S.origin[j + 1] - S.origin[j]); if (S.origin[j] && (d === 1 || d === 2)) cnt[d]++; }
    const hs = cnt[2] > cnt[1] * 2 ? 2 : 1; // bytes seguidos, o intercalados con su máscara
    const out = [], ok = j => S.origin[j] && !mixes(S, S.drawer[j]);
    for (let s = 0; s < 6144; s++) {
      if (seen[s] || !ok(s)) continue; const g = []; let n = 0, dir = 0; st[n++] = s; seen[s] = 1; // dir: sentido en que avanza la memoria hacia la derecha; si cambia, es otra copia pegada
      while (n) {
        const j = st[--n], a = S.origin[j], x = j & 31; g.push(j);
        const near = (k, lim) => { if (seen[k] || !ok(k)) return; const d = Math.abs(S.origin[k] - a); if (d && d <= lim) { seen[k] = 1; st[n++] = k; } }, side = (k, q) => { const d = (S.origin[k] - a) * q; if (Math.abs(d) !== hs || (dir && d !== dir) || seen[k] || !ok(k)) return; dir = d; seen[k] = 1; st[n++] = k; };
        if (x < 31) side(j + 1, 1); if (x) side(j - 1, -1); if (j < 6112) near(j + W, 15); if (j >= W) near(j - W, 15);
      }
      if (g.length >= 24) out.push(g);
    }
    return out;
  }
  // Celdas de 8x8 cuyas ocho líneas salen de ocho bytes seguidos. Las de un mismo bloque también van seguidas, por filas o por
  // columnas, de 8 en 8 bytes o de 9 en 9 si llevan el color detrás. Al repetirse el bloque la dirección vuelve atrás y se corta solo
  const cell = new Int32Array(768), used = new Uint8Array(768);
  function findCells(S) { for (let c = 0; c < 768; c++) { const j = (c >> 5) * 256 + (c & 31), a = S.origin[j]; let ok = a && !mixes(S, S.drawer[j]); for (let k = 1; ok && k < 8; k++) if (S.origin[j + k * W] !== a + k) ok = false; cell[c] = ok ? a : -99999; } }
  const linesOf = L => { const g = []; for (const c of L) for (let l = 0; l < 8; l++) g.push((c >> 5) * 256 + l * W + (c & 31)); return g; };
  // Losetas sueltas (Goody): la que se repite mucho es textura y va sola; las demás, si se tocan, forman un objeto (una tele, una silla)
  const freq = new Map(); // dirección -> en cuántas celdas ha llegado a salir a la vez
  const before = new Int32Array(768).fill(-1), flips = new Uint8Array(768); let spot = ''; // celdas que cambian con la cámara quieta: relojes, marcadores, animaciones
  function tilesOf(S, M) {
    findCells(S); const here = M.cur.id + ',' + M.cur.x + ',' + M.cur.y; for (let c = 0; c < 768; c++) { if (here === spot && cell[c] >= 0 && before[c] >= 0 && before[c] !== cell[c] && flips[c] < 9) flips[c]++; before[c] = cell[c]; } spot = here; for (let c = 0; c < 768; c++) if (flips[c] > 3) cell[c] = -99999;
    const fix = M.stat(), n = new Map(), out = []; used.fill(0); for (let c = 0; c < 768; c++) if (cell[c] >= 0) { if (fix[c >> 5] === '1' || !cellInk(S, c)) { cell[c] = -99999; continue; } n.set(cell[c], (n.get(cell[c]) || 0) + 1); }
    for (const [a, q] of n) if (q > (freq.get(a) || 0)) freq.set(a, q);
    for (let c = 0; c < 768; c++) {
      if (used[c] || cell[c] < 0) continue; if (freq.get(cell[c]) > 4) { used[c] = 1; out.push(linesOf([c])); continue; }
      const L = [], q = [c]; let x0 = c & 31, x1 = x0, y0 = c >> 5, y1 = y0; used[c] = 1;
      while (q.length) { const k = q.pop(), x = k & 31, y = k >> 5; L.push(k); for (const [X, Y] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]]) { const j = Y * 32 + X; if (X < 0 || X > 31 || Y < 0 || Y > 23 || used[j] || cell[j] < 0 || freq.get(cell[j]) > 4 || Math.max(x1, X) - Math.min(x0, X) > 11 || Math.max(y1, Y) - Math.min(y0, Y) > 11) continue; used[j] = 1; x0 = Math.min(x0, X); x1 = Math.max(x1, X); y0 = Math.min(y0, Y); y1 = Math.max(y1, Y); q.push(j); } }
      L.sort((a, b) => a - b); out.push(linesOf(L));
    }
    return out;
  }
  const cellInk = (S, c) => { for (let l = 0; l < 8; l++) if (S.vbits[(c >> 5) * 256 + l * W + (c & 31)]) return true; return false; };
  function blocks(S) {
    findCells(S);
    const n = [0, 0, 0, 0]; for (let c = 0; c < 768; c++) { if (cell[c] < 0) continue; const r = (c & 31) < 31 ? cell[c + 1] - cell[c] : 0, d = c < 736 ? cell[c + 32] - cell[c] : 0; if (r === 8) n[0]++; if (r === 9) n[1]++; if (d === 8) n[2]++; if (d === 9) n[3]++; }
    const s = n[1] + n[3] > n[0] + n[2] ? 9 : 8, col = n[s === 9 ? 3 : 2] > n[s === 9 ? 1 : 0] * 1.5, A = col ? 32 : 1, B = col ? 1 : 32, fits = (c, step) => step === 1 ? (c & 31) < 31 : c < 736, out = []; used.fill(0);
    for (let c = 0; c < 768; c++) {
      if (used[c] || cell[c] < 0) continue; let w = 1, q = c; while (fits(q, A) && !used[q + A] && cell[q + A] === cell[q] + s && w < 12) { q += A; w++; } // tira
      let h = 1, r = c; for (;;) { if (!fits(r, B) || cell[r + B] !== cell[r] + s * w || used[r + B]) break; let e = true; for (let k = 1; k < w && e; k++) if (used[r + B + k * A] || cell[r + B + k * A] !== cell[r + B] + s * k) e = false; if (!e || h > 11) break; r += B; h++; }
      const g = []; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const k = c + y * B + x * A; used[k] = 1; for (let l = 0; l < 8; l++) g.push((k >> 5) * 256 + l * W + (k & 31)); } if (w * h > 1) out.push(g);
    }
    return out;
  }
  let D = null, memo = new Map(), memoRoom = null; const attr = (S, j) => cells && D && D.paintsAttr() ? D.underAttr((j >> 8) * 32 + (j & 31)) : S.vattr[j]; // color del decorado, no el que deja un sprite al pasar
  T.scan = (S, M, D_) => {
    D = D_; Map_ = M;
    tick++; if (M.cur !== room) { room = M.cur; since = tick; } if (tick % (tick - since < 60 ? 3 : 10) || !M.cur || M.lost()) return; const m = M.cur, // recién llegado a una pantalla se mira más a menudo
      G = loose ? tilesOf(S, M) : cells ? blocks(S) : groups(S), now = [];
    const fix = cells ? M.stat() : ''; if (memoRoom !== m || memo.size > 4000) { memo = new Map(); memoRoom = m; }
    for (const g of G) {
      let sig = 0; if (cells) { if (fix[g[0] >> 8] === '1') continue; let h = g[0] * 31 + g.length; for (let i = 0; i < g.length; i += 8) h = Math.imul(h ^ S.origin[g[i]] ^ attr(S, g[i]) << 18, 16777619) ^ h >>> 15; sig = h + ':' + (m.x + (g[0] & 31) * 8) + ':' + (m.y + (g[0] >> 5)); const q = memo.get(sig); if (q) { q.p.n++; q.t.n++; q.t.last = tick; continue; } }
      let x0 = 32, x1 = 0; for (const j of g) { const x = j & 31; if (x < x0) x0 = x; if (x > x1) x1 = x; } if (x1 === x0 && !cells) continue;
      const v = new Map(); for (let i = 0; i < g.length; i++) { if (cells && i % 8 !== 2 && i % 8 !== 5) continue; const j = g[i]; for (const t of at.get(S.origin[j]) || []) { const k = t[0] + ',' + ((j & 31) - t[1]) + ',' + ((j >> 5) - t[2]), p = pieces[t[0]], b = p.b.get(t[1] + t[2] * 64); const e = v.get(k) || [0, 0]; e[0]++; if (b && b[0] === S.vbits[j] && col(b[1]) === col(attr(S, j))) e[1]++; v.set(k, e); } }
      let best = null, bn = 0; for (const [k, e] of v) if (e[1] > e[0] * .8 && e[1] > bn) { bn = e[1]; best = k; } // misma pieza, pero también mismo dibujo (no en espejo) y colores
      let p, X, Y;
      if (best && bn >= g.length * (loose ? .24 : cells ? .125 : .5)) { const q = best.split(',').map(Number); p = pieces[q[0]]; X = q[1]; Y = q[2]; }
      else { let y0 = 192; for (const j of g) y0 = Math.min(y0, j >> 5); X = x0; Y = y0; const h = g.map(j => (j - (Y * W + X)) + ':' + S.origin[j]).slice(0, 4).join(); now.push({ g, X, Y, h }); continue; }
      const t = put(S, m, p, X, Y, g); if (sig) memo.set(sig, { p, t });
    }
    // Pieza nueva: sólo si está igual dos veces seguidas (la pantalla puede estar a medio dibujar)
    // (los grupos que siguen igual que la última vez no se vuelven a buscar)
    const was = T.wait || new Set(); T.wait = new Set();
    for (const q of now) { const k = q.g.length + ',' + q.X + ',' + q.Y + ',' + q.h; if (!was.has(k)) { T.wait.add(k); continue; } const p = { i: pieces.length, id: nextId++, b: new Map(), n: 0 }; pieces.push(p); put(S, m, p, q.X, q.Y, q.g); }
  };
  function put(S, m, p, X, Y, g) {
    let grew = false; for (const j of g) { const dx = (j & 31) - X, dy = (j >> 5) - Y, k = dx + dy * 64; if (p.b.has(k) || dx < -12 || dx > 14 || Math.abs(dy) > 126) continue; if (loose && p.b.size && p.n) continue; const o = S.origin[j]; p.b.set(k, [S.vbits[j], attr(S, j), o]); let l = at.get(o); if (!l) at.set(o, l = []); l.push([p.i, dx, dy]); grew = true; }
    if (grew) { measure(p); dirty = true; } p.n++;
    const key = p.id + ',' + (m.x + X * 8) + ',' + (m.y + Y); if (!m[LIST]) m[LIST] = new Map(); let t = m[LIST].get(key); if (!t) { m[LIST].set(key, t = { id: p.id, x: m.x + X * 8, y: m.y + Y, n: 0, own: new Set() }); dirty = true; }
    t.n++; t.last = tick; for (const j of g) { const k = (j & 31) - X + ((j >> 5) - Y) * 64; if (!t.own.has(k)) { t.own.add(k); dirty = true; } }
    return t;
  }
  const keyX = k => ((k + 32) & 63) - 32, keyY = k => (k - keyX(k)) / 64;
  function measure(p) {
    let x0 = 99, y0 = 999, x1 = -99, y1 = -999, a = 1e9; for (const [k, e] of p.b) { const x = keyX(k), y = keyY(k); x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); a = Math.min(a, e[2]); }
    p.x0 = x0; p.y0 = y0; p.w = x1 - x0 + 1; p.h = y1 - y0 + 1; p.key = a; let h = 5, z = 7;
    for (const k of [...p.b.keys()].sort((q, r) => q - r)) { const e = p.b.get(k); h = Math.imul(h ^ col(e[1]) ^ (e[2] - a) * 3, 16777619) ^ h >>> 13; z = Math.imul(z ^ e[0] ^ k * 7, 16777619) ^ z >>> 13; } p.hash = (h ^ h >>> 9 ^ h >>> 18) & 511; p.look = (z ^ h) | 0;
  }
  const good = p => p.n > 1 && (p.w > 1 || cells) && p.w < 16 && p.h > 7 && p.h < 128 && p.b.size >= p.w * p.h * (loose ? .3 : .6) && shows(p);
  // Que se vea algo: ni celdas vacías ni de un solo color negro
  const shows = p => { for (const [b, a] of p.b.values()) { const i = a & 7, q = a >> 3 & 7; if ((b && i) || (b !== 255 && q)) return true; } return false; };
  T.pieces = () => { const out = [], had = new Set(); for (const p of pieces) if (good(p) && (!loose || p.n > 5) && !had.has(p.look) && !(cells && twin(p)) && !(loose && inside(p))) { had.add(p.look); out.push(p); } return out; };
  T.drawn = () => T.pieces().filter(p => artOf(p)).length;
  T.arts = () => arts.size;
  // Parte de lo dibujado en el mapa actual que se explica con piezas grandes
  T.useful = () => T.pieces().filter(p => p.w * p.h >= (loose ? 8 : cells ? 16 : 48)).length;

  // ---- Hojas ----
  function plain(p) { // a 4x, con sus colores y fondo opaco
    const w = p.w * 8 * K, o = new Uint32Array(w * p.h * K).fill(0xff000000);
    for (const [k, [b, a]] of p.b) { const X = (keyX(k) - p.x0) * 8, Y = keyY(k) - p.y0; for (let i = 0; i < 8; i++) { const c = PAL[b & 128 >> i ? a & 7 | a >> 3 & 8 : a >> 3 & 15]; for (let y = 0; y < K; y++) for (let x = 0; x < K; x++) o[(Y * K + y) * w + (X + i) * K + x] = c; } }
    return new Uint8ClampedArray(o.buffer);
  }
  function page(L) {
    const pw = Math.max(SW + 12, Math.max(...L.map(p => p.w)) * 8 * K + 12), ph = Math.max(...L.map(p => p.h)) * K + 2 * SQ + 16, cols = Math.max(Math.min(4, Math.ceil(372 / pw)), Math.min(10, Math.ceil(Math.sqrt(L.length * ph / pw)))), rows = Math.ceil(L.length / cols), W0 = cols * pw, H0 = TOP + rows * ph, im = new Uint8ClampedArray(W0 * H0 * 4);
    strip(im, W0, 6, 6, pack([[MAGIC, 18], [pw >> 2, 8], [ph >> 2, 8], [cols, 4]]));
    L.forEach((p, n) => { const x = n % cols * pw + 6, y = TOP + (n / cols | 0) * ph + 4, d = plain(p), w = p.w * 8 * K; strip(im, W0, x, y, pack([[p.key, 18], [p.w, 4], [p.h, 7], [p.hash >> 6, 3], [p.hash & 63, 6]])); for (let j = 0; j < p.h * K; j++) im.set(d.subarray(j * w * 4, (j + 1) * w * 4), ((y + 2 * SQ + 6 + j) * W0 + x) * 4); });
    return margin({ w: W0, h: H0, data: im, n: L.length, x: 6 + SW + 12, pw, ph, cols, rows });
  }
  // Reparte las piezas en hojas manejables, juntando las de altura parecida
  T.sheets = all => {
    const L = T.pieces().filter(p => all || !artOf(p)).sort((a, b) => a.h - b.h || a.w - b.w || a.key - b.key), out = []; let cur = [];
    const area = l => Math.max(...l.map(p => p.w)) * 8 * Math.max(...l.map(p => p.h)) * l.length;
    for (const p of L) { const q = cur.concat(p); if (cur.length && (area(q) > 130000 || (cur.length > 3 && area(q) > 2.4 * q.reduce((n, r) => n + r.w * 8 * r.h, 0)))) { out.push(cur); cur = [p]; } else cur = q; }
    if (cur.length) out.push(cur); return out.map(page);
  };
  T.isSheet = (im, W0) => [6, 34].some(x => { const b = unstrip(im, W0, x, 6); return !!b && num(b, 0, 18) === MAGIC; });
  // Lee una hoja redibujada. Devuelve cuántas piezas trae y cuántas están cambiadas
  T.load = either((im, W0, H0) => {
    if (W0 < 100 || H0 < TOP) return null; const b = unstrip(im, W0, 6, 6), g = b && num(b, 0, 18) === MAGIC && num(b, 18, 8) * 4 * num(b, 34, 4) === W0 ? [num(b, 18, 8) * 4, num(b, 26, 8) * 4] : findGrid(im, W0, H0); if (!g) return null;
    const [pw, ph] = g; let total = 0, mine = 0; const bad = [];
    for (let y = TOP + 4; y + ph - 4 <= H0; y += ph) for (let x = 6; x < W0; x += pw) {
      const c = unstrip(im, W0, x, y); if (!c) { let any = 0; for (let k = 0; k < SW; k++) any += im[((y + 2) * W0 + x + k) * 4 + 3] > 128 && im[((y + 2) * W0 + x + k) * 4] < 60 ? 1 : 0; if (any > 9) bad.push(cellName(x, y, pw, ph)); continue; }
      const a = { key: num(c, 0, 18), w: num(c, 18, 4), h: num(c, 22, 7), hash: num(c, 29, 3) << 6 | num(c, 32, 6) }, w = a.w * 8 * K, h = a.h * K, d = new Uint8ClampedArray(w * h * 4); if (!w || !h) continue; total++;
      for (let j = 0; j < h; j++) d.set(im.subarray(((y + 2 * SQ + 6 + j) * W0 + x) * 4, ((y + 2 * SQ + 6 + j) * W0 + x + w) * 4), j * w * 4);
      onBlack(d, w, h); const p = pieces.find(q => q.key === a.key && q.hash === a.hash && q.w === a.w && q.h === a.h); if (p && same(d, plain(p))) continue; a.data = d; arts.set(a.key + ':' + a.hash, a); mine++;
    }
    if (total) dirty = true; return { total, mine, bad: bad.length, where: bad };
  });
  const same = (a, b) => { let n = 0; for (let i = 0; i < a.length; i += 4) if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 90 && ++n > a.length / 800) return false; return true; };
  function onBlack(d, w, h) { // el juego es negro detrás: lo transparente pasa a negro, y si vuelve con otro fondo liso, también
    const cn = new Map(); const add = k => { const c = d[k * 4 + 3] < 128 ? -1 : (d[k * 4] >> 4) << 8 | (d[k * 4 + 1] >> 4) << 4 | d[k * 4 + 2] >> 4; cn.set(c, (cn.get(c) || 0) + 1); };
    for (let x = 0; x < w; x++) { add(x); add((h - 1) * w + x); } for (let y = 0; y < h; y++) { add(y * w); add(y * w + w - 1); } let bg = -1, n = 0; for (const [c, q] of cn) if (q > n) { n = q; bg = c; }
    const light = bg >= 0 && n > (w + h) * .5 && (bg >> 8) + (bg >> 4 & 15) + (bg & 15) > 36, r = (bg >> 8) * 17, g = (bg >> 4 & 15) * 17, b = (bg & 15) * 17; // blanco o gris claro alrededor
    for (let i = 0; i < d.length; i += 4) { let a = d[i + 3] / 255; if (light) { const q = Math.max(Math.abs(d[i] - r), Math.abs(d[i + 1] - g), Math.abs(d[i + 2] - b)); if (q < 70) a *= Math.max(0, (q - 25) / 45); } d[i] *= a; d[i + 1] *= a; d[i + 2] *= a; d[i + 3] = 255; }
  }
  const fits = (a, p) => a && a.w === p.w && Math.abs(a.h - p.h) < 9;
  function artOf(p) { const a = arts.get(p.key + ':' + p.hash); if (fits(a, p)) return a; const q = cells && twin(p); return q ? artOf(q) : null; }
  // Trozo de un objeto mayor que ya se conoce (se vio medio tapado)
  function inside(p) { const e = p.b.entries().next().value; if (!e || p.b.size > 1e4) return false; for (const t of at.get(e[1][2]) || []) { const q = pieces[t[0]]; if (q === p || q.b.size <= p.b.size || q.n < 2) continue; const dx = t[1] - keyX(e[0]), dy = t[2] - keyY(e[0]); let ok = true; for (const [k, v] of p.b) { const f = q.b.get(keyX(k) + dx + (keyY(k) + dy) * 64); if (!f || f[2] !== v[2] || col(f[1]) !== col(v[1])) { ok = false; break; } } if (ok) return true; } return false; }
  // Mismo bloque con parte de los colores cambiados por un sprite al pasar: vale el dibujo del bueno, que es el que más se ve
  function twin(p) {
    let best = null; for (const q of pieces) { if (q === p || q.key !== p.key || q.w !== p.w || q.h !== p.h || q.n < p.n * 3 || (best && q.n <= best.n)) continue; let n = 0, eq = 0; for (const [k, e] of p.b) { const f = q.b.get(k); if (!f) continue; n++; if (col(f[1]) === col(e[1])) eq++; } if (n && eq >= n * .4) best = q; }
    return best;
  }

  // ---- Montar la pantalla ----
  // Deja en el mapa actual una capa a 4x con las piezas redibujadas. Transparente donde no hay ninguna
  T.apply = M => {
    const m = M.cur; if (!m || !arts.size) { if (m && m.auto) m.auto = null; return; } if (!dirty && shownMap === m && m.auto !== undefined) return; if (shownMap === m && tick % (tick - since < 60 ? 3 : 10)) return;
    for (const q of M.maps) if (q !== m) q.auto = undefined; shownMap = m; dirty = false; m.auto = null;
    const byId = new Map(pieces.map(p => [p.id, p])), L = [...(m[LIST] || new Map()).values()].map(t => ({ t, p: byId.get(t.id) })).filter(q => q.p && good(q.p)); let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (const q of L) { q.x = q.t.x + q.p.x0 * 8; q.y = q.t.y + q.p.y0; q.a = artOf(q.p); if (!q.a) continue; x0 = Math.min(x0, q.x); y0 = Math.min(y0, q.y); x1 = Math.max(x1, q.x + q.p.w * 8); y1 = Math.max(y1, q.y + q.p.h); } if (x1 < x0) return;
    x0 = Math.max(x0, m.x - 256); x1 = Math.min(x1, m.x + 512); y0 = Math.max(y0, m.y - 192); y1 = Math.min(y1, m.y + 384); if (x1 <= x0 || y1 <= y0) return;
    const w = x1 - x0, h = y1 - y0, cw = (w >> 3) + 1, own = new Int32Array(cw * h).fill(-1), px = new Uint32Array(w * K * h * K);
    if (cells) L.sort((a, b) => (a.t.last || 0) - (b.t.last || 0)); // si dos caen en el mismo sitio, manda el visto hace menos
    L.forEach((q, i) => { for (const k of q.t.own) { const X = q.t.x + keyX(k) * 8 - x0 >> 3, Y = q.t.y + keyY(k) - y0; if (X >= 0 && Y >= 0 && X < cw && Y < h) own[Y * cw + X] = i; } });
    L.forEach((q, i) => { if (!q.a) return; const s = new Uint32Array(q.a.data.buffer, q.a.data.byteOffset, q.a.data.length >> 2), aw = q.a.w * 8 * K;
      for (let y = 0; y < Math.min(q.p.h, q.a.h); y++) for (let c = 0; c < q.p.w; c++) { const X = q.x + c * 8 - x0, Y = q.y + y - y0; if (X < 0 || Y < 0 || X + 8 > w || Y >= h) continue; const o = own[Y * cw + (X >> 3)]; if (o !== i && (o >= 0 || loose)) continue; // losetas: sólo donde se ha visto; un trozo puede salir sin el resto
        for (let j = 0; j < K; j++) { const r = (y * K + j) * aw + c * 8 * K; px.set(s.subarray(r, r + 8 * K), (Y * K + j) * w * K + X * K); } } });
    m.auto = { x: x0, y: y0, w, h, px };
  };
  // Lo que ha dibujado en pantalla el propio decorado a partir de una pieza se ve seguro, aunque el mapa aún no lo sepa
  T.visible = (S, vis, hide) => { for (let j = 0; j < 6144; j++) { if (hide[j] || !at.has(S.origin[j]) || mixes(S, S.drawer[j])) continue; const k = (j >> 5) * 256 + (j & 31) * 8; for (let b = 0; b < 8; b++) vis[k + b] = 1; } };
  // Lámina de estilo: unas cuantas piezas, original y redibujada
  T.samples = n => T.pieces().filter(p => artOf(p)).sort((a, b) => b.w * b.h - a.w * a.h).slice(0, n).map(p => ({ w: p.w * 8 * K, h: p.h * K, from: plain(p), art: artOf(p).data, ah: artOf(p).h * K }));
  T.touch = () => { dirty = true; shownMap = null; };
  T.export = () => ({ v: 1, next: nextId, p: pieces.filter(good).map(p => ({ id: p.id, n: p.n, b: p.b })), a: [...arts.values()] });
  T.import = g => { T.reset(); if (!g || g.v !== 1) return; nextId = g.next; for (const q of g.p) { const p = { i: pieces.length, id: q.id, n: q.n, b: q.b }; pieces.push(p); measure(p); for (const [k, e] of p.b) { let l = at.get(e[2]); if (!l) at.set(e[2], l = []); l.push([p.i, keyX(k), keyY(k)]); } } for (const a of g.a) arts.set(a.key + ':' + a.hash, a); };
  return T;
}
root.ZXTiles = { create: createTiles };
})(typeof window !== 'undefined' ? window : globalThis);
