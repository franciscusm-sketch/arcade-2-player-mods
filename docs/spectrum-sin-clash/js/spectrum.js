/* Máquina Spectrum 48K / 128K. Sin dependencias del navegador. */
(function (root) {
'use strict';
const COLS = 40, LINES = 240; // zona visible en celdas de 8x1: borde 4+32+4, 24+192+24

function createAY(clock, rate) {
  const reg = new Uint8Array(16); let sel = 0;
  const cnt = [0, 0, 0], out = [0, 0, 0]; let nc = 0, ns = 1, ec = 0, ep = 0, acc = 0, half = 0;
  const VOL = [0, .0137, .0205, .0291, .0423, .0618, .0847, .1369, .1691, .2647, .3527, .4499, .5704, .6873, .8482, 1];
  const ticks = clock / 8 / rate;
  let attack = 0, hold = false;
  function env() {
    if (hold) return attack ? 15 : 0;
    return attack ? ep : 15 - ep;
  }
  function envStep() {
    if (hold) return;
    if (++ep > 15) {
      ep = 0; const s = reg[13];
      if (!(s & 8)) { hold = true; attack = 0; }
      else { if (s & 2) attack ^= 1; if (s & 1) hold = true; }
    }
  }
  return {
    reg, reset() { reg.fill(0); reg[7] = 255; sel = 0; },
    select(v) { sel = v & 15; }, get sel() { return sel; }, read() { return reg[sel]; },
    write(v) { reg[sel] = v; if (sel === 13) { ep = 0; ec = 0; hold = false; attack = (v & 4) ? 1 : 0; } },
    sample() {
      acc += ticks; let sum = 0, n = 0;
      const np = (reg[6] & 31) || 1, epd = (reg[11] | (reg[12] << 8)) || 1, mix = reg[7];
      while (acc >= 1) {
        acc--; n++;
        for (let i = 0; i < 3; i++) {
          const p = (reg[i * 2] | ((reg[i * 2 + 1] & 15) << 8)) || 1;
          if (++cnt[i] >= p) { cnt[i] = 0; out[i] ^= 1; }
        }
        half ^= 1;
        if (half) {
          if (++nc >= np) { nc = 0; ns = (ns >> 1) | (((ns ^ (ns >> 3)) & 1) << 16); }
          if (++ec >= epd) { ec = 0; envStep(); }
        }
        for (let i = 0; i < 3; i++)
          if ((out[i] | (mix >> i)) & (ns | (mix >> (i + 3))) & 1) sum += VOL[(reg[8 + i] & 16) ? env() : reg[8 + i] & 15];
      }
      return n ? sum / n / 3 : 0;
    }
  };
}

function createSpectrum(roms, sampleRate) {
  const S = {
    model: 48, border: 7, frame: 0, keys: new Uint8Array(8).fill(0x1f), kempston: 0,
    // Captura de vídeo tal como la vería el haz: un byte de bitmap y uno de atributo por celda 8x1
    vbits: new Uint8Array(6144), vattr: new Uint8Array(6144), vborder: new Uint8Array(COLS * LINES),
    awriter: new Uint16Array(768),  // ídem para el atributo
    writer: new Uint16Array(768),   // PC de la última instrucción que escribió píxeles en cada celda
    written: new Uint8Array(768),   // celdas escritas por el Z80 en este frame
    capture: 'beam', tape: null, tapeTrap: true, audio: null, audioLen: 0, ulaReads: 0, turbo: false, tapeSound: true
  };
  const ram = []; for (let i = 0; i < 8; i++) ram.push(new Uint8Array(16384));
  S.ram = ram;
  const d48 = new Uint8Array(69888), d128 = new Uint8Array(70908);
  function table(t, first, line) {
    const pat = [6, 5, 4, 3, 2, 1, 0, 0];
    for (let y = 0; y < 192; y++) for (let x = 0; x < 128; x++) t[first + y * line + x] = pat[x & 7];
  }
  table(d48, 14335, 224); table(d128, 14361, 228);
  const bus = { rp: [], wp: [], cont: [0, 1, 0, 0], watch: [0, 1, 0, 0], delay: d48,
    base: [8 << 14, 5 << 14, 2 << 14, 0], tag: null, now: 0 };
  const tags = new Uint32Array(9 * 16384); bus.tagPc = new Uint16Array(9 * 16384); bus.mN = new Uint32Array(65536); bus.mM = new Uint32Array(65536);
  S.merge = p => bus.mN[p] > 200 ? bus.mM[p] / bus.mN[p] : -1; // parte de lo que escribe una rutina mezclándolo con lo que ya había (máscara, OR, XOR)
  S.drawer = new Uint16Array(6144); // rutina que dibujó cada byte de pantalla (a través de búferes)
  S.origin = new Uint32Array(6144); // dirección física de la que salió cada byte de pantalla
  S.phys = a => a < 0 ? 0 : a < 0x20000 ? ram[a >> 14][a & 0x3fff] : a < 0x24000 ? bus.rp[0][a & 0x3fff] : 0; // lee por dirección física
  S.phys.merge = S.merge;
  S.setTrace = on => { bus.tag = on ? tags : null; };
  function grabOrigin() {
    const b = screenBank << 14;
    for (let c = 0; c < 768; c++) if (S.written[c]) for (let l = 0; l < 8; l++) { const k = b + (((c >> 8) << 11) | (l << 8) | (c & 255)), j = (c >> 5) * 256 + l * 32 + (c & 31); S.origin[j] = tags[k] & 0x3ffff; S.drawer[j] = bus.tagPc[k]; }
  }
  let T = {}, port7ffd = 0, screenBank = 5, lastK = 0, earOut = 0, micOut = 0;
  const ay = createAY(1773400, sampleRate || 44100); S.ay = ay;
  S.rate = sampleRate || 44100;
  const audio = S.audio = new Float32Array(Math.ceil(S.rate / 25));
  let aPos = 0, aT = 0, aAcc = 0, aFrac = 0, tPerS = 0;

  bus.onWrite = function (o, v, p) {
    const bank = p === 1 ? 5 : p === 3 ? (port7ffd & 7) : 2;
    if (bank !== screenBank || o >= 6912) return;
    if (o < 6144) { const c = ((o >> 3) & 0x300) | (o & 0xff); S.written[c] = 1; S.writer[c] = S.cpu.pc; } else { S.written[o - 6144] = 1; S.awriter[o - 6144] = S.cpu.pc; }
    if ((p === 1 ? ram[5] : ram[bank])[o] !== v) beam(S.cpu.t);
  };
  function page(v) {
    if (v !== port7ffd && S.cpu) beam(S.cpu.t);
    port7ffd = v;
    bus.rp[0] = roms[S.model === 48 ? '48' : (v & 16) ? '128-1' : '128-0'];
    bus.wp[0] = null;
    bus.rp[1] = bus.wp[1] = ram[5]; bus.rp[2] = bus.wp[2] = ram[2]; bus.rp[3] = bus.wp[3] = ram[v & 7];
    screenBank = (v & 8) ? 7 : 5;
    bus.base[3] = (v & 7) << 14;
    bus.cont[3] = S.model === 128 && (v & 1) ? 1 : 0;
    bus.watch[3] = (v & 7) === screenBank ? 1 : 0; bus.watch[1] = screenBank === 5 ? 1 : 0;
  }
  S.page = page; Object.defineProperty(S, 'port7ffd', { get: () => port7ffd });

  // Copia a vbits/vattr/vborder lo que el haz ya ha pintado hasta el T-state t
  function beam(t) {
    const total = COLS * LINES; if (lastK >= total || S.turbo) return;
    const b = S.border, scr = ram[screenBank];
    while (lastK < total) {
      const line = (lastK / COLS) | 0, col = lastK - line * COLS;
      if (T.first + (line - 24) * T.line + (col - 4) * 4 > t) return;
      S.vborder[lastK] = b;
      const y = line - 24, x = col - 4;
      if (y >= 0 && y < 192 && x >= 0 && x < 32 && S.capture === 'beam') {
        const i = y * 32 + x;
        S.vbits[i] = scr[((y & 0xc0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | x];
        S.vattr[i] = scr[6144 + ((y >> 3) << 5) + x];
        if (bus.tag) { const k = (screenBank << 14) + (((y & 0xc0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | x); S.origin[i] = tags[k] & 0x3ffff; S.drawer[i] = bus.tagPc[k]; } // a la vez que la imagen
      }
      lastK++;
    }
  }
  // En turbo no se dibuja ni suena nada: esto recompone la imagen cuando hace falta mostrarla
  S.snapshotVideo = () => { grabAll(); S.vborder.fill(S.border); };
  function grabAll() {
    const scr = ram[screenBank];
    for (let y = 0; y < 192; y++) {
      const a = ((y & 0xc0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2), at = 6144 + ((y >> 3) << 5);
      for (let x = 0; x < 32; x++) { S.vbits[y * 32 + x] = scr[a + x]; S.vattr[y * 32 + x] = scr[at + x]; }
    }
  }
  function sound(t) {
    if (S.turbo) { aT = t; return; }
    const lvl = earOut * .5 + micOut * .08 + (S.tapeSound && S.earIn ? .1 : 0);
    while (aT < t) {
      const left = tPerS - aFrac, dt = Math.min(left, t - aT);
      aAcc += lvl * dt; aFrac += dt; aT += dt;
      if (aFrac >= tPerS - 1e-6) {
        if (aPos < audio.length) audio[aPos++] = aAcc / tPerS + (S.model === 128 ? ay.sample() * .7 : 0);
        aFrac = 0; aAcc = 0;
      }
    }
  }
  bus.in = function (p) {
    if (!(p & 1)) {
      let v = 0x1f; for (let i = 0; i < 8; i++) if (!(p & (0x100 << i))) v &= S.keys[i];
      let ear; S.ulaReads++;
      if (S.tape && S.tape.playing) {
        const f0 = S.frame * T.frame; let e = S.tape.level(f0 + S.cpu.t);
        if (S.turbo && e === S.earIn) S.ulaReads += S.cpu.skipWait(S.tape.nextEdge() - f0, T.frame);
        if (e !== S.earIn) { sound(S.cpu.t); S.earIn = e; }
        ear = e; S.lastTapeRead = S.frame;
      } else ear = earOut;
      return v | 0xa0 | (ear ? 0x40 : 0);
    }
    if ((p & 0x20) === 0) return S.kempston; // la interfaz real sólo mira ese bit: hay juegos que leen por 0xDF
    if (S.model === 128 && (p & 0xc002) === 0xc000) return ay.read();
    // bus flotante
    const k = S.cpu.t - T.first, y = Math.floor(k / T.line), c = k - y * T.line;
    if (k >= 0 && y < 192 && c < 128 && (c & 7) < 4) {
      const x = ((c >> 3) << 1) + ((c & 7) >> 1), scr = ram[screenBank];
      return (c & 1) ? scr[6144 + ((y >> 3) << 5) + x] : scr[((y & 0xc0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | x];
    }
    return 255;
  };
  bus.out = function (p, v) {
    if (!(p & 1)) {
      if ((v & 7) !== S.border) { beam(S.cpu.t); S.border = v & 7; }
      const e = (v >> 4) & 1, mi = (v >> 3) & 1;
      if (e !== earOut || mi !== micOut) { sound(S.cpu.t); earOut = e; micOut = mi; }
    }
    if (S.model === 128 && !(p & 2)) {
      if (!(p & 0x8000)) { if (!(port7ffd & 32)) page(v); }
      else if (p & 0x4000) ay.select(v);
      else { sound(S.cpu.t); ay.write(v); }
    }
  };
  const cpu = S.cpu = root.createZ80(bus);

  S.setModel = function (m) {
    S.model = m;
    T = m === 48 ? { frame: 69888, line: 224, first: 14336, hz: 3500000 } : { frame: 70908, line: 228, first: 14362, hz: 3546900 };
    bus.delay = m === 48 ? d48 : d128; tPerS = T.hz / S.rate; S.T = T; page(0);
  };
  S.reset = function (m) {
    S.writer.fill(0); S.awriter.fill(0); S.origin.fill(0); S.drawer.fill(0); tags.fill(0);
    port7ffd = 0; S.setModel(m || S.model); for (const b of ram) b.fill(0);
    cpu.reset(); ay.reset(); S.border = 7; earOut = micOut = 0; S.earIn = 0; S.kempston = 0; S.keys.fill(0x1f); lastK = 0;
  };
  S.peek = a => bus.rp[a >> 14][a & 0x3fff];
  S.poke = (a, v) => { const w = bus.wp[a >> 14]; if (w) w[a & 0x3fff] = v; };

  let trapState = null;
  S.runFrame = function () {
    S.written.fill(0); lastK = 0; bus.now = S.frame & 16383; S.ulaReads = 0; aPos = 0;
    while (cpu.t < 32) if (cpu.interrupt()) break; else cpu.step();
    const end = T.frame;
    while (cpu.t < end) {
      if (cpu.run(end, S.tape && S.tapeTrap ? 0x056c : -1)) {   // dentro de LD-BYTES, tras guardar AF' y el borde
        const g = cpu.getState();
        const rom = bus.rp[0];
        if ((rom === roms['48'] || rom === roms['128-1']) && S.tape.canTrap()) {
          const af = g.af_; trapState = { flag: af >> 8, load: af & 1 }; doTrap();
        } else if ((rom === roms['48'] || rom === roms['128-1']) && !S.tape.playing) S.tape.play(); // bloque turbo: señal real
      }
    }
    beam(end + 10000); if (S.capture !== 'beam' && !S.turbo) grabAll();
    if (S.tape && S.tape.playing) S.tape.level(S.frame * T.frame + end); // la cinta avanza aunque nadie la lea
    if (bus.tag && S.capture !== 'beam') grabOrigin();
    sound(end); S.audioLen = aPos;
    cpu.newFrame(end); cpu.t -= end; aT -= end; S.frame++;
  };
  // Carga instantánea: sustituye a LD-BYTES de la ROM
  function doTrap() {
    const blk = S.tape.takeBlock(); const g = cpu.getState();
    let ix = g.ix, de = (g.d << 8) | g.e, ok = false, x = blk[0], p = 1;
    if (blk.length && blk[0] === trapState.flag) {
      while (de && p < blk.length) { const b = blk[p++]; x ^= b; if (trapState.load) S.poke(ix, b); ix = (ix + 1) & 0xffff; de--; }
      if (!de && p < blk.length) ok = (x ^ blk[p]) === 0;
    }
    // salida de LD-BYTES: la pila ya contiene SA/LD-RET, que restaura borde y EI
    cpu.setState({ ix, d: de >> 8, e: de & 255, a: ok ? 0 : 1, f: ok ? 1 : 0 });
    cpu.ret();
  }
  S.reset(48);
  return S;
}
root.createSpectrum = createSpectrum;
root.ZX_COLS = COLS; root.ZX_LINES = LINES;
})(typeof window !== 'undefined' ? window : globalThis);
