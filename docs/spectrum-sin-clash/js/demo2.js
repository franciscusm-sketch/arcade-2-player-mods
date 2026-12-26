/* Demo por escenas: cada una reproduce un tipo de color clash. Gráficos propios.
 * Escribe en la memoria de vídeo como lo haría un juego: borra, dibuja con máscara y pinta atributos por celdas. */
(function (root) {
'use strict';
// '#' contorno, 'o' cuerpo, '.' transparente. 16 x 16 de cuerpo y dos fotogramas de 16 x 8 de piernas
const ART = {
  heroe: [['....########....', '...#oooooooo##..', '..#oooooooooo##.', '..#############.', '..#oo#ooo#ooo#..', '..#oo#ooo#ooo#..', '..#oooooooooo#..', '...#oo####oo#...', '....#oooooo#....', '...##########...', '..#oo#oooo#oo#..', '.#oo##oooo##oo#.', '.#oo#oooooo#oo#.', '.#oo#oooooo#oo#.', '..##########.#..', '....#oooooo#....'],
    ['....#oooooo#....', '...#ooo##ooo#...', '...#oo#..#oo#...', '..#oo#....#oo#..', '..#oo#....#oo#..', '.#####....#####.', '.#ooo#....#ooo#.', '.#####....#####.'],
    ['....#oooooo#....', '....#oooooo#....', '....#oo##oo#....', '....#oo##oo#....', '....#oo##oo#....', '....########....', '....#ooo#oo#....', '....########....']],
  guardia: [['.....######.....', '...##oooooo##...', '..#oooooooooo#..', '.#oooooooooooo#.', '.##############.', '..#oo##oo##oo#..', '..#oooooooooo#..', '..#ooo####ooo#..', '...##oooooo##...', '..############..', '.#oo#oooooo#oo#.', '#ooo#oo##oo#ooo#', '#ooo#oo##oo#ooo#', '.#oo#oooooo#oo#.', '..############..', '...#oooooooo#...'],
    ['...#ooo##ooo#...', '...#oo#..#oo#...', '..#ooo#..#ooo#..', '..#oo#....#oo#..', '..#oo#....#oo#..', '.#####....#####.', '#oooo#....#oooo#', '######....######'],
    ['...#ooo##ooo#...', '...#ooo##ooo#...', '...#ooo##ooo#...', '...#ooo##ooo#...', '...#ooo##ooo#...', '..############..', '..#oooo##oooo#..', '..############..']],
  fantasma: [['.....######.....', '...##oooooo##...', '..#oooooooooo#..', '.#oooooooooooo#.', '.#oo###oo###oo#.', '#ooo###oo###ooo#', '#ooo###oo###ooo#', '#oooooooooooooo#', '#ooooo####ooooo#', '#oooo######oooo#', '#oooo######oooo#', '#ooooo####ooooo#', '#oooooooooooooo#', '#oooooooooooooo#', '#oooooooooooooo#', '#oooooooooooooo#'],
    ['#oooooooooooooo#', '#oooooooooooooo#', '#oooooooooooooo#', '#oooooooooooooo#', '#ooo##oooo##ooo#', '#oo#..#oo#..#oo#', '.##....##....##.', '................'],
    ['#oooooooooooooo#', '#oooooooooooooo#', '#oooooooooooooo#', '#oooooooooooooo#', '##ooo##oo##ooo##', '.#oo#..##..#oo#.', '..##........##..', '................']],
  robot: [['.......##.......', '......#oo#......', '.......##.......', '..############..', '..#oooooooooo#..', '..#o###oo###o#..', '..#o#o#oo#o#o#..', '..#o###oo###o#..', '..#oooooooooo#..', '..#oo#o#o#ooo#..', '..############..', '.##oooooooooo##.', '#o#oo######oo#o#', '#o#oo#oooo#oo#o#', '#o#oo######oo#o#', '.##oooooooooo##.'],
    ['..############..', '...#oo#..#oo#...', '...#oo#..#oo#...', '...#oo#..#oo#...', '..#####..#####..', '.#oooo#..#oooo#.', '.######..######.', '................'],
    ['..############..', '....#oo##oo#....', '....#oo##oo#....', '....#oo##oo#....', '...##########...', '..#oooo##oooo#..', '..############..', '................']]
};
const NAMES = Object.keys(ART), H = 24, STEP = 0xa00;
const TILE = {
  ' ': [0, 0, 0, 0, 0, 0, 0, 0], 'B': [0xfe, 0xfe, 0xfe, 0, 0xef, 0xef, 0xef, 0], 'v': [0xff, 0xdb, 0x6d, 0x24, 0x92, 0, 0x20, 0],
  'a': [0x07, 0x1f, 0x3b, 0x6f, 0x7d, 0xf7, 0xbf, 0xed], 'b': [0xe0, 0xf8, 0xdc, 0xf6, 0xbe, 0xef, 0xfd, 0xb7], 'c': [0xff, 0xb7, 0xfd, 0x6f, 0x7b, 0x3f, 0x0d, 0x03], 'd': [0xff, 0xed, 0xbf, 0xf6, 0xde, 0xfc, 0xb0, 0xc0],
  'l': [0x03, 0x02, 0x03, 0x03, 0x02, 0x03, 0x02, 0x07], 'r': [0xc0, 0xc0, 0x40, 0xc0, 0xc0, 0x40, 0xc0, 0xe0],
  '.': [0, 0x20, 0, 0, 0x02, 0, 0x40, 0], ':': [0x22, 0, 0x88, 0, 0x22, 0, 0x88, 0], '*': [0, 0x10, 0x10, 0x7c, 0x10, 0x10, 0, 0],
  'W': [0xff, 0x81, 0x81, 0x81, 0xff, 0x81, 0x81, 0xff], '~': [0, 0x30, 0x49, 0x86, 0, 0x0c, 0x92, 0x61], 'n': [0x07, 0x1f, 0x3f, 0x7f, 0xff, 0xff, 0x7f, 0x1f], 'm': [0xc0, 0xf0, 0xf8, 0xfe, 0xff, 0xff, 0xfe, 0xf8],
  'K': [0x3c, 0x42, 0x5a, 0x42, 0x3c, 0x08, 0x0c, 0x08], 'P': [0x18, 0x18, 0x3c, 0x5e, 0xbf, 0xff, 0x7e, 0x3c], 'E': [0x18, 0x3c, 0x7e, 0xff, 0xff, 0x7e, 0x3c, 0x18]
};
const TK = Object.keys(TILE);
const A = (ink, paper) => (ink & 7) | (paper & 7) << 3 | 0x40;

function world(w, h, fill, fa) { const c = new Array(w * h).fill(fill), a = new Uint8Array(w * h).fill(fa); return { w, h, c, a, set(x, y, t, at) { if (x >= 0 && y >= 0 && x < w && y < h) { c[y * w + x] = t; a[y * w + x] = at; } } }; }
function tree(M, x, y, p, leaf = 4, wood = 2) { M.set(x, y, 'a', A(leaf, p)); M.set(x + 1, y, 'b', A(leaf, p)); M.set(x, y + 1, 'c', A(leaf, p)); M.set(x + 1, y + 1, 'd', A(leaf, p)); for (let k = 2; k < 4; k++) { M.set(x, y + k, 'l', A(wood, p)); M.set(x + 1, y + k, 'r', A(wood, p)); } }
function block(M, x, y, w, h, t, a) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) M.set(x + i, y + j, t, a); }

const SCENES = [
  { n: 'Fondo liso', light: true, m: 1, t: 'Fondo de color plano. En el original, cada personaje arrastra un recuadro de su propio color.',
    build() { const M = world(32, 24, ' ', A(0, 5)); for (const [x, y] of [[3, 4], [13, 3], [24, 5]]) { M.set(x, y, 'n', A(7, 5)); M.set(x + 1, y, 'm', A(7, 5)); } tree(M, 6, 15, 5, 2, 0); tree(M, 22, 15, 5, 2, 0); block(M, 0, 19, 32, 5, ' ', A(0, 4)); block(M, 0, 19, 32, 1, 'v', A(0, 4)); block(M, 10, 21, 5, 2, ':', A(0, 4)); block(M, 20, 22, 7, 1, '.', A(0, 4)); return M; },
    hero: [40, 100, 7], who: [['fantasma', 190, 40, 6, 1, 0], ['guardia', 150, 130, 3, -1, 0]] },
  { n: 'Fondo con dibujo', m: 1, t: 'Árboles y ladrillos de colores. En el original, el decorado se tiñe del color del personaje al pasar.',
    build() { const M = world(32, 24, ' ', A(7, 0)); block(M, 0, 21, 32, 3, 'B', A(2, 0)); block(M, 0, 20, 32, 1, 'v', A(4, 0)); for (const x of [3, 10, 18, 26]) tree(M, x, 16, 0); block(M, 5, 9, 7, 2, 'B', A(6, 0)); block(M, 19, 8, 9, 2, 'B', A(3, 0)); block(M, 13, 12, 5, 1, 'W', A(5, 0)); for (const [x, y] of [[2, 4], [9, 3], [16, 5], [23, 3], [29, 5], [14, 8]]) M.set(x, y, '*', A(6, 0)); return M; },
    hero: [40, 120, 7], who: [['fantasma', 60, 56, 5, 1, 0], ['guardia', 180, 134, 6, -1, 0]] },
  { n: 'Recuadros', m: 2, t: 'Objetos quietos dentro de un recuadro de color. El método 1 los toma por decorado; el 2 quita el recuadro.',
    build() { const M = world(32, 24, ' ', A(7, 0)); block(M, 0, 21, 32, 3, 'B', A(2, 0)); block(M, 0, 20, 32, 1, 'v', A(4, 0)); block(M, 4, 14, 8, 1, 'W', A(5, 0)); block(M, 19, 14, 8, 1, 'W', A(5, 0)); block(M, 11, 8, 10, 1, 'W', A(5, 0));
      for (const [x, y, t, a] of [[6, 11, 'K', A(6, 1)], [21, 11, 'P', A(7, 2)], [15, 5, 'E', A(5, 3)], [27, 17, 'P', A(6, 1)], [2, 17, 'K', A(7, 2)]]) { block(M, x, y, 3, 3, ' ', a); M.set(x + 1, y + 1, t, a); } return M; },
    hero: [100, 130, 7], who: [['robot', 60, 84, 6, 1, 0]] },
  { n: 'Personajes sin color', m: 3, plain: true, t: 'El juego no da color a sus personajes: toman el del fondo y se confunden con él. El método 3 les pone uno.',
    build() { const M = world(32, 24, ' ', A(7, 0)); block(M, 0, 2, 32, 6, ':', A(1, 0)); block(M, 0, 8, 32, 1, '~', A(5, 0)); block(M, 0, 9, 32, 5, '.', A(4, 0)); for (const x of [2, 9, 16, 23, 29]) tree(M, x, 9, 0); block(M, 0, 14, 32, 1, 'v', A(4, 0)); block(M, 0, 15, 32, 5, 'B', A(3, 0)); block(M, 0, 20, 32, 4, 'B', A(6, 0)); block(M, 12, 16, 7, 3, ' ', A(5, 0)); return M; },
    hero: [90, 100, 7], who: [['robot', 40, 60, 7, 1, 1], ['guardia', 200, 130, 7, -1, 0], ['fantasma', 150, 30, 7, 1, 1]] },
  { n: 'Personajes que se tocan', m: 1, light: true, dark: true, t: 'Suelo punteado y varios personajes que se cruzan. En el original se roban el color unos a otros.',
    build() { const M = world(32, 24, ':', A(0, 6)); for (const [x, y] of [[4, 4], [25, 5], [8, 15], [21, 16]]) tree(M, x, y, 6, 4, 2); block(M, 13, 4, 6, 3, 'B', A(2, 6)); return M; },
    hero: [120, 120, 1], who: [['guardia', 30, 90, 2, 1, 0], ['robot', 210, 94, 0, -1, 0], ['fantasma', 118, 60, 3, 0, 1]] },
  { n: 'Mapa que se mueve', m: 1, scroll: true, t: 'El mapa se desplaza al andar. El filtro mueve lo aprendido con él, en vez de empezar de nuevo.',
    build() { const M = world(96, 24, ' ', A(7, 0)); block(M, 0, 21, 96, 3, 'B', A(2, 0)); block(M, 0, 20, 96, 1, 'v', A(4, 0)); for (let x = 3; x < 94; x += 9) tree(M, x + (x * 7 % 4), 16, 0); for (let x = 0; x < 90; x += 13) block(M, x + (x % 5), 9 + (x % 3), 6, 2, 'B', A([6, 3, 5][x % 3], 0)); for (let x = 1; x < 96; x += 5) M.set(x, 3 + (x * 3 % 5), '*', A(6, 0)); return M; },
    hero: [130, 120, 7], who: [['fantasma', 260, 60, 5, 1, 0], ['guardia', 420, 134, 6, -1, 0], ['robot', 600, 136, 3, 1, 0]] }
];

function createDemo(S, num, style) {
  const Q = SCENES[num], M = Q.build(), G = 2 << 14, SP = 0; // decorado en el banco 2, sprites en el banco 0
  const addr = (x, y) => ((y & 0xc0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | x;
  TK.forEach((k, i) => S.ram[2].set(TILE[k], i * 8));
  const MASK = {}, BODY = {}, light = Q.light;
  // Gráficos ya desplazados en memoria, como en muchos juegos: [2 fotogramas x 2 sentidos][8 desplazamientos][filas][3 bytes]
  NAMES.forEach((n, ni) => {
    MASK[n] = []; BODY[n] = [];
    for (let im = 0; im < 4; im++) for (let sh = 0; sh < 8; sh++) for (let y = 0; y < H; y++) {
      let r = [...ART[n][0], ...ART[n][1 + (im & 1)]][y]; if (im & 2) r = [...r].reverse().join('');
      const bits = f => [...r].reduce((a, c) => a << 1 | (f(c) ? 1 : 0), 0) << (8 - sh);
      const line = bits(c => c === '#'), body = bits(c => c === 'o'), all = line | body;
      const ink = style === 'macizo' ? all : style === 'linea' ? line : light ? line : body, mask = style === 'linea' ? line : all;
      for (let k = 0; k < 3; k++) { const o = ((im * 8 + sh) * H + y) * 3 + k, s = 16 - 8 * k; S.ram[SP][ni * STEP + o] = ink >> s & 255; MASK[n][o] = mask >> s & 255; BODY[n][o] = body >> s & 255; }
    }
  });
  let t = 0, idle = 999, cam = -1, who = 0x9000;
  const scr = S.ram[5], page = new Uint8Array(6912), src = new Uint32Array(6144);
  const cell = o => ((o >> 3) & 0x300) | (o & 255), line = o => (o >> 11) * 2048 + (o >> 5 & 7) * 256 + (o >> 8 & 7) * 32 + (o & 31);
  function wr(o, v, from) { scr[o] = v; if (o < 6144) { const c = cell(o), j = line(o); S.written[c] = 1; S.writer[c] = who; S.drawer[j] = who; S.origin[j] = from; } else { S.written[o - 6144] = 1; S.awriter[o - 6144] = who + 1; } }
  function putCell(x, y) { for (let l = 0; l < 8; l++) { const o = addr(x, y * 8 + l); wr(o, page[o], src[o]); } const a = 6144 + y * 32 + x; wr(a, page[a]); }
  function view() { // prepara la parte visible del mapa
    for (let y = 0; y < 24; y++) for (let x = 0; x < 32; x++) {
      const q = y * M.w + x + Math.max(0, cam), k = TK.indexOf(M.c[q]);
      for (let l = 0; l < 8; l++) { const o = addr(x, y * 8 + l); page[o] = TILE[TK[k]][l]; src[o] = G + k * 8 + l; } page[6144 + y * 32 + x] = M.a[q];
    }
    const s = Q.n.normalize('NFD').replace(/[^ -~]/g, '').toUpperCase(); for (let x = 0; x < 32; x++) for (let l = 0; l < 8; l++) { const c = x < s.length ? s.charCodeAt(x) : 32, o = addr(x, l), f = 0x3d00 + (c - 32) * 8 + l; page[o] = S.peek(f); src[o] = 0x20000 + f; page[6144 + x] = 0x47; }
  }
  const maxX = M.w * 8 - 24, mk = (n, x, y, c, dx, dy) => ({ n: NAMES.indexOf(n), name: n, x, y, c, dx, dy, face: dx < 0 ? 1 : 0, w: 0, old: [] });
  const hero = mk('heroe', Q.hero[0], Q.hero[1], Q.hero[2], 0, 0), all = [...Q.who.map(a => mk(...a)), hero];
  const sx = s => s.x - Math.max(0, cam) * 8;
  function draw(s) {
    const X = sx(s); if (X < 0 || X > 232) return; const x0 = X >> 3, b0 = (((s.w >> 3 & 1) + s.face * 2) * 8 + (X & 7)) * H * 3;
    who = 0x9100 + s.n * 16;
    for (let y = 0; y < H; y++) for (let k = 0; k < 3; k++) { const q = b0 + y * 3 + k, m = MASK[s.name][q]; if (!m) continue; const o = addr(x0 + k, s.y + y); wr(o, scr[o] & ~m | S.ram[SP][s.n * STEP + q], SP + s.n * STEP + q); }
    for (let cy = s.y >> 3; cy <= (s.y + H - 1) >> 3; cy++) for (let cx = x0; cx <= (X + 15) >> 3; cx++) {
      const a = 6144 + cy * 32 + cx; s.old.push(cy * 32 + cx); if (Q.plain) continue;
      const p = page[a]; wr(a, light && !Q.dark && style === 'contorno' ? 0x40 | s.c << 3 : p & 0x78 | s.c); // papel propio, o sólo la tinta
    }
  }
  S.border = 0; view(); who = 0x9000; for (let y = 0; y < 24; y++) for (let x = 0; x < 32; x++) putCell(x, y);
  const D = {
    page, scene: num, all,
    frame(k) {
      S.written.fill(0); t++; who = 0x9000;
      for (const s of all) { for (const c of s.old) putCell(c & 31, c >> 5); s.old = []; }
      if (k.left || k.right || k.up || k.down) idle = 0; else idle++;
      if (idle > 200) { const a = t % 900; k = { right: a < 380, left: a >= 450 && a < 830, up: a % 220 < 60 && a < 700, down: a % 220 >= 110 && a % 220 < 170 && a < 700 }; } // si nadie juega, se mueve solo
      const dx = (k.right ? 1 : 0) - (k.left ? 1 : 0), dy = (k.down ? 1 : 0) - (k.up ? 1 : 0);
      hero.x = Math.max(8, Math.min(maxX, hero.x + dx)); hero.y = Math.max(16, Math.min(166, hero.y + dy)); if (dx) hero.face = dx < 0 ? 1 : 0; if (dx || dy) hero.w++;
      if (t & 1) for (const s of all) if (s !== hero) { s.w++; s.x += s.dx; s.y += s.dy; if (s.x < 9 || s.x > maxX - 1) { s.dx *= -1; s.face ^= 1; } if (s.y < 20 || s.y > 162) s.dy *= -1; }
      if (Q.scroll) { const c = Math.max(0, Math.min(M.w - 32, (hero.x - 112) >> 3)); if (Math.abs(c - cam) > 1 || cam < 0 || (c !== cam && Math.abs(hero.x - cam * 8 - 116) > 10)) { cam = cam < 0 ? c : cam + Math.sign(c - cam); view(); for (let y = 1; y < 24; y++) for (let x = 0; x < 32; x++) putCell(x, y); } }
      for (const s of all) draw(s);
      for (let y = 0; y < 192; y++) { const o = addr(0, y); for (let x = 0; x < 32; x++) { S.vbits[y * 32 + x] = scr[o + x]; S.vattr[y * 32 + x] = scr[6144 + (y >> 3) * 32 + x]; } }
      S.vborder.fill(0); S.frame++; S.audioLen = 0;
    },
    // Imagen sin clash, con cada personaje de su color: sólo para medir los filtros
    ideal(out, PAL, own) {
      const col = c => PAL[c ? c | 8 : 0];
      for (let y = 0; y < 192; y++) for (let x = 0; x < 256; x++) { const a = page[6144 + (y >> 3) * 32 + (x >> 3)]; out[y * 256 + x] = col(page[addr(x >> 3, y)] & 128 >> (x & 7) ? a & 7 : a >> 3 & 7); }
      for (const s of all) { const X = sx(s); if (X < 0 || X > 232) continue; const b0 = (((s.w >> 3 & 1) + s.face * 2) * 8 + (X & 7)) * H * 3, C = own || col(s.c);
        for (let y = 0; y < H; y++) for (let k = 0; k < 3; k++) for (let b = 0; b < 8; b++) { const q = b0 + y * 3 + k, m = 128 >> b; if (!(MASK[s.name][q] & m)) continue; const ink = S.ram[SP][s.n * STEP + q] & m, i = (s.y + y) * 256 + (X >> 3) * 8 + k * 8 + b, a = page[6144 + ((s.y + y) >> 3) * 32 + (X >> 3) + k];
          out[i] = light && !Q.dark && style === 'contorno' ? (ink ? PAL[0] : C) : ink ? C : col(a >> 3 & 7); } }
    }
  };
  return D;
}
root.ZXDemoEscenas = createDemo; root.ZXDemoEscenas.SCENES = SCENES;
})(typeof window !== 'undefined' ? window : globalThis);
