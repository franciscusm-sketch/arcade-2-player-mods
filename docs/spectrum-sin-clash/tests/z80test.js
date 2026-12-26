// node z80test.js <carpeta v1 de SingleStepTests>
const fs = require('fs'), path = require('path');
require('../js/z80.js');
const dir = process.argv[2], ram = new Uint8Array(65536), pg = [0, 1, 2, 3].map(i => ram.subarray(i << 14, (i + 1) << 14));
let ports = [];
const bus = { rp: pg, wp: pg, cont: [0, 0, 0, 0], watch: [0, 0, 0, 0], delay: new Uint8Array(0),
  in: p => { const e = ports.shift(); return e ? e[1] : 255; }, out: () => {} };
const cpu = createZ80(bus); let ok = 0, bad = {};
for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.json'))) {
  const tests = JSON.parse(fs.readFileSync(path.join(dir, f)));
  for (const t of tests.slice(0, 300)) {
    const s = t.initial; for (const [a, v] of s.ram) ram[a] = v;
    ports = (t.ports || []).filter(p => p[2] === 'r'); cpu.t = 0;
    cpu.setState({ ...s, halted: 0 }); cpu.step();
    const g = cpu.getState(), e = t.final, d = [];
    for (const k in e) if (k in g && g[k] !== e[k] && !(k === 'pc' && g.halted)) d.push(k + ':' + g[k] + '≠' + e[k]);
    for (const [a, v] of e.ram) if (ram[a] !== v) d.push('m' + a);
    if (cpu.t !== t.cycles.length) d.push('t:' + cpu.t + '≠' + t.cycles.length);
    if (d.length) { (bad[f] = bad[f] || []).push(t.name + ' ' + d.join(' ')); } else ok++;
  }
}
console.log('ok', ok, 'ficheros con fallos', Object.keys(bad).length);
for (const k of Object.keys(bad).slice(0, 25)) console.log(k, bad[k].length, bad[k][0]);
