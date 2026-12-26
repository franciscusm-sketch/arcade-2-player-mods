/* Sprites a más resolución (experimental). Identifica cada pose por las direcciones de memoria de su gráfico,
 * reconstruye el dibujo limpio (tinta y máscara), lo exporta en una hoja PNG y lo sustituye en pantalla. */
(function (root) {
'use strict';
const K = 4, W = 32; // ampliación y bytes por línea
const CAND = []; for (const i of [0, -1, 1]) for (const m of [-2, -1, 1, 2]) if (m !== i) for (const p of [0, 1]) CAND.push([i, m, p]); // [dato, máscara, 1 = máscara invertida]

function createHD() {
  let poses = [], at = new Map(), fmt = new Map(), inst = []; // at: dirección -> [pose, dx, dy]; fmt: rutina -> formato
  const seen = new Uint8Array(6144), stack = new Int16Array(6144), owner = new Int16Array(6144);
  const H = { on: false, poses: () => shapes.some(p => p.ok) && poses.filter(p => p.ok).length < 3 ? shapes.filter(p => p.ok && p.visits > 1 && p.times > 9) : poses.filter(p => p && p.ok), inst: () => inst };
  H.reset = () => { shapes = []; step.clear(); hstep = 0; H.tick = 0; poses = []; at = new Map(); fmt = new Map(); inst = []; art = new Map(); };

  // ¿Dónde está la máscara? Se prueban los bytes vecinos: donde tapa, en pantalla debe verse exactamente el dato
  function learnFormat(S, j) {
    const p = S.drawer[j]; let f = fmt.get(p); if (!f) fmt.set(p, f = { n: 0, hit: new Float32Array(CAND.length), cov: new Float32Array(CAND.length), best: null });
    if (f.n > 1500) return; const a = S.origin[j], C = S.vbits[j], b = [-2, -1, 0, 1, 2].map(d => S.phys(a + d)); f.n++;
    CAND.forEach(([i, m, inv], k) => { const I = b[i + 2], M = (inv ? b[m + 2] : ~b[m + 2]) & 255; if (!((C ^ I) & M) && !(I & ~M & 255)) f.hit[k]++; let q = M, c = 0; while (q) { c++; q &= q - 1; } f.cov[k] += c; });
    if (f.n % 100 === 0) { f.best = null; let bs = .85; CAND.forEach((c, k) => { const h = f.hit[k] / f.n, v = f.cov[k] / f.n; if (v > 1 && v < 7.8 && h > bs) { bs = h; f.best = c; } }); }
  }

  // Distancia en memoria entre dos bytes vecinos en horizontal: 1 o 2 si va por filas; 8 o 16 si va por bloques de 8x8
  const step = new Map(); let hstep = 0;
  function learnStep(S, isS) { for (let y = (H.tick * 5) % 16; y < 192; y += 16) for (let x = 0; x < 31; x++) { const j = y * W + x; if (!isS(j) || !isS(j + 1)) continue; const d = Math.abs(S.origin[j] - S.origin[j + 1]); if (d && d < 40) step.set(d, (step.get(d) || 0) + 1); } let b = 0; for (const [d, n] of step) if (n > b) { b = n; hstep = d; } }
  // Busca en pantalla las poses conocidas y aprende las nuevas
  H.scan = S => {
    seen.fill(0); owner.fill(-1); inst = [];
    const isS = j => S.origin[j] && S.merge(S.drawer[j]) > .5;
    if ((H.tick || 0) % 8 === 0) { H.tick = H.tick || 0; learnStep(S, isS); } const block = hstep >= 8, lx = block ? hstep : 3;
    for (let s = 0; s < 6144; s++) {
      if (seen[s] || !isS(s)) continue; let n = 0; const g = []; stack[n++] = s; seen[s] = 1;
      while (n) {
        const j = stack[--n], a = S.origin[j], x = j & 31; g.push(j);
        const near = (k, lim) => { if (seen[k] || !isS(k)) return; const d = Math.abs(S.origin[k] - a); if (d && d <= lim && !(block && lim === lx && d !== lx)) { seen[k] = 1; stack[n++] = k; } };
        if (x < 31) near(j + 1, lx); if (x > 0) near(j - 1, lx); const y7 = j >> 5 & 7; if (j < 6112) near(j + W, block ? y7 === 7 ? 170 : 4 : 34); if (j >= W) near(j - W, block ? y7 === 0 ? 170 : 4 : 34);
      }
      if (g.length < 6) continue; if ((s & 7) === (H.tick & 7)) for (const j of g) learnFormat(S, j);
      const v = new Map(); // votos: pose y posición
      for (const j of g) { const t = at.get(S.origin[j]); if (t) { const k = t[0] + ',' + ((j & 31) - t[1]) + ',' + ((j >> 5) - t[2]); v.set(k, (v.get(k) || 0) + 1); } }
      let best = null, bn = 0; for (const [k, c] of v) if (c > bn) { bn = c; best = k; }
      if (!best) {
        let x0 = 99, x1 = 0, y0 = 999, y1 = 0; for (const j of g) { const x = j & 31, y = j >> 5; x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
        if (g.length < 20 || x0 === 0 || x1 === 31 || x1 - x0 > 7 || y1 - y0 > 63) continue;
        const p = { id: poses.length, seen: 0, b: new Map(), pc: S.drawer[g[0]], ok: false }; poses.push(p); best = p.id + ',' + x0 + ',' + y0; bn = g.length;
      } else if (bn < g.length * .5) continue;
      const [pi, X, Y] = best.split(',').map(Number), p = poses[pi]; p.seen++;
      if (p.seen < 400) for (const j of g) { const o = S.origin[j]; if (!at.has(o)) { const dx = (j & 31) - X, dy = (j >> 5) - Y; if (dx < -3 || dx > 8 || Math.abs(dy) > 63) continue; at.set(o, [pi, dx, dy]); p.b.set(o, [dx, dy]); p.v = (p.v || 0) + 1; p.grow = H.tick || 0; } }
      if (p.ok) { // el gráfico que hay ahora en esa dirección ¿es el que se guardó? (otra fase puede reutilizar la memoria)
        const f = fmt.get(p.pc); let bad = 0, n = 0; if (f && f.best) for (let k = 0; k < g.length; k += 4) { const a = S.origin[g[k]], t = p.b.get(a); if (!t || t[0] < p.x0 || t[1] < p.y0 || (t[0] - p.x0 + 1) * 8 > p.w || t[1] - p.y0 >= p.h) continue; n++; if (inkAt(p, t[0], t[1]) !== S.phys(a + f.best[0])) bad++; }
        if (bad > n * .3) continue;
      }
      const id = inst.length; for (const j of g) owner[j] = id;
      inst.push({ p, x: X, y: Y, n: g.length });
    }
    H.tick = (H.tick || 0) + 1; if (H.tick % 25 === 0) for (const p of poses) build(S, p);
  };

  const inkAt = (p, dx, dy) => { let v = 0; const o = (dy - p.y0) * p.w + (dx - p.x0) * 8; for (let b = 0; b < 8; b++) if (p.d[o + b] === 2) v |= 128 >> b; return v; };
  // ---- Reconocer por la forma ----
  // Para juegos que desplazan el gráfico al vuelo: no queda su dirección. Se resta el decorado conocido y lo que
  // sobra es el sprite. Cada forma repetida es una pose; da igual en qué píxel caiga.
  const D8 = new Uint8Array(6144), C8 = new Uint8Array(6144), T2 = [0, 0], lab = new Uint8Array(49152), st2 = new Int32Array(49152); let shapes = [];
  const bitOf = (A, x, y) => x < 0 || y < 0 || x > 255 || y > 191 ? 0 : A[y * W + (x >> 3)] >> (7 - (x & 7)) & 1;
  H.learnTint = (S, D) => { if (H.tick % 10) return; for (const q of inst) { const p = q.p; if (!p.ok || p.art || !q.free) continue; const cn = new Uint16Array(8); for (const v of p.list) { const x = q.X + (v & 255), y = q.Y + (v >> 8); if (x > 255 || y > 191 || !bitOf(D8, x, y)) continue; const a = S.vattr[y * W + (x >> 3)]; cn[a & 7]++; } let b = 0; for (let k = 1; k < 8; k++) if (cn[k] > cn[b]) b = k; if (b) p.tint = root.ZXDeclash.PAL[b | 8]; } };
  H.shapeMode = () => (H.tick > 400 || shapes.some(p => p.ok)) && poses.filter(p => p.ok).length < 3;
  // Las formas sueltas que no han vuelto a salir (dos sprites mezclados, uno a medio asomar) se olvidan: si no, cada vez cuesta más
  function forget() { shapes = shapes.filter(p => (p.ok && p.visits > 1 && p.times > 9) || H.tick - p.last < 500); if (shapes.length > 260) { const old = shapes.slice().sort((a, b) => (b.art ? 1e9 : 0) + b.last - (a.art ? 1e9 : 0) - a.last).slice(0, 220), keep = new Set(old); shapes = shapes.filter(p => keep.has(p)); } }
  H.scanShapes = (S, M) => {
    if (H.tick % 250 === 0) forget();
    if (!M || !M.cur || M.lost() || (H.tick % 4 && shapes.length > 120 && shapes.filter(p => p.ok).length < 5)) return; let any = 0; // si no encuentra nada, que no gaste
    for (let j = 0; j < 6144; j++) { M.diff(j, T2); D8[j] = T2[0]; C8[j] = T2[1]; if (T2[0]) any++; } if (!any || any > 900) return; lab.fill(0); // si casi todo es distinto, no son sprites
    for (let j = 0; j < 6144; j++) if (D8[j]) for (let b = 0; b < 8; b++) {
      const s = (j >> 5) * 256 + (j & 31) * 8 + b; if (!(D8[j] & 128 >> b) || lab[s]) continue; let n = 0, x0 = 256, y0 = 192, x1 = 0, y1 = 0, c = 0; st2[n++] = s; lab[s] = 1; const px = [];
      while (n) { const k = st2[--n], x = k & 255, y = k >> 8; px.push(k); c++; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
        for (let dy = -2; dy < 3; dy++) for (let dx = -2; dx < 3; dx++) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X > 255 || Y > 191) continue; const q = Y * 256 + X; if (!lab[q] && bitOf(D8, X, Y)) { lab[q] = 1; st2[n++] = q; } } }
      const w = x1 - x0 + 1, h = y1 - y0 + 1; if (c < 30 || w < 6 || h < 8 || w > 56 || h > 56 || x0 < 2 || x1 > 253 || y0 < 1 || y1 > 190) continue;
      match(x0, y0, w, h, c, px);
    }
  };
  function put(p, X, Y, px) { const id = inst.length; for (const k of px) { const j = (k >> 8) * W + ((k & 255) >> 3); if (owner[j] < 0) owner[j] = id; } inst.push({ p, X, Y, free: true, n: px.length, px }); }
  const stamp = new Int32Array(65536); let stampN = 0;
  function match(x0, y0, w, h, c, px, depth = 0) {
    let best = null, bs = .8, bx = 0, by = 0; const me = ++stampN; for (const k of px) stamp[k] = me; const set = { has: k => stamp[k] === me };
    // Primero las formas vistas hace nada: casi siempre es una de ellas, y con un buen parecido ya se descartan las demás enseguida
    for (let turn = 0; turn < 2; turn++) for (const p of shapes) {
      if ((H.tick - p.last < 6) !== (turn === 0)) continue; if (turn && bs > .93) break;
      if (Math.abs(p.sw - w) > 4 || Math.abs(p.sh - h) > 4 || c < p.n * .6 || c > p.n * 1.6) continue;
      for (const [ox, oy] of [[0, 0], [p.sw - w, 0], [0, p.sh - h], [p.sw - w, p.sh - h]]) { // alineado por cada esquina
        const X = x0 - ox, Y = y0 - oy; let hit = 0, tot = 0, out = false; const l = p.list, N = l.length; for (let i = 0; i < N; i++) { const v = l[i], x = X + (v & 255), y = Y + (v >> 8); if (!bitOf(C8, x, y)) continue; tot++; if (x >= 0 && x < 256 && y >= 0 && y < 192 && stamp[y * 256 + x] === me) hit++; if ((i & 15) === 15) { const top = hit + N - i - 1; if (2 * top <= bs * (top + tot - hit + c)) { out = true; break; } } }
        if (out || tot < p.list.length * .5) continue; const s = 2 * hit / (tot + c); if (s > bs) { bs = s; best = p; bx = X; by = Y; }
      }
    }
    if (!best && depth < 3 && c > 90) { // ¿son dos que se tocan? Se busca una pose conocida dentro del grupo
      let cut = null, cs = .9;
      for (const p of shapes) { if (!p.ok || p.times < 10 || p.n < 40 || p.n > c - 24 || p.sw > w + 1 || p.sh > h + 1) continue;
        for (const ox of [0, w - p.sw]) for (const oy of [0, h - p.sh]) { let hit = 0, tot = 0; const lim = p.list.length * .16; for (const v of p.list) { const x = x0 + ox + (v & 255), y = y0 + oy + (v >> 8); if (!bitOf(C8, x, y)) continue; tot++; if (stamp[y * 256 + x] === me) hit++; else if (tot - hit > lim) break; } if (tot - hit > lim || tot < p.n * .6) continue; const f = hit / tot + p.n / c * .05; if (f > cs) { cs = f; cut = [p, x0 + ox, y0 + oy]; } } }
      if (cut) {
        const [p, X, Y] = cut, near = new Set(); for (const v of p.list) { const x = X + (v & 255), y = Y + (v >> 8); for (let j = -1; j < 2; j++) for (let i = -1; i < 2; i++) near.add((y + j) * 256 + x + i); }
        const mine = px.filter(k => near.has(k)), rest = px.filter(k => !near.has(k)); p.last = H.tick; put(p, X, Y, mine);
        if (rest.length >= 30) { let a = 256, b = 192, e = 0, f = 0; for (const k of rest) { const x = k & 255, y = k >> 8; if (x < a) a = x; if (x > e) e = x; if (y < b) b = y; if (y > f) f = y; } match(a, b, e - a + 1, f - b + 1, rest.length, rest, depth + 1); }
        return;
      }
    }
    if (!best) { if (shapes.length > 400) shapes = shapes.filter(p => p.ok || H.tick - p.last < 200); best = { sh: h, sw: w, n: c, on: new Uint16Array((w + 8) * (h + 8)), see: new Uint16Array((w + 8) * (h + 8)), times: 0, last: 0, list: px.map(k => (k >> 8) - y0 << 8 | (k & 255) - x0), ok: false, shape: true }; shapes.push(best); bx = x0; by = y0; }
    const p = best; if (H.tick - p.last > 3 || !p.times) p.visits = (p.visits || 0) + 1; p.last = H.tick; p.times++;
    if (!p.ok || p.times < 400) { const W2 = p.sw + 8; for (let y = 0; y < p.sh; y++) for (let x = 0; x < p.sw; x++) if (bitOf(C8, bx + x, by + y)) { const k = y * W2 + x; p.see[k]++; if (set.has((by + y) * 256 + bx + x)) p.on[k]++; } }
    if (p.times === 10 || (p.times === 1 && art.size) || (p.times < 400 && p.times % 60 === 0)) buildShape(p);
    if (p.lx !== undefined && (Math.abs(p.lx - bx) > 1 || Math.abs(p.ly - by) > 1)) p.moved = true; p.lx = bx; p.ly = by;
    if (p.look && p.look < .8 && !p.moved && p.times > 40) { p.stuck = true; p.look = 0; p.art = null; } // quieto y poco parecido: es un trozo de decorado
    if (p.ok) put(p, bx, by, px);
  }
  function buildShape(p) {
    const w = p.sw + 7 >> 3 << 3, h = p.sh, d = new Uint8Array(w * h), W2 = p.sw + 8; let n = 0; const list = [];
    for (let y = 0; y < h; y++) for (let x = 0; x < p.sw; x++) { const k = y * W2 + x; if (p.see[k] && p.on[k] > p.see[k] * .6) { d[y * w + x] = 2; n++; list.push(y << 8 | x); } }
    if (n < 24) return; p.list = list; p.n = n;
    const out = new Uint8Array(w * h), q = []; const push = (x, y) => { const k = y * w + x; if (x >= 0 && y >= 0 && x < w && y < h && !out[k] && !d[k]) { out[k] = 1; q.push(k); } }; // lo que queda encerrado es cuerpo
    for (let x = 0; x < w; x++) { push(x, 0); push(x, h - 1); } for (let y = 0; y < h; y++) { push(0, y); push(w - 1, y); } while (q.length) { const k = q.pop(), x = k % w, y = k / w | 0; push(x - 1, y); push(x + 1, y); push(x, y - 1); push(x, y + 1); }
    for (let k = 0; k < w * h; k++) if (!d[k] && !out[k]) d[k] = 1;
    if (!p.key || p.times <= 10) { let z = 7; for (let k = 0; k < w * h; k++) z = Math.imul(z ^ d[k], 16777619) ^ z >>> 13; p.key = 0x24000 + ((z >>> 0) % 0x1bfff); }
    p.w = w; p.h = h; p.d = d; p.x0 = p.y0 = 0; p.auto = null; p.b = new Map([[p.key, [0, 0]]]); p.seen = 99; p.grow = 0; p.ok = true; attach(p);
  }
  // Dibujo limpio de una pose: 0 transparente, 1 hueco opaco, 2 tinta
  function build(S, p) {
    if (!p || p.built === p.v || p.seen < 3) return; const f = fmt.get(p.pc); if (!f || !f.best) return;
    let x0 = 99, y0 = 99, x1 = -99, y1 = -99; for (const [dx, dy] of p.b.values()) { x0 = Math.min(x0, dx); x1 = Math.max(x1, dx); y0 = Math.min(y0, dy); y1 = Math.max(y1, dy); }
    const w = (x1 - x0 + 1) * 8, h = y1 - y0 + 1, d = new Uint8Array(w * h), [i, m, inv] = f.best; let ink = 0, op = 0;
    for (const [a, [dx, dy]] of p.b) { const I = S.phys(a + i), M = inv ? S.phys(a + m) : ~S.phys(a + m); for (let b = 0; b < 8; b++) { const q = (dy - y0) * w + (dx - x0) * 8 + b; if (I & 128 >> b) { d[q] = 2; ink++; } else if (M & 128 >> b) { d[q] = 1; op++; } } }
    p.built = p.v; p.x0 = x0; p.y0 = y0; p.w = w; p.h = h; p.d = d; p.key = Math.min(...p.b.keys()); p.auto = null; p.ok = ink > 12 && op > 12 && p.b.size >= 20; attach(p);
  }
  H.owner = owner;
  // ¿Está de verdad a la vista? Hay juegos que dejan sprites viejos en columnas tapadas (tinta = papel): de lo que el dibujo
  // ocuparía en la parte visible, el juego tiene que haber dibujado casi todo. Devuelve esa proporción
  H.shown = (S, q, id) => {
    const p = q.p; if (q.free) return 1; let has = 0, not = 0;
    for (let y = 0; y < p.h; y++) for (let c = 0; c * 8 < p.w; c++) {
      const X = q.x + p.x0 + c, Y = q.y + p.y0 + y; if (X < 0 || X > 31 || Y < 0 || Y > 191) continue; const j = Y * W + X, a = S.vattr[j]; if ((a & 7) === (a >> 3 & 7)) continue;
      if (owner[j] >= 0 && owner[j] !== id) continue; let n = 0; const o = y * p.w + c * 8; for (let b = 0; b < 8; b++) if (p.d[o + b]) n++; if (owner[j] === id) has += n; else not += n;
    }
    return has + not ? has / (has + not) : 0;
  };
  // Bits transparentes del sprite q en el byte j de la pantalla
  H.clear = (q, j) => { const p = q.p, dx = (j & 31) - q.x - p.x0, dy = (j >> 5) - q.y - p.y0; if (dx < 0 || dy < 0 || dx * 8 >= p.w || dy >= p.h) return 0; let v = 0; const o = dy * p.w + dx * 8; for (let b = 0; b < 8; b++) if (!p.d[o + b]) v |= 128 >> b; return v; };

  // ---- Hoja de sprites ----
  // Rejilla fija. Cada casilla lleva encima una tira de 2 x 22 cuadritos blancos o negros con: dirección del gráfico
  // (18 bits), ancho (4), alto (7), posición de esa dirección dentro del dibujo (3 + 6) y comprobación (6).
  const TOP = 40, SQ = 4, SW = 22 * SQ, MAGIC = 0x2a5f1;
  const chk = b => { let c = 21; for (const v of b) c = (c * 33 + v) % 64; return c; };
  const pack = l => { const o = []; for (const [v, n] of l) for (let k = n - 1; k >= 0; k--) o.push(v >> k & 1); const c = chk(o); for (let k = 5; k >= 0; k--) o.push(c >> k & 1); return o; };
  const strip = (im, W0, x, y, bits) => { for (let y1 = -2; y1 < 2 * SQ + 2; y1++) for (let x1 = -2; x1 < SW + 2; x1++) { const e = ((y + y1) * W0 + x + x1) * 4, k = (y1 / SQ | 0) * 22 + (x1 / SQ | 0), v = x1 < 0 || y1 < 0 || x1 >= SW || y1 >= 2 * SQ ? 128 : bits[k] ? 255 : 0; im[e] = im[e + 1] = im[e + 2] = v; im[e + 3] = 255; } };
  const unstrip = (im, W0, x, y) => { const o = []; for (let k = 0; k < 44; k++) { const e = ((y + (k / 22 | 0) * SQ + 2) * W0 + x + k % 22 * SQ + 2) * 4; if (im[e + 3] < 128) return null; o.push(im[e] + im[e + 1] + im[e + 2] > 382 ? 1 : 0); } const c = chk(o.slice(0, 38)); for (let k = 0; k < 6; k++) if (o[38 + k] !== (c >> (5 - k) & 1)) return null; return o; };
  const num = (b, i, n) => { let v = 0; for (let k = 0; k < n; k++) v = v << 1 | b[i + k]; return v; };
  // En los juegos de trazo claro, la tinta sale con el color que lleva en el juego (el blanco, en gris): en blanco no se vería nada
  const tone = c => c === undefined || (c & 0xffffff) === 0xffffff || !(c & 0xffffff) ? 0xc0c0c0 : c & 0xffffff;
  function tinted(p, c) { const d = H.smooth(p), n = d.length / 2, o = new Uint8ClampedArray(n * 4); for (let i = 0; i < n; i++) { const t = d[i * 2] / 255; o[i * 4] = (c & 255) * t; o[i * 4 + 1] = (c >> 8 & 255) * t; o[i * 4 + 2] = (c >> 16 & 255) * t; o[i * 4 + 3] = d[i * 2 + 1]; } return o; }
  // Cabecera ilegible (las IA suelen retocarla): se deduce la rejilla buscando las tiras de las casillas, que llevan comprobación
  function findGrid(im, W0, H0) {
    const x = 6, y = TOP + 4, ok = (a, b) => a + SW < W0 && b + 2 * SQ < H0 && unstrip(im, W0, a, b); if (!ok(x, y)) return null; let best = null, bn = 0;
    for (let cols = 1; cols < 16; cols++) { if (W0 % cols || (W0 / cols) % 4) continue; const pw = W0 / cols; if (pw < SW + 12) break; let row = 0; for (let c = 0; c < cols; c++) if (ok(x + c * pw, y)) row++; if (row < cols && row < 4) continue;
      for (let ph = 24; ph <= 700; ph += 4) { if ((H0 - TOP) % ph) continue; const rows = (H0 - TOP) / ph; let n = 0; for (let q = 0; q < rows; q++) for (let c = 0; c < cols; c++) if (ok(x + c * pw, y + q * ph)) n++; const f = n / (rows * cols); if (n >= 2 && f * n > bn) { bn = f * n; best = [pw, ph, cols]; } } }
    return best;
  }
  // Margen izquierdo para las letras de las filas, como en una hoja de cálculo. Al importar se recorta: la rejilla de dentro es la de siempre
  const LM = 28, letter = n => (n > 25 ? letter((n / 26 | 0) - 1) : '') + String.fromCharCode(65 + n % 26);
  const margin = s => { const W0 = s.w + LM, o = new Uint8ClampedArray(W0 * s.h * 4); for (let y = 0; y < s.h; y++) o.set(s.data.subarray(y * s.w * 4, (y + 1) * s.w * 4), (y * W0 + LM) * 4); return { ...s, w: W0, data: o, x: s.x + LM }; };
  const crop = (im, W0, H0) => { const w = W0 - LM, o = new Uint8ClampedArray(w * H0 * 4); for (let y = 0; y < H0; y++) o.set(im.subarray((y * W0 + LM) * 4, (y + 1) * W0 * 4), y * w * 4); return o; };
  const either = f => (im, W0, H0) => f(im, W0, H0) || (W0 > 128 + LM && H0 ? f(crop(im, W0, H0), W0 - LM, H0) : null); // hojas de antes, sin margen, o de ahora
  const label = (x, s) => { x.font = 'bold 14px sans-serif'; x.fillStyle = '#e33'; x.textAlign = 'center'; for (let c = 0; c < s.cols; c++) x.fillText(c + 1, LM + 6 + c * s.pw + SW / 2, TOP - 3); for (let r = 0; r < s.rows; r++) x.fillText(letter(r), LM / 2, TOP + 4 + r * s.ph + 2 * SQ + 18); x.textAlign = 'left'; };
  const cellName = (x, y, pw, ph) => letter((y - TOP) / ph | 0) + ((x / pw | 0) + 1);
  H.grid = { TOP, SQ, SW, pack, strip, unstrip, num, findGrid, margin, either, label, cellName }; // el formato de hoja lo comparten las piezas del decorado
  function plain(p, dark) { // dibujo suavizado en blanco y negro, punto de partida para redibujar
    const d = H.smooth(p), n = d.length / 2, o = new Uint8ClampedArray(n * 4); for (let i = 0; i < n; i++) { o[i * 4] = o[i * 4 + 1] = o[i * 4 + 2] = dark ? 255 - d[i * 2] : d[i * 2]; o[i * 4 + 3] = d[i * 2 + 1]; } return o;
  }
  H.sheet = dark => {
    const L = H.poses().filter(p => p.w <= 120 && p.h < 128 && !(p.seen < 30 && (H.tick || 0) - p.grow < 50)) /* las que aún están asomando por un borde salen a medias */.sort((a, b) => a.key - b.key); if (!L.length) return null;
    const pw = Math.max(SW + 12, Math.max(...L.map(p => p.w)) * K + 12), ph = Math.max(...L.map(p => p.h)) * K + 2 * SQ + 16, cols = Math.max(4, Math.min(10, Math.ceil(Math.sqrt(L.length * ph / pw)))), rows = Math.ceil(L.length / cols), W0 = cols * pw, H0 = TOP + rows * ph, im = new Uint8ClampedArray(W0 * H0 * 4);
    strip(im, W0, 6, 6, pack([[MAGIC, 18], [pw >> 2, 8], [ph >> 2, 8], [cols, 4]]));
    L.forEach((p, n) => {
      const x = n % cols * pw + 6, y = TOP + (n / cols | 0) * ph + 4, [dx, dy] = p.b.get(p.key); strip(im, W0, x, y, pack([[p.key, 18], [p.w >> 3, 4], [p.h, 7], [dx - p.x0, 3], [dy - p.y0, 6]]));
      const a = p.art ? p.art.data : dark ? plain(p, dark) : tinted(p, tone(p.tint)), w = p.art ? p.art.w : p.w, h = p.art ? p.art.h : p.h; for (let j = 0; j < Math.min(h, p.h) * K; j++) for (let i = 0; i < Math.min(w, p.w) * K; i++) { const e = (j * w * K + i) * 4, o = ((y + 2 * SQ + 6 + j) * W0 + x + i) * 4; for (let c = 0; c < 4; c++) im[o + c] = a[e + c]; }
    });
    return margin({ w: W0, h: H0, data: im, n: L.length, x: 6 + SW + 12, pw, ph, cols, rows });
  };
  let art = new Map(); // dirección -> dibujo importado
  H.arts = () => art.size;
  H.clearArt = () => { art = new Map(); for (const p of poses.concat(shapes)) p.art = null; };
  // Devuelve cuántas casillas hay y cuántas están redibujadas, o null si la imagen no es una hoja
  H.loadSheet = either((im, W0, H0) => {
    if (W0 < 100 || H0 < TOP) return null; const b = unstrip(im, W0, 6, 6), g = b && num(b, 0, 18) === MAGIC && num(b, 18, 8) * 4 * num(b, 34, 4) === W0 ? [num(b, 18, 8) * 4, num(b, 26, 8) * 4] : findGrid(im, W0, H0); if (!g) return null;
    const [pw, ph] = g; let n = 0; const bad = []; H.clearArt();
    for (let y = TOP + 4; y + ph - 4 <= H0; y += ph) for (let x = 6; x < W0; x += pw) {
      const c = unstrip(im, W0, x, y); if (!c) { let any = 0; for (let k = 0; k < SW; k++) any += im[((y + 2) * W0 + x + k) * 4 + 3]; if (any) bad.push(cellName(x, y, pw, ph)); continue; }
      const w = num(c, 18, 4) * 8, h = num(c, 22, 7), a = { key: num(c, 0, 18), w, h, kx: num(c, 29, 3), ky: num(c, 32, 6), data: new Uint8ClampedArray(w * h * K * K * 4) }; n++;
      for (let j = 0; j < h * K; j++) for (let i = 0; i < w * K; i++) { const e = ((y + 2 * SQ + 6 + j) * W0 + x + i) * 4, o = (j * w * K + i) * 4; for (let q = 0; q < 4; q++) a.data[o + q] = im[e + q]; }
      clean(a); art.set(a.key, a);
    }
    for (const p of poses.concat(shapes)) attach(p); return { total: n, bad: bad.length, where: bad, mine: [...art.values()].filter(a => a.mine !== false).length };
  });
  function clean(a) { // si ha vuelto sin transparencia, se quita el fondo liso desde los bordes hacia dentro
    const w = a.w * K, h = a.h * K, d = a.data; let op = 0; for (let i = 3; i < d.length; i += 4) if (d[i] > 250) op++; if (op < w * h * .97) return;
    const c = [d[0], d[1], d[2]], seen = new Uint8Array(w * h), q = [], near = k => Math.abs(d[k * 4] - c[0]) + Math.abs(d[k * 4 + 1] - c[1]) + Math.abs(d[k * 4 + 2] - c[2]) < 60, push = (x, y) => { const k = y * w + x; if (x < 0 || y < 0 || x >= w || y >= h || seen[k] || !near(k)) return; seen[k] = 1; q.push(k); };
    for (let x = 0; x < w; x++) { push(x, 0); push(x, h - 1); } for (let y = 0; y < h; y++) { push(0, y); push(w - 1, y); } while (q.length) { const k = q.pop(), x = k % w, y = k / w | 0; d[k * 4 + 3] = 0; push(x - 1, y); push(x + 1, y); push(x, y - 1); push(x, y + 1); }
  }
  // ---- Buscar el dibujo por parecido ----
  // Si una pose no está en la hoja (o se perdió su clave), sirve el dibujo de silueta más parecida, también en espejo
  // Se engorda un punto antes de comparar: los huecos entre casco, cara y cuerpo no deben contar
  function fat(m, w, h) { const o = new Uint8Array((w + 2) * (h + 2)); let n = 0; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (m[y * w + x]) for (let j = 0; j < 3; j++) for (let i = 0; i < 3; i++) { const k = (y + j) * (w + 2) + x + i; if (!o[k]) { o[k] = 1; n++; } } return { m: o, w: w + 2, h: h + 2, n }; }
  function maskOf(a) { // silueta 1x del dibujo, con su recuadro útil
    if (a.mask) return a.mask; const w = a.w, h = a.h, m = new Uint8Array(w * h); let x0 = w, y0 = h, x1 = -1, y1 = -1, n = 0;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let c = 0; for (let j = 0; j < K; j++) for (let i = 0; i < K; i++) if (a.data[((y * K + j) * w * K + x * K + i) * 4 + 3] > 110) c++; if (c > K * K / 2) { m[y * w + x] = 1; n++; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } }
    return a.mask = { x0, y0, w: x1 - x0 + 1, h: y1 - y0 + 1, n, f: fat(m, w, h) };
  }
  function mirror(a) { if (a.flip) return a.flip; const w = a.w * K, h = a.h * K, d = new Uint8ClampedArray(a.data.length), u = new Uint32Array(d.buffer), v = new Uint32Array(a.data.buffer, a.data.byteOffset, w * h); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) u[y * w + x] = v[y * w + w - 1 - x]; return a.flip = { key: a.key, w: a.w, h: a.h, kx: 0, ky: 0, data: d, mine: true, isFlip: true }; }
  function lookalike(p) {
    let bs = .64, best = null; const m = p.d; let x0 = p.w, y0 = p.h, x1 = -1, y1 = -1, n = 0; for (let k = 0; k < m.length; k++) if (m[k]) { const x = k % p.w, y = k / p.w | 0; n++; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
    const w = x1 - x0 + 1, h = y1 - y0 + 1, F = fat(m, p.w, p.h);
    for (const a0 of art.values()) { if (a0.mine === false) continue; for (const a of [a0, mirror(a0)]) {
      const q = maskOf(a); if (q.n < 20 || Math.abs(q.w - w) > 6 || Math.abs(q.h - h) > 6 || q.n > n * 2.2 || q.n < n * .45) continue;
      for (const [fx, fy] of [[0, 0], [1, 0], [0, 1], [1, 1], [.5, .5], [.5, 1]]) { // qué esquinas se hacen coincidir
        const ox = x0 + Math.round((w - q.w) * fx) - q.x0, oy = y0 + Math.round((h - q.h) * fy) - q.y0; let i = 0; const G = q.f; for (let y = q.y0; y < q.y0 + q.h + 2; y++) { const Y = y + oy; if (Y < 0 || Y >= F.h) continue; for (let x = q.x0; x < q.x0 + q.w + 2; x++) { const X = x + ox; if (X >= 0 && X < F.w && G.m[y * G.w + x] && F.m[Y * F.w + X]) i++; } }
        const f = i / (F.n + G.n - i) - (a.isFlip ? .02 : 0); if (f > bs) { bs = f; best = { a, ox, oy }; }
      }
    } }
    if (best && !(p.stuck && bs < .8)) { p.look = bs; p.art = best.a; p.ax = best.ox; p.ay = best.oy; }
  }
  const TINTS = [0xc0c0c0]; for (let k = 1; k < 8; k++) for (const v of [205, 255]) TINTS.push((k & 2 ? v : 0) | (k & 4 ? v : 0) << 8 | (k & 1 ? v : 0) << 16);
  function attach(p) { // ¿hay dibujo para esta pose? Si es idéntico al exportado, cuenta como no redibujado
    if (!p.ok || !art.size) return; p.art = null;
    for (const k of p.b.keys()) { const a = art.get(k); if (!a) continue;
      if (a.mine === undefined && a.w === p.w && a.h === p.h) { const dif = q => { let d = 0; for (let i = 0; i < q.length; i += 4) if (Math.abs(q[i + 3] - a.data[i + 3]) > 40 || (q[i + 3] > 80 && Math.abs(q[i] - a.data[i]) + Math.abs(q[i + 1] - a.data[i + 1]) + Math.abs(q[i + 2] - a.data[i + 2]) > 60)) if (++d > 12) return true; return false; };
        a.mine = [true, false].every(dk => dif(plain(p, dk))) && TINTS.every(c => dif(tinted(p, c))); }
      if (a.w * a.h < p.w * p.h * .8) continue; // se dibujó cuando la pose sólo asomaba: mejor entera que cortada
      if (a.mine === false) continue; const [dx, dy] = p.b.get(k); p.art = a; p.ax = dx - a.kx; p.ay = dy - a.ky; return; }
    if (p.shape) { p.look = 0; lookalike(p); }
  }

  // Suavizado: se amplía cada clase por separado con una curva suave y gana la mayor en cada punto
  H.smooth = p => {
    if (p.auto) return p.auto; const w = p.w * K, h = p.h * K, o = new Uint8Array(w * h * 2), R = 2, sg = .62; // [clase, opacidad]
    const G = []; for (let s = 0; s < K; s++) { const c = (s + .5) / K - .5, g = []; for (let k = -R; k <= R; k++) g.push(Math.exp(-((k - c) ** 2) / (2 * sg * sg))); G.push(g); }
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const px = x / K | 0, py = y / K | 0, gx = G[x % K], gy = G[y % K]; let a = 0, b = 0, c = 0;
      for (let j = -R; j <= R; j++) for (let i = -R; i <= R; i++) { const X = px + i, Y = py + j, v = X < 0 || Y < 0 || X >= p.w || Y >= p.h ? 0 : p.d[Y * p.w + X], q = gx[i + R] * gy[j + R]; if (v === 2) c += q; else if (v) b += q; else a += q; }
      const t = a + b + c, op = (b + c) / t, al = Math.max(0, Math.min(1, (op - .5) * 5 + .5)), mix = Math.max(0, Math.min(1, (c / (b + c + 1e-9) - .5) * 5 + .5));
      o[(y * w + x) * 2] = Math.round(mix * 255); o[(y * w + x) * 2 + 1] = Math.round(al * 255);
    }
    return p.auto = o;
  };
  // Compone la imagen a 4x: quita los sprites conocidos de la imagen filtrada, la amplía y dibuja encima los nuevos.
  // img: 256x192 filtrada; out: 1024x768; art: pose -> dibujo RGBA propio (o nada: suavizado automático)
  const low = new Uint32Array(49152), hide = new Uint8Array(6144), PAL = root.ZXDeclash.PAL;
  const ink = a => a & 7 | a >> 3 & 8, pap = a => a >> 3 & 15; // brillo incluido
  const vis = new Uint8Array(49152);
  H.compose = (S, D, o, img, out, mode, M, use = true) => {
    for (let j = 0; j < 6144; j++) { const a = S.vattr[j]; hide[j] = (a & 7) === (a >> 3 & 7) ? 1 : 0; } // tinta = papel: el juego lo esconde
    const scen = use && M && M.cur && (M.cur.patches.length || M.cur.auto); if (scen) for (let y = 0, k = 0; y < 192; y++) for (let x = 0; x < 256; x++, k++) vis[k] = !hide[y * W + (x >> 3)] && (owner[y * W + (x >> 3)] < 0 || M.known(x, y)) && M.same(x, y) ? 1 : 0;
    if (scen && M.cur.auto && H.tiles) H.tiles.visible(S, vis, hide);
    low.set(img); if (!D.paintsAttr()) for (let j = 0; j < 6144; j++) { // línea vacía que no sale de ningún gráfico: ahí no hay sprite, es lo que queda al borrarlo
      const v = S.vbits[j]; if ((v && v !== 255) || S.origin[j] || owner[j] >= 0 || hide[j]) continue; let e = true; for (let y = -4; y < 5 && e; y += 2) for (let x = -1; x < 2; x++) { const q = j + y * W + x; if (q >= 0 && q < 6144 && S.vbits[q] !== v) { e = false; break; } } if (!e) continue; // zona amplia: el cuerpo macizo de un personaje no cuenta
      const a = S.vattr[j], c = PAL[v ? ink(a) : pap(a)], k = (j >> 5) * 256 + (j & 31) * 8; for (let b = 0; b < 8; b++) low[k + b] = c; }
    if (M && M.cur && !M.lost()) for (let y = 0, k = 0; y < 192; y++) for (let x = 0; x < 256; x++, k++) { // lo que se ve ya es el decorado del mapa: el filtro no tiene nada que corregir
      const j = y * W + (x >> 3); if (owner[j] >= 0 || hide[j] || (S.origin[j] && S.merge(S.drawer[j]) > .5)) continue; const u = M.at(x, y); if (u < 0) continue; const a = S.vattr[j], c = PAL[S.vbits[j] & 128 >> (x & 7) ? ink(a) : pap(a)]; if (c !== img[k] && PAL[u] === c) low[k] = c; }
    const dark = D.darkInk(o), list = inst.filter((q, id) => q.p.ok && H.shown(S, q, id) > .35 && (mode === 'auto' || (mode === 'mine' && q.p.art)));
    for (const q of list) { // color del cuerpo: el que más se ve ahora mismo en la zona que lo lleva
      const p = q.p, X = q.free ? q.X : (q.x + p.x0) * 8, Y = q.free ? q.Y : q.y + p.y0, id = inst.indexOf(q), cnt = [new Map(), new Map()], own = D.paintsAttr() && o.color !== 'neutro'; q.X = X; q.Y = Y; q.id = id;
      const add = (m, c) => m.set(c, (m.get(c) || 0) + 1), top = (m, no) => { let b = -1, n = 0; for (const [c, k] of m) if (k > n && !(no && !(c & 0xffffff))) { n = k; b = c; } return b; };
      let inks = 0, holes = 0; const around = new Map(), guess = []; for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
        const v = p.d[y * p.w + x], sx = X + x, sy = Y + y, j = sy * W + (sx >> 3); if (sx < 0 || sx > 255 || sy < 0 || sy > 191 || (!q.free && owner[j] !== id) || hide[j]) continue; const k = sy * 256 + sx;
        if (!v) { if (!q.free) { const a = S.vattr[j]; low[k] = PAL[S.vbits[j] & 128 >> (sx & 7) ? ink(a) : pap(a)]; add(around, low[k]); } continue; }
        add(cnt[v - 1], img[k]); const u = M ? M.at(sx, sy) : -1; if (u >= 0) { low[k] = PAL[u]; vis[k] = 1; } else if (!q.free || v === 2) { low[k] = D.under(sx, sy); if (!q.free && D.unknown(sx, sy)) guess.push(k); }
        if (!q.free) v === 2 ? inks++ : holes++;
      }
      if (guess.length && around.size) { const c = top(around); let n = 0; for (const v of around.values()) n += v; if (around.get(c) > n * .6) for (const k of guess) low[k] = c; } // debajo no se sabe qué hay: el color que lo rodea
      // ¿Lo que «había debajo» es el propio sprite? Si aparece quieto o el fondo se desplaza a la vez, se aprende como fondo,
      // a veces unos puntos corrido. Se compara con su dibujo y, si es él, se quita
      let copy = false; if (inks > 20 && holes > 20 && around.size) for (let d = 0; d < 13 && !copy; d++) { const dx = (d & 1 ? -1 : 1) * (d + 1 >> 1); let n = 0, same = 0, on = 0; for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const x2 = x - dx; if (x2 < 0 || x2 >= p.w) continue; const v = p.d[y * p.w + x], w = p.d[y * p.w + x2]; if (!v || !w) continue; const sx = X + x, sy = Y + y, j = sy * W + (sx >> 3); if (sx < 0 || sx > 255 || sy < 0 || sy > 191 || owner[j] !== id || hide[j]) continue; n++; const o = low[sy * 256 + sx] !== PAL[pap(S.vattr[j])]; if (o) on++; if (o === (w === 2)) same++; } copy = n > 80 && on > 15 && on < n - 15 && same > n * .85; }
      if (copy) for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const sx = X + x, sy = Y + y, j = sy * W + (sx >> 3); if (p.d[y * p.w + x] && sx >= 0 && sx < 256 && sy >= 0 && sy < 192 && owner[j] === id && !hide[j]) low[sy * 256 + sx] = top(around); }
      if (q.free) for (const k of q.px) { const x = k & 255, y = k >> 8, u = M ? M.at(x, y) : -1; low[k] = u >= 0 ? PAL[u] : D.under(x, y); if (u >= 0) vis[k] = 1; } // todo lo que era del sprite, aunque no esté en la pose
      // Si el juego pinta sus sprites, valen sus dos colores; si no, línea negra y cuerpo de color, o al revés
      if (own) { q.ink = top(cnt[1]); q.body = top(cnt[0]); if (q.body < 0) q.body = 0xff000000; if (q.ink < 0) q.ink = 0xffffffff; p.tint = q.ink; }
      else { const c0 = cnt[dark ? 0 : 1], fx = PAL[o.colorFijo]; let b = o.color === 'neutro' && (c0.get(fx) || 0) > 10 ? fx : top(c0, true); if (b < 0) { const all = new Map(cnt[0]); for (const [c, n] of cnt[1]) all.set(c, (all.get(c) || 0) + n); b = top(all, true); if (b < 0) b = 0xffffffff; } q.ink = dark ? 0xff000000 : b; q.body = dark ? b : 0xff000000; }
    }
    // Sprites que se pisan: el juego dice quién está delante en cada byte. Se limpian enteros y se dibujan de atrás adelante
    const mineId = new Uint8Array(inst.length); for (const q of list) mineId[q.id] = 1; const over = new Map();
    for (const q of list) { const p = q.p; if (q.free) continue; for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { if (!p.d[y * p.w + x]) continue; const sx = q.X + x, sy = q.Y + y; if (sx < 0 || sx > 255 || sy < 0 || sy > 191) continue; const j = sy * W + (sx >> 3), w = owner[j]; if (w < 0 || w === q.id || !mineId[w] || hide[j]) continue;
      const k = sy * 256 + sx, u = M ? M.at(sx, sy) : -1; low[k] = u >= 0 ? PAL[u] : D.under(sx, sy); if (u >= 0) vis[k] = 1; const t = q.id * 4096 + w; over.set(t, (over.get(t) || 0) + 1); } }
    for (let n = 0; n < list.length; n++) { let ch = false; for (let i = 0; i < list.length; i++) for (let j = i + 1; j < list.length; j++) if ((over.get(list[j].id * 4096 + list[i].id) || 0) > (over.get(list[i].id * 4096 + list[j].id) || 0)) { const t = list[i]; list[i] = list[j]; list[j] = t; ch = true; } if (!ch) break; }
    for (let y = 0; y < 192; y++) { const r = y * K * 1024; for (let x = 0; x < 256; x++) { const c = low[y * 256 + x]; for (let k = 0; k < K; k++) out[r + x * K + k] = c; } for (let k = 1; k < K; k++) out.copyWithin(r + k * 1024, r, r + 1024); }
    if (scen) M.paint(vis, out);
    for (const q of list) {
      const p = q.p, art = p.art && p.art.data, d = art ? null : H.smooth(p), w = (art ? p.art.w : p.w) * K, h = (art ? p.art.h : p.h) * K, OX = q.free ? (q.X + (art ? p.ax : 0)) * K : (q.x + (art ? p.ax : p.x0)) * 8 * K, OY = q.free ? (q.Y + (art ? p.ay : 0)) * K : (q.y + (art ? p.ay : p.y0)) * K, I = q.ink, B = q.body;
      for (let y = 0; y < h; y++) {
        const oy = OY + y; if (oy < 0 || oy > 767) continue; const row = (oy / K | 0) * W;
        for (let x = 0; x < w; x++) {
          const ox = OX + x; if (ox < 0 || ox > 1023) continue; const own = owner[row + (ox >> 5)]; if (hide[row + (ox >> 5)]) continue; if (!q.free && own >= 0 && own !== q.id && !mineId[own]) continue; // hay otro sprite delante
          let r, g, b, a; if (art) { const e = (y * w + x) * 4; a = art[e + 3]; if (!a) continue; r = art[e]; g = art[e + 1]; b = art[e + 2]; }
          else { const e = (y * w + x) * 2; a = d[e + 1]; if (!a) continue; const t = d[e] / 255, z = 1 - t; r = (I & 255) * t + (B & 255) * z; g = (I >> 8 & 255) * t + (B >> 8 & 255) * z; b = (I >> 16 & 255) * t + (B >> 16 & 255) * z; }
          const z = oy * 1024 + ox, u = out[z], f = a / 255; out[z] = 0xff000000 | (b * f + (u >> 16 & 255) * (1 - f)) << 16 | (g * f + (u >> 8 & 255) * (1 - f)) << 8 | (r * f + (u & 255) * (1 - f));
        }
      }
    }
    return list.length;
  };
  H.export = () => ({ v: 2, f: [...fmt].filter(e => e[1].best).map(([p, f]) => [p, f.best]), s: shapes.filter(p => p.ok && p.visits > 1 && p.times > 9).slice(-300).map(p => ({ sh: p.sh, sw: p.sw, n: p.n, w: p.w, h: p.h, key: p.key, tint: p.tint, list: p.list, d: p.d, on: p.on, see: p.see })), p: poses.filter(p => p.ok).map(p => [p.pc, [...p.b].map(([a, [x, y]]) => [a, x, y]), [p.w, p.h, p.x0, p.y0, p.key], p.d.join('')]) });
  H.import = g => { const keep = art; H.reset(); art = keep; if (!g || g.v !== 2) return; for (const [p, b] of g.f) fmt.set(p, { n: 9999, best: b, hit: [], cov: [] }); for (const [pc, l, [w, h, x0, y0, key], d] of g.p) { const p = { id: poses.length, seen: 0, b: new Map(), pc, ok: true, v: l.length, built: l.length, w, h, x0, y0, key, d: Uint8Array.from(d), auto: null }; for (const [a, x, y] of l) { p.b.set(a, [x, y]); at.set(a, [p.id, x, y]); } poses.push(p); attach(p); }
    for (const q of g.s || []) { const p = { ...q, times: 400, visits: 9, last: 0, ok: true, shape: true, x0: 0, y0: 0, auto: null, seen: 99, grow: 0, b: new Map([[q.key, [0, 0]]]) }; shapes.push(p); attach(p); }
  };
  H.info = () => [...fmt].map(([p, f]) => [p.toString(16), f.n, f.best]);
  return H;
}
root.ZXHD = { create: createHD, K };
})(typeof window !== 'undefined' ? window : globalThis);
