// Parcheador en el navegador: busca las ROM por CRC dentro de los zip del usuario,
// aplica los IPS, comprueba el resultado y genera un paquete listo para jugar.
(function(){
const T=new Uint32Array(256);for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=c&1?0xEDB88320^(c>>>1):c>>>1;T[n]=c>>>0}
function crc32(u){let c=0xFFFFFFFF;for(let i=0;i<u.length;i++)c=T[(c^u[i])&255]^(c>>>8);return ((c^0xFFFFFFFF)>>>0).toString(16).padStart(8,'0')}
function ips(src,p){const o=new Uint8Array(src);const h=String.fromCharCode(...p.slice(0,5));if(h!=='PATCH')throw new Error('IPS mal');let k=5;
 while(true){if(p[k]===0x45&&p[k+1]===0x4f&&p[k+2]===0x46)break;const off=p[k]<<16|p[k+1]<<8|p[k+2];const l=p[k+3]<<8|p[k+4];k+=5;
  if(l===0){const rl=p[k]<<8|p[k+1];o.fill(p[k+2],off,off+rl);k+=3}else{o.set(p.subarray(k,k+l),off);k+=l}}return o}
let J=null;const base=document.currentScript.src.replace(/[^/]*$/,'');
async function juegos(){if(!J)J=await (await fetch(base+'parches/juegos.json')).json();return J}
function el(t,a,h){const e=document.createElement(t);Object.assign(e,a||{});if(h)e.innerHTML=h;return e}
async function montar(div){
 const js=await juegos();const fijo=div.dataset.juego;
 const sel=el('select');sel.append(el('option',{value:'',textContent:'Detectar automáticamente'}));
 js.forEach(g=>sel.append(el('option',{value:g.id,textContent:g.nombre})));if(fijo)sel.value=fijo;
 const inp=el('input',{type:'file',multiple:true,accept:'.zip'});const btn=el('button',{textContent:'Parchear y descargar',disabled:true});
 const log=el('div',{className:'plog'});
 const fila1=el('div',{className:'pfila'});if(!fijo){fila1.append(el('label',{textContent:'Juego: '}),sel)}
 const fila2=el('div',{className:'pfila'});fila2.append(el('label',{textContent:fijo?'Tu zip de '+js.find(g=>g.id===fijo).nombre+' (set '+js.find(g=>g.id===fijo).set+'):':'Tu zip (o zips) del juego:'}),inp);
 div.append(el('h3',{textContent:'Parchear'}),fila1,fila2,btn,log);
 const say=(m,c)=>{const p=el('p',{className:c||''});p.textContent=m;log.append(p)};
 inp.onchange=()=>{btn.disabled=!inp.files.length;log.innerHTML=''};
 btn.onclick=async()=>{log.innerHTML='';btn.disabled=true;try{await hacer()}catch(e){say('Error: '+e.message,'mal')}btn.disabled=false};
 async function hacer(){
  const zips=[];for(const f of inp.files){say('Leyendo '+f.name+'...');zips.push({nombre:f.name,z:await JSZip.loadAsync(f)})}
  const tam=new Set();js.forEach(g=>{g.ficheros.forEach(f=>tam.add(f.size));(g.extra||[]).forEach(x=>tam.add(x.tam))});
  const hall={}; // crc -> {zip, entrada, datos}
  for(const Z of zips){for(const [n,e] of Object.entries(Z.z.files)){if(e.dir)continue;
    const s=e._data&&e._data.uncompressedSize;if(s!==undefined&&!tam.has(s))continue;
    const d=await e.async('uint8array');if(!tam.has(d.length))continue;hall[crc32(d)]={Z,n,d}}}
  const todas=Object.values(hall);
  let cand=sel.value?js.filter(g=>g.id===sel.value):js;
  let g=cand.find(g=>g.ficheros.every(f=>hall[f.crc_original]||hall[f.crc_parcheado]));
  if(!g){const g0=cand.reduce((a,b)=>b.ficheros.filter(f=>hall[f.crc_original]).length>a.ficheros.filter(f=>hall[f.crc_original]).length?b:a,cand[0]);
    say('Este zip no tiene todas las ROM necesarias de '+g0.nombre+' (set '+g0.set+'):','mal');
    g0.ficheros.forEach(f=>say((hall[f.crc_original]?'  ✔ ':'  ✘ falta ')+f.rom+'  (CRC '+f.crc_original+')',hall[f.crc_original]?'':'mal'));
    say('Puede que tu romset sea de otra versión. Si es "split", añade también el zip del juego padre.');return}
  if(g.ficheros.every(f=>hall[f.crc_parcheado])){say('Este zip ya está parcheado.','bien')}
  say('Juego: '+g.nombre+' (set '+g.set+')','bien');
  for(const f of g.ficheros){const h=hall[f.crc_original];if(!h)continue;
    const p=new Uint8Array(await (await fetch(base+'parches/'+g.id+'/'+f.ips)).arrayBuffer());const nd=ips(h.d,p);
    const c=crc32(nd);if(c!==f.crc_parcheado)throw new Error(f.rom+': el resultado no es el esperado ('+c+')');
    h.Z.z.file(h.n,nd);
    // algunas versiones de MAME llaman de otra forma a la misma ROM
    for(const o of f.otros_nombres||[])h.Z.z.file(h.n.replace(/[^/]*$/,'')+o,nd);say('  ✔ '+f.rom+' parcheado');}
  const raiz=g.carpeta+'/';const out=new JSZip();
  for(const Z of zips){say('Comprimiendo '+Z.nombre+'...');const d=await Z.z.generateAsync({type:'uint8array',compression:'DEFLATE'});
    let n=Z.nombre.toLowerCase();out.file(raiz+'roms/'+n,d);
    if(g.alt&&(n===g.set+'.zip'||n===g.alt+'.zip'))out.file(raiz+'roms/'+(n===g.set+'.zip'?g.alt:g.set)+'.zip',d)}
  // otras versiones del mismo juego (otra carpeta de ROM con algunos ficheros distintos)
  for(const v of g.variantes||[]){
    const zs=new Set(v.ficheros.map(f=>hall[f.crc_original]&&hall[f.crc_original].Z).filter(Boolean));
    for(const Z of zs){const c=await JSZip.loadAsync(await Z.z.generateAsync({type:'uint8array'}));
      for(const f of v.ficheros){const h=hall[f.crc_original];if(!h||h.Z!==Z)continue;
        const p=new Uint8Array(await (await fetch(base+'parches/'+g.id+'/'+f.ips)).arrayBuffer());const nd=ips(h.d,p);
        if(crc32(nd)!==f.crc_parcheado)throw new Error(f.rom+' ('+v.nombre+'): el resultado no es el esperado');c.file(h.n,nd)}
      const d=await c.generateAsync({type:'uint8array',compression:'DEFLATE'});const n=Z.nombre.toLowerCase();out.file(raiz+v.carpeta+'/'+n,d);
      if(g.alt&&(n===g.set+'.zip'||n===g.alt+'.zip'))out.file(raiz+v.carpeta+'/'+(n===g.set+'.zip'?g.alt:g.set)+'.zip',d);
      say('  ✔ versión aparte: '+v.nombre+' (carpeta '+v.carpeta+')')}}
  // piezas que MAME pide aparte y que están dentro de otra ROM del propio zip
  for(const x of g.extra||[]){let t=null;for(const h of todas)if(h.d.length===x.tam){const c=h.d.slice(x.desde,x.desde+x.largo);if(crc32(c)===x.crc){t=c;break}}
    if(t)out.file(raiz+'roms/'+x.destino,t);else say('Aviso: no encuentro '+x.destino+' en tu zip. Si MAME lo pide, añade también el zip del juego padre.','mal')}
  for(const k of g.kit){const r=await fetch(base+'kit/'+g.id+'/'+k);out.file(raiz+k,new Uint8Array(await r.arrayBuffer()))}
  out.file(raiz+'LEEME.txt',g.leeme.replace(/\n/g,'\r\n'));
  const blob=await out.generateAsync({type:'blob',compression:'DEFLATE'});
  const a=el('a',{href:URL.createObjectURL(blob),download:g.carpeta+'.zip',textContent:'Descargar '+g.carpeta+'.zip',className:'boton'});
  say('Listo. Descomprímelo y abre '+g.bat+'.','bien');log.append(a);a.click();
 }}
document.querySelectorAll('.parcheador').forEach(d=>montar(d).catch(e=>d.textContent='No se pudo cargar el parcheador: '+e.message));
})();
