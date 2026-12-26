/* Z80: núcleo de CPU. Genérico: la memoria se ve a través de 4 páginas de 16K.
 * Verificado con SingleStepTests/z80 (registros, flags y T-states). */
(function (root) {
'use strict';
const CF = 1, NF = 2, PF = 4, XF = 8, HF = 16, YF = 32, ZF = 64, SF = 128;
const SZ = new Uint8Array(256), SZP = new Uint8Array(256);
for (let i = 0; i < 256; i++) {
  let p = i; p ^= p >> 4; p ^= p >> 2; p ^= p >> 1;
  SZ[i] = (i & (SF | YF | XF)) | (i ? 0 : ZF);
  SZP[i] = SZ[i] | ((p & 1) ? 0 : PF);
}

/* bus: { rp[4], wp[4] : Uint8Array de 16K (wp null = ROM), cont[4] : bool,
 *        delay : Uint8Array | null (contención por T-state),
 *        watch[4] : 0/1 avisar antes de escribir, onWrite(offset, valor, pagina),
 *        in(puerto) , out(puerto, valor) } */
function createZ80(bus) {
  const r = new Uint8Array(8);          // B C D E - - F A
  const X = new Uint8Array(6);          // H L IXH IXL IYH IYL
  const alt = new Uint8Array(8);        // B' C' D' E' H' L' F' A'
  let m = 0;                            // 0 = HL, 2 = IX, 4 = IY
  let pc = 0, sp = 0xffff, I = 0, R = 0, wz = 0, q = 0, lastq = 0;
  let iff1 = 0, iff2 = 0, im = 0, halted = 0, eiPending = 0;
  const rp = bus.rp, wp = bus.wp, cont = bus.cont, watch = bus.watch;
  const cpu = {}; let T = 0;                // T = T-states transcurridos en el frame

  // Rastreo de origen (opcional): bus.tag guarda, por cada byte de RAM, de qué dirección física
  // salió su contenido y en qué frame. Los datos que llevan tiempo quietos son su propio origen,
  // así que un gráfico se reconoce aunque pase por búferes intermedios.
  // Además se sigue el origen registro a registro: muchos juegos leen varios bytes (POP) y los
  // escriben después, o combinan pantalla, máscara y gráfico en A antes de guardar.
  const rs = new Int32Array(8), xs = new Int32Array(6), as = new Int32Array(8); // orígenes de r, X y alternativos
  let a2 = 0, a0 = 0, ws = -2, src1 = 0; // a2: operando anterior de A; ws: origen de la próxima escritura (-1 = conserva el que hay)
  const pa = a => base[a >> 14] + (a & 0x3fff);
  const gs = i => i === 4 ? xs[m] : i === 5 ? xs[m + 1] : rs[i], ss = (i, v) => { if (i === 4) xs[m] = v; else if (i === 5) xs[m + 1] = v; else rs[i] = v; };
  const gsr = i => i === 4 ? xs[0] : i === 5 ? xs[1] : rs[i], ssr = (i, v) => { if (i === 4) xs[0] = v; else if (i === 5) xs[1] = v; else rs[i] = v; };
  const base = bus.base || [0, 0, 0, 0];
  function rd(a) {
    if (bus.tag) src1 = base[a >> 14] + (a & 0x3fff);
    return rd0(a);
  }
  function rd0(a) {
    const p = a >> 14;
    if (cont[p] && T < bus.delay.length) T += bus.delay[T];
    T += 3;
    return rp[p][a & 0x3fff];
  }
  function wr(a, v) {
    const p = a >> 14;
    if (cont[p] && T < bus.delay.length) T += bus.delay[T];
    T += 3;
    const w = wp[p];
    if (w) {
      if (watch[p]) bus.onWrite(a & 0x3fff, v, p);
      w[a & 0x3fff] = v;
      if (bus.tag && ws !== -1) {
        const d = base[p] + (a & 0x3fff); let q = ws >= 0 ? ws : src1; if (bus.mN && (ws < 0 || ws === rs[7])) { bus.mN[pc]++; if (q === d || a2 === d || a0 === d) bus.mM[pc]++; } if (q === d) q = a2; const g = bus.tag[q];
        // copia de un dato reciente (búfer): hereda gráfico y rutina que lo dibujó; si no, lo dibuja ésta
        if (g && ((bus.now - (g >>> 18)) & 16383) < 100) { bus.tag[d] = (g & 0x3ffff) | (bus.now << 18); bus.tagPc[d] = bus.tagPc[q]; }
        else { bus.tag[d] = q | (bus.now << 18); bus.tagPc[d] = pc; }
      }
    }
    ws = -2;
  }
  function fetch() {
    const p = pc >> 14;
    if (cont[p] && T < bus.delay.length) T += bus.delay[T];
    T += 4;
    const v = rp[p][pc & 0x3fff];
    pc = (pc + 1) & 0xffff;
    R = (R & 0x80) | ((R + 1) & 0x7f);
    return v;
  }
  function imm() { const v = rd0(pc); pc = (pc + 1) & 0xffff; return v; }
  function imm16() { const l = imm(); return l | (imm() << 8); }
  function inp(p) { const v = bus.in(p); T += 4; return v & 255; }
  function outp(p, v) { bus.out(p, v); T += 4; }
  function setF(v) { r[6] = v; q = v & 255; }

  const HLreal = () => (X[0] << 8) | X[1];
  const HLm = () => (X[m] << 8) | X[m + 1];
  const setHLm = v => { X[m] = v >> 8; X[m + 1] = v; };
  const BC = () => (r[0] << 8) | r[1], DE = () => (r[2] << 8) | r[3];
  function get16(p) { return p === 0 ? BC() : p === 1 ? DE() : p === 2 ? HLm() : sp; }
  function set16(p, v) {
    if (p === 3) sp = v & 0xffff;
    else if (p === 2) setHLm(v);
    else { r[p * 2] = v >> 8; r[p * 2 + 1] = v; }
  }
  // dirección (HL) o (IX+d)
  function ea(extra) {
    if (!m) return HLreal();
    const d = imm() << 24 >> 24;
    T += extra;
    return wz = (HLm() + d) & 0xffff;
  }
  const g8 = i => i === 4 ? X[m] : i === 5 ? X[m + 1] : r[i];
  const s8 = (i, v) => { if (i === 4) X[m] = v; else if (i === 5) X[m + 1] = v; else r[i] = v; };
  // registros sin sustituir por IX
  const g8r = i => i === 4 ? X[0] : i === 5 ? X[1] : r[i];
  const s8r = (i, v) => { if (i === 4) X[0] = v; else if (i === 5) X[1] = v; else r[i] = v; };

  function push(v, h, l) { sp = (sp - 1) & 0xffff; if (h !== undefined) ws = h; wr(sp, v >> 8); sp = (sp - 1) & 0xffff; if (l !== undefined) ws = l; wr(sp, v & 255); }
  const ps = p => p === 0 ? 0 : p === 1 ? 2 : 4; // índice del registro alto de cada par
  const popS = p => { if (p < 3) { ss(ps(p) + 1, pa((sp - 2) & 0xffff)); ss(ps(p), pa((sp - 1) & 0xffff)); } else rs[7] = pa((sp - 1) & 0xffff); };
  function pop() { const l = rd(sp); sp = (sp + 1) & 0xffff; const h = rd(sp); sp = (sp + 1) & 0xffff; return l | (h << 8); }

  function popPC() { const l = rd0(sp); sp = (sp + 1) & 0xffff; const h = rd0(sp); sp = (sp + 1) & 0xffff; return l | (h << 8); }
  function pushPC(v) { const t = bus.tag; bus.tag = null; push(v); bus.tag = t; }

  function alu(op, v) {
    const a = r[7]; let x;
    switch (op) {
      case 0: case 1:
        x = a + v + (op === 1 ? r[6] & CF : 0);
        setF(SZ[x & 255] | (x >> 8) | ((a ^ v ^ x) & HF) | (((a ^ ~v) & (a ^ x) & 0x80) >> 5));
        r[7] = x; break;
      case 2: case 3: case 7:
        x = a - v - (op === 3 ? r[6] & CF : 0);
        {
          let f = NF | ((x >> 8) & CF) | ((a ^ v ^ x) & HF) | (((a ^ v) & (a ^ x) & 0x80) >> 5);
          if (op === 7) f |= (SZ[x & 255] & ~(XF | YF)) | (v & (XF | YF));
          else { f |= SZ[x & 255]; r[7] = x; }
          setF(f);
        }
        break;
      case 4: r[7] = a & v; setF(SZP[r[7]] | HF); break;
      case 5: r[7] = a ^ v; setF(SZP[r[7]]); break;
      case 6: r[7] = a | v; setF(SZP[r[7]]); break;
    }
  }
  function inc8(v) { v = (v + 1) & 255; setF((r[6] & CF) | SZ[v] | ((v & 15) ? 0 : HF) | (v === 0x80 ? PF : 0)); return v; }
  function dec8(v) { v = (v - 1) & 255; setF((r[6] & CF) | NF | SZ[v] | ((v & 15) === 15 ? HF : 0) | (v === 0x7f ? PF : 0)); return v; }
  function rot(op, v) {
    let c, x;
    switch (op) {
      case 0: c = v >> 7; x = (v << 1) | c; break;
      case 1: c = v & 1; x = (v >> 1) | (c << 7); break;
      case 2: c = v >> 7; x = (v << 1) | (r[6] & CF); break;
      case 3: c = v & 1; x = (v >> 1) | ((r[6] & CF) << 7); break;
      case 4: c = v >> 7; x = v << 1; break;
      case 5: c = v & 1; x = (v >> 1) | (v & 0x80); break;
      case 6: c = v >> 7; x = (v << 1) | 1; break;
      default: c = v & 1; x = v >> 1;
    }
    x &= 255; setF(SZP[x] | c); return x;
  }
  function cond(y) {
    const f = r[6];
    switch (y) {
      case 0: return !(f & ZF); case 1: return f & ZF; case 2: return !(f & CF); case 3: return f & CF;
      case 4: return !(f & PF); case 5: return f & PF; case 6: return !(f & SF); default: return f & SF;
    }
  }
  function jr(d) { T += 5; pc = (pc + (d << 24 >> 24)) & 0xffff; wz = pc; }

  function execCB() {
    let a = 0, op;
    if (m) {
      const d = imm() << 24 >> 24;
      a = wz = (HLm() + d) & 0xffff;
      op = imm(); T += 2;
    } else op = fetch();
    const x = op >> 6, y = (op >> 3) & 7, z = op & 7, mem = m || z === 6;
    let v;
    if (mem) { if (!m) a = HLreal(); v = rd(a); T += 1; } else v = g8r(z);
    if (x === 1) {
      const b = v & (1 << y);
      const xy = mem ? wz >> 8 : v;
      setF((r[6] & CF) | HF | (b ? 0 : ZF | PF) | (b & SF) | (xy & (XF | YF)));
      return;
    }
    v = x === 0 ? rot(y, v) : x === 2 ? v & ~(1 << y) : v | (1 << y);
    if (mem) { ws = -1; wr(a, v); if (m && z !== 6) s8r(z, v); } else s8r(z, v);
  }

  function blockIOFlags(v, k, rep) {
    const b = r[0];
    let f = (SZ[b] & ~0) | ((v & 0x80) ? NF : 0) | (k > 255 ? HF | CF : 0) | (SZP[(k & 7) ^ b] & PF);
    if (rep) {
      f = (f & ~(XF | YF)) | ((pc >> 8) & (XF | YF));
      if (f & CF) {
        f &= ~HF;
        if (v & 0x80) { f ^= (SZP[(b - 1) & 7] ^ PF) & PF; if ((b & 15) === 0) f |= HF; }
        else { f ^= (SZP[(b + 1) & 7] ^ PF) & PF; if ((b & 15) === 15) f |= HF; }
      } else f ^= (SZP[b & 7] ^ PF) & PF;
    }
    setF(f);
  }

  function execED() {
    const op = fetch(), x = op >> 6, y = (op >> 3) & 7, z = op & 7;
    let v, a, h;
    m = 0;
    if (x === 1) switch (z) {
      case 0: wz = (BC() + 1) & 0xffff; v = inp(BC()); if (y !== 6) s8r(y, v); setF((r[6] & CF) | SZP[v]); return;
      case 1: outp(BC(), y === 6 ? 0 : g8r(y)); wz = (BC() + 1) & 0xffff; return;
      case 2: {
        h = HLreal(); v = get16(y >> 1); T += 7; wz = (h + 1) & 0xffff;
        const c = r[6] & CF;
        if (y & 1) {
          a = h + v + c;
          setF(((a >> 16) & CF) | (((h ^ v ^ a) >> 8) & HF) | (((h ^ ~v) & (h ^ a) & 0x8000) >> 13) |
            ((a >> 8) & (SF | XF | YF)) | ((a & 0xffff) ? 0 : ZF));
        } else {
          a = h - v - c;
          setF(NF | ((a >> 16) & CF) | (((h ^ v ^ a) >> 8) & HF) | (((h ^ v) & (h ^ a) & 0x8000) >> 13) |
            ((a >> 8) & (SF | XF | YF)) | ((a & 0xffff) ? 0 : ZF));
        }
        setHLm(a & 0xffff); return;
      }
      case 3:
        a = imm16(); wz = (a + 1) & 0xffff;
        if (y & 1) { v = rd(a); v |= rd(wz) << 8; set16(y >> 1, v); if (y < 6) { ss(ps(y >> 1) + 1, pa(a)); ss(ps(y >> 1), pa(wz)); } }
        else { v = get16(y >> 1); if (y < 6) ws = gs(ps(y >> 1) + 1); wr(a, v & 255); if (y < 6) ws = gs(ps(y >> 1)); wr(wz, v >> 8); }
        return;
      case 4: v = r[7]; r[7] = 0; alu(2, v); return;
      case 5: pc = wz = popPC(); iff1 = iff2; return;
      case 6: im = [0, 0, 1, 2][y & 3]; return;
      case 7:
        switch (y) {
          case 0: T++; I = r[7]; return;
          case 1: T++; R = r[7]; return;
          case 2: case 3: T++; r[7] = y === 2 ? I : R; setF((r[6] & CF) | SZ[r[7]] | (iff2 ? PF : 0)); return;
          case 4: case 5:
            a = HLreal(); v = rd(a); T += 4; h = r[7];
            if (y === 4) { wr(a, ((h & 15) << 4) | (v >> 4)); r[7] = (h & 0xf0) | (v & 15); }
            else { wr(a, ((v & 15) << 4) | (h & 15)); r[7] = (h & 0xf0) | (v >> 4); }
            wz = (a + 1) & 0xffff; setF((r[6] & CF) | SZP[r[7]]); return;
        }
        return;
    }
    if (x === 2 && z < 4 && y > 3) {
      const d = (y & 1) ? -1 : 1, rep = y > 5; let hl = HLreal(), bc, again = false;
      switch (z) {
        case 0: {
          v = rd(hl); const de = DE(); wr(de, v); T += 2;
          bc = (BC() - 1) & 0xffff; set16(0, bc); set16(1, (de + d) & 0xffff); setHLm((hl + d) & 0xffff);
          again = rep && bc;
          v = (v + r[7]) & 255;
          let f = (r[6] & (SF | ZF | CF)) | (bc ? PF : 0) | (v & XF) | ((v << 4) & YF);
          if (again) { T += 5; pc = (pc - 2) & 0xffff; wz = (pc + 1) & 0xffff; f = (f & ~(XF | YF)) | ((pc >> 8) & (XF | YF)); }
          setF(f); return;
        }
        case 1: {
          v = rd(hl); T += 5; bc = (BC() - 1) & 0xffff; set16(0, bc); setHLm((hl + d) & 0xffff);
          const x2 = (r[7] - v) & 255, hf = (r[7] ^ v ^ x2) & HF, n = (x2 - (hf ? 1 : 0)) & 255;
          wz = (wz + d) & 0xffff;
          let f = (r[6] & CF) | NF | (SZ[x2] & (SF | ZF)) | hf | (bc ? PF : 0) | (n & XF) | ((n << 4) & YF);
          again = rep && bc && x2;
          if (again) { T += 5; pc = (pc - 2) & 0xffff; wz = (pc + 1) & 0xffff; f = (f & ~(XF | YF)) | ((pc >> 8) & (XF | YF)); }
          setF(f); return;
        }
        case 2:
          T++; bc = BC(); v = inp(bc); wz = (bc + d) & 0xffff; r[0]--; wr(hl, v); setHLm((hl + d) & 0xffff);
          h = v + ((r[1] + d) & 255); break;
        case 3:
          T++; v = rd(hl); r[0]--; bc = BC(); wz = (bc + d) & 0xffff; outp(bc, v); setHLm((hl + d) & 0xffff);
          h = v + X[1]; break;
      }
      again = rep && r[0];
      if (again) { T += 5; pc = (pc - 2) & 0xffff; wz = (pc + 1) & 0xffff; }
      blockIOFlags(v, h, again);
    }
  }

  function exec(op) {
    const y = (op >> 3) & 7, z = op & 7; let v, a;
    switch (op >> 6) {
      case 1:
        if (op === 0x76) { halted = 1; pc = (pc - 1) & 0xffff; return; }
        if (z === 6) { v = rd(ea(5)); s8r(y, v); ssr(y, src1); if (y === 7) a2 = 0; a0 = rs[7]; }
        else if (y === 6) { a = ea(5); ws = gsr(z); wr(a, g8r(z)); }
        else { s8(y, g8(z)); ss(y, gs(z)); }
        return;
      case 2: alu(y, z === 6 ? rd(ea(5)) : g8(z)); if (y !== 7) { const q = z === 6 ? src1 : gs(z); if (q !== rs[7]) { a2 = rs[7]; rs[7] = q; } } return;
      case 0:
        switch (z) {
          case 0:
            if (y === 0) return;
            if (y === 1) { v = r[6]; r[6] = alt[6]; alt[6] = v; v = r[7]; r[7] = alt[7]; alt[7] = v; v = rs[7]; rs[7] = as[7]; as[7] = v; return; }
            if (y === 2) { T++; v = imm(); if (--r[0], r[0]) jr(v); return; }
            v = imm(); if (y === 3 || cond(y - 4)) jr(v); return;
          case 1:
            if (y & 1) {
              const h = HLm(); v = get16(y >> 1); T += 7; wz = (h + 1) & 0xffff; a = h + v;
              setF((r[6] & (SF | ZF | PF)) | (a >> 16) | (((h ^ v ^ a) >> 8) & HF) | ((a >> 8) & (XF | YF)));
              setHLm(a & 0xffff);
            } else { v = imm16(); set16(y >> 1, v); if (y < 6) { ss(ps(y >> 1) + 1, pa((pc - 2) & 0xffff)); ss(ps(y >> 1), pa((pc - 1) & 0xffff)); } }
            return;
          case 2:
            switch (y) {
              case 0: a = BC(); ws = rs[7]; wr(a, r[7]); wz = ((a + 1) & 255) | (r[7] << 8); return;
              case 1: a = BC(); r[7] = rd(a); rs[7] = src1; a2 = 0; a0 = rs[7]; wz = (a + 1) & 0xffff; return;
              case 2: a = DE(); ws = rs[7]; wr(a, r[7]); wz = ((a + 1) & 255) | (r[7] << 8); return;
              case 3: a = DE(); r[7] = rd(a); rs[7] = src1; a2 = 0; a0 = rs[7]; wz = (a + 1) & 0xffff; return;
              case 4: a = imm16(); wz = (a + 1) & 0xffff; ws = xs[m + 1]; wr(a, X[m + 1]); ws = xs[m]; wr(wz, X[m]); return;
              case 5: a = imm16(); wz = (a + 1) & 0xffff; v = rd(a); v |= rd(wz) << 8; setHLm(v); xs[m + 1] = pa(a); xs[m] = pa(wz); return;
              case 6: a = imm16(); ws = rs[7]; wr(a, r[7]); wz = ((a + 1) & 255) | (r[7] << 8); return;
              default: a = imm16(); r[7] = rd(a); rs[7] = src1; a2 = 0; a0 = rs[7]; wz = (a + 1) & 0xffff; return;
            }
          case 3: T += 2; set16(y >> 1, (get16(y >> 1) + ((y & 1) ? -1 : 1)) & 0xffff); return;
          case 4: case 5:
            if (y === 6) { a = ea(5); v = rd(a); T++; ws = -1; wr(a, z === 4 ? inc8(v) : dec8(v)); }
            else s8(y, z === 4 ? inc8(g8(y)) : dec8(g8(y)));
            return;
          case 6:
            if (y === 6) {
              if (m) { a = ea(0); v = imm(); T += 2; } else { v = imm(); a = HLreal(); }
              ws = pa((pc - 1) & 0xffff); wr(a, v);
            } else { s8(y, imm()); ss(y, pa((pc - 1) & 0xffff)); if (y === 7) a2 = 0; a0 = rs[7]; }
            return;
          default: {
            const f = r[6]; a = r[7]; let c;
            switch (y) {
              case 0: r[7] = (a << 1) | (a >> 7); c = a >> 7; break;
              case 1: r[7] = (a >> 1) | (a << 7); c = a & 1; break;
              case 2: r[7] = (a << 1) | (f & CF); c = a >> 7; break;
              case 3: r[7] = (a >> 1) | ((f & CF) << 7); c = a & 1; break;
              case 4: {
                let d = 0; c = f & CF;
                if ((f & HF) || (a & 15) > 9) d = 6;
                if (c || a > 0x99) { d |= 0x60; c = 1; }
                v = (f & NF) ? a - d : a + d;
                r[7] = v; setF(SZP[v & 255] | c | (f & NF) | ((a ^ v) & HF)); return;
              }
              case 5: r[7] = ~a; setF((f & (SF | ZF | PF | CF)) | HF | NF | (r[7] & (XF | YF))); return;
              case 6: setF((f & (SF | ZF | PF)) | CF | (((lastq ^ f) | a) & (XF | YF))); return;
              default: setF((f & (SF | ZF | PF)) | ((f & CF) ? HF : CF) | (((lastq ^ f) | a) & (XF | YF))); return;
            }
            setF((f & (SF | ZF | PF)) | c | (r[7] & (XF | YF))); return;
          }
        }
      default:
        switch (z) {
          case 0: T++; if (cond(y)) pc = wz = popPC(); return;
          case 1:
            if (!(y & 1)) { v = pop(); popS(y >> 1); if (y === 6) { r[7] = v >> 8; r[6] = v; } else set16(y >> 1, v); return; }
            switch (y >> 1) {
              case 0: pc = wz = popPC(); return;
              case 1:
                for (let i = 0; i < 4; i++) { v = r[i]; r[i] = alt[i]; alt[i] = v; v = rs[i]; rs[i] = as[i]; as[i] = v; }
                v = xs[0]; xs[0] = as[4]; as[4] = v; v = xs[1]; xs[1] = as[5]; as[5] = v;
                v = X[0]; X[0] = alt[4]; alt[4] = v; v = X[1]; X[1] = alt[5]; alt[5] = v; return;
              case 2: pc = HLm(); return;
              default: T += 2; sp = HLm(); return;
            }
          case 2: a = wz = imm16(); if (cond(y)) pc = a; return;
          case 3:
            switch (y) {
              case 0: pc = wz = imm16(); return;
              case 1: execCB(); return;
              case 2: v = imm(); outp((r[7] << 8) | v, r[7]); wz = ((v + 1) & 255) | (r[7] << 8); return;
              case 3: a = (r[7] << 8) | imm(); r[7] = inp(a); wz = (a + 1) & 0xffff; return;
              case 4: {
                v = rd(sp); v |= rd((sp + 1) & 0xffff) << 8; T++;
                a = HLm(); wr((sp + 1) & 0xffff, a >> 8); wr(sp, a & 255); T += 2; setHLm(v); wz = v; return;
              }
              case 5: v = X[0]; X[0] = r[2]; r[2] = v; v = X[1]; X[1] = r[3]; r[3] = v; v = xs[0]; xs[0] = rs[2]; rs[2] = v; v = xs[1]; xs[1] = rs[3]; rs[3] = v; return;
              case 6: iff1 = iff2 = 0; return;
              default: iff1 = iff2 = 1; eiPending = 1; return;
            }
          case 4: a = wz = imm16(); if (cond(y)) { T++; pushPC(pc); pc = a; } return;
          case 5:
            if (!(y & 1)) { T++; if (y === 6) push((r[7] << 8) | r[6], rs[7], rs[7]); else push(get16(y >> 1), gs(ps(y >> 1)), gs(ps(y >> 1) + 1)); return; }
            if (y === 1) { a = wz = imm16(); T++; pushPC(pc); pc = a; return; }
            if (y === 5) { execED(); return; }
            return; // DD/FD se tratan en step()
          case 6: alu(y, imm()); return;
          default: T++; pushPC(pc); pc = wz = y << 3; return;
        }
    }
  }

  cpu.step = function () {
    lastq = q; q = 0; eiPending = 0; m = 0;
    if (halted) { // repite NOP sin avanzar
      const p = pc >> 14;
      if (cont[p] && T < bus.delay.length) T += bus.delay[T];
      T += 4; R = (R & 0x80) | ((R + 1) & 0x7f); return;
    }
    let op = fetch();
    while (op === 0xdd || op === 0xfd) { m = op === 0xdd ? 2 : 4; lastq = 0; op = fetch(); }
    exec(op);
  };
  cpu.interrupt = function () {
    if (!iff1 || eiPending) return false;
    if (halted) { halted = 0; pc = (pc + 1) & 0xffff; }
    iff1 = iff2 = 0; R = (R & 0x80) | ((R + 1) & 0x7f); q = 0;
    T += 7; pushPC(pc);
    if (im === 2) { const a = (I << 8) | 255; const l = rd0(a); pc = l | (rd0((a + 1) & 0xffff) << 8); }
    else pc = 0x38;
    wz = pc; return true;
  };
  cpu.reset = function () {
    r.fill(255); X.fill(0); alt.fill(0); pc = 0; sp = 0xffff; I = R = wz = q = 0; iff1 = iff2 = im = halted = eiPending = 0; T = 0;
  };
  cpu.ret = function () { pc = popPC(); };
  // Carga rápida: los cargadores de cinta esperan cada pulso en un bucle que lee el puerto y
  // cuenta en un registro. Si dos lecturas seguidas sólo difieren en ese contador (+1 o -1) y
  // tardan siempre lo mismo, se saltan de golpe las vueltas que faltan hasta el siguiente pulso.
  // El resultado (contador, T-states y R) es idéntico al de ejecutarlas una a una.
  const L0 = new Uint8Array(6); let lPc = -1, lSp = 0, lT = 0, lLen = 0, lReg = -1, lR = 0;
  cpu.skipWait = function (edge, limit) { // T-state del próximo pulso y tope; devuelve vueltas saltadas
    let n = 0, reg = -1, d = 0, cnt = 0; const len = T - lT;
    if (pc === lPc && sp === lSp && len > 0 && len < 400) {
      for (let i = 0; i < 6; i++) { const v = i < 4 ? r[i] : X[i - 4]; if (v !== L0[i]) { cnt++; reg = i; d = (v - L0[i]) & 255; } }
      if (cnt === 1 && (d === 1 || d === 255) && len === lLen && reg === lReg) {
        const v = reg < 4 ? r[reg] : X[reg - 4], left = d === 1 ? 255 - v : v - 1;
        n = Math.min(Math.floor((edge - T) / len) - 1, Math.floor((limit - T) / len) - 1, left - 1);
        if (n > 0) {
          const w = v + (d === 1 ? n : -n); if (reg < 4) r[reg] = w; else X[reg - 4] = w;
          R = (R & 0x80) | ((R + n * ((R - lR) & 0x7f)) & 0x7f); T += n * len;
        } else n = 0;
      }
      lLen = len; lReg = cnt === 1 ? reg : -1;
    } else { lLen = 0; lReg = -1; }
    lPc = pc; lSp = sp; lT = T; lR = R; for (let i = 0; i < 6; i++) L0[i] = i < 4 ? r[i] : X[i - 4];
    return n;
  };
  cpu.newFrame = function (t) { lT -= t; };
  cpu.getState = () => ({
    a: r[7], f: r[6], b: r[0], c: r[1], d: r[2], e: r[3], h: X[0], l: X[1],
    ix: (X[2] << 8) | X[3], iy: (X[4] << 8) | X[5],
    af_: (alt[7] << 8) | alt[6], bc_: (alt[0] << 8) | alt[1], de_: (alt[2] << 8) | alt[3], hl_: (alt[4] << 8) | alt[5],
    pc, sp, i: I, r: R, wz, q, iff1, iff2, im, halted
  });
  cpu.setState = s => {
    const g = (k, d) => s[k] === undefined ? d : s[k];
    const o = cpu.getState(); const z = {}; for (const k in o) z[k] = g(k, o[k]);
    r[7] = z.a; r[6] = z.f; r[0] = z.b; r[1] = z.c; r[2] = z.d; r[3] = z.e; X[0] = z.h; X[1] = z.l;
    X[2] = z.ix >> 8; X[3] = z.ix; X[4] = z.iy >> 8; X[5] = z.iy;
    alt[7] = z.af_ >> 8; alt[6] = z.af_; alt[0] = z.bc_ >> 8; alt[1] = z.bc_; alt[2] = z.de_ >> 8; alt[3] = z.de_; alt[4] = z.hl_ >> 8; alt[5] = z.hl_;
    pc = z.pc; sp = z.sp; I = z.i; R = z.r; wz = z.wz; q = z.q; iff1 = z.iff1 ? 1 : 0; iff2 = z.iff2 ? 1 : 0; im = z.im; halted = z.halted ? 1 : 0;
  };
  Object.defineProperty(cpu, 'pc', { get: () => pc });
  Object.defineProperty(cpu, 't', { get: () => T, set: v => { T = v; } });
  // Ejecuta hasta el T-state end, o hasta llegar a la dirección bp
  const step = cpu.step;
  cpu.run = (end, bp) => { while (T < end) { step(); if (pc === bp) return true; } return false; };
  return cpu;
}
root.createZ80 = createZ80;
})(typeof window !== 'undefined' ? window : globalThis);
