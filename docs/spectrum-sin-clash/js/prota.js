/* ¿Quién es quién? Reúne las poses de cada personaje y averigua cuál es el protagonista: el único que se mueve según las teclas.
 * No toca el filtro: recolorea después lo que el Método 3 ha pintado de un solo color. */
(function (root) {
'use strict';
const W = 32, WIN = 8, FIX = [13, 14, 11, 12, 10, 15, 9, 6, 5, 3]; // colores para «uno a cada uno»

root.ZXProta = { create() {
  let tr = [], sig = 0, age = 0, n = 0, busy = 0, groups = [], heroes = new Set(), nextCol = 0;
  const P = {}, info = new Map(); // pose -> { go: siguientes, sm: movimiento por tecla, pres, g: grupo }
  const of = p => { let e = info.get(p); if (!e) info.set(p, e = { p, go: new Map(), sm: new Map(), pres: 0, dup: 0, co: new Map(), by: new Map(), g: null }); return e; };
  P.reset = () => { tr = []; info.clear(); groups = []; heroes.clear(); n = busy = 0; nextCol = 0; };
  const way = new Map(); // combinación de teclas -> hacia dónde apunta, si se sabe (flechas o joystick)
  P.input = (v, dx, dy) => { if (v === sig) age++; else { sig = v; age = 0; } if (dx || dy) way.set(v, [dx, dy]); };

  let mapId = -1;
  P.scan = (HD, D, M, S) => {
    n++; const m = M && M.cur && !M.lost() ? M.cur : null, id = m ? m.id : -1, now = []; // dónde está la cámara en el mapa cosido
    const [wx, wy] = m ? [m.x, m.y] : [0, 0]; if (id !== mapId) { mapId = id; for (const t of tr) t.h = []; }
    const I = HD.inst(); for (let k = 0; k < I.length; k++) { const q = I[k], p = q.p; if (q.free || !p.ok || HD.shown(S, q, k) < .35) continue; now.push({ q, p, x: (q.x + p.x0) * 8 + p.w / 2, y: q.y + p.y0 + p.h / 2, t: null }); }
    if (now.length) busy++; for (const t of tr) t.hit = false;
    const join = (c, t) => { c.t = t; t.hit = true; };
    for (const same of [true, false]) for (const c of now) { // primero la misma pose, luego la más cercana de tamaño parecido
      if (c.t) continue; let b = null, bd = same ? 40 : 22; for (const t of tr) { if (t.hit || (t.p === c.p) !== same || (!same && (c.p.h > t.p.h * 2.2 || t.p.h > c.p.h * 2.2))) continue; const d = Math.hypot(t.x - c.x, t.y - c.y); if (d < bd) { bd = d; b = t; } } if (b) join(c, b);
    }
    for (const c of now) {
      let t = c.t; if (!t) { t = { h: [], hit: true }; tr.push(t); }
      const e = of(c.p); e.pres++; if (t.p && t.p !== c.p) { const g = of(t.p).go; g.set(e, (g.get(e) || 0) + 1); }
      t.p = c.p; t.x = c.x; t.y = c.y; t.last = n; t.h.push(n, c.x + wx, c.y + wy); if (t.h.length > 3 * (WIN + 1)) t.h.splice(0, 3);
      if (id >= 0 && age > WIN && n % 2 === 0 && t.h.length === 3 * (WIN + 1) && n - t.h[0] < WIN + 4) { const dx = c.x + wx - t.h[1], dy = c.y + wy - t.h[2]; if (Math.abs(dx) + Math.abs(dy) < 70) { let s = e.sm.get(sig); if (!s) { if (e.sm.size > 30) continue; e.sm.set(sig, s = [0, 0, 0, 0]); } s[0]++; s[1] += dx; s[2] += dy; s[3] += dx * dx + dy * dy; } }
    }
    for (let i = 0; i < now.length; i++) for (let j = i + 1; j < now.length; j++) { // quién coincide con quién, y quién va pegado a quién
      const a = now[i], b = now[j], A = of(a.p), B = of(b.p); A.co.set(B, (A.co.get(B) || 0) + 1); B.co.set(A, (B.co.get(A) || 0) + 1);
      if (Math.abs(a.x - b.x) < 14 && Math.abs(a.y - b.y) < (a.p.h + b.p.h) / 2 + 3) { A.by.set(B, (A.by.get(B) || 0) + 1); B.by.set(A, (B.by.get(A) || 0) + 1); }
    }
    const seen = new Map(); for (const c of now) { const e = of(c.p); if (e.g) seen.set(e.g, (seen.get(e.g) || 0) + 1); } // del protagonista no hay dos a la vez
    for (const c of now) { const e = of(c.p); if (seen.get(e.g) > 1) e.dup++; }
    tr = tr.filter(t => n - t.last < 4); if (n % 50 === 0) sort();
  };

  // Poses que se suceden en bucle (andar: A, B, C, A...) son del mismo personaje. Una explosión no une a nadie: tras ella no se vuelve
  function sort() {
    const L = [...info.values()], ix = new Map(), low = new Map(), st = [], on = new Set(); let c = 0; const out = [];
    const next = e => { let t = 0; for (const k of e.go.values()) t += k; return [...e.go].filter(([, k]) => k > 1 && k > t * .06).map(([f]) => f); }; // los cruces ocasionales entre dos personajes no cuentan
    for (const r of L) { if (ix.has(r)) continue; const work = [[r, null, 0]]; // componentes fuertemente conexas (Tarjan, sin recursión)
      while (work.length) { const f = work[work.length - 1], v = f[0]; if (f[1] === null) { ix.set(v, c); low.set(v, c++); st.push(v); on.add(v); f[1] = next(v); }
        if (f[2] < f[1].length) { const u = f[1][f[2]++]; if (!ix.has(u)) work.push([u, null, 0]); else if (on.has(u)) low.set(v, Math.min(low.get(v), ix.get(u))); }
        else { if (low.get(v) === ix.get(v)) { const g = []; let u; do { u = st.pop(); on.delete(u); g.push(u); } while (u !== v); out.push(g); } work.pop(); if (work.length) { const o = work[work.length - 1][0]; low.set(o, Math.min(low.get(o), low.get(v))); } } } }
    const sum = (A, B, f) => { let t = 0; const T = new Set(B); for (const e of A) for (const [q, k] of e[f]) if (T.has(q)) t += k; return t; }, pr = g => g.reduce((t, e) => t + e.pres, 0);
    for (let more = true, turns = 0; more && turns < 80; turns++) { // grupos que se relevan y nunca coinciden: el mismo personaje
      more = false; let bt = 2, bi = -1, bj = -1; const link = new Map(), at = new Map(); out.forEach((g, k) => g.forEach(e => at.set(e, k)));
      out.forEach((g, k) => g.forEach(e => { for (const [f, c] of e.go) { const m = at.get(f); if (m !== undefined && m !== k) { const q = Math.min(k, m) * 4096 + Math.max(k, m), v = link.get(q) || [0, 0]; v[k < m ? 0 : 1] += c; link.set(q, v); } } }));
      for (const [q, v] of link) { const a = q >> 12, b = q & 4095, t = v[0] + v[1]; if (!v[0] || !v[1] || t <= bt || out[a].no && out[a].no.has(out[b])) continue; if (sum(out[a], out[b], 'co') > Math.min(pr(out[a]), pr(out[b])) * .04) { (out[a].no = out[a].no || new Set()).add(out[b]); continue; } bt = t; bi = a; bj = b; }
      if (bi >= 0) { out[bi] = out[bi].concat(out[bj]); out.splice(bj, 1); more = true; }
    }
    groups = out.map(g => { // el grupo hereda el color que ya tuviera la mayoría
      const old = new Map(); let pres = 0, dup = 0; for (const e of g) { pres += e.pres; dup += e.dup; if (e.g) old.set(e.g.col, (old.get(e.g.col) || 0) + e.pres); }
      let col = -1, b = 0; for (const [k, v] of old) if (v > b) { b = v; col = k; } if (col < 0) col = nextCol++;
      let mine; for (const e of g) if (marks.c[e.p.key] !== undefined) mine = marks.c[e.p.key]; const hand = g.some(e => marks.h.includes(e.p.key));
      const G = { g, pres, col, mine, hand, dup: dup / pres, r: dup > pres * .08 ? 0 : follows(g) }; for (const e of g) e.g = G; return G;
    });
    // Todas las poses de quien tiene la pose G: lo que se releva con ella y nunca coincide con ella en pantalla
    const whole = G => { const B = new Set([G]); let all = [...G.g];
      for (let more = true; more;) { more = false; let bl = 1, bg = null; for (const X of groups) { if (B.has(X) || X.pres < 6 || X.dup > .08 || (X.mine !== undefined && !X.hand)) continue; const l = sum(all, X.g, 'go') + sum(X.g, all, 'go'); if (l > bl && sum(X.g, all, 'co') <= X.pres * .05) { bl = l; bg = X; } } if (bg) { B.add(bg); all = all.concat(bg.g); more = true; } }
      return [B, all]; };
    let best = null, bs = 0; const hand = groups.find(G => G.hand); for (const G of groups) G.s = 0;
    if (hand) best = whole(hand); else if (marks.h.length) { heroes = new Set(); return; }
    else for (const G of groups.filter(G => G.pres > 15 && G.dup < .08).sort((a, b) => b.pres - a.pres).slice(0, 12)) {
      const w = whole(G), pres = pr(w[1]) / Math.max(200, busy); /* los menús no cuentan */ G.w = pres; G.s = follows(w[1]) * Math.min(1, pres * 1.4) ** 2 * ([...w[0]].some(X => heroes.has(X.col)) ? 1.2 : 1); if (G.s > bs) { bs = G.s; best = w; }
    }
    if (!hand && bs < .06) { heroes = new Set(); return; }
    heroes = new Set([...best[0]].map(G => G.col)); for (const G of groups) if (!best[0].has(G) && G.pres > 20 && sum(G.g, best[1], 'by') > G.pres * .7) heroes.add(G.col); // y las piezas que van siempre pegadas a él
  }
  function follows(g) { // de 0 a 1: cuánto del movimiento explican las teclas
    const m = new Map(); for (const e of g) for (const [k, s] of e.sm) { const z = m.get(k) || [0, 0, 0, 0]; for (let i = 0; i < 4; i++) z[i] += s[i]; m.set(k, z); }
    let N = 0, q = 0, w = 0, X = 0, Y = 0, Q = 0; for (const z of m.values()) { if (z[0] < 4) continue; q++; N += z[0]; X += z[1]; Y += z[2]; Q += z[3]; w += z[3] - (z[1] * z[1] + z[2] * z[2]) / z[0]; }
    if (q < 2 || N < 45) return 0; const T = Q - (X * X + Y * Y) / N; if (T < N * 3) return 0; let a = 0, b = 0;
    for (const [k, z] of m) { const d = way.get(k); if (!d || z[0] < 4) continue; if (d[0]) { a += z[1] * d[0]; b += Math.abs(z[1]) + z[0]; } if (d[1]) { a += z[2] * d[1] * .5; b += (Math.abs(z[2]) + z[0]) * .5; } }
    const ok = b ? a / b : .4; return ok < .15 ? 0 : Math.max(0, 1 - w / (N - q) / (T / (N - 1))) * (.4 + ok);
  }
  P.isHero = p => { const e = info.get(p); return !!(e && e.g && heroes.has(e.g.col)); };
  // Lo que decide el usuario con un clic manda sobre lo medido. Se guarda por la dirección del gráfico, para reconocerlo otro día
  let marks = { h: [], c: {} };
  P.load = m => { marks = m && Array.isArray(m.h) && m.c ? { h: [...m.h], c: { ...m.c } } : { h: [], c: {} }; if (info.size) sort(); };
  P.save = () => marks;
  P.at = (HD, x, y) => { let b = null, bd = 14; const L = HD.inst(); for (const q of L) { const p = q.p; if (q.free || !p.ok) continue; const X = (q.x + p.x0) * 8, Y = q.y + p.y0, d = Math.max(X - x, x - X - p.w, 0) + Math.max(Y - y, y - Y - p.h, 0) + Math.hypot(x - X - p.w / 2, y - Y - p.h / 2) * .1; if (d < bd) { bd = d; b = p; } } return b; };
  P.setHero = p => { marks.h = [p.key]; const e = info.get(p); if (e) for (const f of e.g ? e.g.g : [e]) delete marks.c[f.p.key]; sort(); if (e && e.g) marks.h = [...new Set([p.key, ...e.g.g.map(f => f.p.key)])]; };
  P.setColor = (p, c) => { const e = of(p), g = e.g ? e.g.g : [e]; if (P.isHero(p) && c >= 0) return false; for (const f of g) if (c < 0) delete marks.c[f.p.key]; else marks.c[f.p.key] = c; if (c < 0 && g.some(f => marks.h.includes(f.p.key))) marks.h = []; sort(); return true; };
  P.colorOf = p => { const e = info.get(p); return e && e.g && e.g.mine !== undefined ? e.g.mine : -1; };
  P.found = () => heroes.size > 0;
  P.info = () => groups.slice().sort((a, b) => b.s - a.s).slice(0, 5).map(G => `${G.col}${heroes.has(G.col) ? '*' : ''}: ${G.g.length} poses r${G.r.toFixed(2)} p${(G.pres / n).toFixed(2)} dup${G.dup.toFixed(2)} entero${(G.w || 0).toFixed(2)} s${G.s.toFixed(2)}`).join(', ');

  // Recolorea en la imagen ya filtrada: sólo los puntos del dibujo que tienen el color común de los personajes
  P.paint = (HD, D, S, o, out, PAL) => {
    const from = PAL[o.colorFijo], L = HD.inst(), own = HD.owner, dark = D.darkInk(o);
    for (let id = 0; id < L.length; id++) {
      const q = L[id], p = q.p; if (q.free || !p.ok) continue; const e = info.get(p); if (!e || !e.g) continue; const h = heroes.has(e.g.col); const my = e.g.mine; if (!h && my === undefined && o.color2 !== 'varios') continue;
      const to = PAL[h ? o.colorProta : my !== undefined ? my : FIX.filter(k => k !== o.colorProta)[e.g.col % (FIX.length - 1)]];
      for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const v = p.d[y * p.w + x]; if (!v) continue; const X = (q.x + p.x0) * 8 + x, Y = q.y + p.y0 + y; if (X < 0 || X > 255 || Y < 0 || Y > 191 || own[Y * W + (X >> 3)] !== id) continue; const at = S.vattr[Y * W + (X >> 3)]; if ((at & 7) === (at >> 3 & 7)) continue; out[Y * 256 + X] = (v === 2) !== dark ? to : PAL[0]; }
    }
  };
  return P;
} };
})(typeof window !== 'undefined' ? window : globalThis);
