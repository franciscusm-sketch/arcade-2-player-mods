/* Panorámica del decorado (experimental): va cosiendo el mapa del juego, sin personajes, mientras se juega.
 * Sabe en cada momento qué trozo del mapa se está viendo, y por eso puede rellenar lo que tapan los sprites
 * y sustituir el paisaje por otro redibujado a más resolución. */
(function (root) {
'use strict';
const MW = 4096, MH = 1536; // tamaño máximo de un mapa, en píxeles
function createMap() {
  const PAL = root.ZXDeclash.PAL, K = root.ZXHD.K, M = { maps: [], cur: null };
  const L = new Uint8Array(6144), Kn = new Uint8Array(6144), sure = new Uint8Array(768), A = new Uint8Array(768), stat = new Float32Array(24);
  const pL = new Uint8Array(6144), pK = new Uint8Array(6144); // la capa del fotograma anterior
  const par = new Float32Array(24); // filas que van a otra velocidad (suelos, parallax): nunca casan del todo
  let moved = 0, skip = 0, lost = 0, still = 0, moves = 0, vx = 0, vy = 0, prevH = 0;
  const newMap = () => { // px: bit 7 = conocido, bit 6 = seguro, bits 4 = punto encendido, 0-3 color
    const m = { id: top = Math.max(top, ...M.maps.map(q => q.id)) + 1, w: 1024, h: 384, ox: 384, oy: 96, px: new Uint8Array(1024 * 384), cf: new Uint8Array(1024 * 384), patches: [], x0: 1e9, y0: 1e9, x1: 0, y1: 0, x: 0, y: 0, seen: 0 }; M.maps.push(m); if (M.maps.length > 60) M.maps.shift(); return m;
  };
  let top = 0; // un número no se reutiliza aunque su mapa se descarte: va en el nombre de los archivos
  M.reset = () => { top = 0; pairs.clear(); gone = 0; iso = false; isoN = 0; side.fill(0); cst.fill(0); sideN = soloN = goN = 0; hot.fill(0); solo = -1; big.fill(0); votes = fixN = 0; fix.fill(0); mvH = mvV = rA = rB = acc = 0; M.maps = []; M.cur = null; stat.fill(0); par.fill(0); lost = still = moves = tick = 0; };
  function grow(m) { // deja siempre una pantalla de margen a cada lado
    const X = m.x + m.ox, Y = m.y + m.oy, l = X < 64 ? 512 : 0, r = X + 320 > m.w ? 512 : 0, t = Y < 32 ? 192 : 0, b = Y + 224 > m.h ? 192 : 0; if (!(l | r | t | b)) return true;
    const w = m.w + l + r, h = m.h + t + b; if (w > MW || h > MH) return false; for (const f of ['px', 'cf']) { const p = new Uint8Array(w * h); for (let y = 0; y < m.h; y++) p.set(m[f].subarray(y * m.w, y * m.w + m.w), (y + t) * w + l); m[f] = p; }
    m.w = w; m.h = h; m.ox += l; m.oy += t; if (m.x1) { m.x0 += l; m.x1 += l; m.y0 += t; m.y1 += t; } return true;
  }
  // Línea vacía que no viene de ningún gráfico, en medio de una zona vacía
  function empty(S, j) { const v = S.vbits[j]; if ((v && v !== 255) || S.origin[j]) return false; for (let y = -4; y < 5; y += 2) for (let x = -1; x < 2; x++) { const q = j + y * 32 + x; if (q >= 0 && q < 6144 && S.vbits[q] !== v) return false; } return true; }
  // Lo que se ve ahora del decorado: puntos (L), cuáles son de fiar (Kn) y su color
  const spV = new Uint8Array(6144), spT = new Int32Array(6144).fill(-9999); let clock = 0; // último contenido de cada byte mientras era sprite
  const many = new Uint16Array(65536), big = new Uint8Array(65536);
  // Isométricos (Batman): la rutina que vuelca a los personajes dibuja también arcos, mesas y bloques. Si buena parte de lo que pinta lleva rato quieto, lo quieto es decorado
  const qV = new Uint8Array(6144), calm = new Uint8Array(6144); let iso = false, isoN = 0; const hue = new Uint16Array(8);
  function calmed(S, D) {
    let n = 0, q = 0, go = 0; const V = S.vbits; hue.fill(0);
    for (let j = 0; j < 6144; j++) { if (V[j] !== qV[j]) { qV[j] = V[j]; calm[j] = 0; } else if (calm[j] < 255) calm[j]++; if (V[j] && (S.vattr[j] & 7) !== (S.vattr[j] >> 3 & 7)) { n++; if (!big[S.drawer[j]] && (S.merge(S.drawer[j]) > .5 || D.spriteLine(S.drawer[j]))) { if (calm[j] > 60) { q++; hue[S.vattr[j] & 7]++; } else go++; } } }
    if (sideN) iso = false; else if (!iso && n > 600) { isoN = q > n * .4 && go > 50 && Math.max(...hue) > q * .7 ? isoN + 1 : Math.max(0, isoN - .5); /* y algo del tamaño de un personaje se mueve: no es un título */ if (isoN > 400 && mvH + mvV < 9) { iso = true; if (M.maps.reduce((t, m) => t + m.seen, 0) < 3500) { M.maps = M.maps.filter(m => m.patches.length); M.cur = back = null; lost = 6; } } } // lo cosido hasta ahora estaba a medias
  }
  function layer(S, D, HD) {
    calmed(S, D);
    clock++; if (moved) spT.fill(-9999);
    const inst = HD.inst(), own = HD.owner; sure.fill(1);
    for (let j = 0; j < 6144; j++) many[S.drawer[j]]++; for (let j = 0; j < 6144; j++) { const p = S.drawer[j]; if (many[p]) { big[p] = big[p] === 2 || (many[p] > (sideN ? 100 * side.reduce((n, q) => n + 1 - q, 0) : 5000) && S.merge(p) > .5) ? 2 : many[p] > 1800 && S.merge(p) >= 0 && S.merge(p) < .1 ? 1 : 0; // 2: vuelca la pantalla entera ya montada, no dice qué es sprite
      many[p] = 0; } } if (sideN) window_(S); // quien pinta media pantalla sin mezclar pinta decorado
    for (let j = 0; j < 6144; j++) {
      const c = (j >> 8) * 32 + (j & 31), a = S.vattr[j]; let k = 255;
      if ((a & 7) === (a >> 3 & 7)) { k = 0; sure[c] = 0; }
      else if (own[j] < 0 && !(D.paintsAttr() && D.typeKnown()) && empty(S, j)) k = 255; // cielo borrado por la rutina de los sprites: se ve que no hay nada
      else if (big[S.drawer[j]] < 2 && ((D.spriteLine(S.drawer[j]) && !big[S.drawer[j]]) || S.merge(S.drawer[j]) > .5)) { sure[c] = 0; const q = own[j] >= 0 ? inst[own[j]] : null; k = q && q.p.ok ? HD.clear(q, j) : 0; }
      if (iso && !sideN && !k && calm[j] > 60 && (a & 7) !== (a >> 3 & 7)) { k = 255; sure[c] = 0; }
      else if (k !== 255) { if (!sure[c]) { spV[j] = S.vbits[j]; spT[j] = clock; } } else if (big[S.drawer[j]] < 2 && clock - spT[j] < 400 && spV[j] === S.vbits[j]) { k = 0; sure[c] = 0; } // el sprite sigue ahí aunque la rutina ya no lo redibuje
      L[j] = S.vbits[j]; Kn[j] = side[j & 31] ? 0 : k;
    }
    for (let c = 0; c < 768; c++) A[c] = sure[c] ? S.vattr[(c >> 5) * 256 + 128 + (c & 31)] : D.paintsAttr() ? D.underAttr(c) : S.vattr[(c >> 5) * 256 + 128 + (c & 31)];
  }
  // Panel fijo a un lado (Terra Cresta): columnas con dibujo que no cambian mientras el resto de la pantalla se mueve
  const side = new Uint8Array(32), cst = new Float32Array(32), pV = new Uint8Array(6144), chg = new Uint8Array(32), ric = new Uint16Array(32); let sideN = 0, goN = 0; const hot = new Uint16Array(32);
  function sides(S) {
    const V = S.vbits; chg.fill(0); let all = 0, wide = 0;
    for (let j = 0; j < 6144; j++) if (V[j] !== pV[j]) { chg[j & 31]++; all++; }
    for (let c = 0; c < 32; c++) if (chg[c] > 7) wide++;
    let up = 0; if (all >= 100 && wide > 4 && wide < 30) for (const k of [32, 64, 96, 128, 192, 256, 512, 1]) for (const d of [k, -k]) { let ok = 0; for (let j = 0; j < 6144; j++) if (V[j] !== pV[j] && V[j] === pV[j + d]) ok++; up = Math.max(up, ok); }
    if (up <= all * .5 && all >= 100 && wide > 4 && wide < 30) for (const k of [1, 2, 4]) { // scroll fino en horizontal (Soldier of Fortune)
      let l = 0, r = 0; for (let j = 1; j < 6143; j++) if (V[j] !== pV[j]) { if (V[j] === ((pV[j] << k | pV[j + 1] >> (8 - k)) & 255)) l++; if (V[j] === ((pV[j] >> k | pV[j - 1] << (8 - k)) & 255)) r++; } up = Math.max(up, l, r);
    }
    let go = up > all * .5; if (go) { // lo que ha cambiado es la imagen anterior desplazada
      ric.fill(0); for (let j = 512; j < 6144; j++) if (V[j] && V[j] !== 255 && V[j] !== V[j - 256] && V[j] !== V[j - 512] && (S.vattr[j] & 7) !== (S.vattr[j] >> 3 & 7)) ric[j & 31]++; // sólo lo visible: Cobra guarda restos en columnas ocultas
      let l = 0, h = 31, t = 0, q = 0; while (chg[l] < 20 && l < 31) l++; while (chg[h] < 20 && h > 0) h--; for (let c = l; c <= h; c++) if (ric[c] > 7) { t++; if (chg[c] < 8) q++; }
      if (h - l < 7 || t < 5 || q > t * .15) go = false; // entre lo que se mueve hay dibujo quieto: son personajes, no scroll
      if (go) for (let c = 0; c < 32; c++) if (chg[c] > 19) { cst[c] = Math.max(-40, cst[c] - 4); if (hot[c] < 9999) hot[c]++; } else if (ric[c] > 7) cst[c] = Math.min(80, cst[c] + 1);
    }
    pV.set(V); if (!go || (!sideN && ++goN > 600)) return; // un panel de verdad se ve enseguida; después ya no se toca el mapa
    const edge = (c, d) => { let n = 0, r = 0, w = 0; for (; c >= 0 && c < 32 && cst[c] >= 0; c += d) { w++; if (cst[c] > (side[c] ? 0 : 50)) { n = w; r += ric[c]; } } return n > 2 && (side[d > 0 ? 0 : 31] || r > 99) ? n : 0; };
    const a = edge(0, 1), b = 32 - edge(31, -1); if (b - a < 12) return;
    if (!sideN) for (let c = 0; c < 32; c++) if ((c < a || c >= b) && hot[c] > 2 + goN * .02) return; // se movió con el resto: es decorado
    const n = a * 64 + 32 - b; if (n === sideN) return; const first = !sideN; sideN = n; for (let c = 0; c < 32; c++) side[c] = c < a || c >= b ? 1 : 0;
    if (first) { M.maps = M.maps.filter(m => m.patches.length); M.cur = back = null; lost = 6; stat.fill(0); par.fill(0); hud(); } // lo cosido hasta ahora llevaba el panel dentro
  }
  // Con panel lateral, la ventana de juego puede volcarse ya montada con una sola rutina que además borra lo de antes (Rambo): tampoco dice qué es sprite
  let solo = -1, soloN = 0;
  function window_(S) {
    let n = 0, p = -1, k = 0; for (let j = 0; j < 6144; j++) if (!side[j & 31] && S.vbits[j]) { n++; const q = S.drawer[j]; if (q === p) k++; else if (k) k--; else { p = q; k = 1; } }
    if (n < 200 || p < 0) return; k = 0; for (let j = 0; j < 6144; j++) if (!side[j & 31] && S.vbits[j] && S.drawer[j] === p) k++;
    if (k > n * .85 && S.merge(p) > .5) { soloN = solo === p ? soloN + 1 : 1; solo = p; if (soloN > 25) big[p] = 2; }
  }
  // Parte de lo visto que coincide con el mapa m puesto en (X, Y)
  function score(m, X, Y, step, col) {
    let n = 0, ok = 0, tex = 0;
    for (let y = 3; y < 192; y += step) {
      if (fix[y >> 3] || isPar(y >> 3)) continue; const my = Y + y + m.oy; if (my < 0 || my >= m.h) continue; const r = my * m.w;
      for (let x = (y / step | 0) % col; x < 32; x += col) {
        const j = y * 32 + x; if (Kn[j] !== 255) continue; const mx = X + x * 8 + m.ox; if (mx < 0 || mx + 8 > m.w) continue; const v = L[j];
        for (let b = 0; b < 8; b += 1) { const p = m.px[r + mx + b]; if (!(p & 128)) continue; const on = v >> (7 - b) & 1; if (!on && !(p & 16)) continue; tex++; if (!!(p & 16) === !!on) ok++; }
        n++;
      }
    }
    return tex < 40 ? [0, tex] : [ok / tex, tex];
  }
  // Qué parte de las filas con dibujo no se parece en nada. Un marcador grande e igual en todas las pantallas engaña a la cuenta global, a ésta no
  function badRows(m, X, Y) {
    if (mvH + mvV > 150) return 0; // sólo en juegos de pantalla fija; con scroll decide la cuenta global
    let bad = 0, all = 0; for (let R = 0; R < 24; R++) { if (fix[R] || isPar(R)) continue; let ok = 0, tex = 0; for (let y = R * 8 + 1; y < R * 8 + 8; y += 2) { const my = Y + y + m.oy; if (my < 0 || my >= m.h) continue; for (let x = 0; x < 32; x++) { const j = y * 32 + x; if (Kn[j] !== 255) continue; const o = my * m.w + X + x * 8 + m.ox, v = L[j]; for (let b = 0; b < 8; b++) { const p = m.px[o + b] || 0; if (!(p & 128)) continue; const on = v >> (7 - b) & 1, q = p >> 4 & 1; if (!on && !q) continue; tex++; if (on === q) ok++; } } } if (tex < 24) continue; all++; if (ok < tex * .5) bad++; }
    return all > 5 ? bad / all : 0;
  }
  // Puntos encendidos que se ven, contados igual que en score: sirve para exigir que el mapa explique casi todo
  function visible(step, col) { let n = 0; for (let y = 3; y < 192; y += step) { if (fix[y >> 3] || isPar(y >> 3)) continue; for (let x = (y / step | 0) % col; x < 32; x += col) { const j = y * 32 + x; if (Kn[j] !== 255) continue; let v = L[j]; while (v) { n++; v &= v - 1; } } } return n; }
  let mvH = 0, mvV = 0; const banned = (dx, dy) => (dy && mvH > 150 && mvV < mvH * .1) || (dx && mvV > 150 && mvH < mvV * .1); // un juego que sólo se mueve en un sentido no salta en el otro
  const NEAR = [[0, 0]]; for (const d of [1, 2, 3, 4, 5, 6, 7, 8, 16]) NEAR.push([d, 0], [-d, 0], [0, d], [0, -d]);
  // Cuánto se ha movido la imagen desde el fotograma anterior, sin mirar el mapa. No la engañan las zonas vacías
  const isPar = r => par[r] > .012; let rA = 0, rB = 0, acc = 0; // relación entre la velocidad del mapa y la del suelo
  function motion(floor) {
    let ch = 0, n = 0; for (let j = 0; j < 6144; j++) { if (Kn[j] !== 255 || pK[j] !== 255 || fix[j >> 8] || isPar(j >> 8) !== floor) continue; n++; if (L[j] !== pL[j]) ch++; } if (n < (floor ? 100 : 500) || ch < 24) return [0, 0];
    let best = [0, 0], bs = 0, s0 = 0;
    for (const [dx, dy] of NEAR) {
      let ok = 0, tot = 0; for (let y = 1; y < 192; y += 2) { const Y = y + dy; if (fix[y >> 3] || isPar(y >> 3) !== floor || Y < 0 || Y > 191 || isPar(Y >> 3) !== floor) continue; for (let c = (y >> 1) & 1; c < 32; c += 2) { const j = y * 32 + c; if (Kn[j] !== 255) continue; const v = L[j]; for (let b = 0; b < 8; b++) { const X = c * 8 + b + dx; if (X < 0 || X > 255) continue; const q = Y * 32 + (X >> 3); if (pK[q] !== 255) continue; const a = v >> (7 - b) & 1, p = pL[q] >> (7 - (X & 7)) & 1; if (!a && !p) continue; tot++; if (a === p) ok++; } } }
      const f = tot > 60 ? ok / tot : 0; if (!dx && !dy) s0 = f; if (f > bs + .005) { bs = f; best = [dx, dy]; }
    }
    return bs > .7 && bs > s0 + .04 ? best : [0, 0];
  }
  // Al empezar no se sabe qué es marcador, y si ocupa mucho hace creer que nada se mueve. Aquí cada fila vota por su cuenta
  let votes = 0;
  function early() {
    let ch = 0; for (let j = 0; j < 6144; j++) if (Kn[j] === 255 && pK[j] === 255 && L[j] !== pL[j]) ch++; if (ch < 60) return;
    const v = new Map(); let n = 0;
    for (let r = 0; r < 24; r++) {
      let best = null, bs = 0, s0 = 0;
      for (const d of NEAR) {
        const [dx, dy] = d; let ok = 0, tot = 0;
        for (let y = r * 8; y < r * 8 + 8; y += 2) { const Y = y + dy; if (Y < 0 || Y > 191) continue; for (let c = 0; c < 32; c++) { const j = y * 32 + c; if (Kn[j] !== 255) continue; for (let b = 0; b < 8; b++) { const X = c * 8 + b + dx; if (X < 0 || X > 255) continue; const q = Y * 32 + (X >> 3); if (pK[q] !== 255) continue; const a = L[j] >> (7 - b) & 1, p = pL[q] >> (7 - (X & 7)) & 1; if (!a && !p) continue; tot++; if (a === p) ok++; } } }
        const f = tot > 24 ? ok / tot : 0; if (!dx && !dy) s0 = f; if (f > bs + .005) { bs = f; best = d; }
      }
      if (!best || bs < .85) continue; n++; if ((best[0] || best[1]) && bs > s0 + .1) { const k = best.join(); v.set(k, (v.get(k) || 0) + 1); }
    }
    let k = null, c = 0; for (const [q, x] of v) if (x > c) { c = x; k = q; } if (c < 4 || c < n * .3) return; const [dx, dy] = k.split(',').map(Number); votes++; rows(null, dx, dy);
  }
  let tick = 0, trust = 0;
  // Pantalla apagada (tinta = papel casi en todas partes): el juego está cambiando de escena. Lo de después no es continuación de lo de antes
  let cut = 0, back = null;
  // Tras un apagón: ¿ha vuelto la escena de antes, cerca de donde estaba? (al perder una vida en Rainbow Islands)
  function again(q) {
    const all = visible(5, 1); if (!M.maps.includes(q) || all < 300) return false; let s1 = all < 900 ? .9 : .75, X = 0, Y = 0, ok = false;
    for (let d = 0; d <= 96; d++) for (const [dx, dy] of [[0, d], [0, -d], [d, 0], [-d, 0]]) { if (banned(dx, dy)) continue; const c = score(q, q.x + dx, q.y + dy, 5, 1); if (c[1] > all * .75 && c[0] > s1 + .012) { s1 = c[0]; X = q.x + dx; Y = q.y + dy; ok = true; } }
    if (!ok || badRows(q, X, Y) >= .45) return false; M.cur = q; q.x = X; q.y = Y; lost = 0; cut = 0; if (!grow(q)) { M.cur = null; return false; } store(q); return true;
  }
  // Scroll a saltos (Renegade 3 corre media pantalla de golpe): se compara con la última pantalla bien situada, corrida columnas enteras
  const gL = new Uint8Array(6144), gK = new Uint8Array(6144); let leaps = 0;
  function leap(m) {
    let bk = 0, bs = .8, b2 = 0; const at = (k, y) => { let n = 0, ok = 0; for (let x = Math.max(0, -k); x < Math.min(32, 32 - k); x++) { const j = y * 32 + x; if (Kn[j] !== 255 || gK[j + k] !== 255 || !L[j] || L[j] === 255) continue; n++; if (L[j] === gL[j + k]) ok++; } return [n, ok]; };
    for (let k = -24; k <= 24; k++) { if (k > -6 && k < 6) continue; let n = 0, ok = 0; for (let y = 0; y < 192; y++) if (!fix[y >> 3]) { const q = at(k, y); n += q[0]; ok += q[1]; } if (n < 500) continue; const v = ok / n; if (v > bs) { b2 = Math.max(b2, bk ? bs : 0); bs = v; bk = k; } else b2 = Math.max(b2, v); }
    if (!bk || b2 > bs - .15) return false;
    for (let R = 0; R < 24; R++) { let n = 0, a = 0, b = 0; for (let y = R * 8; y < R * 8 + 8; y++) { const q = at(bk, y), z = at(0, y); n += z[0]; a += z[1]; b += q[1] - q[0] * .6; } if (n > 15) stat[R] = a > n * .8 && b < 0 ? stat[R] + 1.2 : Math.max(-20, Math.min(stat[R], 0) - 3); }
    leaps++; m.x += bk * 8; lost = 0; hud(); if (!grow(m)) { M.cur = null; return false; } store(m); return true;
  }
  function blackout(S) { let n = 0; for (let c = 0; c < 768; c++) { const a = S.vattr[(c >> 5) * 256 + (c & 31)]; if ((a & 7) === (a >> 3 & 7)) n++; } return n > 600; }
  // ---- Mapas repetidos ----
  // Cada vida o cada reinicio puede abrir un mapa nuevo de un sitio ya cosido. Acumulados, llenan la carpeta y frenan la búsqueda de arriba.
  // Se comparan de dos en dos, un poco cada vez: si uno está contenido en otro, con el mismo dibujo y color, se queda sólo el mayor
  const pairs = new Map(); let gone = 0; M.gone = () => gone;
  const bits = (m, x, y) => { let v = 0; const o = y * m.w + x; for (let k = 0; k < 24; k++) { const p = m.px[o + k]; if (!(p & 128)) return -1; v = v << 1 | p >> 4 & 1; } return v; };
  function within(a, b) { // ¿está el mapa a dentro del b?
    const mark = new Map(), votes = new Map(); let n = 0;
    for (let y = a.y0 + 2; y < a.y1; y += 5) for (let x = a.x0 + (y * 7 & 15); x < a.x1 - 24; x += 11) { const v = bits(a, x, y); if (v <= 0) continue; let c = 0; for (let k = 1; k < 24; k++) if ((v >> k ^ v >> k - 1) & 1) c++; if (c < 6) continue; const l = mark.get(v); if (!l) mark.set(v, [[x, y]]); else if (l.length < 4) l.push([x, y]); n++; }
    if (n < 12) return false;
    for (let y = b.y0; y < b.y1; y++) { let v = 0, run = 0; const o = y * b.w; for (let x = b.x0; x < b.x1; x++) { const p = b.px[o + x]; if (p & 128) { run++; v = (v << 1 | p >> 4 & 1) & 0xffffff; } else run = 0; if (run < 24) continue; const l = mark.get(v); if (l) for (const q of l) { const k = (x - 23 - q[0]) * 8192 + y - q[1]; votes.set(k, (votes.get(k) || 0) + 1); } } }
    let best = 0, bn = 0; for (const [k, c] of votes) if (c > bn) { bn = c; best = k; } if (bn < Math.max(8, n * .25)) return false;
    const dy = ((best + 4096) % 8192 + 8192) % 8192 - 4096, dx = (best - dy) / 8192; let all = 0, both = 0, ok = 0, col = 0, lit = 0;
    for (let y = a.y0; y < a.y1; y++) for (let x = a.x0; x < a.x1; x++) { const p = a.px[y * a.w + x]; if (!(p & 128)) continue; const X = x + dx, Y = y + dy, q = X < 0 || Y < 0 || X >= b.w || Y >= b.h ? 0 : b.px[Y * b.w + X]; if (!(p & 16) && !(q & 128 && q & 16)) continue; all++; if (!(q & 128)) continue; both++; if (!((p ^ q) & 16)) { ok++; if (p & 16) { lit++; if (!((p ^ q) & 7)) col++; } } }
    return all > 300 && both > all * .93 && ok > both * .9 && col > lit * .7;
  }
  function tidy() { // un par por llamada, y nunca uno con paisaje importado ni el que se está cosiendo
    if (M.maps.length > 8) { const n = M.maps.length; M.maps = M.maps.filter(m => m === M.cur || m === back || m.patches.length || m.seen > 3 || m.id > top - 3); gone += n - M.maps.length; } // pantallas que sólo se vieron un instante, a medio dibujar
    for (const a of M.maps) { if (a === M.cur || a === back || a.patches.length || a.seen < 2) continue;
      for (const b of M.maps) { if (a === b || b === M.cur && lost) continue; const A = (a.x1 - a.x0) * (a.y1 - a.y0), B = (b.x1 - b.x0) * (b.y1 - b.y0); if (A > B * 1.05 || (A > B * .95 && a.id < b.id)) continue; /* iguales: se queda el más antiguo, que puede estar ya exportado */ const k = a.id + ',' + b.id, s = a.seen + b.seen; if (pairs.has(k) && s < pairs.get(k) * 1.5) continue; pairs.set(k, s); if (within(a, b)) { b.seen += a.seen; M.maps = M.maps.filter(q => q !== a); gone++; } return; } }
  }
  M.track = (S, D, HD) => {
    if (++tick < 100) return; // hasta saber qué rutinas dibujan sprites
    if (tick % 40 === 0 && M.maps.length > 1 && !iso) tidy();
    sides(S); pL.set(L); pK.set(Kn); layer(S, D, HD); dump = big[S.drawer[2100]] === 2 || big[S.drawer[4000]] === 2 || (sideN && soloN > 25); tardy(); if (blackout(S)) { moved = 0; late = null; if (M.cur) back = M.cur; M.cur = null; lost = 6; cut = 2; return; }
    if (!fixN && votes < 60 && big[S.drawer[2100]] < 2) early(); let m = M.cur, best = 0, bx = 0, by = 0;
    if (m) {
      const mv = lost ? [0, 0] : motion(false), fl = lost ? [0, 0] : motion(true); bx = m.x + mv[0]; by = m.y + mv[1]; let s0 = score(m, bx, by, 5, 2); best = s0[0];
      if (s0[1] >= 90) { if (fl[0]) { rA += mv[0]; rB += fl[0]; if (Math.abs(rB) > 400) { rA /= 2; rB /= 2; } } acc = 0; }
      else if (!lost) { best = 1; if (!mv[0] && fl[0] && Math.abs(rB) > 30) { acc += fl[0] * Math.max(0, Math.min(1.5, rA / rB)); const st = Math.trunc(acc / 2) * 2; bx += st; acc -= st; } } // casi sin dibujo: se deduce del suelo
      if (best < (mv[0] || mv[1] ? .85 : .97)) for (const [dx, dy] of NEAR) { if (banned(dx, dy)) continue; const s = score(m, m.x + dx, m.y + dy, 5, 2); if (s[1] > 60 && s[0] > best + .012 + (Math.abs(dx) + Math.abs(dy)) * .004) { best = s[0]; bx = m.x + dx; by = m.y + dy; } }
      if (wrong > 5 && !lost) { // hay filas que no casan: ¿está mal la posición, o van a otra velocidad?
        wrong = 0; const all = visible(5, 1), z = score(m, bx, by, 5, 1); let s1 = z[0] + .03, X = bx, Y = by;
        for (let d = 1; d <= 96; d++) for (const [dx, dy] of d < 17 ? [[d, 0], [-d, 0], [0, d], [0, -d]] : [[d, 0], [-d, 0]]) { if (banned(dx, dy)) continue; const q = score(m, bx + dx, by + dy, 5, 1); if (q[1] > 100 && q[1] > all * .6 && q[0] > s1) { s1 = q[0]; X = bx + dx; Y = by + dy; } }
        if (X === bx && Y === by) trust = 40; else { bx = X; by = Y; best = s1; m.x = X; m.y = Y; }
      }
      if (best > .82) {
        const dx = bx - m.x, dy = by - m.y; moved = dx || dy ? 1 : 0; if (moved) { rows(m, dx, dy); moves++; if (Math.abs(dx) < 9 && Math.abs(dy) < 9) { mvH += Math.abs(dx); mvV += Math.abs(dy); } }
        m.x = bx; m.y = by; lost = 0; gL.set(L); gK.set(Kn); if (!grow(m)) { M.cur = null; return; } store(m); return;
      }
    }
    moved = 0; ++lost; if (m && lost < 30 && mvH + mvV < 10 && leap(m)) return;
    if (m && lost % 3 === 0 && lost < 240) { // despistado: se busca cerca de donde estaba, con menos exigencia
      const all = visible(5, 1), z0 = score(m, m.x, m.y, 5, 1); let s1 = z0[1] > 60 ? z0[0] : 0, X = m.x, Y = m.y; // entre estructuras iguales, gana la más cercana
      if (s1 < .97) for (let d = 1; d <= 64; d++) for (const [dx, dy] of d < 25 ? [[d, 0], [-d, 0], [0, d], [0, -d]] : [[d, 0], [-d, 0]]) { if (banned(dx, dy)) continue; const q = score(m, m.x + dx, m.y + dy, 5, 1); if (q[1] > 100 && (d < 9 || q[1] > all * .75) && q[0] > s1 + .012) { s1 = q[0]; X = m.x + dx; Y = m.y + dy; } }
      const hit = s1 > .72 && badRows(m, X, Y) < .45;
      if (hit) { m.x = X; m.y = Y; lost = 0; if (grow(m)) return; }
    }
    if (cut && back && mvH + mvV > 10 && lost % 6 === 3 && again(back)) return; // sólo en juegos con scroll
    if (lost < 6 || lost % 6) return; // cambios a medias: esperar a que la pantalla esté completa
    let h = 0; for (let j = 0; j < 6144; j += 7) h = Math.imul(h ^ L[j], 16777619); const seenAll = visible(5, 2); let bm = null, bs = .86; const few = cut && seenAll < 450; // ¿es un sitio ya visitado? Tras un apagón, y con poco dibujo, se mira con más detalle
    for (const q of M.maps) for (let y = q.y0 - q.oy - 8; y <= Math.max(q.y0 - q.oy, q.y1 - q.oy - 184); y += 8) for (let x = q.x0 - q.ox - 32; x <= q.x1 - q.ox - 200; x += 1) {
      const c = few ? score(q, x, y, 13, 3) : score(q, x, y, 23, 5); if (c[1] < (few ? 6 : 12) || c[0] < (few ? .7 : .8)) continue; const s = score(q, x, y, 5, 2); if (s[0] > bs && s[1] > seenAll * .8 && (s[1] > 200 || (s[1] > (few ? 50 : 80) && s[0] > (few ? .88 : .97)))) { bs = s[0]; bm = q; bx = x; by = y; }
    }
    if (bm) { cut = 0; M.cur = bm; bm.x = bx; bm.y = by; lost = 0; store(bm); return; }
    let tex = 0; for (let j = 0; j < 4608; j++) if (Kn[j] === 255 && L[j]) tex++;
    if (tex > (cut ? 140 : 250) && ((h === prevH && lost > (m && score(m, m.x, m.y, 7, 2)[0] > .35 && badRows(m, m.x, m.y) < .45 ? 60 : 1)) || lost > (cut ? 70 : 90))) { m = M.cur = newMap(); lost = 0; cut = 0; if (grow(m)) store(m); } prevH = h;
  };
  // Las filas fijas pegadas a un borde son marcador, con lo que haya entre ellas y el borde
  const fix = new Uint8Array(24); let fixN = 0;
  function hud() {
    fix.fill(0); let t = -1, b = 24; for (let r = 0; r < 8; r++) if (stat[r] > 2 && t >= r - 3) t = r; for (let r = 23; r > 11; r--) if (stat[r] > 2 && b <= r + 5) b = r;
    for (let r = 0; r <= t; r++) if (stat[r] > -3) fix[r] = 1; for (let r = b; r < 24; r++) if (stat[r] > -3) fix[r] = 1; for (let r = 0; r < 24; r++) if (stat[r] > 2) fix[r] = 1;
    const n = parseInt(fix.join(''), 2); if (n === fixN) return; fixN = n;
    const m = M.cur; if (m) for (let r = 0; r < 24; r++) if (fix[r]) { const o = (m.y + r * 8 + m.oy) * m.w; m.px.fill(0, o, o + 8 * m.w); m.cf.fill(0, o, o + 8 * m.w); }
  }
  // Hay juegos que pintan las filas de arriba un par de fotogramas después que el resto: parecían quietas, pero se mueven igual
  let late = null;
  function tardy() {
    if (!late) return; if (++late.n > 4) { late = null; return; } let undo = false;
    late.r = late.r.filter(r => {
      let a = 0, b = 0; for (let y = r * 8; y < r * 8 + 8; y++) { const Y = y + late.dy; if (Y < 0 || Y > 191) continue; for (let x = y & 1; x < 256; x += 2) { const X = x + late.dx; if (X < 0 || X > 255) continue; const j = y * 32 + (x >> 3), k = Y * 32 + (X >> 3); if (Kn[j] !== 255 || late.K[j] !== 255 || late.K[k] !== 255) continue; const p0 = late.L[j] & 128 >> (x & 7) ? 1 : 0, p1 = late.L[k] & 128 >> (X & 7) ? 1 : 0; if (p0 === p1) continue; if ((L[j] & 128 >> (x & 7) ? 1 : 0) === p0) a++; else b++; } }
      if (b < 8 || b < a * 3) return true; stat[r] = Math.max(-20, stat[r] - 2); undo = true; return false;
    });
    if (undo) hud();
  }
  // Filas que no se mueven cuando el mapa se desplaza: marcadores
  function rows(m, dx, dy) {
    const at = (x, y) => { if (x < 0 || y < 0 || x > 255 || y > 191) return -1; const j = y * 32 + (x >> 3); return pK[j] === 255 ? (pL[j] & 128 >> (x & 7) ? 1 : 0) : -1; };
    for (let r = 0; r < 24; r++) {
      let a = 0, b = 0; for (let y = r * 8; y < r * 8 + 8; y++) for (let x = y & 1; x < 256; x += 2) { const j = y * 32 + (x >> 3); if (Kn[j] !== 255) continue; const p0 = at(x, y), p1 = at(x + dx, y + dy); if (p0 < 0 || p1 < 0 || p0 === p1) continue; if ((L[j] & 128 >> (x & 7) ? 1 : 0) === p0) a++; else b++; }
      if (a + b < 4) continue; if (a > b * 3 && dy && mvV > 60 && mvV > mvH * 4) { if (!late) late = { dx, dy, L: pL.slice(), K: pK.slice(), n: 0, r: [] }; late.r.push(r); }
      stat[r] = Math.max(-20, Math.min(20, stat[r] + (a > b * 3 ? 1 : b > a ? -1 : 0)));
    }
    hud();
  }
  // Cada punto acumula confianza mientras no cambia. Un letrero que tapa media pantalla no toca el mapa
  let dump = false; // el juego vuelca la pantalla ya montada: no se distinguen los sprites, así que se corrige antes
  const cap = new Uint8Array(768), rate = new Float32Array(24); let wrong = 0;
  function store(m) {
    for (let c = 0; c < 768; c++) { let n = 0; const x = c & 31, y = c >> 5; for (let j = Math.max(0, y - 1); j <= Math.min(23, y + 1) && !n; j++) for (let i = Math.max(0, x - 1); i <= Math.min(31, x + 1); i++) if (!sure[j * 32 + i]) { n = 1; break; } cap[c] = n ? 16 : dump ? 70 : 255; } // pegado a un sprite: poca confianza, puede ser un resto suyo
    m.seen++; const X = m.x + m.ox, Y = m.y + m.oy; let bad = 0, n = 0; rate.fill(-1);
    for (let y = 1, b0 = 0, n0 = 0; y < 192; y += 4) { if ((y >> 2) % 2 === 0) { b0 = bad; n0 = n; } else if (n - n0 > 30) rate[y >> 3] = (bad - b0) / (n - n0); if (fix[y >> 3]) continue; const r = (Y + y) * m.w + X; for (let x = 0; x < 32; x++) { const j = y * 32 + x; if (Kn[j] !== 255) continue; for (let b = 0; b < 8; b += 3) { const p = m.px[r + x * 8 + b]; if (m.cf[r + x * 8 + b] < 40) continue; n++; if (!!(p & 16) !== !!(L[j] & 128 >> b)) bad++; } } }
    // Una franja va a otra velocidad (suelo, parallax) sólo si es seguida y el resto casa bien; si fallan filas sueltas, lo que está mal es la posición
    let runs = 0, off = 0, new_ = 0; for (let R = 0; R < 24; R++) if (rate[R] > .08) { off++; if (!isPar(R)) new_++; if (!(rate[R - 1] > .08) && !(rate[R - 2] > .08 && rate[R - 1] < 0)) runs++; }
    const good = runs < 2 && off < 6; if (trust) trust--; if (moved && good) for (let R = 0; R < 24; R++) if (rate[R] >= 0 && true) par[R] += (rate[R] - par[R]) * (trust || rate[R] < par[R] ? .12 : .04);
    wrong = new_ ? wrong + 1 : Math.max(0, wrong - 1);
    if (n > 300 && bad > n * .06 && ++skip < ((m.seen < 250 && !moved) || dump ? 15 : 500)) return; // un mapa recién empezado pudo pillar la pantalla a medio dibujar
    skip = 0;
    for (let y = 0; y < 192; y++) {
      if (fix[y >> 3]) continue; const r = (Y + y) * m.w;
      for (let x = 0; x < 32; x++) {
        const j = y * 32 + x, k = Kn[j]; if (!k) continue; const c = (y >> 3) * 32 + x, a = A[c], ink = a & 7 | a >> 3 & 8, pap = a >> 3 & 15, o = r + X + x * 8, v = L[j], hard = k === 255;
        for (let b = 0; b < 8; b++) {
          if (!(k & 128 >> b)) continue; const p = m.px[o + b], q = 128 | (v & 128 >> b ? 16 | ink : pap); if (p === q) { if (hard && m.cf[o + b] < cap[c]) m.cf[o + b]++; continue; }
          if (iso && hard && p & 128 && !((p ^ q) & 16)) { m.px[o + b] = q; continue; } // la misma sala, pintada ahora de otro color
          if (p & 128 && (!hard || --m.cf[o + b] < 255 && m.cf[o + b] > 0)) continue; m.px[o + b] = q; m.cf[o + b] = hard ? 2 : 1;
        }
      }
    }
    m.x0 = Math.min(m.x0, X); m.x1 = Math.max(m.x1, X + 256); m.y0 = Math.min(m.y0, Y); m.y1 = Math.max(m.y1, Y + 192);
  }
  M.whole = p => big[p] === 2;
  M.stat = () => fix.join('');
  M.side = () => side.join('');
  M.iso = () => iso;
  M.leaps = () => leaps;
  // Color del decorado en un punto de la pantalla, o -1 si no se sabe
  M.at = (x, y) => { const m = M.cur; if (!m || lost > 6 || fix[y >> 3] || side[x >> 3]) return -1; const p = m.px[(m.y + y + m.oy) * m.w + m.x + x + m.ox]; return p & 128 ? p & 15 : -1; };
  M.lost = () => lost > 0;

  // ---- Exportar e importar ----
  // Rectángulo útil del mapa, sin marcadores ni bordes vacíos. Coordenadas propias del mapa: no cambian aunque crezca
  M.area = (m, view) => {
    let x0 = m.x0, x1 = m.x1, y0 = m.y0, y1 = m.y1; if (view) { x0 = m.x + m.ox; x1 = x0 + 256; y0 = m.y + m.oy; y1 = y0 + 192; }
    const row = y => { for (let x = x0; x < x1; x++) if (m.px[y * m.w + x] & 128) return true; return false; }, col = x => { for (let y = y0; y < y1; y++) if (m.px[y * m.w + x] & 128) return true; return false; };
    while (y0 < y1 && !row(y0)) y0++; while (y1 > y0 && !row(y1 - 1)) y1--; while (x0 < x1 && !col(x0)) x0++; while (x1 > x0 && !col(x1 - 1)) x1--;
    return x1 - x0 < 16 || y1 - y0 < 16 ? null : { id: m.id, x: x0 - m.ox, y: y0 - m.oy, w: x1 - x0, h: y1 - y0 };
  };
  M.image = a => { // RGBA a 4x
    const m = M.maps.find(q => q.id === a.id), W = a.w * K, o = new Uint32Array(W * a.h * K);
    for (let y = 0; y < a.h; y++) { const r = y * K * W; for (let x = 0; x < a.w; x++) { const p = m.px[(a.y + y + m.oy) * m.w + a.x + x + m.ox], c = p & 128 ? PAL[p & 15] : 0xff000000; for (let k = 0; k < K; k++) o[r + x * K + k] = c; } for (let k = 1; k < K; k++) o.copyWithin(r + k * W, r, r + W); }
    return { w: W, h: a.h * K, data: new Uint8ClampedArray(o.buffer) };
  };
  M.put = (a, data, meta, share) => { const m = M.maps.find(q => q.id === a.id); if (!m) return false; m.patches = m.patches.filter(p => !(p.x >= a.x && p.y >= a.y && p.x + p.w <= a.x + a.w && p.y + p.h <= a.y + a.h)); m.patches.push({ ...a, meta, px: share || new Uint32Array(data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength)) }); return true; };
  // ---- Encajar una imagen en el mapa sin fiarse de su nombre ni de su tamaño ----
  // Se comparan las zonas con dibujo del mapa y de la imagen, probando escalas y posiciones, y se afina la mejor.
  const integral = (f, w, h) => { const s = new Float64Array((w + 1) * (h + 1)); for (let y = 0; y < h; y++) { let r = 0; for (let x = 0; x < w; x++) { r += f(x, y); s[(y + 1) * (w + 1) + x + 1] = s[y * (w + 1) + x + 1] + r; } } return (x0, y0, x1, y1) => { x0 = Math.max(0, Math.min(w, Math.round(x0))); x1 = Math.max(0, Math.min(w, Math.round(x1))); y0 = Math.max(0, Math.min(h, Math.round(y0))); y1 = Math.max(0, Math.min(h, Math.round(y1))); const n = (x1 - x0) * (y1 - y0); return n > 0 ? (s[y1 * (w + 1) + x1] - s[y0 * (w + 1) + x1] - s[y1 * (w + 1) + x0] + s[y0 * (w + 1) + x0]) / n : 0; }; };
  M.background = (d, w, h) => { // color liso de fondo de la imagen, o null si ya es transparente
    let t = 0; const m = new Map(); for (let k = 0; k < 4000; k++) { const x = k % 2 ? Math.random() * w | 0 : k % 4 ? 0 : w - 1, y = k % 2 ? k % 3 ? 0 : h - 1 : Math.random() * h | 0, e = (y * w + x) * 4; if (d[e + 3] < 40) { t++; continue; } const c = (d[e] >> 4) << 8 | (d[e + 1] >> 4) << 4 | d[e + 2] >> 4; m.set(c, (m.get(c) || 0) + 1); }
    if (t > 800) return null; let b = 0, n = 0; for (const [c, k] of m) if (k > n) { n = k; b = c; } return n > 1200 ? [(b >> 8) * 17, (b >> 4 & 15) * 17, (b & 15) * 17] : null;
  };
  const maskImg = (d, w, bg) => (x, y) => { const e = (y * w + x) * 4; if (d[e + 3] < 90) return 0; return bg ? Math.abs(d[e] - bg[0]) + Math.abs(d[e + 1] - bg[1]) + Math.abs(d[e + 2] - bg[2]) > 90 ? 1 : 0 : d[e] + d[e + 1] + d[e + 2] > 60 ? 1 : 0; };
  M.align = (d, w, h, cands) => {
    const bg = M.background(d, w, h), I = integral(maskImg(d, w, bg), w, h); let best = null, r0 = 0, r1 = h; while (r0 < h - 8 && I(0, r0, w, r0 + 4) < .02) r0 += 2; while (r1 > r0 + 8 && I(0, r1 - 4, w, r1) < .02) r1 -= 2; // alto útil, sin bandas vacías
    for (const a of cands) {
      const m = M.maps.find(q => q.id === a.id); if (!m) continue; const A = integral((x, y) => { const p = m.px[(a.y + y + m.oy) * m.w + a.x + x + m.ox]; return p & 128 && p & 7 ? 1 : 0; }, a.w, a.h);
      const pts = st => { const o = []; for (let y = st / 2; y < a.h; y += st) for (let x = st / 2; x < a.w; x += st) o.push(x, y, A(x - st / 2, y - st / 2, x + st / 2, y + st / 2)); return o; };
      const score = (P, st, sx, sy, tx, ty) => { // correlación entre los dos dibujos; lo que cae fuera de la imagen cuenta como vacío
        let n = 0, sa = 0, sb = 0, aa = 0, bb = 0, ab = 0, out = 0; for (let i = 0; i < P.length; i += 3) { const x = P[i] * sx + tx, y = P[i + 1] * sy + ty, v = P[i + 2]; if (x < 0 || y < 0 || x > w || y > h) { out++; continue; } const u = I(x - st / 2 * sx, y - st / 2 * sy, x + st / 2 * sx, y + st / 2 * sy); n++; sa += v; sb += u; aa += v * v; bb += u * u; ab += u * v; }
        if (n < 20 || out > n * .7) return -1; const q = Math.sqrt((aa - sa * sa / n) * (bb - sb * sb / n)); return q > 0 ? (ab - sa * sb / n) / q - out / (n + out) * .5 : -1; };
      const big = Math.max(6, Math.sqrt(a.w * a.h / 900)), P = pts(big); let loc = { s: -1 }; const fits = new Set(); for (const f of [w / a.w, h / a.h, (r1 - r0) / a.h]) for (let k = .8; k < 1.26; k += .05) fits.add(+(f * k).toFixed(4));
      const go = (P, st, sx, sy, tx, ty) => { const s = score(P, st, sx, sy, tx, ty); if (s > loc.s) loc = { s, sx, sy, tx, ty }; };
      go(P, big, w / a.w, h / a.h, 0, 0); // estirada entera
      for (const s of fits) { const fx = w - a.w * s, fy = h - a.h * s, dx = Math.max(big * s, Math.abs(fx) / 14), dy = Math.max(big * s * .6, Math.abs(fy) / 30); for (let tx = Math.min(0, fx); tx <= Math.max(0, fx) + 1; tx += dx) for (let ty = Math.min(0, fy); ty <= Math.max(0, fy) + 1; ty += dy) go(P, big, s, s, tx, ty); }
      let st = big, e = .04, t = big; for (let r = 0; r < 9; r++) { st = Math.max(2.5, st * .75); const Q = pts(st); loc.s = score(Q, st, loc.sx, loc.sy, loc.tx, loc.ty); for (let k = 0; k < 4; k++) { const b = { ...loc }, was = loc.s; const T = t * b.sx; for (const [i, j, x, y] of [[1, 1, 0, 0], [-1, -1, 0, 0], [1, 0, 0, 0], [-1, 0, 0, 0], [0, 1, 0, 0], [0, -1, 0, 0], [0, 0, 1, 0], [0, 0, -1, 0], [0, 0, 0, 1], [0, 0, 0, -1]]) { const sx = b.sx * (1 + i * e), sy = b.sy * (1 + j * e); go(Q, st, sx, sy, b.tx + x * T - (sx - b.sx) * a.w / 2, b.ty + y * T - (sy - b.sy) * a.h / 2); } if (loc.s <= was) break; } e *= .6; t *= .6; }
      if (!best || loc.s > best.s + .01) best = { ...loc, a };
    }
    if (best) best.bg = bg; return best;
  };
  M.toBlack = (a, data, bg) => { // el fondo liso de la imagen vuelve a ser negro donde el mapa es negro
    const m = M.maps.find(q => q.id === a.id), W = a.w * K; for (let y = 0; y < a.h * K; y++) for (let x = 0; x < W; x++) { const e = (y * W + x) * 4; if (Math.abs(data[e] - bg[0]) + Math.abs(data[e + 1] - bg[1]) + Math.abs(data[e + 2] - bg[2]) > 70) continue; if (!(m.px[(a.y + (y / K | 0) + m.oy) * m.w + a.x + (x / K | 0) + m.ox] & 7)) data[e] = data[e + 1] = data[e + 2] = 0; }
  };
  M.arts = () => M.maps.reduce((n, m) => n + m.patches.length, 0);
  M.export = () => ({ v: 1, iso, side: [...side], stat: [...stat], par: [...par], maps: M.maps.filter(m => m.seen > 100).map(m => ({ ...m, auto: undefined, patches: m.patches.map(p => p.meta ? { meta: p.meta } : p) })) }); // los paisajes con origen se rehacen al cargar
  M.import = g => { M.reset(); if (!g || g.v !== 1) return; stat.set(g.stat); par.set(g.par || []); iso = !!g.iso; if (g.side && g.side.includes(1)) { side.set(g.side); let a = 0, b = 32; while (side[a]) a++; while (side[b - 1]) b--; sideN = a * 64 + 32 - b; for (let c = 0; c < 32; c++) cst[c] = side[c] ? 60 : 0; } M.maps = g.maps; M.todo = []; for (const m of M.maps) { for (const p of m.patches) if (p.meta) M.todo.push(p.meta); m.patches = m.patches.filter(p => p.px); } hud(); };
  // Trozo conocido del mapa alrededor de lo que se ve; y partes del mapa que aún no tienen paisaje
  M.around = () => { const m = M.cur, a = m && M.area(m); if (!a) return null; const x0 = Math.max(a.x, m.x - 48), x1 = Math.min(a.x + a.w, m.x + 304), y0 = Math.max(a.y, m.y), y1 = Math.min(a.y + a.h, m.y + 192); return x1 - x0 < 100 || y1 - y0 < 48 ? null : { id: a.id, x: x0, y: y0, w: x1 - x0, h: y1 - y0 }; };
  M.missing = () => { const m = M.cur, a = m && M.area(m); if (!a) return null; let best = null, s = null; for (let x = a.x; x <= a.x + a.w; x++) { const c = x === a.x + a.w || m.patches.some(p => p.x <= x && p.x + p.w > x); if (!c && s === null) s = x; else if (c && s !== null) { if (x - s > 24 && (!best || x - s > best.w)) best = { ...a, x: s, w: x - s }; s = null; } } if (!best) return null; const l = Math.min(48, best.x - a.x), r = Math.min(48, a.x + a.w - best.x - best.w); return { ...best, x: best.x - l, w: best.w + l + r }; };
  // Trozos del tamaño de una pantalla que ya tienen paisaje, con mucho dibujo y de sitios distintos
  M.samples = n => {
    const L = []; for (const m of M.maps) for (const p of m.patches) { const A = M.area(m); if (!A) continue; const x0 = Math.max(A.x, p.x), x1 = Math.min(A.x + A.w, p.x + p.w), y0 = Math.max(A.y, p.y), y1 = Math.min(A.y + A.h, p.y + p.h); if (x1 - x0 < 100 || y1 - y0 < 60) continue; const w = Math.min(216, x1 - x0), h = Math.min(192, y1 - y0);
      for (let y = y0; y + h <= y1; y += 96) for (let x = x0; x + w <= x1; x += 72) { let c = 0; for (let j = 0; j < h; j += 3) for (let i = 0; i < w; i += 3) { const v = m.px[(y + j + m.oy) * m.w + x + i + m.ox]; if (v & 16 && v & 7) c++; } L.push({ c, p, a: { id: m.id, x, y, w, h }, meta: p.meta }); } }
    L.sort((a, b) => b.c - a.c); const out = []; for (const q of L) { if (out.length < n && !out.some(o => (o.a.id === q.a.id && Math.abs(o.a.x - q.a.x) < 216 && Math.abs(o.a.y - q.a.y) < 96) || (o.p.px === q.p.px && o.a.x - o.p.x === q.a.x - q.p.x))) out.push(q); }
    for (const q of out) { const W = q.a.w * 4, H = q.a.h * 4, u = new Uint32Array(W * H), o = (q.a.y - q.p.y) * 4 * q.p.w * 4 + (q.a.x - q.p.x) * 4; for (let y = 0; y < H; y++) u.set(q.p.px.subarray(o + y * q.p.w * 4, o + y * q.p.w * 4 + W), y * W); for (let k = 0; k < u.length; k++) u[k] |= 0xff000000; q.art = new Uint8ClampedArray(u.buffer); } return out;
  };
  M.covered = () => { const m = M.cur; return !!m && m.patches.some(p => p.x <= m.x + 128 && p.x + p.w > m.x + 128 && p.y <= m.y + 90 && p.y + p.h > m.y + 90); };
  // Pinta el paisaje redibujado en out (1024 de ancho) allí donde se vea decorado: vis = 1 si ese punto de pantalla es fondo
  M.paint = (vis, out) => {
    const m = M.cur; if (!m || lost > 6 || !(m.patches.length || m.auto)) return false;
    for (const p of m.auto ? [m.auto, ...m.patches] : m.patches) { // auto: montado con piezas; los paisajes importados van encima
      const sx = p.x - m.x, sy = p.y - m.y, xa = Math.max(0, sx), xb = Math.min(256, sx + p.w), ya = Math.max(0, sy), yb = Math.min(192, sy + p.h), W = p.w * K;
      for (let y = ya; y < yb; y++) for (let x = xa; x < xb; x++) { if (!vis[y * 256 + x]) continue; for (let j = 0; j < K; j++) { const o = (y * K + j) * 1024 + x * K, i = ((y - sy) * K + j) * W + (x - sx) * K; if (p === m.auto && !p.px[i]) continue; out[o] = p.px[i] | 0xff000000; out[o + 1] = p.px[i + 1] | 0xff000000; out[o + 2] = p.px[i + 2] | 0xff000000; out[o + 3] = p.px[i + 3] | 0xff000000; } }
    }
    return true;
  };
  // ¿Lo que hay en pantalla en este punto es el decorado del mapa? (el juego puede haber cambiado algo)
  M.same = (x, y) => { const m = M.cur; if (!m || lost > 6 || fix[y >> 3] || side[x >> 3]) return false; const p = m.px[(m.y + y + m.oy) * m.w + m.x + x + m.ox], j = y * 32 + (x >> 3); return p & 128 && (par[y >> 3] > .012 || !!(p & 16) === !!(L[j] & 128 >> (x & 7))); };
  // Bits del byte j que son sprite: los que no casan con el decorado (sólo donde dibuja una rutina de sprites). care: dónde se puede saber
  M.diff = (j, o) => {
    const m = M.cur, y = j >> 5; o[0] = o[1] = 0; if (!m || lost > 6 || fix[y >> 3] || side[j & 31] || Kn[j]) return; const r = (m.y + y + m.oy) * m.w + m.x + (j & 31) * 8 + m.ox; let d = 0, c = 0;
    for (let b = 0; b < 8; b++) { const p = m.px[r + b], k = 128 >> b; if (!(p & 16)) c |= k; if (!!(p & 16) !== !!(L[j] & k)) d |= k; } // lo que no se conoce suele ser suelo vacío, negro sobre negro
    o[0] = d; o[1] = c;
  };
  M.known = (x, y) => Kn[y * 32 + (x >> 3)] & 128 >> (x & 7);
  return M;
}
root.ZXMap = { create: createMap };
})(typeof window !== 'undefined' ? window : globalThis);
