/* Escena de prueba: escribe en la memoria de vídeo como lo haría un juego, con los tres
 * tipos típicos de color clash. Flechas/QAOP mueven al héroe. */
(function (root) {
'use strict';
const HERO = ['....XXXXXX......', '...X......X.....', '...X.X..X.X.....', '...X......X.....', '...X.XXXX.X.....', '....X....X......', '..XXXXXXXXXX....', '.X..X....X..X...', '.X..X.XX.X..X...', '.XXXX....XXXX...', '....X....X......', '....XXXXXX......', '....X.XX.X......', '....X.XX.X......', '...XX.XX.XX.....', '...XXXXXXXX.....'];
const BAT = ['................', '.X............X.', '.XX..........XX.', '.XXX.X....X.XXX.', '.XXXXXX..XXXXXX.', '.XXXXXXXXXXXXXX.', '.XXXX.XXXX.XXXX.', '..XXX.XXXX.XXX..', '..XXXXXXXXXXXX..', '...X.XXXXXX.X...', '......X..X......', '......XXXX......', '.......XX.......', '................', '................', '................'];
const ORB = ['.....XXXXXX.....', '...XX......XX...', '..X..XXX.....X..', '.X..XX........X.', '.X.XX.........X.', 'X..X...........X', 'X..X...........X', 'X..............X', 'X..............X', 'X...........X..X', 'X...........X..X', '.X.........XX.X.', '.X........XX..X.', '..X.....XXX..X..', '...XX......XX...', '.....XXXXXX.....'];
const bitsOf = a => a.map(r => parseInt(r.replace(/X/g, '1').replace(/\./g, '0'), 2));
const TILES = { // bitmap, atributo
  '#': [[0xff, 0x80, 0xbf, 0xa0, 0xff, 0x08, 0xfb, 0x0a], 0x02], 'v': [[0xff, 0xdb, 0x6d, 0x24, 0x92, 0x00, 0x00, 0x00], 0x44],
  't': [[0x18, 0x7e, 0xdb, 0xff, 0x7e, 0xdb, 0x3c, 0x18], 0x04], '|': [[0x18, 0x1c, 0x18, 0x38, 0x18, 0x18, 0x1c, 0x18], 0x06],
  '*': [[0x00, 0x24, 0x18, 0x7e, 0x18, 0x24, 0x00, 0x00], 0x43], '=': [[0xff, 0xff, 0x00, 0x42, 0x24, 0x18, 0x00, 0x00], 0x45], ' ': [[0, 0, 0, 0, 0, 0, 0, 0], 0x07]
};
const MAP = ['                                ', '                                ', '################################', '#      *             *         #', '#   ttt       *           ttt  #', '#  ttttt           *     ttttt #', '#   |||                   |||  #', '#    |         *     *     |   #', '#    |                     |   #', '#vvvvvvvv    ======    vvvvvvvv#', '#                              #', '#      *            *          #', '#  tt        tttt        tt    #', '# tttt      tttttt      tttt   #', '#  ||         ||         ||    #', '#  ||         ||         ||    #', '#vvvvvvvvvvvv    vvvvvvvvvvvvvv#', '#        *             *       #', '#   *         ===           *  #', '#       ttt         ttt        #', '#      ttttt       ttttt       #', '#        |     *     |         #', '#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#', '################################'];

function createDemo(S) {
  const addr = (x, y) => ((y & 0xc0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | x;
  const wr = (o, v) => { S.ram[5][o] = v; if (o < 6144) S.writer[((o >> 3) & 0x300) | (o & 255)] = who; if (o < 6144) S.origin[((o >> 11) * 2048) + ((o >> 5) & 7) * 256 + ((o >> 8) & 7) * 32 + (o & 31)] = who * 256; S.written[o < 6144 ? ((o >> 3) & 0x300) | (o & 255) : o - 6144] = 1; };
  const page = new Uint8Array(6912); let t = 0, who = 1; // who: rutina que escribe (1 decorado, 2 sprites)
  const hero = { x: 60, y: 104, img: bitsOf(HERO) }, bat = { x: 40, y: 34, dx: 1, img: bitsOf(BAT) }, orb = { x: 180, y: 90, dx: -1, dy: 1, img: bitsOf(ORB) };
  for (let r = 0; r < 24; r++) for (let c = 0; c < 32; c++) {
    const [b, a] = TILES[MAP[r][c]]; for (let l = 0; l < 8; l++) page[addr(c, r * 8 + l)] = b[l]; page[6144 + r * 32 + c] = a;
  }
  const font = o => S.peek(0x3d00 + o);
  const text = (x, y, s, a) => { for (let i = 0; i < s.length; i++) { for (let l = 0; l < 8; l++) page[addr(x + i, y * 8 + l)] = font((s.charCodeAt(i) - 32) * 8 + l); page[6144 + y * 32 + x + i] = a; } };
  text(0, 0, 'BLANCO', 0x47); text(7, 0, 'pinta tinta', 0x05); text(0, 1, 'CAJA', 0x4e); text(5, 1, 'pinta papel', 0x05); text(18, 1, 'ORBE no pinta', 0x05);
  function cells(s, f) { for (let cy = s.y >> 3; cy <= (s.y + 15) >> 3; cy++) for (let cx = s.x >> 3; cx <= (s.x + 15) >> 3; cx++) f(cx, cy); }
  const restore = s => cells(s, (cx, cy) => { for (let l = 0; l < 8; l++) { const o = addr(cx, cy * 8 + l); wr(o, page[o]); } wr(6144 + cy * 32 + cx, page[6144 + cy * 32 + cx]); });
  function draw(s, box, attr) {
    const sh = s.x & 7, x0 = s.x >> 3, n = ((s.x + 15) >> 3) - x0;
    if (box) cells(s, (cx, cy) => { for (let l = 0; l < 8; l++) wr(addr(cx, cy * 8 + l), 0); });
    for (let l = 0; l < 16; l++) for (let k = 0; k <= n; k++) { const o = addr(x0 + k, s.y + l); wr(o, S.ram[5][o] | ((s.img[l] << 8 >> sh) >> (16 - 8 * k) & 255)); }
    if (attr) cells(s, (cx, cy) => { const o = 6144 + cy * 32 + cx; wr(o, attr(page[o])); });
  }
  for (let o = 0; o < 6912; o++) S.ram[5][o] = page[o];
  S.border = 0;
  return {
    page, hero, bat, orb,
    frame(k) {
      S.written.fill(0); t++; who = 1;
      restore(hero); restore(bat); restore(orb);
      hero.x = Math.max(8, Math.min(232, hero.x + (k.right ? 1 : 0) - (k.left ? 1 : 0))); hero.y = Math.max(24, Math.min(168, hero.y + (k.down ? 1 : 0) - (k.up ? 1 : 0)));
      if (!(t & 1)) { bat.x += bat.dx; if (bat.x < 9 || bat.x > 230) bat.dx *= -1; }
      if (t % 3) { orb.x += orb.dx; orb.y += orb.dy; if (orb.x < 9 || orb.x > 230) orb.dx *= -1; if (orb.y < 25 || orb.y > 165) orb.dy *= -1; }
      who = 2;
      draw(orb, false, null);
      who = 3; draw(bat, true, () => 0x4e);                 // caja: papel azul, tinta amarilla
      who = 4; draw(hero, false, a => (a & 0x38) | 0x47);   // tinta blanca, conserva el papel
      for (let y = 0; y < 192; y++) for (let x = 0; x < 32; x++) { S.vbits[y * 32 + x] = S.ram[5][addr(x, y)]; S.vattr[y * 32 + x] = S.ram[5][6144 + (y >> 3) * 32 + x]; }
      S.vborder.fill(0); S.frame++; S.audioLen = 0;
    }
  };
}
root.ZXDemo = createDemo;
})(typeof window !== 'undefined' ? window : globalThis);
