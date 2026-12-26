/* Formatos: .sna .z80 .tap .tzx (y .zip que los contenga) */
(function (root) {
'use strict';
const w = (d, o) => d[o] | (d[o + 1] << 8);

function loadSNA(S, d) {
  if (d.length < 49179) throw new Error('SNA incompleto');
  const is128 = d.length > 49179; S.reset(is128 ? 128 : 48);
  const s = { i: d[0], hl_: w(d, 1), de_: w(d, 3), bc_: w(d, 5), af_: w(d, 7), l: d[9], h: d[10], e: d[11], d: d[12], c: d[13], b: d[14],
    iy: w(d, 15), ix: w(d, 17), iff1: d[19] >> 2 & 1, iff2: d[19] >> 2 & 1, r: d[20], f: d[21], a: d[22], sp: w(d, 23), im: d[25] };
  S.border = d[26] & 7;
  const b = n => d.subarray(27 + n * 16384, 27 + (n + 1) * 16384);
  S.ram[5].set(b(0)); S.ram[2].set(b(1));
  if (!is128) {
    S.ram[0].set(b(2)); s.pc = S.peek(s.sp) | (S.peek((s.sp + 1) & 65535) << 8); s.sp = (s.sp + 2) & 65535;
  } else {
    s.pc = w(d, 49179); const p = d[49181], cur = p & 7; S.ram[cur].set(b(2)); let o = 49183;
    for (let i = 0; i < 8; i++) if (i !== 5 && i !== 2 && i !== cur) { S.ram[i].set(d.subarray(o, o + 16384)); o += 16384; }
    S.page(p);
  }
  S.cpu.setState(s);
}

function rle(d, o, end, out) {
  let p = 0;
  while (o < end && p < out.length) {
    if (d[o] === 0xed && d[o + 1] === 0xed && o + 3 < end + 1) { let n = d[o + 2]; const v = d[o + 3]; o += 4; while (n-- && p < out.length) out[p++] = v; }
    else out[p++] = d[o++];
  }
  return p;
}
function loadZ80(S, d) {
  let f1 = d[12]; if (f1 === 255) f1 = 1;
  const s = { a: d[0], f: d[1], c: d[2], b: d[3], l: d[4], h: d[5], pc: w(d, 6), sp: w(d, 8), i: d[10], r: (d[11] & 127) | ((f1 & 1) << 7),
    e: d[13], d: d[14], bc_: w(d, 15), de_: w(d, 17), hl_: w(d, 19), af_: (d[21] << 8) | d[22], iy: w(d, 23), ix: w(d, 25),
    iff1: d[27], iff2: d[28], im: d[29] & 3 };
  if (s.pc) {
    S.reset(48); const m = new Uint8Array(49152);
    if (f1 & 32) rle(d, 30, d.length, m); else m.set(d.subarray(30, 30 + 49152));
    S.ram[5].set(m.subarray(0, 16384)); S.ram[2].set(m.subarray(16384, 32768)); S.ram[0].set(m.subarray(32768));
  } else {
    const xl = w(d, 30), v3 = xl > 23, hw = d[34], is128 = v3 ? hw >= 4 : hw >= 3; s.pc = w(d, 32);
    S.reset(is128 ? 128 : 48);
    let o = 32 + xl;
    while (o + 3 <= d.length) {
      let len = w(d, o); const pg = d[o + 2]; o += 3; const raw = len === 0xffff; if (raw) len = 16384;
      const bank = is128 ? pg - 3 : { 8: 5, 4: 2, 5: 0 }[pg];
      if (bank >= 0 && bank < 8) { if (raw) S.ram[bank].set(d.subarray(o, o + len)); else rle(d, o, Math.min(d.length, o + len), S.ram[bank]); }
      o += len;
    }
    if (is128) { S.page(d[35]); for (let i = 0; i < 16; i++) { S.ay.select(i); S.ay.write(d[39 + i]); } S.ay.select(d[38]); }
  }
  S.border = (f1 >> 1) & 7; S.cpu.setState(s);
}

// ---- Cinta: lista de bloques -> pulsos ----
const STD = { pilot: 2168, s1: 667, s2: 735, zero: 855, one: 1710, bits: 8 };
const stdBlock = (data, pause) => ({ k: 'data', std: true, ...STD, n: data[0] < 128 ? 8063 : 3223, data, pause });
function parseTAP(d) {
  const b = []; let o = 0;
  while (o + 2 <= d.length) { const n = w(d, o); o += 2; if (n) b.push(stdBlock(d.subarray(o, o + n), 1000)); o += n; }
  return b;
}
function parseTZX(d) {
  const b = []; let o = 10; const w3 = o => w(d, o) | (d[o + 2] << 16), w4 = o => (w3(o) | (d[o + 3] << 24)) >>> 0; let n;
  const idx = [];   // nº de bloque TZX -> posición en la lista
  while (o < d.length) {
    idx.push(b.length); const id = d[o++];
    switch (id) {
      case 0x10: n = w(d, o + 2); b.push(stdBlock(d.subarray(o + 4, o + 4 + n), w(d, o))); o += 4 + n; break;
      case 0x11: n = w3(o + 15); b.push({ k: 'data', pilot: w(d, o), s1: w(d, o + 2), s2: w(d, o + 4), zero: w(d, o + 6), one: w(d, o + 8), n: w(d, o + 10), bits: d[o + 12], pause: w(d, o + 13), data: d.subarray(o + 18, o + 18 + n) }); o += 18 + n; break;
      case 0x12: b.push({ k: 'tone', len: w(d, o), n: w(d, o + 2) }); o += 4; break;
      case 0x13: { n = d[o]; const p = []; for (let i = 0; i < n; i++) p.push(w(d, o + 1 + i * 2)); b.push({ k: 'pulses', p }); o += 1 + n * 2; break; }
      case 0x14: n = w3(o + 7); b.push({ k: 'data', zero: w(d, o), one: w(d, o + 2), bits: d[o + 4], pause: w(d, o + 5), n: 0, data: d.subarray(o + 10, o + 10 + n) }); o += 10 + n; break;
      case 0x15: n = w3(o + 5); b.push({ k: 'direct', len: w(d, o), pause: w(d, o + 2), bits: d[o + 4], data: d.subarray(o + 8, o + 8 + n) }); o += 8 + n; break;
      case 0x19: {
        const size = w4(o); let q = o + 4; const pause = w(d, q), totp = w4(q + 2), npp = d[q + 6], asp = d[q + 7] || 256, totd = w4(q + 8), npd = d[q + 12], asd = d[q + 13] || 256; q += 14;
        const sym = (cnt, np) => { const a = []; for (let i = 0; i < cnt; i++) { const s = { f: d[q++] & 3, p: [] }; for (let j = 0; j < np; j++) { const v = w(d, q); q += 2; if (v) s.p.push(v); } a.push(s); } return a; };
        const g = { k: 'gen', pause, pilot: [], totd };
        if (totp) { const sp = sym(asp, npp); for (let i = 0; i < totp; i++) { g.pilot.push([sp[d[q]], w(d, q + 1)]); q += 3; } }
        if (totd) { g.sym = sym(asd, npd); g.nb = Math.ceil(Math.log2(asd)); g.data = d.subarray(q, o + 4 + size); }
        b.push(g); o += 4 + size; break;
      }
      case 0x20: n = w(d, o); b.push(n ? { k: 'pause', pause: n } : { k: 'stop' }); o += 2; break;
      case 0x21: case 0x30: o += 1 + d[o]; break;
      case 0x22: case 0x25: if (id === 0x25) b.push({ k: 'endloop' }); break;
      case 0x23: { const j = w(d, o) << 16 >> 16; o += 2; b.push({ k: 'jump', rel: idx.length - 1 + (j || 1) }); break; }
      case 0x26: o += 2 + w(d, o) * 2; break;
      case 0x27: break;
      case 0x28: o += 2 + w(d, o); break;
      case 0x24: b.push({ k: 'loop', n: w(d, o) }); o += 2; break;
      case 0x2a: b.push({ k: 'stop48' }); o += 4; break;
      case 0x2b: b.push({ k: 'level', v: d[o + 4] }); o += 5; break;
      case 0x31: o += 2 + d[o + 1]; break;
      case 0x32: o += 2 + w(d, o); break;
      case 0x33: o += 1 + d[o] * 3; break;
      case 0x35: o += 20 + w4(o + 16); break;
      case 0x5a: o += 9; break;
      default: throw new Error('Bloque TZX no soportado: 0x' + id.toString(16));
    }
  }
  for (const x of b) if (x.k === 'jump') x.to = x.rel >= 0 && x.rel < idx.length ? idx[x.rel] : b.length;
  return b;
}
function createTape(blocks, isMode48) {
  const T = { blocks, pos: 0, playing: false, used: false }; let lvl = 0, next = 0, gen = null, started = false;
  const ms = 3500;
  function* pulses() { // cada yield = duración; el nivel cambia antes de cada pulso. {l,t} fija nivel
    const loops = [];
    while (T.pos < blocks.length) {
      const b = blocks[T.pos];
      switch (b.k) {
        case 'data': {
          for (let i = 0; i < (b.n || 0); i++) yield b.pilot;
          if (b.n) { yield b.s1; yield b.s2; }
          for (let i = 0; i < b.data.length; i++) {
            const nb = i === b.data.length - 1 ? b.bits : 8;
            for (let j = 0; j < nb; j++) { const l = b.data[i] & (128 >> j) ? b.one : b.zero; yield l; yield l; }
          }
          break;
        }
        case 'tone': for (let i = 0; i < b.n; i++) yield b.len; break;
        case 'pulses': for (const p of b.p) yield p; break;
        case 'direct': for (let i = 0; i < b.data.length; i++) { const nb = i === b.data.length - 1 ? b.bits : 8; for (let j = 0; j < nb; j++) yield { l: b.data[i] >> (7 - j) & 1, t: b.len }; } break;
        case 'gen': {
          const symb = function* (s) { for (let i = 0; i < s.p.length; i++) yield i || s.f === 0 ? s.p[i] : { l: s.f === 1 ? lvl : s.f - 2, t: s.p[i] }; };
          for (const [s, n] of b.pilot) for (let i = 0; i < n; i++) yield* symb(s);
          for (let i = 0; i < b.totd; i++) { let v = 0; for (let j = 0; j < b.nb; j++) { const k = i * b.nb + j; v = v << 1 | (b.data[k >> 3] >> (7 - (k & 7)) & 1); } yield* symb(b.sym[v]); }
          break;
        }
        case 'jump': if (b.to <= T.pos) yield ms; T.pos = b.to; continue;
        case 'loop': loops.push([T.pos, b.n]); break;
        case 'endloop': { const l = loops[loops.length - 1]; if (l && --l[1] > 0) T.pos = l[0]; else loops.pop(); break; }
        case 'level': lvl = b.v ? 0 : 1; break;
        case 'stop48': if (!isMode48()) break; // fallthrough
        case 'stop': T.pos++; T.playing = false; yield { l: 0, t: ms }; continue;
      }
      if (b.pause) { T.inPause = true; yield ms; yield { l: 0, t: b.pause * ms }; T.inPause = false; }
      T.pos++;
    }
    yield ms; yield ms; // flanco final: cierra el último pulso si el bloque no lleva pausa
    T.playing = false;
  }
  T.play = () => { if (T.pos < blocks.length) { gen = pulses(); started = false; T.inPause = false; T.playing = true; } };
  T.nextEdge = () => next;
  T.stop = () => { T.playing = false; };
  T.rewind = () => { T.pos = 0; T.playing = false; T.used = false; };
  T.level = t => {
    if (!started) { next = t; started = true; }
    while (next <= t && T.playing) {
      const g = gen.next(); if (g.done) break;
      if (typeof g.value === 'number') { lvl ^= 1; next += g.value; } else { lvl = g.value.l; next += g.value.t; }
    }
    return lvl;
  };
  const skip = () => {
    for (let n = 0; n < 1000 && T.pos < blocks.length; n++) {
      const b = blocks[T.pos]; if (b.k === 'jump') T.pos = b.to; else if (['stop', 'stop48', 'pause', 'level'].includes(b.k)) T.pos++; else return;
    }
  };
  T.canTrap = () => { if (T.playing) return false; skip(); const b = blocks[T.pos]; return !!(b && b.std); };
  T.takeBlock = () => { T.used = true; return blocks[T.pos++].data; };
  return T;
}

async function unzip(d) {
  const dv = new DataView(d.buffer, d.byteOffset, d.length); let e = d.length - 22; const out = [];
  while (e >= 0 && dv.getUint32(e, true) !== 0x06054b50) e--;
  if (e < 0) throw new Error('ZIP no válido');
  let o = dv.getUint32(e + 16, true); const n = dv.getUint16(e + 10, true);
  for (let i = 0; i < n; i++) {
    const m = dv.getUint16(o + 10, true), cs = dv.getUint32(o + 20, true), nl = dv.getUint16(o + 28, true), xl = dv.getUint16(o + 30, true), cl = dv.getUint16(o + 32, true), lo = dv.getUint32(o + 42, true);
    const name = new TextDecoder().decode(d.subarray(o + 46, o + 46 + nl));
    const st = lo + 30 + dv.getUint16(lo + 26, true) + dv.getUint16(lo + 28, true), raw = d.subarray(st, st + cs);
    if (/\.(sna|z80|tap|tzx)$/i.test(name)) {
      const data = m === 0 ? raw.slice() : new Uint8Array(await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('deflate-raw'))).arrayBuffer());
      out.push({ name, data });
    }
    o += 46 + nl + xl + cl;
  }
  return out;
}
root.ZXFormats = { loadSNA, loadZ80, parseTAP, parseTZX, createTape, unzip };
})(typeof window !== 'undefined' ? window : globalThis);
