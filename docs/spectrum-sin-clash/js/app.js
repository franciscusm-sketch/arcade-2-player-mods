(function () {
'use strict';
const $ = id => document.getElementById(id), F = ZXFormats, DEF = ZXDeclash.DEFAULTS;
const AC = window.AudioContext || window.webkitAudioContext;
let actx = null, nextT = 0, gain = null; const RATE = 44100;
const S = createSpectrum(ZX_ROMS, RATE), D = ZXDeclash.create();
let opt = { ...DEF }, paused = false, demo = null, game = { id: 'basic', name: 'BASIC' }, muted = false, saved = null, bypass = false, typing = [];
const out = new Uint32Array(256 * 192), PAL = ZXDeclash.PAL;
const cA = $('scr').getContext('2d'), cB = $('orig').getContext('2d'), iA = cA.createImageData(320, 240), iB = cB.createImageData(320, 240);
const bA = new Uint32Array(iA.data.buffer), bB = new Uint32Array(iB.data.buffer);

// Cada método tiene varias versiones. Una versión sólo es un juego de ajustes: todos se pueden retocar en «Ajustes avanzados».
const BASE = { color2: '', auto: false, tecnica: 'fondo', cajas: false, color: 'juego', hueco: 'papel', interior: true, rastreo: true, siluetas: true, biblioteca: true };
const METHODS = [
  { n: 'Automático', c: 'Recomendado. Elige solo según el juego', h: 'Mira si el juego da color a sus personajes. Si lo hace, usa el método 1; si no, el 3. Tarda unos segundos en decidirse.', v: [['', '', { auto: true }]] },
  { n: 'Método 1: limpiar el fondo', c: 'El color de los personajes ya no mancha el decorado', h: 'Para juegos con personajes de colores, como Ghosts\'n Goblins, Sabre Wulf o Who Dares Wins II.', v: [
    ['Normal', 'La que mejor va en general.', {}],
    ['Con dibujo', 'Deja ver el dibujo del decorado alrededor del personaje, en vez de un borde liso.', { hueco: 'fondo' }],
    ['Un color', 'Cada personaje se queda con un solo color, el que más usa.', { color: 'uno' }],
    ['Transparente', 'El fondo se ve a través de los huecos del personaje.', { interior: false }],
    ['Sencilla', 'Sólo compara con el fondo, sin analizar el programa. Prueba si las otras se equivocan.', { rastreo: false, siluetas: false, biblioteca: false }]] },
  { n: 'Método 2: quitar recuadros', c: 'Además borra los recuadros de color que no se mueven', h: 'Para juegos con objetos o personajes parados dentro de un recuadro de color. Puede borrar algo de decorado.', v: [
    ['Normal', 'Recuadros pequeños y medianos.', { cajas: true, cajaMax: 24 }],
    ['Sólo pequeños', 'Menos riesgo de borrar decorado.', { cajas: true, cajaMax: 8 }],
    ['Grandes', 'También recuadros grandes.', { cajas: true, cajaMax: 60 }]] },
  { n: 'Método 3: colorear personajes', c: 'Les pone un color para que destaquen', h: 'Para juegos cuyos personajes toman el color del fondo, como Cobra, Renegade o Rastan.', v: [
    ['Todos igual', 'Un solo color, el que elijas. Es la más estable.', { color: 'neutro' }],
    ['Uno a cada uno (antigua)', 'Reparte colores distintos, pero pueden cambiar. Mejor «Un color por personaje».', { color: 'auto' }],
    ['Protagonista aparte', 'Averigua quién eres tú, porque es el que se mueve con tus teclas, y le da otro color. Si se equivoca, pulsa sobre tu personaje.', { color: 'neutro', color2: 'prota' }],
    ['Un color por personaje', 'Cada tipo de personaje con un color que no cambia. Pulsa sobre uno para elegir el suyo.', { color: 'neutro', color2: 'varios' }],
    ['Sin explorar', 'Como la primera, pero sin buscar gráficos en la memoria. Prueba si colorea trozos de decorado.', { color: 'neutro', biblioteca: false }],
    ['Todo lo que se mueve', 'Colorea cualquier cosa que cambie, sin analizar el programa.', { color: 'fijo', rastreo: false, siluetas: false, biblioteca: false }]] },
  { n: 'Método 4: memoria de color', c: 'Cada punto recuerda su color. No necesita aprender', h: 'Funciona desde el primer instante, pero deja más rastros. Útil si los demás fallan.', v: [['', '', { tecnica: 'memoria' }]] },
  { n: 'Sin filtro', c: 'Como la máquina real', h: 'El juego tal como se veía en un Spectrum.', v: [['', '', { tecnica: 'original' }]] }
];
const full = o => o.tecnica && o.tecnica !== 'fondo' ? { auto: false, ...o } : { ...BASE, ...o };
const fits = o => Object.entries(full(o)).every(([k, v]) => (opt.auto && o.auto && k === 'color') || opt[k] === v);

// ---- almacenamiento ----
const store = { get(k, d) { try { return JSON.parse(localStorage.getItem(k)) || d; } catch (e) { return d; } }, set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} } };
let profiles = store.get('zx-perfiles', {});
function saveProfile() { const { vista, ...o } = opt; profiles[game.id] = { v: 2, nombre: game.name, opciones: o }; store.set('zx-perfiles', profiles); showProf(); }
function showProf() { $('prof').textContent = game.name + (profiles[game.id] ? ': ajustes propios guardados.' : ': ajustes por defecto. Lo que cambies se guarda para este juego.'); }
function loadProfile() {
  const p = profiles[game.id]; if (p && !p.v && p.opciones.color === 'auto') { p.opciones.color = 'neutro'; p.opciones.colorFijo = 15; } // el modo antiguo cambiaba de color
  if (p && p.opciones.auto === undefined) p.opciones.auto = false;
  autoN = 0; flood = 0; flooded = false;
  opt = { ...DEF, ...(p ? p.opciones : {}) }; D.reset(); S.setTrace(opt.rastreo); syncUI(); showProf(); }
function hash(d) { let h = 2166136261; for (let i = 0; i < d.length; i++) h = Math.imul(h ^ d[i], 16777619); return (h >>> 0).toString(16) + '-' + d.length; }

// ---- interfaz ----
function status(t, err) { $('status').textContent = t; $('status').className = err ? 'err' : ''; }
function use(o) { Object.assign(opt, full(o)); if (o.auto) autoN = 0; flood = 0; flooded = false; bypass = false; $('capA').textContent = 'Con filtro'; changed(); }
METHODS.forEach(m => {
  const b = document.createElement('button'); b.setAttribute('role', 'radio'); b.dataset.h = m.h; b.innerHTML = m.n + '<small>' + m.c + '</small>';
  b.onclick = () => use(m.v[0][2]); $('methods').append(b);
});
for (let i = 0; i < 16; i++) { if (i === 8) continue; const b = document.createElement('button'); const v = i & 8 ? 255 : 205; b.style.background = `rgb(${i & 2 ? v : 0},${i & 4 ? v : 0},${i & 1 ? v : 0})`; b.dataset.c = i; b.setAttribute('aria-label', 'Color ' + i); b.onclick = () => { opt.colorFijo = i; changed(); }; $('sw').append(b); const h = b.cloneNode(); h.onclick = () => { opt.colorProta = i; changed(); }; $('sw2').append(h); }
const ctl = [...document.querySelectorAll('[data-o]')];
ctl.forEach(e => e.addEventListener('input', () => { if (e.dataset.o === 'color') opt.auto = false; opt[e.dataset.o] = e.type === 'checkbox' ? e.checked : e.type === 'range' ? +e.value : e.value; changed(); }));
function changed() { S.setTrace(opt.rastreo); syncUI(); saveProfile(); if (paused) { filter(); who(); draw(); } }
function syncUI() {
  ctl.forEach(e => { const v = opt[e.dataset.o]; if (e.type === 'checkbox') e.checked = v; else e.value = v; if (e.type === 'range') e.nextElementSibling.textContent = v; });
  // método activo: el que coincide del todo o, si se ha retocado algo, el que usa la misma técnica
  let mi = METHODS.findIndex(m => m.v.some(v => fits(v[2])));
  if (mi < 0) mi = opt.auto ? 0 : opt.tecnica === 'memoria' ? 4 : opt.tecnica === 'original' ? 5 : opt.cajas ? 2 : opt.color === 'juego' || opt.color === 'uno' ? 1 : 3;
  [...$('methods').children].forEach((b, i) => b.setAttribute('aria-checked', i === mi));
  if ($('versions').dataset.m !== '' + mi) {
    $('versions').dataset.m = mi; $('versions').innerHTML = ''; const V = METHODS[mi].v;
    if (V.length > 1) V.forEach(([n, h, o]) => { const b = document.createElement('button'); b.setAttribute('role', 'radio'); b.dataset.h = h; b.textContent = n; b.onclick = () => use(o); $('versions').append(b); });
  }
  $('methods').children[0].lastChild.textContent = opt.auto ? 'Recomendado. Ahora usa: ' + (opt.color === 'neutro' ? 'colorear personajes' : 'limpiar el fondo') : METHODS[0].c;
  [...$('versions').children].forEach((b, i) => b.setAttribute('aria-checked', fits(METHODS[mi].v[i][2])));
  $('colbox').hidden = opt.tecnica !== 'fondo' || !(opt.color === 'fijo' || opt.color === 'neutro');
  pickTiles(); $('mpon').checked = opt.paisaje !== false; $('hdmode').value = opt.hd || 'no';
  $('fixneg').setAttribute('aria-pressed', opt.trazo !== 'auto');
  $('fixhud').textContent = opt.filasArriba || opt.filasAbajo ? 'Marcador protegido (pulsa para quitar)' : 'El marcador sale mal';
  $('herobox').hidden = !opt.color2 || $('colbox').hidden; [...$('sw2').children].forEach(b => b.setAttribute('aria-pressed', +b.dataset.c === opt.colorProta));
  [...$('sw').children].forEach(b => b.setAttribute('aria-pressed', +b.dataset.c === opt.colorFijo));
}
// ---- pintar sprites con el ratón ----
let picked = 0, pose = null; // pose: el personaje pulsado, en las versiones de js/prota.js
function saveWho() { const a = store.get('zx-prota', {}); a[game.id] = PR.save(); store.set('zx-prota', a); if (paused) { filter(); who(); draw(); } }
const PMSG = 'Pulsa un personaje en la imagen con filtro para cambiarle el color.';
let aim = false; // esperando un clic en el marcador
function setAim(v) { aim = v; document.body.classList.toggle('aim', v); $('fixhud').setAttribute('aria-pressed', v); }
function closePick(t) { picked = 0; pose = null; $('pick').hidden = true; $('pickmsg').textContent = typeof t === 'string' ? t : PMSG; }
function showPose() { $('pick').hidden = false; $('phero').hidden = false; $('ponlyrow').hidden = true; $('pickmsg').textContent = PR.isHero(pose) ? 'Éste es el protagonista. Su color se elige a la derecha.' : ''; [...$('psw').children].forEach(b => b.setAttribute('aria-pressed', +b.dataset.c === (PR.isHero(pose) ? opt.colorProta : PR.colorOf(pose)))); }
function showPick() { $('phero').hidden = true; $('ponlyrow').hidden = false; const K = D.classInfo(picked); if (!K) return closePick(); $('pick').hidden = false; $('pickmsg').textContent = ''; [...$('psw').children].forEach(b => b.setAttribute('aria-pressed', K.user && +b.dataset.c === K.ink)); }
function setPick(ink) { if (pose) { if (ink >= 0 && PR.isHero(pose)) { opt.colorProta = ink; changed(); } else { PR.setColor(pose, ink); saveWho(); } return showPose(); }
  picked = D.setClassInk(picked, ink, $('ponly').checked) || picked; $('ponly').checked = false; showPick(); saveRoutines(); if (paused) { filter(); draw(); } }
[...$('sw').children].forEach(b => { const c = b.cloneNode(); c.onclick = () => setPick(+c.dataset.c); $('psw').append(c); });
$('pauto').onclick = () => { $('ponly').checked = false; setPick(-1); }; $('pclose').onclick = () => closePick(); $('phero').onclick = () => { if (!pose) return; PR.setHero(pose); saveWho(); closePick('Hecho: ése es el protagonista. Sus demás poses se van añadiendo mientras juegas.'); };
$('scr').addEventListener('click', e => {
  const r = $('scr').getBoundingClientRect(), x = (e.clientX - r.left) / r.width * 320 - 32, y = (e.clientY - r.top) / r.height * 240 - 24;
  if (aim) {
    const row = Math.max(0, Math.min(23, y >> 3)); if (row < 12) opt.filasArriba = Math.min(12, row + 1); else opt.filasAbajo = Math.min(12, 24 - row);
    setAim(false); changed(); return closePick('Marcador protegido: esa zona se verá siempre como el original.');
  }
  if (opt.tecnica !== 'fondo') return closePick('Para pintar personajes elige antes «Automático» o los métodos 1 a 3.');
  if (opt.color2 && opt.color === 'neutro') { pose = PR.at(HD, x, y); return pose ? showPose() : closePick('Ahí no reconozco ningún personaje. Prueba mientras se mueve, o pausa el juego y pulsa encima.'); }
  picked = D.pick(x, y); if (picked) showPick(); else closePick('Ahí no reconozco ningún personaje. Prueba mientras se mueve, o pausa el juego y pulsa encima.');
});
$('cmp').onchange = () => { $('views').className = $('cmp').checked ? 'views' : 'views one'; };
$('fixcol').onclick = () => { use(METHODS[3].v[0][2]); closePick('Método 3 activado. Elige el color a la derecha, o pulsa un personaje para darle uno propio.'); };
$('fixpaint').onclick = () => { if (opt.tecnica !== 'fondo') use({ auto: true }); closePick('Pulsa ahora el personaje en la imagen con filtro. Si se mueve mucho, usa antes «Pausa».'); $('scr').scrollIntoView({ block: 'nearest' }); };
$('fixneg').onclick = () => { opt.trazo = opt.trazo !== 'auto' ? 'auto' : D.lineArt() ? 'claro' : 'negro'; if (opt.tecnica !== 'fondo' || (!opt.auto && opt.color === 'juego')) use(METHODS[3].v[0][2]); else changed(); closePick('Dibujo de los personajes: ' + { auto: 'automático', negro: 'línea negra', claro: 'cuerpo claro' }[opt.trazo] + '.'); };
$('fixhud').onclick = () => {
  if (opt.filasArriba || opt.filasAbajo) { opt.filasArriba = opt.filasAbajo = 0; setAim(false); changed(); return closePick(); }
  setAim(!aim); closePick(aim ? 'Pulsa en la imagen con filtro el borde del marcador que toca con el juego.' : PMSG);
};
$('relearn').onclick = () => { D.reset(); D.setRoutines(null); D.setGraphics(null); autoN = 0; flood = 0; flooded = false; closePick('Aprendiendo de nuevo. Juega unos segundos.'); if (paused) { filter(); draw(); } };
$('pause').onclick = () => { paused = !paused; $('pause').textContent = paused ? 'Seguir' : 'Pausa'; };
$('step').onclick = () => { paused = true; $('pause').textContent = 'Seguir'; oneFrame(); draw(); };
$('mute').onclick = () => { muted = !muted; $('mute').textContent = 'Sonido: ' + (muted ? 'no' : 'sí'); $('mute').setAttribute('aria-pressed', muted); if (gain) gain.gain.value = muted ? 0 : .5; };
$('cap').onchange = () => { S.capture = $('cap').value; };
$('trap').onchange = () => { S.tapeTrap = $('trap').checked; };
$('model').onchange = () => boot(+$('model').value);
$('reset').onclick = () => boot(+$('model').value);
$('demo').onclick = startDemo;
// ---- demo por escenas ----
const SC = ZXDemoEscenas.SCENES; let scene = 1;
SC.forEach((q, i) => { const b = document.createElement('button'); b.setAttribute('role', 'radio'); b.textContent = (i + 1) + '. ' + q.n; b.onclick = () => startScene(i); $('slist').append(b); });
function startScene(i) { setFast(false);
  scene = i; $('zip').hidden = true; typing = []; S.tape = null; $('tape').hidden = true; S.reset(48); setGame('demo2-' + i + '-' + $('sstyle').value, 'Demo 2: ' + SC[i].n);
  demo = ZXDemoEscenas(S, i, $('sstyle').value); $('scenes').hidden = false; hdText(); mpText(); $('stext').textContent = SC[i].t; $('srec').textContent = 'Usar el método ' + SC[i].m;
  [...$('slist').children].forEach((b, k) => b.setAttribute('aria-checked', k === i)); status('Mueve al personaje con las flechas o QAOP. Si no tocas nada, se mueve solo.'); if (paused) $('pause').click();
}
$('srec').onclick = () => use(METHODS[SC[scene].m].v[0][2]); $('sstyle').onchange = () => startScene(scene); $('demo2').onclick = () => startScene(scene);
// Rutinas del juego ya clasificadas (sprite / decorado): se recuerdan entre partidas
try { localStorage.removeItem('zx-graficos'); } catch (e) {} // lo aprendido con el método antiguo ya no vale
let known = store.get('zx-rutinas', {}), graphics = store.get('zx-graficos2', {});
function saveRoutines() { if (game.id === 'basic') return; const l = D.getRoutines(); if (l.length) { known[game.id] = l.slice(0, 500); store.set('zx-rutinas', known); }
  const g = D.getGraphics(); if (g.c.length) {
    delete graphics[game.id]; graphics[game.id] = g; // el último usado, al final
    const ids = Object.keys(graphics), plain = ids.filter(i => i !== game.id && !(graphics[i].k || []).some(k => k && (k[1] & 1)));
    if (ids.length > 30 && plain.length) delete graphics[plain[0]]; // se olvida antes lo que no tiene colores pintados a mano
 store.set('zx-graficos2', graphics); }
}
addEventListener('pagehide', saveRoutines); setInterval(saveRoutines, 15000);
function setGame(id, name) { hdSave(); $('scenes').hidden = !id.startsWith('demo2'); saveRoutines(); D.setRoutines(known[id]); D.setGraphics(graphics[id]); closePick(); game = { id, name }; PR.reset(); PR.load(store.get('zx-prota', {})[id]); saved = null; $('load').disabled = true; loadProfile(); hdLoad(id); }
function boot(m) { $('zip').hidden = true; demo = null; typing = []; S.tape = null; S.reset(m); $('tape').hidden = true; setGame('basic', 'BASIC'); status('Spectrum ' + m + 'K.'); }
function startDemo() { setFast(false);
  $('zip').hidden = true;
  typing = []; S.tape = null; $('tape').hidden = true; S.reset(48); setGame('demo', 'Demo'); demo = ZXDemo(S); hdText(); mpText();
  status('Demo: mueve al personaje blanco con las flechas o QAOP y crúzalo por los árboles.');
}
function snapshot() { return { model: S.model, port: S.port7ffd, ram: S.ram.map(r => r.slice()), cpu: S.cpu.getState(), t: S.cpu.t, border: S.border }; }
$('save').onclick = () => { if (demo) return status('En la demo no hay puntos de guardado.'); saved = snapshot(); $('load').disabled = false; status('Punto guardado (dura mientras la página esté abierta).'); };
$('load').onclick = () => { if (!saved || demo) return; S.setModel(saved.model); S.ram.forEach((r, i) => r.set(saved.ram[i])); S.page(saved.port); S.cpu.setState(saved.cpu); S.cpu.t = saved.t; S.border = saved.border; D.reset(); if (paused) { oneFrame(); draw(); } };

// ---- sprites a más resolución ----
const HD = ZXHD.create(), MP = ZXMap.create(), PR = ZXProta.create(), TLS = { trazos: ZXTiles.create(HD.grid), bloques: ZXTiles.create(HD.grid, 'bloques'), losetas: ZXTiles.create(HD.grid, 'losetas') }, hdOut = new Uint32Array(1024 * 768), hdImg = new ImageData(1024, 768), hdTmp = document.createElement('canvas'); hdTmp.width = 320; hdTmp.height = 240; const hdT = hdTmp.getContext('2d');
let TL = HD.tiles = TLS.trazos; // la forma de buscar piezas elegida para este juego
function pickTiles() { if (!$('tlmode')) return; const t = TLS[opt.piezas] || TLS.trazos; $('tlmode').value = Object.keys(TLS).find(k => TLS[k] === t); if (t === TL) return; TL = HD.tiles = t; for (const m of MP.maps) m.auto = undefined; TL.touch(); tlText(); }
let hdDim = null, hdN = 0, hdSheet = null, hdGame = 0;
const idb = (mode, f) => new Promise(ok => { // guarda poses y hojas; si el navegador no deja, sigue sin guardar
  try { const r = indexedDB.open('zx-sprites', 1); r.onupgradeneeded = () => r.result.createObjectStore('h'); r.onerror = () => ok(null); r.onsuccess = () => { const db = r.result, t = db.transaction('h', mode), q = f(t.objectStore('h')); t.oncomplete = () => { db.close(); ok(q.result); }; t.onerror = t.onabort = () => { db.close(); ok(null); }; }; } catch (e) { ok(null); }
});
function hdSave() { if (demo || game.id === 'basic' || !(HD.poses().length || MP.maps.length || mpSrc.length)) return; idb('readwrite', s => s.put({ p: HD.export(), s: hdSheet, dim: hdDim, m: MP.export(), src: mpSrc.map(q => ({ id: q.id, blob: q.blob })), t: TLS.trazos.export(), tb: TLS.bloques.export(), tl: TLS.losetas.export() }, game.id)); }
async function hdLoad(id) {
  const me = ++hdGame; HD.reset(); MP.reset(); for (const k in TLS) TLS[k].reset(); mpSrc = []; mpLast = null; hdSheet = null; hdText(); mpText(); const r = await idb('readonly', s => s.get(id)); if (!r || demo || me !== hdGame) return;
  HD.import(r.p); MP.import(r.m); TLS.trazos.import(r.t); TLS.bloques.import(r.tb); TLS.losetas.import(r.tl); tlText(); mpRestore(r.src, id); hdSheet = r.s || null; hdDim = r.dim || null; if (hdSheet) HD.loadSheet(hdSheet.data, hdSheet.w, hdSheet.h); hdText();
}
function hdText(t) { $('hdmsg').textContent = t || (demo ? 'No funciona con las demos: abre un juego.' : !S.merge ? '' : HD.poses().length ? `${HD.poses().length} poses reconocidas${HD.arts() ? '. Hoja importada' : ''}.${hdUse() && $('cmp').checked ? ' Para verlo más grande, quita «Comparar con el original».' : ''}` : 'Aún sin poses. Juega un poco para que aparezcan.'); }
// ---- Carpeta de hojas y paisajes ----
// El navegador sólo deja escribir en una carpeta que haya elegido la persona. Se elige una vez y se recuerda
let outDir = null; idb('readonly', s => s.get('#carpeta')).then(h => { outDir = h || null; dirText(); });
const dirText = () => { $('dirmsg').textContent = !window.showDirectoryPicker ? 'Este navegador no permite elegir carpeta: las imágenes van a Descargas. En Chrome o Edge sí se puede.' : outDir ? `Se guardan en la carpeta «${outDir.name}», en una subcarpeta con el nombre de cada juego. Lo redibujado va en su carpeta «Remix», con el mismo nombre y « - remix» al final.` : 'Sin carpeta elegida: te la pediré la primera vez que exportes.'; };
async function pickDir() { try { outDir = await showDirectoryPicker({ id: 'hojas', mode: 'readwrite' }); idb('readwrite', s => s.put(outDir, '#carpeta')); } catch (e) { return false; } finally { dirText(); } return true; }
async function saveImage(c, name) { // devuelve dónde ha quedado. Nunca pisa un archivo que ya exista: puede ser uno redibujado
  if (window.showDirectoryPicker) try {
    if (!outDir) await pickDir(); if (outDir && await outDir.queryPermission({ mode: 'readwrite' }) !== 'granted') await outDir.requestPermission({ mode: 'readwrite' });
    if (outDir) {
      const dir = await gameDir(true); await dir.getDirectoryHandle(REMIX, { create: true }); const b = await new Promise(ok => c.toBlob(ok)); let f = name; for (let i = 1; ; i++) { try { await dir.getFileHandle(f); } catch (e) { if (e.name === 'NotFoundError') break; throw e; } f = name.replace(/\.png$/, ` (${i}).png`); }
      const w = await (await dir.getFileHandle(f, { create: true })).createWritable(); await w.write(b); await w.close(); return `«${f}» guardado en la carpeta «${dirName()}».`;
    }
  } catch (e) { /* carpeta borrada o permiso denegado: a Descargas */ }
  const b = await new Promise(ok => c.toBlob(ok)), a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = name; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 1000); return outDir ? `No he podido escribir en «${outDir.name}»: «${name}» está en Descargas.` : `«${name}» está en Descargas.`;
}
const REMIX = 'Remix'; // dentro de la carpeta de cada juego, para lo redibujado
async function openImage(input) { // abre el selector de archivos ya en la carpeta del juego; si hay algo en su carpeta Remix, en ésa
  if (!outDir || !window.showOpenFilePicker) return input.click();
  let at = outDir; try { at = await gameDir(false); const r = await at.getDirectoryHandle(REMIX); for await (const h of r.values()) if (h.kind === 'file') { at = r; break; } } catch (e) { /* aún no hay nada de este juego, o falta permiso */ }
  try { const l = await showOpenFilePicker({ startIn: at, multiple: input.multiple, types: [{ description: 'Imágenes', accept: { 'image/*': ['.png', '.jpg', '.jpeg', '.webp'] } }] }), d = new DataTransfer(); for (const h of l) d.items.add(await h.getFile()); input.files = d.files; input.dispatchEvent(new Event('change')); } catch (e) { if (e.name !== 'AbortError') input.click(); }
}
const cleanName = () => { const f = t => t.normalize('NFD').replace(/[^\w -]/g, '').replace(/ +/g, ' ').trim(); return f(game.name.replace(/[([].*$/, '')) || f(game.name) || 'juego'; }; // sin lo que va entre paréntesis: año, editora...
const dirName = () => outDir.name === cleanName() ? outDir.name : outDir.name + '\\' + cleanName();
const gameDir = make => outDir.name === cleanName() ? outDir : outDir.getDirectoryHandle(cleanName(), { create: make }); // una subcarpeta por juego
// Lo que hay que pedirle a la IA al darle una hoja. Es el mismo texto que está en la web
const IA = `Redibuja esta hoja de sprites de un juego de ZX Spectrum con más detalle, volumen y color. Tiene que seguir siendo el mismo personaje en cada casilla, con la misma postura.

La imagen la va a leer un programa, así que la estructura no puede cambiar:
- Entrega un PNG del mismo ancho y alto que el original. No lo escales, no lo recortes y no añadas bordes.
- Cada dibujo se queda en su sitio, con el mismo tamaño, la misma silueta y la misma postura. No muevas, añadas, quites ni reordenes ninguno.
- Las tiras de cuadritos blancos y negros son un código. Cópialas exactamente, píxel a píxel, sin suavizarlas ni cambiarles el color.
- Copia también igual las letras de las filas, los números de las columnas y el texto rojo.
- Conserva la transparencia. No pongas fondo, sombras, brillos ni halos alrededor de los dibujos.
- Pinta sólo dentro de la silueta de cada dibujo, con los bordes nítidos.
- El mismo personaje lleva los mismos colores y la misma luz en todas sus casillas.

Antes de entregarla, comprueba que el tamaño, las posiciones, las tiras de cuadritos y la transparencia son los del original. Si no puedes garantizar algo en una casilla, déjala como estaba y dime cuál es (por ejemplo, B3).`;
$('iacopy').onclick = async () => { let ok = true; try { await navigator.clipboard.writeText(IA); } catch (e) { const t = document.createElement('textarea'); t.value = IA; document.body.append(t); t.select(); ok = document.execCommand('copy'); t.remove(); } $('dirmsg').textContent = ok ? 'Instrucciones copiadas. Pégalas en la IA junto con la hoja.' : 'El navegador no me deja copiar. Tienes el texto en la web, en «Pedírselo a una IA».'; };
$('dirpick').onclick = () => window.showDirectoryPicker ? pickDir() : dirText();
const mpUse = () => opt.paisaje && (MP.arts() > 0 || TL.arts() > 0);
const hdUse = () => ((opt.hd && opt.hd !== 'no') || mpUse()) && !demo && !bypass && opt.tecnica !== 'original';
$('hdmode').onchange = () => { opt.hd = $('hdmode').value; if (opt.hd !== 'no' && opt.tecnica === 'original') Object.assign(opt, full({ auto: true })); changed(); };
$('hdexp').onclick = () => {
  const s = demo ? null : HD.sheet(D.darkInk(opt)); if (!s) return hdText(demo ? '' : 'Todavía no reconozco ninguna pose. Juega un poco, o puede que este juego no sea compatible.');
  const c = document.createElement('canvas'); c.width = s.w; c.height = s.h; const x = c.getContext('2d'); x.putImageData(new ImageData(s.data, s.w, s.h), 0, 0);
  x.fillStyle = '#e33'; x.font = '12px sans-serif'; x.fillText('No cambies el tamaño de la imagen ni las tiras de cuadritos.', s.x, 18); HD.grid.label(x, s);
  hdDim = [s.w, s.h];
  saveImage(c, cleanName() + ' - sprites.png').then(t => { hdSave(); hdText(`${s.n} poses exportadas. ${t} Redibuja encima y pulsa «Importar hoja».`); });
};
$('hdimp').onclick = () => demo ? hdText() : openImage($('hdfile'));
$('hdfile').onchange = async e => {
  const f = e.target.files[0]; e.target.value = ''; if (!f) return;
  try {
    const b = await createImageBitmap(f, { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }), c = document.createElement('canvas'); c.width = b.width; c.height = b.height; const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(b, 0, 0);
    let im = x.getImageData(0, 0, c.width, c.height), r = HD.loadSheet(im.data, im.width, im.height);
    if (!r && hdDim && Math.abs(b.width / b.height / (hdDim[0] / hdDim[1]) - 1) < .03) { c.width = hdDim[0]; c.height = hdDim[1]; x.drawImage(b, 0, 0, c.width, c.height); im = x.getImageData(0, 0, c.width, c.height); r = HD.loadSheet(im.data, im.width, im.height); } // vuelve a otro tamaño
    if (!r) return hdText('No reconozco esa hoja: las tiras de cuadritos no se leen o ha cambiado de tamaño.');
    hdSheet = { data: im.data, w: im.width, h: im.height }; hdSave(); if (!opt.hd || opt.hd === 'no') { opt.hd = 'mine'; changed(); }
    hdText(`Hoja importada: ${r.total} casillas, ${r.mine} redibujadas${r.bad ? `. ${r.bad} no se han podido leer, porque su tira de cuadritos está dañada: ${r.where.slice(0, 12).join(', ')}${r.bad > 12 ? '…' : ''}` : ''}.`);
  } catch (x) { hdText('No se ha podido leer la imagen.'); }
};
addEventListener('pagehide', hdSave); addEventListener('visibilitychange', () => { if (document.hidden) hdSave(); });
let hdSaved = 0; setInterval(() => { const n = game && !demo && !paused ? HD.poses().length * 1e6 + MP.maps.reduce((t, m) => t + (m.seen / 300 | 0) + 1, 0) : hdSaved; if (n !== hdSaved) { hdSaved = n; hdSave(); } }, 15000); // al cerrar la página a veces no da tiempo
// ---- decorado ----
let mpLast = null;
function mpText(t) {
  if (t) { $('mpmsg').textContent = t; return; } const m = MP.cur, a = m && MP.area(m);
  $('mpmsg').textContent = demo ? 'No funciona con las demos: abre un juego.' : a ? `Mapa actual: ${a.w} × ${a.h} puntos${MP.arts() ? `. Paisajes importados: ${MP.arts()}` : ''}.` : 'Aún sin mapa. Muévete por el juego para que se vaya formando.';
}
const toCanvas = im => { const c = document.createElement('canvas'); c.width = im.w; c.height = im.h; c.getContext('2d').putImageData(new ImageData(im.data, im.w, im.h), 0, 0); return c; };
const mpName = a => `${cleanName()} - paisaje ${a.id} x${a.x} y${a.y} w${a.w} h${a.h}.png`;
// Lámina con trozos originales al lado de cómo quedaron redibujados: para que la IA mantenga el estilo en los niveles nuevos
let mpRefDone = '';
function mpRef() {
  const L = MP.samples(3); if (!L.length) return null; const key = game.id + [...new Set(L.map(q => q.meta && q.meta.id))].sort().join(); if (key === mpRefDone) return null; mpRefDone = key;
  const w = Math.max(...L.map(q => q.a.w)) * 4, c = document.createElement('canvas'), H = L.reduce((n, q) => n + q.a.h * 4 + 24, 72); c.width = w * 2 + 72; c.height = H; const x = c.getContext('2d'); x.fillStyle = '#222'; x.fillRect(0, 0, c.width, H); x.fillStyle = '#fff'; x.font = 'bold 32px sans-serif'; x.fillText('ORIGINAL', 24, 46); x.fillText('REDIBUJADO (este es el estilo)', w + 48, 46);
  let y = 72; for (const q of L) { x.drawImage(toCanvas(MP.image(q.a)), 24, y); x.drawImage(toCanvas({ w: q.a.w * 4, h: q.a.h * 4, data: q.art }), w + 48, y); y += q.a.h * 4 + 24; } return c;
}
async function mpExport(view) {
  if (demo) return mpText(); let L;
  if (view === 'todos') { L = MP.maps.filter(m => m === MP.cur || m.seen > 150).map(m => MP.area(m)).filter((a, i, l) => a && (a.w >= (MP.side().includes('1') ? 100 : 150) || l.length === 1)); if (!L.length) return mpText(); }
  else { const m = MP.cur || (!view && MP.maps.slice().sort((a, b) => b.seen - a.seen)[0]), a = view === 'falta' ? MP.missing() : m && MP.area(m, view); if (!a) return mpText(view === 'falta' ? 'A este mapa no le falta nada de lo que has recorrido.' : ''); L = [a]; }
  mpLast = L.length === 1 ? L[0] : null; const cs = L.map(a => [toCanvas(MP.image(a)), mpName(a)]), ref = mpRef(), rn = cleanName() + ' - referencia de estilo.png'; let t = '';
  for (const [c, n] of cs) { t = await saveImage(c, n); if (cs.length > 1 && !outDir) await new Promise(ok => setTimeout(ok, 300)); } if (ref) await saveImage(ref, rn);
  hdSave(); mpText((cs.length > 1 ? `${cs.length} mapas exportados ${outDir ? `en la carpeta «${dirName()}»` : 'a Descargas'}.` : t) + (ref ? ' También una lámina «referencia de estilo»: dásela a la IA junto con el mapa para que mantenga el estilo.' : '') + ' Redibuja sin mover nada de sitio y pulsa «Importar paisaje»: puedes elegir varios a la vez.');
}
$('mpall').onclick = () => mpExport('todos'); $('mpmap').onclick = () => mpExport(false); $('mpmiss').onclick = () => mpExport('falta'); $('mpscr').onclick = () => mpExport(true); $('mpimp').onclick = () => demo ? mpText() : openImage($('mpfile'));
// Las imágenes importadas se guardan aparte: si una aún no encaja, o el juego empieza otro mapa, se vuelve a intentar solo
let mpSrc = [], mpTry = new Map(), mpBusy = false;
async function mpOpen(e) { if (e.bmp) return; e.bmp = await createImageBitmap(e.blob); const z = e.z = Math.min(1, 1400 / e.bmp.width), c = document.createElement('canvas'); c.width = Math.round(e.bmp.width * z); c.height = Math.round(e.bmp.height * z); const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(e.bmp, 0, 0, c.width, c.height); e.w = c.width; e.h = c.height; e.src = x.getImageData(0, 0, c.width, c.height).data; }
function mpDraw(e, r) { // r: de qué rectángulo de la imagen sale el trozo r.a del mapa
  const A = r.a, z = e.z, o = document.createElement('canvas'), W = o.width = A.w * 4, H = o.height = A.h * 4, x = o.getContext('2d', { willReadFrequently: true }); x.imageSmoothingQuality = 'high'; x.fillRect(0, 0, W, H); x.drawImage(e.bmp, r.tx / z, r.ty / z, A.w * r.sx / z, A.h * r.sy / z, 0, 0, W, H);
  const px = x.getImageData(0, 0, W, H).data; if (r.bg) MP.toBlack(A, px, r.bg); if (!MP.put(A, px, { id: e.id, r })) return false;
  e.base = { r, px: MP.maps.find(m => m.id === A.id).patches.at(-1).px }; return true;
}
function mpPlace(e, cands, hint) {
  if (!cands.length) return null; const f = MP.align(e.src, e.w, e.h, cands);
  // Si no se parece (cielo pintado entero, por ejemplo) pero el nombre y la proporción cuadran, se coloca tal cual
  const r = f && f.s >= (hint === undefined && cands.length === 1 && cands[0].w < 400 ? .6 : .5) ? f : hint && Math.abs(e.w / e.h / (hint.w / hint.h) - 1) < .04 ? { a: hint, sx: e.w / hint.w, sy: e.h / hint.h, tx: 0, ty: 0, s: 0 } : null; if (!r) return null;
  const l = Math.floor(r.tx / r.sx), d = Math.floor((e.w - r.tx) / r.sx - r.a.w), L = l > 8 ? l : 0, Q = d > 8 ? d : 0; if (r.a.w + L + Q <= 4096) { r.a = { ...r.a, x: r.a.x - L, w: r.a.w + L + Q }; r.tx -= L * r.sx; } // lo que trae a los lados, aunque no se haya recorrido
  if (e.base && r.s) { // la misma imagen en otra vuelta del nivel: se reutiliza lo ya dibujado, sólo cambia el sitio
    const b = e.base.r; if (Math.abs(b.sx / r.sx - 1) < .05 && b.a.w >= r.a.w * .7) { const x = Math.round(r.a.x - r.tx / r.sx + b.tx / b.sx), y = Math.round(r.a.y - r.ty / r.sy + b.ty / b.sy), a = { ...b.a, id: r.a.id, x, y }; if (Math.abs(y - r.a.y) < 9) return MP.put(a, null, { id: e.id, r: { ...b, a } }, e.base.px) ? r : null; }
  }
  return mpDraw(e, r) ? r : null;
}
$('mpfile').onchange = async e => {
  const l = [...e.target.files]; e.target.value = ''; let ok = 0, wait = 0, bad = 0, fit = 0; const gid = game.id;
  for (const f of l) try {
    const n = f.name.match(/paisaje[ _](\d+)[ _]x(-?\d+)[ _]y(-?\d+)[ _]w(\d+)[ _]h(\d+)/), named = n && { id: +n[1], x: +n[2], y: +n[3], w: +n[4], h: +n[5] }, has = q => { const m = q && MP.maps.find(m => m.id === q.id), A = m && MP.area(m); return !!A && A.x < q.x + q.w / 2 && A.x + A.w > q.x + q.w / 2 && Math.abs(A.h - q.h) < 17; }; // el número de mapa puede repetirse en otra partida
    const s = { id: f.name + f.size, blob: f }; await mpOpen(s); if (gid !== game.id) return; mpSrc = mpSrc.filter(q => q.id !== s.id).slice(-39); mpSrc.push(s); mpTry.clear();
    const r = mpPlace(s, [named, mpLast].filter(has).concat(MP.maps.map(m => MP.area(m)).filter(q => q && q.w >= 100 && q.w <= 4096)), [named, mpLast].find(has)); if (r) { ok++; fit = Math.round(r.s * 100); } else wait++;
  } catch (x) { bad++; }
  if (ok || wait) { opt.paisaje = true; changed(); hdSave(); }
  mpText([ok === 1 ? 'Paisaje importado' + (fit ? ` y encajado en su sitio (parecido: ${fit} %).` : '. Lo he colocado según el nombre del archivo; si no cuadra, es que se ha movido algo al redibujar.') : ok ? ok + ' paisajes importados.' : '', wait ? 'Paisaje guardado. Aún no encuentro dónde encaja: sigue jugando y se pondrá solo en cuanto lo reconozca.' : '', bad ? 'No se ha podido leer la imagen.' : ''].filter(Boolean).join(' '));
};
async function mpRetry() { // cada par de segundos, si lo que se ve no tiene paisaje y el mapa ha crecido
  if (mpBusy || !mpSrc.length || demo || paused || !MP.cur || MP.lost() || MP.covered()) return; const a = MP.around(); if (!a || a.w < 100) return; const key = a.id + ':' + (MP.cur.x >> 6), t = mpTry.get(key) || 0; if (t > 3) return; mpTry.set(key, t + 1); // cuatro intentos por zona
  mpBusy = true; const gid = game.id; try { let s = null, bs = 0; for (const q of mpSrc) { await mpOpen(q); if (gid !== game.id) break; const f = MP.align(q.src, q.w, q.h, [a]); if (f && f.s >= bs) { bs = f.s; s = q; } if (mpSrc.length > 1) await new Promise(ok => setTimeout(ok, 0)); } // con varios niveles importados, gana el que más se parece
    if (s && gid === game.id && MP.cur && MP.cur.id === a.id) { const r = mpPlace(s, [a]); if (r) { mpText(`Paisaje encajado en su sitio (parecido: ${Math.round(r.s * 100)} %).`); setTimeout(hdSave, 4000); } } } catch (x) {} mpBusy = false;
}
async function mpRestore(l, gid) { mpSrc = l || []; mpTry.clear(); const todo = MP.todo || []; MP.todo = []; for (const t of todo) { const s = mpSrc.find(q => q.id === t.id); if (!s) continue; try { await mpOpen(s); if (gid !== game.id) return; mpDraw(s, t.r); } catch (x) {} } mpText(); }
// ---- Piezas del decorado ----
let tlSay = false; // hay un mensaje que no debe pisarse
function tlText(t) {
  tlSay = !!t; if (t) { $('tlmsg').textContent = t; return; } const n = TL.useful();
  $('tlmsg').textContent = demo ? '' : n > 3 ? `${TL.pieces().length} piezas reconocidas${TL.arts() ? `, ${TL.drawn()} redibujadas` : ''}.` : `Aún sin piezas. Pasea por varias pantallas. Si no salen, prueba las otras opciones del selector.`;
}
$('tlexp').onclick = async () => {
  if (demo) return tlText('No funciona con las demos: abre un juego.'); let L = TL.sheets(false); const rest = TL.drawn(); if (!L.length && rest) { L = TL.sheets(true); } if (!L.length) return tlText();
  const cs = L.map(s => { const c = toCanvas({ w: s.w, h: s.h, data: s.data }), x = c.getContext('2d'); x.fillStyle = '#e33'; x.font = '12px sans-serif'; x.fillText('No cambies el tamaño ni las tiras de cuadritos.', s.x, 18); HD.grid.label(x, s); return c; }), n = L.reduce((q, s) => q + s.n, 0); let t = '';
  for (let i = 0; i < cs.length; i++) { t = await saveImage(cs[i], `${cleanName()} - ${TL === TLS.trazos ? 'piezas' : $('tlmode').value} ${i + 1} de ${cs.length}.png`); if (cs.length > 1 && !outDir) await new Promise(ok => setTimeout(ok, 300)); }
  let ref = ''; if (rest && n < TL.pieces().length) { // las nuevas tienen que seguir el estilo de las ya hechas
    const Q = TL.samples(5), w = Math.max(...Q.map(q => q.w)), c = document.createElement('canvas'); c.width = w * 2 + 72; c.height = Q.reduce((t, q) => t + q.h + 24, 72); const x = c.getContext('2d'); x.fillStyle = '#222'; x.fillRect(0, 0, c.width, c.height); x.fillStyle = '#fff'; x.font = 'bold 20px sans-serif'; x.fillText('ORIGINAL', 24, 42); x.fillText('REDIBUJADO (este es el estilo)', w + 48, 42);
    let y = 72; for (const q of Q) { x.drawImage(toCanvas({ w: q.w, h: q.h, data: q.from }), 24, y); x.drawImage(toCanvas({ w: q.w, h: q.ah, data: q.art }), w + 48, y); y += q.h + 24; } await saveImage(c, cleanName() + ' - piezas referencia de estilo.png'); ref = ' Van con una lámina de referencia de estilo para la IA.';
  }
  hdSave(); tlText(`${n} piezas ${rest && n < TL.pieces().length ? 'que faltaban ' : ''}exportadas en ${cs.length === 1 ? 'una hoja' : cs.length + ' hojas'}${cs.length > 1 ? (outDir ? `, en la carpeta «${dirName()}»` : ', en Descargas') : '. ' + t.replace(/\.$/, '')}. Redibuja encima y pulsa «Importar piezas».${ref}`);
};
$('tlmode').onchange = () => { opt.piezas = $('tlmode').value; changed(); };
$('tlimp').onclick = () => demo ? tlText('No funciona con las demos: abre un juego.') : openImage($('tlfile'));
$('tlfile').onchange = async e => {
  const l = [...e.target.files]; e.target.value = ''; let n = 0, mine = 0, bad = 0, no = 0; const where = [];
  for (const f of l) try {
    const b = await createImageBitmap(f, { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }), c = document.createElement('canvas'); c.width = b.width; c.height = b.height; const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(b, 0, 0); const d = x.getImageData(0, 0, c.width, c.height).data;
    for (const k in TLS) if (TLS[k] !== TL && TLS[k].isSheet(d, c.width)) { opt.piezas = k; changed(); } // la hoja es del otro tipo: se cambia solo
    const r = TL.load(d, c.width, c.height);
    if (!r) no++; else { n += r.total; mine += r.mine; bad += r.bad; where.push(...r.where); }
  } catch (x) { no++; }
  if (mine) { opt.paisaje = true; changed(); hdSave(); }
  tlText([n ? `${mine} piezas redibujadas de ${n}.` : '', bad ? `${bad} no se han podido leer, porque su tira de cuadritos está dañada: ${where.slice(0, 12).join(', ')}${bad > 12 ? '…' : ''}.` : '', no ? `${no === 1 ? 'Una imagen no es una hoja' : no + ' imágenes no son hojas'} de piezas o ha cambiado de tamaño.` : ''].filter(Boolean).join(' '));
};
$('mpon').onchange = () => { opt.paisaje = $('mpon').checked; changed(); };

// ---- ayuda ----
let tipT = 0, tipE = null;
function hideTip() { clearTimeout(tipT); tipE = null; $('tip').hidden = true; }
function showTip(e, wait) {
  if (e === tipE) return; hideTip(); if (!e) return; tipE = e;
  tipT = setTimeout(() => {
    const t = $('tip'), r = e.getBoundingClientRect(); t.textContent = e.dataset.h; t.hidden = false; const w = t.offsetWidth, h = t.offsetHeight;
    let x = r.left - w - 12, y = r.top; if (x < 8 || r.left < innerWidth / 2) { x = Math.max(8, Math.min(innerWidth - w - 8, r.left)); y = r.bottom + 8; if (y + h > innerHeight - 8) y = r.top - h - 8; }
    t.style.left = x + 'px'; t.style.top = Math.max(8, Math.min(innerHeight - h - 8, y)) + 'px';
  }, wait);
}
const tipOf = e => e.target.closest ? e.target.closest('[data-h]') : null;
addEventListener('pointerover', e => { if (e.pointerType === 'mouse') showTip(tipOf(e), 350); });
addEventListener('pointerdown', hideTip); addEventListener('scroll', hideTip, true);
addEventListener('focusin', e => { if (e.target.matches(':focus-visible')) showTip(tipOf(e), 350); }); addEventListener('focusout', hideTip);
$('help').onclick = () => { held.clear(); applyKeys(); $('hdlg').showModal(); }; $('hclose').onclick = () => $('hdlg').close();

// ---- todos los filtros a la vez ----
let gal = null;
function openGal() {
  if (paused) $('pause').click(); hideTip(); const g = JSON.parse(JSON.stringify(D.getGraphics())), rt = D.getRoutines(); gal = []; $('ggrid').innerHTML = '';
  METHODS.forEach((m, i) => { if (i) m.v.forEach(([n, h, o]) => {
    const b = document.createElement('button'), c = document.createElement('canvas'), s = document.createElement('small'); c.width = 256; c.height = 192; s.textContent = h || m.c;
    b.append(c, m.n.replace(/:.*/, '') + (n ? ': ' + n.toLowerCase() : ''), s); if (!opt.auto && fits(o)) b.className = 'now';
    b.onclick = () => { closeGal(); use(o); status('Filtro elegido: ' + m.n + (n ? ', versión «' + n + '»' : '') + '. Se guarda para este juego.'); };
    const x = { D: ZXDeclash.create(), o: { ...opt, ...full(o), vista: 'normal' }, out: new Uint32Array(49152), ctx: c.getContext('2d'), img: new ImageData(256, 192), w: new Uint8Array(768) };
    x.D.setRoutines(rt); x.D.setGraphics(g); gal.push(x); $('ggrid').append(b);
  }); });
  $('gal').hidden = false; $('gclose').focus();
}
function closeGal() { gal = null; $('gal').hidden = true; $('ggrid').innerHTML = ''; }
$('gopen').onclick = openGal; $('gclose').onclick = closeGal;
let turn = 0;
function galFrame() { // en cada fotograma se calcula una tercera parte de los filtros
  turn = (turn + 1) % 3;
  gal.forEach((x, i) => {
    for (let k = 0; k < 768; k++) x.w[k] |= S.written[k]; if (i % 3 !== turn) return;
    x.D.process(S.vbits, S.vattr, x.w, demo ? 0 : (S.frame >> 4) & 1, x.o, x.out, S.writer, S.origin, S.awriter, S.drawer, S.phys); x.w.fill(0);
    new Uint32Array(x.img.data.buffer).set(x.out); x.ctx.putImageData(x.img, 0, 0);
  });
}
// ---- método automático ----
let autoN = 0, flood = 0, flooded = false; // flooded: lo que serían personajes es casi toda la pantalla (Uridium), mejor no colorearlos
function autoStep() { // con margen, para que no vaya y venga
  if (!opt.auto || opt.tecnica !== 'fondo') return; if (S.frame % 10 === 0) { const q = D.flood(); if (q >= 0) { flood = q > .45 ? flood + 1 : Math.max(0, flood - .25); if (flood >= 15 && !flooded) { flooded = true; autoN = 0; } } }
  const b = D.typeKnown() && !D.paintsAttr() && !flooded; autoN = b ? Math.min(300, autoN + 1) : Math.max(0, autoN - 1);
  const c = opt.color !== 'neutro' ? (autoN >= 200 ? 'neutro' : 'juego') : autoN <= 100 && !(b && autoN) ? 'juego' : 'neutro';
  if (c !== opt.color) { opt.color = c; syncUI(); }
}

// ---- ficheros ----
async function openFile(name, d) {
  try {
    if (/\.zip$/i.test(name)) {
      const l = await F.unzip(d); if (!l.length) throw new Error('El ZIP no contiene ningún .z80, .sna, .tap o .tzx');
      const want = +$('model').value, i = Math.max(0, l.findIndex(f => new RegExp('\\b' + want + 'k?\\b', 'i').test(f.name)));
      await openFile(l[i].name, l[i].data);
      if (l.length > 1) { // varias versiones o caras dentro del mismo ZIP
        const s = $('zipsel'); s.innerHTML = ''; l.forEach((f, k) => s.append(new Option(f.name.replace(/^.*[\\/]/, ''), k))); s.value = i; $('zip').hidden = false;
        s.onchange = async () => { const f = l[s.value]; if (/128/.test(f.name)) $('model').value = 128; else if (/48/.test(f.name)) $('model').value = 48; await openFile(f.name, f.data); $('zip').hidden = false; };
      }
      return;
    }
    demo = null; typing = []; S.tape = null; $('tape').hidden = true; $('zip').hidden = true; const ext = name.split('.').pop().toLowerCase(), title = name.replace(/^.*[\\/]/, '').replace(/\.\w+$/, '');
    if (ext === 'z80') F.loadZ80(S, d); else if (ext === 'sna') F.loadSNA(S, d);
    else if (ext === 'tap' || ext === 'tzx') {
      const m = +$('model').value; const blocks = ext === 'tap' ? F.parseTAP(d) : F.parseTZX(d); if (!blocks.length) throw new Error('La cinta está vacía');
      S.reset(m); S.tape = F.createTape(blocks, () => S.model === 48); $('tape').hidden = false;
      typing = m === 48 ? [[100], ['j'], ['sym', 'p'], ['sym', 'p'], ['enter']] : [[120], ['enter']];
    } else throw new Error('Formato no soportado: .' + ext);
    $('model').value = S.model; setGame(hash(d), title); status(title + ' cargado en ' + S.model + 'K.');
    if (paused) $('pause').click();
  } catch (e) { status('No se ha podido abrir ' + name + ': ' + e.message, true); }
}
$('open').onclick = () => $('file').click();
$('file').onchange = async e => { const f = e.target.files[0]; e.target.value = ''; if (f) { document.activeElement.blur(); openFile(f.name, new Uint8Array(await f.arrayBuffer())); } };
addEventListener('dragover', e => { e.preventDefault(); document.body.classList.add('drag'); });
addEventListener('dragleave', () => document.body.classList.remove('drag'));
addEventListener('drop', async e => { e.preventDefault(); document.body.classList.remove('drag'); const f = e.dataTransfer.files[0]; if (f) { audioOn(); openFile(f.name, new Uint8Array(await f.arrayBuffer())); } });
$('pexp').onclick = () => { const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([JSON.stringify(profiles, null, 1)], { type: 'application/json' })); a.download = 'perfiles-anticlash.json'; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 1000); };
$('pimp').onclick = () => $('pfile').click();
$('pfile').onchange = async e => { const f = e.target.files[0]; e.target.value = ''; if (!f) return; try { const p = JSON.parse(await f.text()); for (const k in p) { const o = {}, src = p[k].opciones || {}; for (const n in DEF) if (typeof src[n] === typeof DEF[n]) o[n] = src[n]; profiles[k] = { v: p[k].v, nombre: String(p[k].nombre), opciones: o }; } store.set('zx-perfiles', profiles); loadProfile(); status('Perfiles importados.'); } catch (x) { status('Ese archivo de perfiles no es válido.', true); } };
$('pdel').onclick = () => { delete profiles[game.id]; delete known[game.id]; store.set('zx-rutinas', known); D.setRoutines(null); delete graphics[game.id]; store.set('zx-graficos2', graphics); D.setGraphics(null); closePick(); store.set('zx-perfiles', profiles); loadProfile(); };
$('tplay').onclick = () => { if (S.tape.playing) S.tape.stop(); else S.tape.play(); };
$('trew').onclick = () => S.tape.rewind();

// ---- teclado ----
const M = {}; [['caps', 'z', 'x', 'c', 'v'], ['a', 's', 'd', 'f', 'g'], ['q', 'w', 'e', 'r', 't'], ['1', '2', '3', '4', '5'], ['0', '9', '8', '7', '6'], ['p', 'o', 'i', 'u', 'y'], ['enter', 'l', 'k', 'j', 'h'], ['space', 'sym', 'm', 'n', 'b']].forEach((r, i) => r.forEach((k, j) => { M[k] = [i, 1 << j]; }));
const JOY = { cursor: { left: '5', down: '6', up: '7', right: '8', fire: '0' }, qaop: { left: 'o', right: 'p', up: 'q', down: 'a', fire: 'space' }, sinclair: { left: '6', right: '7', down: '8', up: '9', fire: '0' } };
const DIR = { ArrowLeft: 'left', ArrowRight: 'right', ArrowUp: 'up', ArrowDown: 'down', AltLeft: 'fire' }, KB = { right: 1, left: 2, down: 4, up: 8, fire: 16 };
const held = new Map(), dirs = {};
function keysFor(e) {
  const c = e.code; if (DIR[c]) { const j = JOY[$('joy').value]; return j ? [j[DIR[c]]] : ['K' + DIR[c]]; }
  if (/^Digit\d$/.test(c)) return [c[5]]; if (/^Numpad\d$/.test(c)) return [c[6]];
  if (/^Key/.test(c)) return [/^[a-z]$/i.test(e.key) ? e.key.toLowerCase() : c[3].toLowerCase()];
  return { Enter: ['enter'], NumpadEnter: ['enter'], Space: ['space'], ShiftLeft: ['caps'], ShiftRight: ['caps'], ControlLeft: ['sym'], ControlRight: ['sym'], AltRight: ['sym'], Backspace: ['caps', '0'], Escape: ['caps', 'space'] }[c];
}
function applyKeys() {
  S.keys.fill(0x1f); let k = 0;
  for (const l of held.values()) for (const n of l) if (n[0] === 'K') k |= KB[n.slice(1)]; else if (M[n]) S.keys[M[n][0]] &= ~M[n][1];
  S.kempston = k;
}
const inForm = e => e.target.tagName === 'SELECT' || e.target.type === 'range';
addEventListener('keydown', e => {
  if (e.code === 'F1') { e.preventDefault(); bypass = !bypass; $('capA').textContent = bypass ? 'Original (F1)' : 'Con filtro'; return; }
  if (e.code === 'F2') { e.preventDefault(); $('save').click(); return; } if (e.code === 'F3') { e.preventDefault(); $('load').click(); return; } if (e.code === 'F4') { e.preventDefault(); $('turbo').click(); return; }
  if (gal && e.code === 'Escape') { e.preventDefault(); return closeGal(); } if ($('hdlg').open) return;
  if (e.metaKey || inForm(e) || e.code === 'Tab') return; const k = keysFor(e); if (!k) return;
  if (e.target.tagName === 'BUTTON') e.target.blur();
  e.preventDefault(); audioOn(); if (DIR[e.code]) dirs[DIR[e.code]] = 1; held.set(e.code, k); applyKeys();
});
addEventListener('keyup', e => { if (DIR[e.code]) dirs[DIR[e.code]] = 0; if (held.delete(e.code)) applyKeys(); });
addEventListener('blur', () => { held.clear(); for (const k in dirs) dirs[k] = 0; applyKeys(); });
document.querySelectorAll('select,input').forEach(e => e.addEventListener('change', () => e.blur()));
const down = k => !(S.keys[M[k][0]] & M[k][1]);

// Escribe LOAD "" al insertar una cinta
let tw = 0, tphase = 0;
function typer() {
  if (!typing.length) return; const c = typing[0];
  if (typeof c[0] === 'number') { if (++tw >= c[0]) { typing.shift(); tw = 0; } return; }
  tw++; if (tw === 1) { held.set('auto', c); applyKeys(); } else if (tw === 6) { held.delete('auto'); applyKeys(); } else if (tw >= 14) { typing.shift(); tw = 0; }
}

// ---- bucle ----
let quiet = 0;
function tapeAuto() {
  const T = S.tape; if (!T) return;
  if (!T.playing && !typing.length && S.ulaReads > 700 && T.pos < T.blocks.length && (T.used || !S.tapeTrap)) { if (++quiet > 3) { T.play(); quiet = 0; } }
  else if (T.playing && S.ulaReads < 50 && !T.inPause) { if (++quiet > 100) { T.stop(); quiet = 0; } } else quiet = 0;
}
function filter() { D.process(S.vbits, S.vattr, S.written, demo ? 0 : (S.frame >> 4) & 1, opt, out, S.writer, S.origin, S.awriter, S.drawer, S.phys); }
// Colores por personaje: se ponen sobre la imagen ya filtrada
function who() { if (opt.color2 && opt.color === 'neutro' && opt.tecnica === 'fondo' && opt.rastreo && !demo && !gal && opt.vista === 'normal') PR.paint(HD, D, S, opt, out, PAL); }
function whoKeys() { // teclas pulsadas y hacia dónde apuntan
  let v = S.kempston; for (let r = 0; r < 8; r++) v = v * 37 + (~S.keys[r] & 31) | 0; const k = S.kempston, j = $('joy').value, m = j === 'cursor' || j === 'sinclair' ? JOY[j] : JOY.qaop;
  const on = (b, d) => k & b || down(m[d]) ? 1 : 0; PR.input(v, on(1, 'right') - on(2, 'left'), on(4, 'down') - on(8, 'up'));
}
function oneFrame(skip) {
  typer();
  if (demo) demo.frame({ left: dirs.left || down('o'), right: dirs.right || down('p'), up: dirs.up || down('q'), down: dirs.down || down('a') });
  else { S.runFrame(); tapeAuto(); }
  if (!skip) { filter(); autoStep(); // en Turbo también: todo lo que se ve se captura
    if (gal) galFrame(); else if (!demo && opt.rastreo) { HD.scan(S); MP.track(S, D, HD); if (opt.color2) { whoKeys(); PR.scan(HD, D, MP, S); who(); } TL.scan(S, MP, D); if (opt.paisaje) TL.apply(MP); if (HD.shapeMode()) { HD.scanShapes(S, MP); HD.learnTint(S, D); } if (hdN % 100 === 25) mpRetry(); if (hdN % 100 === 75 && !tlSay) tlText(); if (hdN % 100 === 50 && !/importado[ .y]|Export|guardado|encajado|leer/.test($('mpmsg').textContent)) mpText(); if (++hdN % 100 === 0 && !$('hdmsg').textContent.startsWith('Hoja importada:') && !/export/.test($('hdmsg').textContent)) hdText(); if (hdN % 1500 === 0 && !(fastOn && performance.now() - savedAt < 30000)) { savedAt = performance.now(); hdSave(); } } }
}
const orig = new Uint32Array(256 * 192);
function compose(buf, img) {
  let q = 0;
  for (let k = 0; k < 9600; k++) { const c = PAL[S.vborder[k] & 7]; for (let i = 0; i < 8; i++) buf[q++] = c; }
  for (let y = 0; y < 192; y++) buf.set(img.subarray(y * 256, y * 256 + 256), (y + 24) * 320 + 32);
}
function draw() {
  const cmp = $('cmp').checked;
  if (cmp || bypass) ZXDeclash.drawOriginal(S.vbits, S.vattr, demo ? 0 : (S.frame >> 4) & 1, orig);
  compose(bA, bypass ? orig : out); const hd = hdUse(), cw = hd ? 1280 : 320; if (cA.canvas.width !== cw) { cA.canvas.width = cw; cA.canvas.height = cw * .75; cA.canvas.style.imageRendering = hd ? 'auto' : ''; }
  if (!hd) cA.putImageData(iA, 0, 0);
  else {
    hdT.putImageData(iA, 0, 0); cA.imageSmoothingEnabled = false; cA.drawImage(hdTmp, 0, 0, 1280, 960);
    HD.compose(S, D, opt, out, hdOut, opt.hd, MP, mpUse()); new Uint32Array(hdImg.data.buffer).set(hdOut); cA.putImageData(hdImg, 128, 96);
  }
  if (cmp) { compose(bB, orig); cB.putImageData(iB, 0, 0); }
}
function audioOn() { if (!actx && AC) { actx = new AC({ sampleRate: RATE }); gain = actx.createGain(); gain.gain.value = muted ? 0 : .5; gain.connect(actx.destination); } if (actx && actx.state === 'suspended') actx.resume(); }
addEventListener('pointerdown', audioOn);
function playAudio() {
  if (!actx || actx.state !== 'running' || !S.audioLen) return; const n = S.audioLen, b = actx.createBuffer(1, n, RATE); b.copyToChannel(S.audio.subarray(0, n), 0);
  const now = actx.currentTime; if (nextT < now + .005) nextT = now + .05; if (nextT > now + .2) return;
  const s = actx.createBufferSource(); s.buffer = b; s.connect(gain); s.start(nextT); nextT += n / RATE;
}
let last = 0, acc = 0, sc = 0;
// Turbo: el juego corre tan rápido como dé el ordenador, sin sonido, pero mirando todos los fotogramas. Así las capturas salen igual que a velocidad normal
let fastOn = 0 /* 0 no, 1 al triple, 2 todo lo que dé */, savedAt = 0, fastN = 0, fastT = 0;
function setFast(on) { fastOn = demo ? 0 : +on; fastN = 0; fastT = performance.now(); acc = 0; $('turbo').setAttribute('aria-pressed', !!fastOn); $('turbo').textContent = 'Turbo: ' + ['no', '×3', 'máximo'][fastOn]; }
$('turbo').onclick = () => { if (demo) return status('El Turbo es para juegos: con las demos no hay nada que capturar.'); setFast((fastOn + 1) % 3); };
function loop(t) {
  requestAnimationFrame(loop); const dt = Math.min(100, t - last); last = t; if (paused) return;
  const sp = +$('speed').value, turbo = $('fast').checked && S.tape && S.tape.playing && !demo;
  if (turbo) { // carga rápida: tantos fotogramas como quepan, sin dibujar, sonar ni rastrear
    S.turbo = true; S.setTrace(false); const e = performance.now() + 28;
    do { for (let i = 0; i < 8 && S.tape.playing; i++) oneFrame(true); } while (performance.now() < e && S.tape.playing);
    S.turbo = false; S.setTrace(opt.rastreo); S.snapshotVideo(); filter(); draw(); acc = 0;
  }
  else if (fastOn && !demo) {
    const e = performance.now() + 24, ft = S.T.frame / S.T.hz * 1000; acc = Math.min(acc + dt * 3, 200); let k = 0; while (performance.now() < e && (fastOn === 2 || acc >= ft)) { oneFrame(); fastN++; acc -= ft; k++; } if (fastOn === 2) acc = 0; if (k) draw(); const now = performance.now();
    if (now - fastT > 1000) { $('turbo').textContent = `Turbo: ${fastOn === 2 ? 'máximo, ' : ''}×${(fastN * S.T.frame / S.T.hz * 1000 / (now - fastT)).toFixed(1)}`; fastN = 0; fastT = now; }
  }
  else { acc += dt * sp; let n = 0; const ft = demo ? 20 : S.T.frame / S.T.hz * 1000; while (acc >= ft && n < 6) { oneFrame(); if (sp === 1) playAudio(); acc -= ft; n++; } if (n === 6) acc = 0; if (n) draw(); }
  if (++sc % 15 === 0) {
    const s = D.stats; $('stats').textContent = opt.tecnica === 'original' ? '' : `Celdas con sprite: ${s.fg}. Con clash corregido: ${s.clash}. ${!D.typeKnown() ? 'Aún midiendo cómo colorea este juego.' : D.paintsAttr() ? 'Este juego pinta sus sprites.' : 'En este juego los sprites toman el color del fondo.'} Pantallas recuperadas: ${s.roomHits || 0}. Gráficos localizados en memoria: ${D.library().sprites} bytes de sprites, ${D.library().decorado} de decorado.`;
    if (S.tape) { $('tplay').textContent = S.tape.playing ? 'Parar cinta' : 'Reproducir cinta'; $('tpos').textContent = `Bloque ${Math.min(S.tape.pos + 1, S.tape.blocks.length)} de ${S.tape.blocks.length}`; }
  }
}
S.setTrace(opt.rastreo);
closePick();
window.ZX = { S, D, HD, MP, PR, METHODS, get gal() { return gal; }, get opt() { return opt; }, openFile, startDemo };
startScene(scene); requestAnimationFrame(loop);
})();
