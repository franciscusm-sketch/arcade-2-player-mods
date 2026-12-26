/* Motor anti color clash.
 *
 * Es un filtro puro: entra lo que ve la ULA (bitmap + atributos) y qué celdas ha escrito
 * el Z80 en este frame; sale una imagen RGBA de 256x192. No modifica el juego ni su memoria,
 * así que no hay parches y se puede portar tal cual a C.
 *
 * Idea base: por cada celda 8x8 se guarda el "fondo" (bitmap + atributo sin sprites).
 * Comparando con lo que hay ahora, cada píxel es:
 *     añadido    (0 -> 1)  lo ha puesto el sprite            -> color del sprite
 *     sustraído  (1 -> 0)  lo ha borrado la máscara/caja     -> configurable
 *     igual                es fondo                          -> color ORIGINAL del fondo
 */
(function (root) {
'use strict';
const W = 256, H = 192, NC = 768;

const DEFAULTS = {
  auto: true,            // la página elige color 'juego' o 'neutro' según lo que mide el motor
  tecnica: 'fondo',      // original | fondo | memoria
  cajas: false,          // cajas de papel estáticas -> transparentes
  cajaMax: 24,           // tamaño máximo de caja, en celdas
  hd: 'no',              // sprites a 4x (los pinta js/hd.js): no | auto | mine
  paisaje: true,         // usar los decorados importados (js/map.js)
  trazo: 'auto',         // dibujo de los personajes: auto | negro (línea negra, cuerpo claro) | claro
  spriteMax: 64,         // grupos de celdas mayores que esto no se consideran sprites
  interior: true,        // conservar el papel del sprite en zonas encerradas por su contorno
  hueco: 'papel',        // píxeles sustraídos: papel | fondo | tinta
  solape: 4,             // vecinos de sprite (1-8) para dar al sprite un píxel que comparte con el fondo
  extender: true,        // el color del sprite llega también a las celdas que el juego no coloreó
  color: 'juego',        // juego | uno | fijo | neutro (todos los sprites igual) | auto (uno por personaje)
  colorFijo: 15,         // 0..15
  color2: '',            // con color 'neutro': '' todos igual | prota (el protagonista aparte) | varios (uno por personaje), ver js/prota.js
  colorProta: 10,        // rojo: destaca sobre casi cualquier fondo
  aprender: 8,           // segundos inmóvil para pasar a formar parte del fondo
  rastreo: true,         // clasificar las rutinas del juego que escriben en pantalla (sprite / decorado)
  salas: true,           // recordar el fondo de las pantallas ya visitadas
  siluetas: true,        // aprender la forma exacta de cada gráfico (tinta, tapado, transparente)
  votar: true, biblioteca: true,           // si dos sprites se tocan, cada uno conserva su color habitual
  filasArriba: 0, filasAbajo: 0, // filas de texto que no se tocan (marcadores)
  vista: 'normal'        // normal | fondo | sprites
};

const PAL = new Uint32Array(16);
for (let i = 0; i < 16; i++) {
  const v = i & 8 ? 255 : 205;
  PAL[i] = (255 << 24 | (i & 1 ? v : 0) << 16 | (i & 4 ? v : 0) << 8 | (i & 2 ? v : 0)) >>> 0;
}
const inkOf = a => (a & 7) | ((a >> 3) & 8), paperOf = a => (a >> 3) & 15;
const samePaper = (a, b) => a === b || ((a & 7) === 0 && (b & 7) === 0);

function drawOriginal(bits, attr, flash, out) {
  for (let i = 0; i < 6144; i++) {
    let a = attr[i], b = bits[i], k = PAL[inkOf(a)], p = PAL[paperOf(a)];
    if (flash && (a & 128)) { const t = k; k = p; p = t; }
    for (let x = 0, o = i * 8; x < 8; x++, b <<= 1) out[o + x] = b & 128 ? k : p;
  }
}

function createDeclash() {
  const cur = new Uint8Array(NC * 8), curA = new Uint8Array(NC), hash = new Int32Array(NC), run = new Uint32Array(NC);
  const bg = new Uint8Array(NC * 8), bgA = new Uint8Array(NC), bgH = new Int32Array(NC), dwell = new Uint32Array(NC);
  const pv = new Uint8Array(NC * 8), pvA = new Uint8Array(NC), pvH = new Int32Array(NC), pvDwell = new Uint32Array(NC);
  const useB = new Uint8Array(NC * 8), useA = new Uint8Array(NC);
  const lastWrite = new Int32Array(NC), busy = new Float32Array(NC), multi = new Uint8Array(NC);
  const F = new Uint8Array(NC), label = new Int16Array(NC), stack = new Int32Array(W * H + 8), queue = new Int32Array(NC);
  const spr = new Uint8Array(W * H), gone = new Uint8Array(W * H), open = new Uint8Array(W * H), pix = new Uint8Array(W * H), memA = new Uint8Array(NC), memQuiet = new Uint8Array(NC), memPrev = new Uint8Array(NC * 8);
  let frame = 0, settle = 0, writeLoad = 0, primed = false, tracks = [], memReady = false;
  let vtracks = [], rooms = [], snapA = null, snapB = null, sceneAge = 0, scrolled = false, lastScroll = -1000, nScroll = 0, nCell = 0, smoothRep = 0, smoothAt = -1000, lostFor = 0, worldX = 0, worldY = 0; // desplazamiento acumulado del decorado
  const chN = new Float32Array(9216), chE = new Float32Array(9216); // por trozo de 16 bytes de gráficos: muestras y coincidencias
  const chClass = new Uint16Array(9216), chHits = new Uint8Array(9216), chCand = new Uint16Array(9216);
  let classes = [null], org = null; // classes[k] = { ink, user, cells }
  const suspect = new Uint8Array(NC), routines = new Map(); // PC -> [muestras, coincidencias con el fondo]
  const D = { stats: { fg: 0, clash: 0, comps: 0 }, frame: 0 };

  D.reset = () => { calm = redraw = 0; vtracks = []; rooms = []; snapA = snapB = null; sceneAge = 0; nScroll = nCell = smoothRep = lostFor = 0; suspect.fill(0); primed = false; memReady = false; tracks = []; busy.fill(0); writeLoad = 0; lastWrite.fill(-1000); };

  // ---- Rastreo de rutinas ----
  // Tras escribir la rutina que dibuja decorado, la celda coincide casi siempre con el fondo;
  // tras la que dibuja sprites, no. Devuelve 1 = sprite, -1 = decorado, 0 = no se sabe.
  const aRoutines = new Map(); let aw = null; // PC que escriben atributos
  function kindA(pc) { const r = aRoutines.get(pc); return !r || r[0] < 100 ? 0 : r[1] / r[0] < .75 ? 1 : -1; }
  function kind(pc) {
    const r = routines.get(pc); if (!pc || !r || r[0] < 150) return 0;
    const q = r[1] / r[0]; return q < .75 ? 1 : q > .85 ? -1 : 0;
  }
  // Lo mismo, pero según el gráfico del que salió cada byte (1 sprite, -1 decorado, 0 no se sabe)
  const spriteCell = i => { for (let l = 0; l < 8; l++) if (lineK(i, l) === 1) return true; return false; };
  // Rutina que dibujó cada línea (aunque luego pasara por un búfer). Es la señal más fiable: hay pocas
  // rutinas, así que se clasifican en segundos y sirven para todas las poses de todos los sprites.
  const pcN = new Float32Array(65536), pcE = new Float32Array(65536), pcK = new Int8Array(65536), pcSeen = new Set(), pcHud = new Uint8Array(65536); let drw = null;
  // Una rutina que mezcla lo que dibuja con lo que ya hay debajo (máscara, OR, XOR) dibuja sprites; la que
  // sobrescribe, decorado. Se sabe en unos fotogramas y no depende de lo que se haya aprendido del fondo.
  const pcMix = new Uint8Array(65536);
  function updatePcs() {
    for (const p of pcSeen) {
      if (phys && phys.merge && !pcMix[p]) { const m = phys.merge(p); if (m > .5) pcMix[p] = 1; }
      if (pcMix[p]) { pcHud[p] = pcN[p] >= 150 && (pcCells.get(p) || { n: 0 }).n < 45 ? 1 : 0; pcK[p] = pcHud[p] ? 0 : 1; continue; }
      const n = pcN[p]; if (n < 150) continue; const q = pcE[p] / n, k = pcK[p]; // con histéresis, para que no oscile
      if ((pcCells.get(p) || { n: 0 }).n < 45) { pcK[p] = 0; pcHud[p] = 1; continue; } // siempre en el mismo sitio: marcadores y textos
      pcHud[p] = 0;
      if (pcWide[p] > 6) { pcK[p] = -1; continue; } // dibuja franjas enteras (cielos, agua): no son sprites
      pcK[p] = k === 1 ? (q > .75 ? 0 : 1) : k === -1 ? (q < .7 ? 0 : -1) : q < .6 ? 1 : q > .83 ? -1 : 0;
    }
  }
  const lineK = (i, l) => paintsAttr ? (org ? chunkKind(lineOrg(i, l)) : 0) : rawK(i, l);
  const rawK = (i, l) => { if (!org) return 0; const p = drw ? drw[(i >> 5) * 256 + l * 32 + (i & 31)] : 0, k = pcK[p]; if (p && pcHud[p] && pcN[p] > 150) return 0; return k || chunkKind(lineOrg(i, l)); };
  const chF = new Uint8Array(9216), chL = new Int32Array(9216);
  const kinds = new Int8Array(9216);
  const chunkKind = c => kinds[c];
  // Un trozo con pocas muestras hereda la clase de los que tiene al lado en memoria: los
  // fotogramas de un sprite van seguidos y cada uno se ve sólo un instante.
  function updateKinds() {
    const known = []; kinds.fill(0);
    for (let c = 1; c < 9216; c++) {
      const n = chN[c]; if (n < 16) continue; const q = chE[c] / n; // cuanto más clara la evidencia, menos muestras
      kinds[c] = chF[c] >= 3 && (q < .4 || (n >= 60 && q < .6)) ? 1 : n >= 60 && q > .85 ? -1 : 0; if (kinds[c]) known.push(c);
    }
    for (let c = 1, k = 0; c < 9216; c++) {
      while (k < known.length && known[k] < c) k++;
      if (chN[c] < 5 || chN[c] >= 60 || kinds[c]) continue;
      const L = known[k - 1], N = known[k], dl = L ? c - L : 99, dn = N ? N - c : 99, q = chE[c] / chN[c];
      if (dl > 12 && dn > 12) continue;
      if (dl <= 24 && dn <= 24 && kinds[L] !== kinds[N]) continue;
      const g = kinds[dl < dn ? L : N]; if (g === 1 ? q < .7 : q > .6) inherit.push(c, g);
    }
    for (let i = 0; i < inherit.length; i += 2) kinds[inherit[i]] = inherit[i + 1]; inherit.length = 0;
    if (useLib) { library(); if (D.hasUserInks()) growPainted(); }
  }
  const inherit = [];
  // ---- Biblioteca de gráficos ----
  // Los juegos guardan juntos los gráficos de sus sprites y, en otro sitio, los del decorado. En cuanto se
  // reconocen unos cuantos, se explora la memoria que hay entre ellos: lo que aún no ha salido en pantalla se
  // apunta ya como sprite (o decorado), y así se trata bien desde el primer fotograma en que aparece.
  let useLib = true; const lib = new Int8Array(9216), LIBGAP = 24;
  function library() {
    lib.fill(0); if (!phys) return;
    for (let c = 1, prev = 0, pk = 0; c < 9216; c++) {
      let k = kinds[c]; if (!k) continue;
      if (prev && k === pk && c - prev > 1 && c - prev <= LIBGAP && (prev >> 10) === (c >> 10)) for (let q = prev + 1; q < c; q++) {
        if (chN[q] >= 5) continue; let any = 0; for (let b = 0; b < 16; b++) if (phys(q * 16 + b)) any++;
        if (any > 3) lib[q] = k;
      }
      prev = c; pk = k;
    }
    for (let c = 1; c < 9216; c++) if (lib[c]) kinds[c] = lib[c];
  }
  D.library = () => { let s = 0, d = 0, n = 0; for (let c = 1; c < 9216; c++) { if (kinds[c] === 1) s++; else if (kinds[c] === -1) d++; if (lib[c]) n++; } return { sprites: s * 16, decorado: d * 16, explorados: n * 16 }; };
  const lineOrg = (i, l) => org[(i >> 5) * 256 + l * 32 + (i & 31)] >> 4;
  function cellKind(i, writer) {
    const k = bitsKind(i, writer);
    // píxeles de decorado, pero teñidos por la rutina que colorea los sprites
    return k === -1 && aw && kindA(aw[i]) === 1 ? 0 : k;
  }
  function bitsKind(i, writer) {
    let s = 0, d = 0; if (org) for (let l = 0; l < 8; l++) { const k = lineK(i, l); if (k > 0) s++; else if (k < 0) d++; }
    return s ? 1 : d > 5 ? -1 : writer ? kind(writer[i]) : 0;
  }
  // ¿Pinta este juego atributos al dibujar sprites? Se mira qué le pasa al color de una celda justo
  // cuando un sprite entra en ella: si casi nunca cambia, el sprite toma el color del decorado.
  let paintsAttr = true, paN = 0, paA = 0;
  const wasSpr = new Uint8Array(NC), preA = new Uint8Array(NC), entered = new Uint8Array(NC);
  // Una rutina que a menudo dibuja tiras anchas y seguidas es decorado animado
  const pcWide = new Float32Array(65536), pcCells = new Map(), rowC = new Map();
  function wideRuns() {
    for (const p of pcSeen) pcWide[p] *= .97;
    const seen = new Set();
    for (let L = 2; L < 192; L += 3) { // cuántas columnas de una misma línea dibuja cada rutina
      rowC.clear(); for (let x = 0; x < 32; x++) { const p = drw[L * 32 + x]; if (p && rawBits[L * 32 + x]) rowC.set(p, (rowC.get(p) || 0) + 1); }
      for (const [p, n] of rowC) if (n >= 15) seen.add(p);
    }
    for (const p of seen) pcWide[p]++;
  }
  function countPaint() {
    if (drw && frame % 5 === 0) wideRuns();
    let na = 0; const now = new Uint8Array(NC);
    for (let i = 0; i < NC; i++) { if (curA[i] !== preA[i]) na++; if (org) for (let l = 0; l < 8; l++) if (rawK(i, l) === 1) { now[i] = 1; break; } }
    const ok = na < 60 && frame - lastScroll > 2 && !settle;
    for (let i = 0; i < NC; i++) {
      if (entered[i]) { // un fotograma de margen: a veces el color llega después que el dibujo
        if (ok && now[i]) { paN++; if (curA[i] !== entA[i]) paA++; } entered[i] = 0;
      }
      if (now[i] && !wasSpr[i] && ok) { entered[i] = 1; entA[i] = preA[i]; }
      wasSpr[i] = now[i]; preA[i] = curA[i];
    }
    if (paN > 150) { const q = paA / paN; paintsAttr = paintsAttr ? q > .05 : q > .08; }
    if (paN > 4000) { paN /= 2; paA /= 2; }
  }
  const entA = new Uint8Array(NC);
  D.paintStats = () => [paN | 0, +(paA / paN).toFixed(2)];
  D.paintsAttr = () => paintsAttr;
  // Parte de lo dibujado que se tomaría por personaje. Si es casi todo, la rutina de sprites también pinta el decorado.
  D.flood = () => {
    let n = 0, k = 0;
    for (let i = 0; i < NC; i++) { const a = curA[i]; if (samePaper(inkOf(a), paperOf(a))) continue; for (let l = 0; l < 8; l++) { const c = cur[i * 8 + l]; if (!c || c === 255) continue; n++; if (rawK(i, l) === 1) k++; } }
    return n > 300 ? k / n : -1;
  };
  D.typeKnown = () => !paintsAttr || paN > 150;
  function trace(written, writer) {
    if (frame % 10 === 0) { updateKinds(); updatePcs(); }
    // lo que lleva tiempo quieto y coincide con el fondo vota como decorado
    if (org && frame % 25 === 0 && !settle) for (let i = 0; i < NC; i++) if (hash[i] === bgH[i] && dwell[i] > 100 && !suspect[i])
      for (let l = 0; l < 8; l++) if (cur[i * 8 + l]) { const c = lineOrg(i, l); if (c && chF[c] < 3) { chN[c]++; chE[c]++; } }
    if (org && !settle && sceneAge >= 50) for (let i = 0; i < NC; i++) {
      if (!written[i] || dwell[i] < 25) continue;
      for (let l = 0; l < 8; l++) {
        const a = cur[i * 8 + l], b = bg[i * 8 + l]; if (!a && !b) continue;
        if (drw) { const p = drw[(i >> 5) * 256 + l * 32 + (i & 31)]; if (p) { if (!pcN[p]) pcSeen.add(p); let q = pcCells.get(p); if (!q) pcCells.set(p, q = { n: 0, b: new Uint8Array(NC) }); if (!q.b[i]) { q.b[i] = 1; q.n++; } pcN[p]++; if (a === b) pcE[p]++; if (pcN[p] > 20000) { pcN[p] /= 2; pcE[p] /= 2; } } }
        const c = lineOrg(i, l); if (!c) continue;
        if (chL[c] !== frame) { chL[c] = frame; if (chF[c] < 250) chF[c]++; }
        chN[c]++; if (a === b) chE[c]++; if (chN[c] > 4000) { chN[c] /= 2; chE[c] /= 2; }
      }
    }
    if (!writer || settle || sceneAge < 50) return;
    if (aw) for (let i = 0; i < NC; i++) if (written[i] && aw[i] && dwell[i] >= 25) {
      let r = aRoutines.get(aw[i]); if (!r) { if (aRoutines.size > 1000) break; aRoutines.set(aw[i], r = [0, 0]); }
      r[0]++; if (curA[i] === bgA[i]) r[1]++; if (r[0] > 8000) { r[0] /= 2; r[1] /= 2; }
    }
    for (let i = 0; i < NC; i++) {
      if (!written[i] || !writer[i] || (dwell[i] < 25 && hash[i] === bgH[i])) continue;
      let r = routines.get(writer[i]); if (!r) { if (routines.size > 2000) return; routines.set(writer[i], r = [0, 0]); }
      r[0]++; if (hash[i] === bgH[i]) r[1]++;
      if (r[0] > 8000) { r[0] /= 2; r[1] /= 2; }
    }
  }
  D.kind = kind;
  D.getRoutines = () => [...routines].filter(e => e[1][0] >= 150).map(e => [e[0], Math.round(e[1][0]), Math.round(e[1][1])]);
  D.setRoutines = l => { routines.clear(); for (const e of l || []) if (Array.isArray(e) && e.every(Number.isFinite)) routines.set(e[0], [Math.min(e[1], 1000), e[2] * Math.min(1, 1000 / e[1])]); };

  // ---- Memoria de salas ----
  const snap = () => ({ at: frame, bg: bg.slice(), a: bgA.slice(), h: bgH.slice(), d: dwell.slice() });
  const solidIn = (b, i) => { for (let l = i * 8; l < i * 8 + 8; l++) if (b[l]) return true; return false; };
  function saveRoom() {
    const r = snapA && frame - snapA.at >= 10 ? snapA : snapB; snapA = snapB = null; if (!r || scrolled) return;
    r.solid = new Uint8Array(NC); r.n = 0; for (let i = 0; i < NC; i++) if (solidIn(r.bg, i)) { r.solid[i] = 1; r.n++; }
    if (r.n < 60) return;
    let k = -1; for (let q = 0; q < rooms.length; q++) { let e = 0; for (let i = 0; i < NC; i++) if (r.solid[i] && rooms[q].h[i] === r.h[i]) e++; if (e > r.n * .97 && e > rooms[q].n * .97) k = q; }
    if (k >= 0) rooms.splice(k, 1); rooms.push(r); if (rooms.length > 150) rooms.shift();
  }
  function findRoom() {
    let best = null, bs = .88, solid = 0; for (let i = 0; i < NC; i++) if (solidIn(cur, i)) solid++;
    for (const r of rooms) {
      let e = 0; for (let i = 0; i < NC; i++) if (r.solid[i] && r.h[i] === hash[i]) e++;
      const q = e / r.n; if (q > bs && e > solid * .8) { bs = q; best = r; }
    }
    if (!best) return;
    bg.set(best.bg); bgA.set(best.a); bgH.set(best.h); pvDwell.fill(0); suspect.fill(0); settle = 0;
    for (let i = 0; i < NC; i++) dwell[i] = Math.min(500, best.d[i]);
    D.stats.roomHits = (D.stats.roomHits || 0) + 1;
  }

  function setBg(i, keepPrev) {
    suspect[i] = 0;
    if (keepPrev) { pv.set(bg.subarray(i * 8, i * 8 + 8), i * 8); pvA[i] = bgA[i]; pvH[i] = bgH[i]; pvDwell[i] = dwell[i]; } else pvDwell[i] = 0;
    let mix = false;
    for (let l = 0; l < 8; l++) if (!paintsAttr && lineK(i, l) === 1) { mix = true; if (!keepPrev) bg[i * 8 + l] = 0; } else bg[i * 8 + l] = cur[i * 8 + l];
    bgA[i] = curA[i]; bgH[i] = mix ? hashOf(bg, i, curA[i]) : hash[i]; dwell[i] = run[i];
    if (mix) { suspect[i] = 1; dwell[i] = 0; }
  }

  // El juego puede cambiar el atributo mientras el haz pinta la celda: se toma el que domina
  function mainAttr(attr, base) {
    let best = -1, a = 0;
    for (let l = 0; l < 8; l++) {
      const q = attr[base + l * 32]; let n = samePaper(inkOf(q), paperOf(q)) ? -4 : 0;
      for (let k = 0; k < 8; k++) if (attr[base + k * 32] === q) n++;
      if (n > best) { best = n; a = q; }
    }
    return best < 0 ? attr[base + 224] : a;
  }
  function read(bits, attr) {
    let changed = 0;
    for (let i = 0; i < NC; i++) {
      const base = (i >> 5) * 256 + (i & 31), v0 = attr[base], v7 = attr[base + 224]; let a = v7, mu = 0, any = 0;
      if (v0 !== v7 || attr[base + 96] !== v7) a = mainAttr(attr, base);
      for (let l = 0; l < 8; l++) any |= cur[i * 8 + l] = bits[base + l * 32];
      // En una celda vacía la tinta no se ve: muchos juegos dejan ahí restos de color
      let h = Math.imul(any || (a & 128) ? a : a & 0x78, 16777619); // igual que hashOf()
      for (let l = 0; l < 8; l++) {
        const v = cur[i * 8 + l]; h = Math.imul(h ^ v, 16777619) ^ (h >>> 13);
        { const q = attr[base + l * 32]; if (q !== a && q !== bgA[i] && !samePaper(inkOf(q), paperOf(q))) mu = 1; }
      }
      multi[i] = mu ? Math.min(60, multi[i] + 1) : multi[i] ? multi[i] - 1 : 0;
      curA[i] = a;
      if (h !== hash[i]) { hash[i] = h; run[i] = 1; changed++; } else run[i]++;
    }
    return changed;
  }

  // Scroll por celdas: si la pantalla coincide con el fondo desplazado, se desplaza el fondo
  // aprendido en vez de empezar otra vez. Se decide fila a fila para respetar marcadores fijos.
  const SHIFTS = []; for (const d of [1, 2, 3, 4, 8]) SHIFTS.push([d, 0], [-d, 0], [0, d], [0, -d]);
  const blankBg = i => { for (let l = i * 8; l < i * 8 + 8; l++) if (bg[l]) return false; return true; };
  function scroll(whole) {
    const solid = new Uint8Array(NC); let tot = 0, stay = 0;
    for (let i = 0; i < NC; i++) if (!blankBg(i)) { solid[i] = 1; tot++; if (hash[i] === bgH[i]) stay++; }
    if (tot < 40) return false;
    let best = null, bn = 0;
    for (const s of SHIFTS) {
      let n = 0; for (let y = 0; y < 24; y++) for (let x = 0; x < 32; x++) {
        const sx = x + s[0], sy = y + s[1]; if (sx < 0 || sx > 31 || sy < 0 || sy > 23) continue;
        const j = sy * 32 + sx; if (solid[j] && hash[y * 32 + x] === bgH[j]) n++;
      }
      if (n > bn) { bn = n; best = s; }
    }
    if (!best) return false;
    if (bn < stay + 20 || bn < tot * .5) {
      // Mapa con pocos dibujos o muy repetidos: casi todo coincide se mueva o no. Si el juego ha reescrito la
      // pantalla entera, basta con que las celdas que sí distinguen apunten claramente al desplazamiento.
      if (!whole) return false; let gain = 0, loss = 0;
      for (let y = 0; y < 24; y++) for (let x = 0; x < 32; x++) {
        const sx = x + best[0], sy = y + best[1]; if (sx < 0 || sx > 31 || sy < 0 || sy > 23) continue; const i = y * 32 + x, j = sy * 32 + sx;
        if (bgH[i] === bgH[j]) continue; if (hash[i] === bgH[j]) gain++; else if (hash[i] === bgH[i]) loss++;
      }
      if (gain < 16 || gain < loss * 3) return false;
    }
    const [dx, dy] = best, oB = bg.slice(), oA = bgA.slice(), oH = bgH.slice(), oD = dwell.slice();
    // Marcadores pegados a un borde: con scroll vertical, lo que asoma junto a ellos es decorado nuevo, no la fila del marcador desplazada
    let top = 0, bot = 24; if (dy) { const quiet = y => { for (let x = 0; x < 32; x++) if (hash[y * 32 + x] !== oH[y * 32 + x]) return false; return true; }; while (top < 8 && quiet(top)) top++; while (bot > 16 && quiet(bot - 1)) bot--; }
    for (let y = 0; y < 24; y++) {
      let a = 0, b = 0; const sy = y + dy;
      for (let x = 0; x < 32; x++) {
        if (hash[y * 32 + x] === oH[y * 32 + x]) a++;
        if (sy >= 0 && sy < 24 && x + dx >= 0 && x + dx < 32 && hash[y * 32 + x] === oH[sy * 32 + x + dx]) b++;
      }
      if (dy ? a >= 30 : a > b) continue;                // esta fila no se ha movido
      for (let x = 0; x < 32; x++) {
        const i = y * 32 + x, sx = x + dx;
        if (sx < 0 || sx > 31 || sy < top || sy >= bot) { setBg(i, false); continue; }
        const j = sy * 32 + sx; for (let l = 0; l < 8; l++) bg[i * 8 + l] = oB[j * 8 + l];
        bgA[i] = oA[j]; bgH[i] = oH[j]; dwell[i] = oD[j]; pvDwell[i] = 0; busy[i] = 0;
      }
    }
    worldX += dx * 8; worldY += dy * 8; D.stats.scrolls = (D.stats.scrolls || 0) + 1; return true;
  }

  function hashOf(b, i, a) {
    let any = 0; for (let l = i * 8; l < i * 8 + 8; l++) any |= b[l];
    let h = Math.imul(any || (a & 128) ? a : a & 0x78, 16777619);
    for (let l = i * 8; l < i * 8 + 8; l++) h = Math.imul(h ^ b[l], 16777619) ^ (h >>> 13);
    return h;
  }
  // Scroll suave: el dibujo avanza píxeles sueltos, los atributos saltan una celda de vez en cuando
  // y, si hay parallax, cada franja va a su velocidad. Por eso se decide fila de celdas a fila.
  const STEPS = []; for (const d of [1, 2, 3, 4, 6, 8, 16]) STEPS.push([d, 0], [-d, 0]); for (const d of [1, 2, 3, 4, 6]) STEPS.push([0, d], [0, -d]);
  const sh = new Uint8Array(NC * 8), rowN = new Uint8Array(STEPS.length * 24);
  function shiftRow(y, dx, dy) { // sh(x, y) = bg(x + dx, y + dy)
    if (dy) { for (let l = 0; l < 8; l++) { const Y = y * 8 + l + dy; for (let x = 0; x < 32; x++) sh[(y * 32 + x) * 8 + l] = Y >= 0 && Y < 192 ? bg[((Y >> 3) * 32 + x) * 8 + (Y & 7)] : 0; } return; }
    const q = dx >> 3, r = dx & 7; // dx = 8q + r, con r >= 0
    for (let x = 0; x < 32; x++) { const u = x + q, j = (y * 32 + x) * 8, a = (y * 32 + u) * 8, A = u >= 0 && u < 32, B = u + 1 >= 0 && u + 1 < 32; for (let l = 0; l < 8; l++) sh[j + l] = ((A ? bg[a + l] << r : 0) | (r && B ? bg[a + 8 + l] >> (8 - r) : 0)) & 255; }
  }
  function sameBits(i, b) { for (let l = i * 8; l < i * 8 + 8; l++) if (cur[l] !== b[l]) return false; return true; }
  function smoothScroll() {
    const solid = new Uint8Array(NC), stay = new Uint8Array(24), tot = new Uint8Array(24), move = new Int8Array(24).fill(-1), sum = new Uint16Array(STEPS.length); let cand = 0;
    for (let i = 0; i < NC; i++) if (!blankBg(i)) { solid[i] = 1; tot[i >> 5]++; if (sameBits(i, bg)) stay[i >> 5]++; }
    const rows = []; for (let y = 0; y < 24; y++) if (tot[y] > 3 && stay[y] < tot[y] - 2) rows.push(y);
    if (rows.length < 2) return false;
    for (let s = 0; s < STEPS.length; s++) for (const y of rows) {
      shiftRow(y, STEPS[s][0], STEPS[s][1]); let n = 0;
      for (let x = 0; x < 32; x++) if (solid[y * 32 + x] && sameBits(y * 32 + x, sh)) n++;
      rowN[s * 24 + y] = n; if (n > stay[y]) sum[s] += n;
    }
    for (const y of rows) {
      let b = -1, bn = Math.max(stay[y] + 3, tot[y] * .45);
      for (let s = 0; s < STEPS.length; s++) { const n = rowN[s * 24 + y]; if (n > bn || (n === bn && b >= 0 && sum[s] > sum[b])) { bn = n; b = s; } }
      if (b >= 0) { move[y] = b; cand += bn - stay[y]; }
    }
    if (cand < 30) return false;
    // un cambio de pantalla puede parecer un scroll suelto: hasta la tercera vez seguida no se da por bueno
    smoothRep = frame - smoothAt < 60 || smoothRep > 8 ? smoothRep + 1 : 1; smoothAt = frame; if (smoothRep < 3) return false;
    const oB = bg.slice(), oA = bgA.slice(), oS = suspect.slice(), use = new Uint16Array(STEPS.length); let main = -1;
    for (const y of rows) if (move[y] >= 0) shiftRow(y, ...STEPS[move[y]]);          // sh completo antes de tocar bg
    for (const y of rows) {
      if (move[y] < 0) continue; const [dx, dy] = STEPS[move[y]]; use[move[y]]++; if (main < 0 || use[move[y]] > use[main]) main = move[y];
      const ox = Math.abs(dx) >= 8 ? dx / 8 : Math.sign(dx), oy = Math.sign(dy); let aStay = 0, aMove = 0;
      for (let x = 0; x < 32; x++) { // ¿han saltado también los atributos?
        const i = y * 32 + x, X = x + ox, Y = y + oy; if (!sameBits(i, sh) || X < 0 || X > 31 || Y < 0 || Y > 23) continue;
        const j = Y * 32 + X; if (oA[i] === oA[j]) continue; if (curA[i] === oA[i]) aStay++; else if (curA[i] === oA[j]) aMove++;
      }
      const jump = aMove > aStay || (Math.abs(dx) >= 8 && aStay === 0), w = Math.max(1, Math.abs(ox)); let edge = -9; // columnas por las que entra dibujo nuevo
      if (dx) for (let k = 0; k < 32; k++) { const x = dx > 0 ? 31 - k : k, i = y * 32 + x; if (solid[i] || !same8(i, oB)) { edge = x; break; } }
      for (let x = 0; x < 32; x++) {
        const i = y * 32 + x, X = x + ox, Y = y + oy, ok = X >= 0 && X < 32 && Y >= 0 && Y < 24, in_ = dx > 0 ? x <= edge && x > edge - w : x >= edge && x < edge + w;
        if ((dx && in_) || (dy && (Y < 0 || Y > 23 || move[Y] !== move[y]))) { const k = org && spriteCell(i); setBg(i, false); dwell[i] = 30; if (k) suspect[i] = 1; continue; }
        for (let l = i * 8; l < i * 8 + 8; l++) bg[l] = sh[l];
        bgA[i] = !paintsAttr || sameBits(i, sh) ? curA[i] : jump && ok ? oA[Y * 32 + X] : oA[i];
        bgH[i] = hashOf(bg, i, bgA[i]); pvDwell[i] = 0; suspect[i] = oS[i] | (ok ? oS[Y * 32 + X] : 0);
      }
    }
    worldX += STEPS[main][0]; worldY += STEPS[main][1]; D.stats.smooth = (D.stats.smooth || 0) + 1; return true;
  }
  const same8 = (i, b) => { for (let l = i * 8; l < i * 8 + 8; l++) if (cur[l] !== b[l]) return false; return true; };

  // Pantalla redibujada de golpe. Si el suelo es una textura repetida, al pasar a otra zona del mapa cambian
  // pocas celdas a la vista; lo que delata el cambio es que se reescribe casi toda la pantalla en unos fotogramas.
  let calm = 0, redraw = 0;
  function redrawn(nw, diff) {
    let u = 0; for (let i = 0; i < NC; i++) if (frame - lastWrite[i] < 8) u++;
    if (!redraw) { if (u >= 600 && calm < .2 && sceneAge > 20 && frame - lastScroll > 30) redraw = 1; else calm += (nw / NC - calm) * .02; return false; }
    if (nw > 120 && ++redraw < 12) return false;       // todavía está dibujando
    redraw = 0; calm = 0; return diff > 40 && frame - lastScroll > 30;
  }

  function nearSprite(i) {
    const x = i & 31, y = i >> 5;
    for (let dy = -1; dy < 2; dy++) for (let dx = -1; dx < 2; dx++) {
      const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X > 31 || Y > 23) continue; const j = Y * 32 + X;
      if (hash[j] !== bgH[j] && !sameBits(j, bg)) return true;
    }
    return false;
  }

  function learn(o, changed, written, writer) {
    sceneAge++;
    let nw = 0, diff = 0;
    for (let i = 0; i < NC; i++) if (written[i]) { nw++; lastWrite[i] = frame; }
    writeLoad += (nw / NC - writeLoad) * .1;
    const useWrites = writeLoad < .4; // si el juego vuelca toda la pantalla, las escrituras no informan
    if (primed && (changed > 60 || (nw > 500 && changed > 15)) && (scroll(nw > 500) ? ++nCell : changed > 60 && nCell < 3 && smoothScroll())) { scrolled = true; lastScroll = frame; nScroll++; }
    for (let i = 0; i < NC; i++) if (hash[i] !== bgH[i]) diff++;
    // En pantallas casi vacías cuenta la parte del decorado que ha dejado de coincidir
    let solid = 0, lost = 0; for (let i = 0; i < NC; i++) if (!blankBg(i)) { solid++; if (hash[i] !== bgH[i]) lost++; }
    lostFor = solid >= 60 && lost > solid * .45 ? lostFor + 1 : 0; // con scroll hay fotogramas a medias: más paciencia
    const fresh = redrawn(nw, diff);
    // Cambio de pantalla: empezar un fondo nuevo
    if (!primed || fresh || diff > 340 || (changed > 230 && diff > 230) || lostFor > (nScroll > 2 ? 15 : 0)) {
      lostFor = 0;
      D.stats.resets = (D.stats.resets || 0) + 1;
      if (primed && sceneAge > 60 && o.salas) saveRoom();
      snapA = snapB = null; sceneAge = 0; scrolled = false; vtracks = [];
      for (let i = 0; i < NC; i++) {
        setBg(i, false); dwell[i] = 0;
        if (o.rastreo && cellKind(i, writer) === 1) suspect[i] = 1; // aquí hay un sprite encima
      }
      primed = true; settle = 25; busy.fill(0); tracks = []; return;
    }
    if (settle) settle--;
    if (o.salas && rooms.length && (sceneAge === 10 || sceneAge === 20 || sceneAge === 35) && !scrolled) findRoom();
    if (o.rastreo) trace(written, writer);
    const tiles = new Map(), papers = new Uint16Array(8);
    for (let i = 0; i < NC; i++) { tiles.set(bgH[i], (tiles.get(bgH[i]) || 0) + 1); papers[(bgA[i] >> 3) & 7]++; }
    const T = o.aprender * 50;
    for (let i = 0; i < NC; i++) {
      if (hash[i] === bgH[i]) { dwell[i]++; continue; }
      // vuelve el fondo que ya conocíamos
      if (pvDwell[i] > 25 && hash[i] === pvH[i] && pvDwell[i] >= dwell[i]) { const d = pvDwell[i]; setBg(i, false); dwell[i] = d; continue; }
      if (!paintsAttr && org && spriteCell(i)) continue; // hay un sprite delante: el fondo no se toca
      // mismo dibujo con otro color y un sprite pegado: lo ha teñido el sprite, no ha cambiado el decorado
      if (paintsAttr && dwell[i] >= 100 && !suspect[i] && run[i] < T * 3 && sameBits(i, bg) && !blankBg(i) && nearSprite(i)) continue;
      let need; const n = tiles.get(hash[i]) || 0, kd = o.rastreo ? cellKind(i, writer) : 0;
      if (kd === -1) need = 2;                         // lo ha dibujado la rutina del decorado
      else if (suspect[i] && kd !== 1) need = 1;       // el sprite que tapaba esta celda se ha ido
      else if (kd === 1 && n < 3) {
        need = T * 6;                                  // rutina de sprites: no es fondo...
        if (dwell[i] < 100) {                          // ...salvo que sólo corrija el color de un fondo poco fiable
          let eq = true; for (let l = i * 8; l < i * 8 + 8; l++) if (cur[l] !== bg[l]) { eq = false; break; }
          if (eq) need = 40;
        }
      }
      else if (settle) need = 2;
      else if (n >= 3) need = 3;                       // es un gráfico repetido: tile del decorado
      else {
        need = Math.min(T, Math.max(12, dwell[i]));    // ha estado más tiempo así que como creíamos
        let blank = true; for (let l = 0; l < 8; l++) if (cur[i * 8 + l]) { blank = false; break; }
        // fondo recién aprendido (quizá con un sprite encima) y el juego ya no toca esta celda
        if (useWrites && dwell[i] < 150 && frame - lastWrite[i] >= 12) need = 12;
        if (blank && papers[(curA[i] >> 3) & 7] >= 40) need = Math.min(need, 10);
        else if (useWrites && frame - lastWrite[i] < 12) need = T * 6; // el juego lo sigue redibujando: es un sprite quieto
      }
      if (run[i] >= need) { setBg(i, true); if (kd === 1) suspect[i] = 1; }
    }
    if (o.salas && !settle && changed < 60 && sceneAge % 25 === 0) { let f = 0; for (let i = 0; i < NC; i++) if (hash[i] !== bgH[i]) f++; if (f < 150) { snapB = snapA; snapA = snap(); } }
  }

  // Cajas: grupo pequeño de celdas con el mismo papel, rodeado por otro papel uniforme
  function boxes(o) {
    label.fill(-1);
    for (let s = 0; s < NC; s++) {
      if (label[s] >= 0 || F[s]) continue;
      const P = paperOf(useA[s]); let n = 0, h = 0, ink = 0; queue[n++] = s; label[s] = s;
      const ring = new Uint16Array(16); let rn = 0, edge = 0;
      while (h < n) {
        const c = queue[h++], x = c & 31, y = c >> 5;
        for (let l = 0; l < 8; l++) if (cur[c * 8 + l]) { ink++; break; }
        for (let k = 0; k < 4; k++) {
          const nx = x + (k === 0 ? 1 : k === 1 ? -1 : 0), ny = y + (k === 2 ? 1 : k === 3 ? -1 : 0);
          if (nx < 0 || ny < 0 || nx > 31 || ny > 23) { edge++; continue; }
          const j = ny * 32 + nx, q = paperOf(useA[j]);
          if (samePaper(q, P)) { if (label[j] < 0) { label[j] = s; queue[n++] = j; } } else { ring[q]++; rn++; }
        }
      }
      if (n < 2 || n > o.cajaMax || !ink || edge > 2 || !rn) continue;
      let Q = 0; for (let k = 1; k < 16; k++) if (ring[k] > ring[Q]) Q = k;
      if (ring[Q] < rn * .75) continue;
      for (let k = 0; k < n; k++) {
        const c = queue[k]; if (protectedRow(c >> 5, o)) continue;
        for (let l = 0; l < 8; l++) useB[c * 8 + l] = 0;
        useA[c] = (Q & 7) << 3 | (Q & 8) << 3 | (Q & 7); F[c] = 2;
      }
    }
  }
  const protectedRow = (y, o) => y < o.filasArriba || y >= 24 - o.filasAbajo;

  // ¿ha coloreado el juego esta celda para el sprite? (con fondo vacío no se puede saber: se asume que sí)
  const inkVotes = new Uint16Array(NC), painted = new Uint8Array(NC);
  function localInk(i) {
    const x = i & 31, y = i >> 5, v = new Uint32Array(16); let best = 0, k = -1;
    for (let dy = -1; dy < 2; dy++) for (let dx = -1; dx < 2; dx++) {
      const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx > 31 || ny > 23) continue;
      const j = ny * 32 + nx; if (label[j] !== label[i] || !painted[j]) continue;
      const q = inkOf(curA[j]); if (samePaper(q, paperOf(curA[j]))) continue; v[q] += inkVotes[j]; if (v[q] > best) { best = v[q]; k = q; }
    }
    return k;
  }
  function components(o) {
    label.fill(-1); const comps = [];
    for (let s = 0; s < NC; s++) {
      if (!F[s] || label[s] >= 0) continue;
      const c = { id: comps.length, n: 0, nb: 0, px: 0, add: 0, attrCells: 0, votes: new Uint32Array(16), sx: 0, sy: 0, bx0: 255, bx1: 0, by0: 191, by1: 0, parts: null, where: {}, cells: [], cls: 0, x0: 31, x1: 0, y0: 23, y1: 0, ink: -1 };
      let n = 0, h = 0; queue[n++] = s; label[s] = c.id;
      while (h < n) {
        const i = queue[h++], x = i & 31, y = i >> 5; let add = 0, dif = 0;
        for (let l = 0; l < 8; l++) { let d = cur[i * 8 + l] ^ useB[i * 8 + l]; if (d) { dif++; const X = x * 8 + Math.clz32(d) - 24, Z = x * 8 + 7 - Math.log2(d & -d), Y = y * 8 + l; if (X < c.bx0) c.bx0 = X; if (Z > c.bx1) c.bx1 = Z; if (Y < c.by0) c.by0 = Y; if (Y > c.by1) c.by1 = Y; d &= cur[i * 8 + l]; while (d) { add++; d &= d - 1; } } }
        let any = 0; for (let l = 0; l < 8; l++) any |= useB[i * 8 + l];
        if (any) c.nb++;
        painted[i] = !any || curA[i] !== useA[i] ? 1 : 0; inkVotes[i] = add;
        if (painted[i]) { if (curA[i] !== useA[i] && (any || !samePaper(paperOf(curA[i]), paperOf(useA[i])))) c.attrCells++; if (!samePaper(inkOf(curA[i]), paperOf(curA[i])) && add) { const k = inkOf(curA[i]), m = c.where[k] = c.where[k] || [0, 0, 0]; c.votes[k] += add; m[0] += (x * 8 + 4) * add; m[1] += (y * 8 + 4) * add; m[2] += add; } }
        c.px += dif; c.add += add; c.cells.push(i); c.n++; c.sx += x; c.sy += y;
        if (x < c.x0) c.x0 = x; if (x > c.x1) c.x1 = x; if (y < c.y0) c.y0 = y; if (y > c.y1) c.y1 = y;
        for (let dy = -1; dy < 2; dy++) for (let dx = -1; dx < 2; dx++) {
          const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx > 31 || ny > 23) continue;
          const j = ny * 32 + nx; if (F[j] && label[j] < 0) { label[j] = c.id; queue[n++] = j; }
        }
      }
      let best = 0; for (let k = 0; k < 16; k++) if (c.votes[k] > best) { best = c.votes[k]; c.ink = k; }
      comps.push(c);
    }
    return comps;
  }

  // ---- Personajes ----
  // Cada sprite pertenece a una clase, que agrupa los trozos de gráficos (chunks) de sus fotogramas.
  // El color va ligado a la clase: no cambia aunque el sprite desaparezca y vuelva.
  const AUTO = [15, 14, 13, 11, 12, 10];
  function newClass() {
    const use = AUTO.map(() => 0); for (const k of classes) if (k && k.size > 1 && !k.user) use[AUTO.indexOf(k.ink)]++;
    let b = 0; for (let k = 1; k < AUTO.length; k++) if (use[k] < use[b]) b = k;
    classes.push({ ink: AUTO[b], user: false, cells: 0, moved: false, size: 0, dark: 0 }); return classes.length - 1;
  }
  function spriteChunks(c) { // trozos de gráficos de sprite que forman un grupo de celdas
    const m = new Map();
    for (const i of c.cells) for (let l = 0; l < 8; l++) {
      if (!(cur[i * 8 + l] & ~useB[i * 8 + l])) continue;
      const k = lineOrg(i, l); if (k && lineK(i, l) === 1) m.set(k, (m.get(k) || 0) + 1);
    }
    let a = 0, b = 0; // ¿qué parte de lo añadido viene seguro de gráficos de sprite?
    for (const i of c.cells) for (let l = 0; l < 8; l++) if (cur[i * 8 + l] & ~useB[i * 8 + l]) { a++; if (lineK(i, l) === 1) b++; }
    c.solid = b > a * .4;
    return m;
  }
  // Los fotogramas de un mismo personaje suelen estar juntos en memoria. Sin esto, una explosión
  // o nube de aparición común a todos los enemigos los uniría en una sola clase.
  const NEAR = () => paintsAttr ? 16 : 56; // en trozos de 16 bytes
  function fits(k, ch) {
    if (!classes[k].size) return true;
    for (let d = 0, m = NEAR(); d <= m; d++) if (chClass[ch + d] === k || chClass[ch - d] === k) return true;
    return false;
  }
  // Un personaje que se gira o cambia de animación va y viene entre dos grupos de gráficos: son el
  // mismo. Una nube de aparición o una explosión ocurre una vez por vida, así que no une nada.
  function transition(tk, a, b) {
    if (!a || !b || a === b) return b;
    const trans = tk.tr || (tk.tr = new Map());
    const k = a * 65536 + b, r = b * 65536 + a; trans.set(k, (trans.get(k) || 0) + 1);
    const need = classes[a].user !== classes[b].user ? 1 : 2; // un personaje pintado a mano absorbe antes sus otras poses
    if (trans.get(k) < need || (trans.get(r) || 0) < need) return b;
    const A = classes[a], B = classes[b]; if (A.user && B.user && A.ink !== B.ink) return b;
    const keep = B.user || (!A.user && b < a) ? b : a, drop = keep === a ? b : a, K = classes[keep], X = classes[drop];
    K.moved = K.moved || X.moved; K.cells = Math.max(K.cells, X.cells); K.size += X.size; classes[drop] = null;
    for (let c = 1; c < 9216; c++) { if (chClass[c] === drop) chClass[c] = keep; if (chCand[c] === drop) chCand[c] = 0; }
    for (const t of tracks) if (t.k === drop) t.k = keep;
    for (const c of lastComps) { if (c.k === drop) c.k = keep; if (c.cls === drop) c.cls = keep; }
    trans.clear();
    return keep;
  }
  function track(comps) {
    for (const t of tracks) t.seen = false;
    const known = org !== null && chReady(), late = [];
    const nearest = (c, k, max) => {
      const x = c.sx / c.n, y = c.sy / c.n; let t = null, bd = max;
      for (const q of tracks) { if (q.seen || (k && q.k !== k)) continue; const d = (q.x - x) ** 2 + (q.y - y) ** 2; if (d < bd) { bd = d; t = q; } }
      return t;
    };
    for (const c of comps) {
      if (!c.add || c.n > 90) continue;
      const m = c.m = org ? spriteChunks(c) : new Map();
      if (known && !m.size) continue;                    // textos, marcadores: no son sprites
      if (!known && c.n < 2) continue;
      const votes = new Map(); let k = 0; for (const [ch, n] of m) if (chClass[ch]) votes.set(chClass[ch], (votes.get(chClass[ch]) || 0) + n);
      for (const [q, n] of votes) if (n > (votes.get(k) || 0)) k = q;
      let tot = 0, top = 0; for (let q = 0; q < 16; q++) { tot += c.votes[q]; if (c.votes[q] > top) top = c.votes[q]; }
      c.k = k; c.alone = votes.size < 2 && (!paintsAttr || top >= tot * .75);
      const t = k ? nearest(c, k, 9) : null;
      if (t) settleTrack(c, t); else late.push(c);
    }
    for (const c of late) { // gráficos nuevos, o que no son los del último fotograma de ese sprite
      let t = nearest(c, 0, 3); const m = c.m;
      if (t && c.alone && frame - t.last < 6 && c.n < t.n * 1.7 + 2 && c.n > t.n * .5 - 2) {
        if (c.k) t.k = transition(t, t.k, c.k);
        else if (m.size && ![...m.keys()].some(ch => fits(t.k, ch))) { const from = t.k; t.k = newClass(); transition(t, from, t.k); }
      } else { t = { k: c.k || newClass(), n: c.n, mv: 0 }; tracks.push(t); }
      settleTrack(c, t);
    }
    tracks = tracks.filter(t => frame - t.last < 25);
    for (const c of comps) if (c.cls) for (const i of c.cells) {
      let k = c.cls; if (org) for (let l = 0; l < 8; l++) { const ch = lineOrg(i, l); if (lineK(i, l) === 1 && chClass[ch]) { k = chClass[ch]; break; } }
      recentK[i] = k; recentF[i] = frame;
    }
  }
  const recentK = new Uint16Array(NC), recentF = new Int32Array(NC).fill(-1000);
  function settleTrack(c, t) {
    const K = classes[t.k], bx = (c.bx0 + c.bx1) / 2 + worldX, by = (c.by0 + c.by1) / 2 + worldY; // posición respecto al decorado
    if (t.sx === undefined) { t.sx = bx; t.sy = by; } else if (!K.moved && Math.abs(bx - t.sx) + Math.abs(by - t.sy) >= 6 && ++t.mv > (nCell > 2 ? 4 : 1)) K.moved = true; // los textos no se mueven
    t.x = c.sx / c.n; t.y = c.sy / c.n; t.n = c.n; t.seen = true; t.last = frame; c.cls = t.k; c.t = t;
    if (t.lock === undefined && K.moved) t.lock = K.ink; // el color no cambia mientras el sprite siga en pantalla
    let nd = 0; for (const i of c.cells) if ((useA[i] & 7) === 0 && (useA[i] & 0x38)) nd++; // tinta negra sobre papel claro
    K.dark += (nd / c.n - K.dark) * (K.cells ? .03 : 1);
    if (frame - lastScroll < 2 || settle || !c.alone || c.n > Math.max(6, (K.cells || c.n) * 1.3)) return;
    K.cells = K.cells ? K.cells + (c.n - K.cells) * .05 : c.n;
    for (const ch of c.m.keys()) if (!chClass[ch] && fits(t.k, ch)) {
      if (chCand[ch] !== t.k) { chCand[ch] = t.k; chHits[ch] = 0; }
      if (++chHits[ch] >= 3) { chClass[ch] = t.k; K.size++; }
    }
  }
  let rawBits = null;

  // ---- Memoria de siluetas ----
  // Para cada byte de gráfico (y cada desplazamiento con que se dibuja) se guarda lo que hace con
  // cada píxel, visto sobre fondos distintos:
  //   fondo 0 -> 1: pone tinta     fondo 1 -> 0: tapa     0 -> 0 y 1 -> 1: transparente
  // Así, cuando sprite y fondo coinciden, ya no hay que adivinar de quién es el píxel.
  const shapes = new Map(), VMAX = 16; let nShapes = 0;
  const sI = new Uint8Array(NC * 8), sP = new Uint8Array(NC * 8), sT = new Uint8Array(NC * 8);
  const POP = new Uint8Array(256); for (let i = 1; i < 256; i++) POP[i] = POP[i >> 1] + (i & 1);
  function silhouette(i, l, trust) {
    const j = i * 8 + l, src = org[(i >> 5) * 256 + l * 32 + (i & 31)]; sI[j] = sP[j] = sT[j] = 0;
    if (!src || lineK(i, l) !== 1) return null;
    const C = cur[j], B = useB[j], A = C & ~B, G = B & ~C, U = C & B, Z = ~(C | B) & 255;
    let list = shapes.get(src), best = null, bs = 0;
    if (list && suspect[i]) { for (const v of list) { if ((v.I & ~C) || (v.P & C)) continue; const q = POP[v.I | v.P]; if (v.n >= 3 && q > bs) { bs = q; best = v; } } return best; } // sin fondo fiable: sólo por lo encendido
    if (list) for (const v of list) {
      const T = v.z & v.u;
      if ((A & (v.P | T)) || (G & (v.I | T)) || (U & v.P) || (Z & v.I)) continue; // contradice lo aprendido
      const q = POP[C & v.I] * 2 + POP[~C & v.P & 255] * 2 + POP[T] + 1; if (q > bs) { bs = q; best = v; }
    }
    if (best) {
      if (best.n >= 3) { sI[j] = best.I; sP[j] = best.P; sT[j] = best.z & best.u; }
      if (trust) { best.I |= A; best.P |= G; best.z |= Z; best.u |= U; if (best.n < 255) best.n++; }
    } else if (trust && (A | G)) {
      if (!list) { if (nShapes > 20000) { shapes.clear(); nShapes = 0; } shapes.set(src, list = []); nShapes++; }
      const v = { I: A, P: G, z: Z, u: U, n: 1 };
      if (list.length < VMAX) list.push(v); else { let w = 0; for (let k = 1; k < VMAX; k++) if (list[k].n < list[w].n) w = k; if (list[w].n < 8) list[w] = v; else for (const q of list) q.n -= 4; }
    }
    return best;
  }
  // El fondo de esta celda se aprendió con un sprite encima: si ya conocemos su forma, se le resta
  function purify(i) {
    let hit = false;
    for (let l = 0; l < 8; l++) {
      const src = org[(i >> 5) * 256 + l * 32 + (i & 31)]; if (!src || lineK(i, l) !== 1) continue;
      const list = shapes.get(src), j = i * 8 + l, C = cur[j]; if (!list) continue; let best = null, bs = 2;
      for (const v of list) { if (v.n < 3 || (v.I & ~C) || (v.P & C)) continue; const q = POP[v.I | v.P] + (v.I ? 1 : 0); if (q > bs) { bs = q; best = v; } }
      if (best && (C & best.I)) { bg[j] = C & ~best.I; hit = true; }
    }
    if (hit) { bgH[i] = hashOf(bg, i, bgA[i]); dwell[i] = 0; pvDwell[i] = 0; }
  }
  // Cobertura del coloreado, para diagnóstico: de los píxeles de tinta que vienen de sprites, cuántos
  // se colorean y por qué no el resto
  D.coverage = () => {
    const r = { total: 0, ok: 0, enFondo: 0, sinClase: 0, sinMover: 0 };
    for (let i = 0; i < NC; i++) for (let l = 0; l < 8; l++) {
      const ch = org ? lineOrg(i, l) : 0; if (!ch || lineK(i, l) !== 1) continue; const n = POP[cur[i * 8 + l]]; if (!n) continue; r.total += n;
      if (!F[i] || F[i] === 3) { r.enFondo += n; continue; }
      const c = lastComps[label[i]], K = classes[chClass[ch] || (c && c.cls) || 0];
      if (!K) r.sinClase += n; else if (!K.moved && !K.user) r.sinMover += n; else r.ok += n;
    }
    return r;
  };
  D.shapeCount = () => nShapes;
  let ready = 0; const chReady = () => { if (!ready && frame % 50 === 0) for (let c = 1; c < 9216; c++) if (chunkKind(c) === 1) { ready = 1; break; } if (!ready) for (const p of pcSeen) if (pcK[p] === 1) { ready = 1; break; } return ready; };
  // Color para una línea de 8 píxeles de un sprite; -1 = el del juego
  function classInk(c, i, l, o) {
    const auto = o.color === 'auto';
    const ch = org ? lineOrg(i, l) : 0, q = lineK(i, l); if (q < 0) return -1; // gráfico de decorado
    let k = q > 0 ? chClass[ch] : 0; if (!k && (!ch || !ready || q > 0 || (c.solid && !paintsAttr))) k = c.cls || 0;
    const K = classes[k]; if (K && K.user) return K.ink; if (o.color === 'neutro') return q > 0 ? o.colorFijo : -1;
    return K && auto && K.moved ? K.ink : -1;
  }
  function classDark(c, i, l, o) { if (o.trazo === 'negro' || o.trazo === 'claro') return o.trazo === 'negro'; const ch = org ? lineOrg(i, l) : 0, K = classes[(ch && chClass[ch]) || c.cls || 0]; return !!K && K.dark > .5; }
  D.pick = (x, y) => { // clase del sprite que hay bajo un punto de la pantalla (0 = ninguno)
    // vale lo visto en los últimos fotogramas: muchos juegos borran y redibujan sus sprites sin parar
    const cx = x >> 3, cy = y >> 3; let best = 0, bd = 20;
    for (let dy = -2; dy < 3; dy++) for (let dx = -2; dx < 3; dx++) {
      const X = cx + dx, Y = cy + dy; if (X < 0 || Y < 0 || X > 31 || Y > 23) continue; const i = Y * 32 + X;
      if (frame - recentF[i] > 12 || !classes[recentK[i]]) continue;
      const d = Math.abs(X * 8 + 4 - x) + Math.abs(Y * 8 + 4 - y) + (frame - recentF[i]) * .3; if (d < bd) { bd = d; best = recentK[i]; }
    }
    pickedChunks = []; // todos los gráficos de sprite del mismo grupo, para pintarlos juntos
    if (best) { const i0 = cy * 32 + cx; let c = null, bd2 = 99; for (const q of lastComps) if (q.m && q.m.size) for (const i of q.cells) { const d = Math.abs((i & 31) - (i0 & 31)) + Math.abs((i >> 5) - (i0 >> 5)); if (d < bd2) { bd2 = d; c = q; } }
      if (c && bd2 < 3 && c.n < 40) {
        // sólo lo que hay junto al punto pulsado: el grupo puede incluir a otro personaje pegado
        const near = new Set(); for (const i of c.cells) if (Math.abs((i & 31) - cx) < 2 && Math.abs((i >> 5) - cy) < 2) for (let l = 0; l < 8; l++) { const q = org ? lineOrg(i, l) : 0; if (q && lineK(i, l) === 1) near.add(q); }
        pickedChunks = near.size ? [...near] : [...c.m.keys()];
      } }
    return best;
  };
  let pickedChunks = [];
  // Todas las poses de un personaje están en el mismo bloque de memoria: el color puesto a mano se extiende
  // por los gráficos de sprite contiguos, también por los que se van descubriendo después.
  D.blockGap = 6;
  function growPainted() {
    for (const d of [1, -1]) for (let c = d > 0 ? 1 : 9215, k = 0, gap = 0; c > 0 && c < 9216; c += d) {
      const q = chClass[c]; if (q && classes[q] && classes[q].user) { k = q; gap = 0; continue; }
      if (!k) continue; if (kinds[c] === -1) { if (++gap > 1) k = 0; continue; }
      if (kinds[c] === 1) { if (classes[q]) classes[q].size--; chClass[c] = k; classes[k].size++; gap = 0; } else if (++gap > D.blockGap) k = 0;
    }
  }
  D.classInfo = k => classes[k];
  // only: separa los gráficos pulsados en un personaje aparte (cuando dos comparten bloque de memoria)
  D.setClassInk = (k, ink, only) => {
    let K = classes[k]; if (!K) return 0;
    if (only && ink >= 0 && pickedChunks.length) {
      classes.push({ ...K, ink, user: true, size: 0 }); k = classes.length - 1; K = classes[k];
      for (const ch of pickedChunks) { const o = classes[chClass[ch]]; if (o) o.size--; chClass[ch] = k; K.size++; }
      return k;
    }
    if (ink < 0) K.user = false; else {
    K.ink = ink; K.user = true;
    for (const ch of pickedChunks) { const o = classes[chClass[ch]]; if (o === K || (o && o.user)) continue; if (o) o.size--; chClass[ch] = k; K.size++; }
  } return k; };
  D.hasUserInks = () => classes.some(k => k && k.user);
  D.getGraphics = () => {
    const c = []; for (let i = 1; i < 9216; i++) if (chN[i] >= 16) c.push([i, Math.min(1000, Math.round(chN[i])), +(chE[i] / chN[i]).toFixed(2), chClass[i]]);
    const ids = new Map([[0, 0]]), k = [0]; // sólo las clases en uso, renumeradas
    for (const e of c) { const K = classes[e[3]]; if (!K) { e[3] = 0; continue; } if (!ids.has(e[3])) { ids.set(e[3], k.length); k.push([K.ink, (K.user ? 1 : 0) + (K.moved ? 2 : 0) + (K.dark > .5 ? 4 : 0), Math.round(K.cells)]); } e[3] = ids.get(e[3]); }
    const f = []; // siluetas confirmadas: [dirección, tinta, tapado, visto0, visto1]
    for (const [a, l] of shapes) for (const v of l) if (v.n >= 6 && f.length < 4000) f.push([a, v.I, v.P, v.z, v.u]);
    const r = []; for (const p of pcSeen) if (pcN[p] >= 150) r.push([p, Math.min(2000, Math.round(pcN[p])), +(pcE[p] / pcN[p]).toFixed(3), (pcCells.get(p) || { n: 0 }).n, Math.round(pcWide[p]), inkOff[p], pcMix[p]]);
    return { v: 1, c, k, f, r, p: paintsAttr ? 1 : 0, d: [Math.round(laD), Math.round(laN), laOn ? 1 : 0] };
  };
  D.setGraphics = g => {
    chN.fill(0); chE.fill(0); chF.fill(0); chClass.fill(0); chHits.fill(0); chCand.fill(0); classes = [null]; tracks = []; ready = 0; pcN.fill(0); pcE.fill(0); pcK.fill(0); pcMix.fill(0); pcSeen.clear(); inkT.clear(); inkOff.fill(-1); pcWide.fill(0); pcCells.clear(); pcHud.fill(0); paN = paA = 0; paintsAttr = true; laD = laN = 0; laOn = false; shapes.clear(); nShapes = 0;
    if (!g || g.v !== 1 || !Array.isArray(g.c) || !Array.isArray(g.k)) return;
    for (const k of g.k.slice(1)) classes.push(k ? { ink: k[0] & 15, user: !!(k[1] & 1), moved: !!(k[1] & 2), cells: +k[2] || 0, size: 0, dark: k[1] & 4 ? 1 : 0 } : null);
    for (const [i, n, q, k] of g.c) if (i > 0 && i < 9216) { chN[i] = n; chE[i] = n * q; chF[i] = q < .6 ? 30 : 8; chClass[i] = k < classes.length ? k : 0; const K = classes[chClass[i]]; if (K) K.size++; else chClass[i] = 0; }
    if (g.p === 0) paintsAttr = false;
    if (Array.isArray(g.d) && g.d.every(Number.isFinite)) { laD = g.d[0]; laN = g.d[1]; laOn = !!g.d[2]; }
    if (Array.isArray(g.r)) { for (const [p, n, q, z, w, o, x] of g.r) if (p > 0 && p < 65536) { pcN[p] = n; pcE[p] = n * q; pcMix[p] = x ? 1 : 0; pcSeen.add(p); pcCells.set(p, { n: z | 0, b: new Uint8Array(NC) }); pcWide[p] = w || 0; inkOff[p] = o >= 0 && o < 3 ? o : -1; } updatePcs(); }
    if (Array.isArray(g.f)) for (const [a, I, P, z, u] of g.f) { let l = shapes.get(a); if (!l) { shapes.set(a, l = []); nShapes++; } if (l.length < VMAX) l.push({ I: I & 255, P: P & 255, z: z & 255, u: u & 255, n: 6 }); }
    updateKinds(); for (let i = 1; i < 9216 && !ready; i++) if (kinds[i] === 1) ready = 1;
  };
  let lastComps = [];

  // ---- Color habitual de cada sprite ----
  // Se sigue cada sprite mientras está suelto y se vota su tinta. Cuando dos se funden en un
  // mismo grupo de celdas, el juego pinta cada celda con el color de uno solo: se corrige
  // únicamente la zona que con claridad pertenece al otro. Ante la duda, manda el juego.
  const MIN_AGE = 20;
  function trackVotes(comps) {
    for (const t of vtracks) { t.seen = false; t.px = t.x + t.vx; t.py = t.y + t.vy; }
    for (const c of comps) {
      let sum = 0; for (let k = 0; k < 16; k++) sum += c.votes[k];
      if (c.n < 2 || c.add < 12 || sum < 8 || c.n > 90) continue;
      const w = c.bx1 - c.bx0 + 1, h = c.by1 - c.by0 + 1, x = (c.bx0 + c.bx1) / 2, y = (c.by0 + c.by1) / 2;
      let hit = vtracks.filter(t => !t.seen && t.px > c.bx0 - 5 && t.px < c.bx1 + 5 && t.py > c.by0 - 5 && t.py < c.by1 + 5);
      if (hit.length > 1) { // descartar rastros breves: suelen ser trozos de otro sprite
        hit.sort((a, b) => b.age - a.age); const old = hit.filter(t => t.age >= MIN_AGE);
        const keep = old.length ? old : hit.slice(0, 1); for (const t of hit) if (!keep.includes(t)) t.last = -1000; hit = keep;
      }
      if (hit.length > 1) {
        const mw = Math.max(...hit.map(t => t.w)), mh = Math.max(...hit.map(t => t.h));
        // posición de cada uno según las celdas que el juego ha pintado con su color
        for (const t of hit) {
          t.seen = true; t.last = frame; t.age += .1; const m = c.where[t.ink];
          const unique = t.ink >= 0 && hit.filter(q => q.ink === t.ink).length === 1;
          if (unique && m && m[2] > 10) { t.px += (m[0] / m[2] - t.px) * .3; t.py += (m[1] / m[2] - t.py) * .3; }
          const fit = (p, half, a, b) => b - a <= 2 * half ? (a + b) / 2 : Math.max(a + half, Math.min(b - half, p));
          t.x = fit(t.px, t.w / 2, c.bx0, c.bx1); t.y = fit(t.py, t.h / 2, c.by0, c.by1); t.vx *= .9; t.vy *= .9;
        }
        if ((w > mw * 1.25 || h > mh * 1.25) && hit.every(t => t.ink >= 0 && c.where[t.ink] && c.where[t.ink][2] > 10) && hit.some(t => t.ink !== hit[0].ink)
          && hit.every(t => { const m = c.where[t.ink]; return Math.abs(t.x - m[0] / m[2]) < t.w * .5 + 3 && Math.abs(t.y - m[1] / m[2]) < t.h * .5 + 3; })) c.parts = hit;
        continue;
      }
      let t = hit[0];
      if (!t) { t = { x, y, vx: 0, vy: 0, w, h, age: 0, ink: -1, v: new Float32Array(16) }; vtracks.push(t); }
      else {
        const cl = v => Math.max(-4, Math.min(4, v)); t.seen = true; t.last = frame;
        if (t.age >= MIN_AGE && (w > t.w * 1.6 || h > t.h * 1.6)) { t.x = t.px; t.y = t.py; continue; } // se le ha unido algo desconocido
        t.vx = t.vx * .8 + cl(x - t.x) * .2; t.vy = t.vy * .8 + cl(y - t.y) * .2; t.x = x; t.y = y; t.w += (w - t.w) * .2; t.h += (h - t.h) * .2;
      }
      t.seen = true; t.last = frame; t.age++; let tot = 0, b = 0;
      for (let k = 0; k < 16; k++) { t.v[k] = t.v[k] * .96 + c.votes[k] / sum; tot += t.v[k]; if (t.v[k] > t.v[b]) b = k; }
      t.ink = t.age >= MIN_AGE && t.v[b] > tot * .75 ? b : -1;
    }
    vtracks = vtracks.filter(t => frame - t.last < 10);
  }
  function partInk(c, p, ink) {
    const x = p & 255, y = p >> 8; let b1 = 1e9, b2 = 1e9, t1 = null, known = false;
    for (const t of c.parts) {
      const d = ((x - t.x) / t.w) ** 2 + ((y - t.y) / t.h) ** 2; if (t.ink === ink) known = true;
      if (d < b1) { b2 = b1; b1 = d; t1 = t; } else if (d < b2) b2 = d;
    }
    return known && b1 < .3 && b1 < b2 * .5 ? t1.ink : -1;
  }

  // ---- Coloreado directo ----
  // Para juegos cuyos sprites toman el color del fondo. No depende de comparar con el fondo:
  // una línea de 8 píxeles se pinta si la dibujó una rutina de sprites, y si no, no se toca.
  let darkOn = false;
  // ¿Personajes de línea negra y cuerpo claro, o de cuerpo encendido? Es cosa del juego entero, no de las celdas
  // que pisan: si se mira cada sprite por separado, al pasar de un muro blanco a un cielo azul sale en negativo.
  // En cuanto una parte clara de los sprites pisa papel claro con tinta negra, el juego es de línea negra.
  let laD = 0, laN = 0, laOn = false;
  function lineArt(comps, o) {
    let d = 0, n = 0; const seen = [0, 0];
    for (const c of comps) {
      const mv = c.t && classes[c.t.k] && classes[c.t.k].moved;
      for (const i of c.cells) { const k = !(curA[i] & 7) && (curA[i] & 0x38) ? 1 : 0; if (mv) { d += k; n++; } seen[k]++; }
    }
    if (frame % 5 === 0) { laD += d; laN += n; if (laN > 20000) { laD /= 2; laN /= 2; } }
    if (o.trazo === 'negro' || o.trazo === 'claro') return o.trazo === 'negro';
    if (laN < 150) return laOn || seen[1] > seen[0];
    const q = laD / laN; laOn = laOn ? q > .08 : q > .25; return laOn;
  }
  D.lineArt = () => laOn;
  D.world = () => [worldX, worldY]; // cuánto se ha desplazado el decorado
  D.spriteLine = p => pcK[p] === 1; D.underAttr = i => bgA[i];
  D.darkInk = o => o.trazo === 'negro' || (o.trazo !== 'claro' && laOn);
  // Color del fondo aprendido en un punto (para quitar un sprite y poner otro dibujo encima)
  D.unknown = (x, y) => bg[((y >> 3) * 32 + (x >> 3)) * 8 + (y & 7)] === 0; // línea vacía: a menudo, fondo que aún no se ha visto
  D.under = (x, y) => { const i = (y >> 3) * 32 + (x >> 3), a = bgA[i]; return PAL[bg[i * 8 + (y & 7)] & 128 >> (x & 7) ? inkOf(a) : paperOf(a)]; };
  const DF = new Uint8Array(NC), dLine = new Uint8Array(NC * 8);
  function directo(o, flash, attr, out) {
    let nf = 0;
    useB.set(bg); useA.set(bgA);
    for (let i = 0; i < NC; i++) {
      const a = curA[i]; let any = 0;
      if (!protectedRow(i >> 5, o) && multi[i] <= 8 && !samePaper(inkOf(a), paperOf(a))) for (let l = 0; l < 8; l++) { const k = lineK(i, l) === 1 ? 1 : 0; dLine[i * 8 + l] = k; any |= k; } else for (let l = 0; l < 8; l++) dLine[i * 8 + l] = 0;
      F[i] = DF[i] = any; if (any) nf++;
    }
    const comps = components(o); lastComps = comps; track(comps);
    if (!useLib) for (const c of comps) userTrack(c);
    const dk = lineArt(comps, o);
    for (const c of comps) { // textos y marcadores sobre negro: en línea negra desaparecerían, se dejan como están
      c.dark = dk; c.keep = false; if (!dk || (c.by1 - c.by0 > 9 && c.t && classes[c.t.k] && classes[c.t.k].moved)) continue;
      let n = 0; for (const i of c.cells) if (!(curA[i] & 0x38)) n++; c.keep = n > c.n * .7;
    }
    spr.fill(0); open.fill(0); let sp = 0;
    for (let i = 0; i < NC; i++) {
      if (!DF[i]) continue; const o0 = (i >> 5) * 2048 + (i & 31) * 8, trust0 = dwell[i] > 40 && !suspect[i] && !settle, trust = o.siluetas && trust0;
      for (let l = 0; l < 8; l++) {
        if (!dLine[i * 8 + l]) continue; const j = i * 8 + l, C = cur[j], v = o.siluetas ? silhouette(i, l, trust) : null;
        const q = (i >> 5) * 256 + l * 32 + (i & 31), pc = drw ? drw[q] : 0; let exact = -1;
        if (pc && phys) { if (trust0) learnInk(j, pc, org[q], C, useB[j]); if (inkOff[pc] >= 0) { const G = phys(org[q] + OFF[inkOff[pc]]); if (!(G & ~C)) exact = G; } }
        // tinta del sprite: todo lo encendido salvo lo que se sabe que es fondo visto a través
        const S = exact >= 0 ? exact : v && v.n >= 2 ? C & ~((v.z | v.P) & ~v.I) : suspect[i] ? C : C & (~useB[j] | near8(j));
        for (let x = 0; x < 8; x++) if (S & (128 >> x)) spr[o0 + l * W + x] = 1;
      }
    }
    const isF = p => dLine[((p >> 11) * 32 + ((p & 255) >> 3)) * 8 + ((p >> 8) & 7)];
    const push = p => { if (!open[p] && !spr[p]) { open[p] = 1; stack[sp++] = p; } };
    for (let i = 0; i < NC; i++) {
      if (!DF[i]) continue; const o0 = (i >> 5) * 2048 + (i & 31) * 8;
      for (let l = 0; l < 8; l++) if (dLine[i * 8 + l]) {
        const r = o0 + l * W, x = i & 31, y = r >> 8;
        if (x === 0 || !isF(r - 1)) push(r); if (x === 31 || !isF(r + 8)) push(r + 7);
        if (y === 0 || !isF(r - W)) for (let k = 0; k < 8; k++) push(r + k);
        if (y === 191 || !isF(r + W)) for (let k = 0; k < 8; k++) push(r + k);
      }
    }
    while (sp) {
      const p = stack[--sp], x = p & 255, y = p >> 8;
      if (x > 0 && isF(p - 1)) push(p - 1); if (x < 255 && isF(p + 1)) push(p + 1); if (y > 0 && isF(p - W)) push(p - W); if (y < 191 && isF(p + W)) push(p + W);
    }
    const only = o.vista === 'sprites';
    for (let i = 0; i < NC; i++) {
      if (multi[i] > 8) paintLines(i, attr, flash, out); else paintCell(i, cur, curA[i], flash, out);
      const o0 = (i >> 5) * 2048 + (i & 31) * 8;
      if (only) for (let l = 0; l < 8; l++) for (let x = 0; x < 8; x++) { const p = o0 + l * W + x; if (!DF[i] || (!spr[p] && (open[p] || !dLine[i * 8 + l]))) out[p] = 0xff3a2a2a; }
      if (!DF[i]) continue; const c = comps[label[i]]; if (c.keep) continue; darkOn = c.dark; const light = !!(curA[i] & 0x38);
      for (let l = 0; l < 8; l++) {
        if (!dLine[i * 8 + l]) continue; const ink = directInk(c, i, l, o); if (ink < 0) continue;
        const kI = PAL[ink]; for (let x = 0; x < 8; x++) {
          const p = o0 + l * W + x;
          if (spr[p]) out[p] = darkOn ? PAL[0] : kI;
          else if (!open[p]) out[p] = darkOn ? kI : light ? PAL[0] : out[p];
        }
      }
    }
    D.stats.fg = nf; D.stats.clash = 0; D.stats.comps = comps.length;
  }
  // píxeles de la línea j pegados a otros que ha añadido el sprite en la misma línea
  // Lee el gráfico original de la memoria del juego. Para cada rutina se comprueba qué byte (el de
  // origen o uno contiguo, si van mezclados con la máscara) explica lo que se ve: todo lo que tiene
  // encendido está en pantalla y todo lo añadido sobre el fondo está en él.
  let phys = null; const OFF = [0, -1, 1], inkT = new Map(), inkOff = new Int8Array(65536).fill(-1);
  function learnInk(j, p, src, C, B) {
    const A = C & ~B; if (!A) return; let t = inkT.get(p); if (!t) inkT.set(p, t = new Float32Array(8)); // [cabe x3, explica x3, píxeles, muestras]
    t[7]++; t[6] += POP[A]; for (let k = 0; k < 3; k++) { const G = phys(src + OFF[k]); if (!(G & ~C)) { t[k]++; t[3 + k] += POP[A & G]; } }
    if (t[7] >= 40 && t[7] % 10 === 0) {
      let b = -1, bs = 0; for (let k = 0; k < 3; k++) { const fit = t[k] / t[7], ex = t[3 + k] / t[6]; if (fit > .88 && ex > .6 && ex > bs) { bs = ex; b = k; } }
      inkOff[p] = b;
    }
    if (t[7] > 4000) for (let k = 0; k < 8; k++) t[k] /= 2;
  }
  D.inkInfo = () => [...inkT].map(([p, t]) => [p.toString(16), t[7] | 0, 'cabe', ...[0, 1, 2].map(k => (t[k] / t[7]).toFixed(2)), 'explica', ...[3, 4, 5].map(k => (t[k] / t[6]).toFixed(2)), inkOff[p]]);
  const near8 = j => { const A = cur[j] & ~useB[j]; return ((A << 1) | (A >> 1)) & 255; };
  // Color puesto a mano: lo lleva el sprite mientras siga en pantalla, aunque cambie de pose, y las
  // poses nuevas se van apuntando al mismo personaje.
  function userTrack(c) {
    const t = c.t; if (!t || !c.m) return; const v = new Map(); let k = 0;
    for (const [ch, n] of c.m) { const q = chClass[ch]; if (q && classes[q] && classes[q].user) v.set(q, (v.get(q) || 0) + n); }
    for (const [q, n] of v) if (!k || n > v.get(k)) k = q;
    if (k) t.userK = k; if (!t.userK || !classes[t.userK]) return;
    const K = classes[t.userK]; if (v.size > 1 || c.n > Math.max(9, (K.cells || c.n) * 1.4) || (!k && frame - t.last > 2)) return;
    for (const ch of c.m.keys()) if (chClass[ch] !== t.userK && !(classes[chClass[ch]] || {}).user) {
      if (chCand[ch] !== t.userK) { chCand[ch] = t.userK; chHits[ch] = 0; }
      if (++chHits[ch] >= 6) { const old = classes[chClass[ch]]; if (old) old.size--; chClass[ch] = t.userK; K.size++; }
    }
  }
  function directInk(c, i, l, o) {
    const k = chClass[lineOrg(i, l)], K = classes[k]; if (K && K.user) return K.ink;
    const t = c && c.t; if (!useLib && t && t.userK && classes[t.userK]) return classes[t.userK].ink;
    if (o.color === 'auto') return t && t.lock !== undefined ? t.lock : o.colorFijo;
    return o.color === 'neutro' ? o.colorFijo : -1;
  }

  function fondo(o, written, changed, flash, attr, out, writer) {
    countPaint();
    learn(o, changed, written, writer);
    if (o.vista === 'fondo') {
      for (let i = 0; i < NC; i++) paintCell(i, bg, bgA[i], flash, out);
      return;
    }
    if (o.siluetas && org) for (let i = 0; i < NC; i++) if (hash[i] === bgH[i] && (suspect[i] || (!paintsAttr && spriteCell(i)))) purify(i);
    if (org && !paintsAttr && (o.color === 'neutro' || o.color === 'auto' || D.hasUserInks())) return directo(o, flash, attr, out);
    let nf = 0, clash = 0;
    useB.set(bg); useA.set(bgA);
    for (let i = 0; i < NC; i++) {
      const same = hash[i] === bgH[i];
      F[i] = same || multi[i] > 8 || protectedRow(i >> 5, o) || busy[i] > .6 && curA[i] === bgA[i] && !(org && spriteCell(i)) ? 0 : 1;
      if (same) busy[i] *= .995;
      if (F[i]) nf++;
    }
    if (o.cajas) boxes(o);
    const comps = components(o);
    lastComps = comps; track(comps); lineArt(comps, o); const byClass = o.color === 'auto' || o.color === 'neutro' || D.hasUserInks();
    if (o.votar && o.color === 'juego') trackVotes(comps);
    spr.fill(0); gone.fill(0); open.fill(0); let sp = 0;
    for (let i = 0; i < NC; i++) {
      if (!F[i]) continue;
      const c = comps[label[i]];
      // tinta y papel iguales tanto en el fondo como ahora: el juego lo está ocultando
      if (samePaper(inkOf(curA[i]), paperOf(curA[i])) && samePaper(inkOf(useA[i]), paperOf(useA[i]))) { F[i] = 0; continue; }
      // sólo cambia el atributo y no hay sprite encima: es un cambio de color legítimo
      if (!c.px) { F[i] = 0; if (run[i] > 25) setBg(i, true); continue; }
      // sólo se borran píxeles: ha desaparecido algo del decorado o un texto
      if (!c.add) { F[i] = 0; continue; }
      // demasiado grande, o una línea de texto: no es un sprite
      if (c.n > o.spriteMax || (c.x1 - c.x0 > 7 && c.y1 - c.y0 < 2)) { F[i] = 0; if (run[i] >= 4 && c.n > o.spriteMax) setBg(i, true); continue; }
      if (curA[i] !== useA[i] && c.attrCells) clash++;
      else if (!c.attrCells && !(org && spriteCell(i))) busy[i] += (1 - busy[i]) * .005;
      // sprite "en negativo": su tinta se confunde con el fondo; mejor dejarlo como está
      if (curA[i] !== useA[i] && samePaper(inkOf(curA[i]), paperOf(useA[i])) && !samePaper(paperOf(curA[i]), paperOf(useA[i]))) F[i] = 3;
      const o0 = (i >> 5) * 2048 + (i & 31) * 8;
      const sil = o.siluetas && org, trust = sil && F[i] !== 2 && dwell[i] > 40 && !suspect[i] && !settle;
      for (let l = 0; l < 8; l++) { if (sil) silhouette(i, l, trust); else sI[i * 8 + l] = sP[i * 8 + l] = sT[i * 8 + l] = 0;
        const a = (cur[i * 8 + l] & ~useB[i * 8 + l]) | (cur[i * 8 + l] & sI[i * 8 + l]); const g = useB[i * 8 + l] & ~cur[i * 8 + l]; for (let x = 0; x < 8; x++) { if (a & (128 >> x)) spr[o0 + l * W + x] = 1; if (g & (128 >> x)) gone[o0 + l * W + x] = 1; } }
    }
    // tanto clash a la vez no son sprites: el decorado está cambiando y el fondo no es de fiar
    if (clash > 85 && o.vista === 'normal') { drawOriginal(rawBits, attr, flash, out); D.stats.fg = nf; D.stats.clash = 0; return; }
    // píxeles puestos tanto en sprite como en fondo: son del sprite si a su alrededor el sprite
    // ha cambiado muchos píxeles (añadidos o borrados). Dos pasadas, para que crezca hacia dentro.
    for (let pass = 1; pass <= 2; pass++) for (let i = 0; i < NC; i++) {
      if (!F[i]) continue; const o0 = (i >> 5) * 2048 + (i & 31) * 8;
      for (let l = 0; l < 8; l++) {
        const a = cur[i * 8 + l] & useB[i * 8 + l] & ~sT[i * 8 + l]; if (!a) continue;
        const y = (i >> 5) * 8 + l;
        for (let x = 0; x < 8; x++) if (a & (128 >> x)) {
          const p = o0 + l * W + x, X = p & 255; if (spr[p]) continue; let n = 0, add = 0;
          for (let dy = -1; dy < 2; dy++) for (let dx = -1; dx < 2; dx++) {
            if (y + dy < 0 || y + dy > 191 || X + dx < 0 || X + dx > 255) continue;
            const v = spr[p + dy * W + dx]; if (v && v <= pass) { n++; add = 1; } else if (gone[p + dy * W + dx]) n++;
          }
          if (add && n >= o.solape) spr[p] = pass + 1;
        }
      }
    }
    // Relleno desde fuera: lo que no se alcanza está encerrado por el contorno del sprite
    if (o.interior) {
      const isF = (x, y) => F[(y >> 3) * 32 + (x >> 3)];
      const push = p => { if (!open[p] && !spr[p]) { open[p] = 1; stack[sp++] = p; } };
      for (let i = 0; i < NC; i++) {
        if (!F[i]) continue; const cx = i & 31, cy = i >> 5, x = cx * 8, y = cy * 8;
        for (let k = 0; k < 8; k++) {
          if (cx === 0 || !F[i - 1]) push((y + k) * W + x);
          if (cx === 31 || !F[i + 1]) push((y + k) * W + x + 7);
          if (cy === 0 || !F[i - 32]) push(y * W + x + k);
          if (cy === 23 || !F[i + 32]) push((y + 7) * W + x + k);
        }
      }
      while (sp) {
        const p = stack[--sp], x = p & 255, y = p >> 8;
        if (x > 0 && isF(x - 1, y)) push(p - 1); if (x < 255 && isF(x + 1, y)) push(p + 1);
        if (y > 0 && isF(x, y - 1)) push(p - W); if (y < 191 && isF(x, y + 1)) push(p + W);
      }
    }
    // Pintar
    const only = o.vista === 'sprites', DIM = 0xff3a2a2a;
    for (let i = 0; i < NC; i++) {
      const o0 = (i >> 5) * 2048 + (i & 31) * 8;
      if (!F[i] || F[i] === 3) {
        if (only && !F[i]) { for (let l = 0; l < 8; l++) for (let x = 0; x < 8; x++) out[o0 + l * W + x] = DIM; continue; }
        if (multi[i] > 8) paintLines(i, attr, flash, out); else paintCell(i, cur, curA[i], flash, out);
        continue;
      }
      const c = comps[label[i]], a = curA[i], b = useA[i];
      let ink = inkOf(a), cp = paperOf(a), bi = inkOf(b), bp = paperOf(b), t;
      if (flash && (a & 128)) { t = ink; ink = cp; cp = t; }
      if (flash && (b & 128)) { t = bi; bi = bp; bp = t; }
      if (o.color === 'fijo') { if (c.n > 1) ink = o.colorFijo; }
      else if (o.color === 'uno') { if (c.ink >= 0) ink = c.ink; }
      else if (o.extender && !painted[i]) { t = localInk(i); if (t >= 0) ink = t; }
      let kI = PAL[ink]; const gameI = kI, kP = PAL[cp], kBI = PAL[bi], kBP = PAL[bp], kS = o.hueco === 'fondo' ? kBI : o.hueco === 'tinta' ? kI : kBP;
      for (let l = 0; l < 8; l++) {
        const C = cur[i * 8 + l], B = useB[i * 8 + l]; let own = false;
        if (byClass) { const q = classInk(c, i, l, o); own = q >= 0; kI = own ? PAL[q] : gameI; }
        // Juegos que dibujan en negro sobre papel claro: el color va al cuerpo (papel), no al trazo
        const dark = own && classDark(c, i, l, o), body = own ? (dark ? kI : bp & 7 ? PAL[0] : kBP) : kS, line = dark ? PAL[0] : kI;
        const P = sP[i * 8 + l], T = sT[i * 8 + l];
        for (let x = 0; x < 8; x++) {
          const m = 128 >> x, p = o0 + l * W + x; let v;
          if (own) {
            if (C & m) v = spr[p] ? line : kBI;
            else if (o.interior && !open[p]) v = body;
            else if (P & m) v = dark ? kBP : body; // borde de la máscara
            else if (T & m) v = kBP;
            else v = B & m ? kS : kBP;
          } else if (C & m) { v = spr[p] ? kI : kBI; if (c.parts && !own && spr[p]) { const q = partInk(c, p, ink); if (q >= 0) v = PAL[q]; } }
          else if (o.interior && !open[p]) v = kP;
          else v = B & m ? kS : kBP;
          if (only && !(C & m && spr[p]) && !(o.interior && !open[p] && !(C & m))) v = B & m && !(C & m) ? 0xff5a3a6a : 0xff503a3a;
          out[p] = v;
        }
      }
    }
    D.stats.fg = nf; D.stats.clash = clash; D.stats.comps = comps.length;
  }
  function paintCell(i, src, a, flash, out) {
    let k = PAL[inkOf(a)], p = PAL[paperOf(a)]; if (flash && (a & 128)) { const t = k; k = p; p = t; }
    const o0 = (i >> 5) * 2048 + (i & 31) * 8;
    for (let l = 0; l < 8; l++) { const b = src[i * 8 + l]; for (let x = 0; x < 8; x++) out[o0 + l * W + x] = b & (128 >> x) ? k : p; }
  }
  function paintLines(i, attr, flash, out) {
    const base = (i >> 5) * 256 + (i & 31), o0 = (i >> 5) * 2048 + (i & 31) * 8;
    for (let l = 0; l < 8; l++) {
      const a = attr[base + l * 32], b = cur[i * 8 + l]; let k = PAL[inkOf(a)], p = PAL[paperOf(a)];
      if (flash && (a & 128)) { const t = k; k = p; p = t; }
      for (let x = 0; x < 8; x++) out[o0 + l * W + x] = b & (128 >> x) ? k : p;
    }
  }

  // Memoria por píxel: cada píxel recuerda el color con el que se dibujó; un cambio de
  // atributo sólo afecta a los píxeles que cambian a la vez. No necesita aprender el fondo.
  function memoria(o, changed, flash, attr, out) {
    const all = !memReady || changed > 230; memReady = true; let clash = 0, fg = 0;
    for (let i = 0; i < NC; i++) {
      const o0 = (i >> 5) * 2048 + (i & 31) * 8, a = curA[i], ink = inkOf(a), pap = paperOf(a); let dif = 0;
      for (let l = 0; l < 8; l++) dif |= cur[i * 8 + l] ^ memPrev[i * 8 + l];
      memQuiet[i] = dif || a !== memA[i] ? 0 : Math.min(255, memQuiet[i] + 1);
      const full = all || protectedRow(i >> 5, o) || (a !== memA[i] && !dif && run[i] === 1 && memQuiet[i] === 0 && !near(i)) || samePaper(ink, pap) || (memQuiet[i] === 25 && !near(i)) || memQuiet[i] === Math.min(250, o.aprender * 50 | 0);
      if (dif) fg++;
      for (let l = 0; l < 8; l++) {
        const C = cur[i * 8 + l], X = C ^ memPrev[i * 8 + l];
        for (let x = 0; x < 8; x++) {
          const m = 128 >> x, p = o0 + l * W + x;
          if (full) pix[p] = C & m ? ink : pap;
          else if (X & m) pix[p] = C & m ? ink : memPaper(p, o0, i, pap);
        }
        memPrev[i * 8 + l] = C;
      }
      if (full) memBg[i] = pap; else if (memBg[i] !== pap) clash++;
      memA[i] = a;
    }
    for (let p = 0; p < W * H; p++) out[p] = PAL[pix[p]];
    if (flash) for (let i = 0; i < NC; i++) if (curA[i] & 128) paintCell(i, cur, curA[i], flash, out);
    D.stats.fg = fg; D.stats.clash = clash; D.stats.comps = 0;
  }
  const memBg = new Uint8Array(NC);
  const memPaper = (p, o0, i) => memBg[i];
  function near(i) { // ¿hay movimiento en las celdas vecinas?
    const x = i & 31, y = i >> 5;
    for (let dy = -1; dy < 2; dy++) for (let dx = -1; dx < 2; dx++) {
      const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx > 31 || ny > 23 || !(dx || dy)) continue;
      if (run[ny * 32 + nx] <= 3) return true;
    }
    return false;
  }

  D.process = function (bits, attr, written, flash, o, out, writer, origin, awriter, drawer, physRead) {
    phys = physRead || null; useLib = o.biblioteca;
    drw = o.rastreo && drawer ? drawer : null;
    aw = o.rastreo && awriter ? awriter : null;
    org = o.rastreo && origin ? origin : null; rawBits = bits;
    frame++; D.frame = frame;
    const changed = read(bits, attr);
    if (o.tecnica === 'original') { learn(o, changed, written, writer); drawOriginal(bits, attr, flash, out); return; }
    if (o.tecnica === 'memoria') { memoria(o, changed, flash, attr, out); learn(o, changed, written, writer); return; }
    memReady = false;
    fondo(o, written, changed, flash, attr, out, writer);
  };
  D.reset();
  return D;
}
root.ZXDeclash = { create: createDeclash, DEFAULTS, PAL, drawOriginal };
})(typeof window !== 'undefined' ? window : globalThis);
