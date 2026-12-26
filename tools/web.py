# Genera la web (docs/*.html) a partir de contenido/*.md y prompt/
import os,sys,re,json,html,markdown
sys.path.insert(0,os.path.dirname(__file__)); from info import JUEGOS
REPO='https://github.com/franciscusm-sketch/arcade-2-player-mods'
ISSUE=REPO+'/issues/new?template=fallo.yml'
os.chdir(os.path.join(os.path.dirname(__file__),'..'))
# juegos.json enriquecido para el parcheador
J={g['id']:g for g in json.load(open('docs/parches/juegos.json'))}
for g in JUEGOS:
    j=J[g['id']]; j['nombre']=g['nombre']; j['alt']=g.get('alt')
    kd='docs/kit/'+g['id']; kit=[]
    for r,_,fs in os.walk(kd):
        for f in fs: kit.append(os.path.relpath(os.path.join(r,f),kd).replace(os.sep,'/'))
    j['kit']=sorted(kit); j['bat']=[k for k in kit if k.startswith('JUGAR_')][0]
    j['carpeta']=re.sub(r'[^A-Za-z0-9]+','_',g['nombre'].split('/')[0].strip()).strip('_')+'_%dJ'%g['jug']
    j['leeme']=(f"{g['nombre']} ({g['fab']}, {g['anio']}) para {g['jug']} jugadores a la vez\n"+'='*60+"\n\n"
      f"1. Abre {j['bat']}. La primera vez te pide donde esta mame.exe: arrastralo a la ventana\n   y pulsa INTRO. Lo recuerda en mame_ruta.txt.\n"
      "2. MAME avisa de que la suma (CRC) de algunas ROM no coincide: es normal, son las\n   modificadas. Pulsa una tecla.\n"
      "3. 5 = moneda P1, 6 = moneda P2, 1 = START P1, 2 = START P2. START 2 con 2 creditos\n   empieza a dos; el que falta entra a mitad de partida con su START.\n"
      +("   P3: 7 = moneda, 3 = START. Necesita mamehacks.exe, que se descarga en la pagina del juego:\n   copialo en la carpeta de tu MAME y arrastralo encima de "+j['bat']+".\n" if g['jug']==3 else "")+
      "   PROBAR_CON_TRUCOS.bat: igual, con trucos (TAB > Cheat dentro del juego).\n"
      +''.join(f"   {v['bat']}: otra version, {v['nombre']} (ROM en la carpeta {v['carpeta']}).\n" for v in j.get('variantes',[]))+"\n"
      f"Mas informacion, capturas y fallos conocidos:\n  https://franciscusm-sketch.github.io/arcade-2-player-mods/juego-{g['id']}.html\n"
      f"Si encuentras un fallo:\n  {ISSUE}\n")
json.dump([J[g['id']] for g in JUEGOS],open('docs/parches/juegos.json','w'),indent=1,ensure_ascii=False)
def tabla():
    f=['| Juego | Jugadores | Máquina | Estado |','|---|---|---|---|']
    for g in JUEGOS: f.append(f"| [{g['nombre']}](juego-{g['id']}.html) ({g['fab']}, {g['anio']}) | {g['jug']} | {g['cpu']} | {g['estado']} |")
    return '\n'.join(f)
OTROS=[('gng-editor-spectrum.html',"Ghosts'n Goblins: editor y Spectrum"),('msx-scroll-suave.html','MSX con scroll suave')]
# Proyecto de varias paginas: va en un desplegable propio dentro de Otros proyectos
ZX=[('zx-sin-clash.html','Qué es','1-inicio'),('zx-usar.html','Cómo se usa','2-usar'),('zx-modos.html','Qué hace cada modo','3-modos'),('zx-remasterizar.html','Remasterizar','4-remasterizar'),
    ('zx-prompt.html','Pedírselo a una IA','5-prompt'),('zx-problemas.html','Resolver problemas','6-problemas'),('zx-algoritmos.html','Cómo funciona','7-algoritmos')]
MENU=[('index.html','Inicio'),('jugar.html','Jugar')]+[('juego-%s.html'%g['id'],g['nombre']) for g in JUEGOS]+[('guia.html','Cómo se hace'),('prompt.html','El prompt')]
def pagina(nombre,titulo,md,juego=None):
    zx=nombre in [h for h,_,_ in ZX]
    md=md.replace('{{TABLA_JUEGOS}}',tabla()).replace('{{REPO}}',REPO).replace('{{ISSUE}}',ISSUE)
    md=md.replace('{{PARCHEADOR}}','<div class="parcheador"%s></div>'%(f' data-juego="{juego}"' if juego else ''))
    body=markdown.markdown(md,extensions=['tables','fenced_code','toc','md_in_html'])
    nav=[]
    for i,(h,t) in enumerate(MENU):
        cls=' class="act"' if h==nombre else ''
        # Los juegos van en un desplegable; sale abierto en la pagina de un juego
        if i==2: nav.append(f'<details{" open" if juego else ""}><summary class="sec">Juegos ({len(JUEGOS)})</summary>')
        if h=='guia.html': nav.append('</details><div class="sec">Para replicarlo</div>')
        nav.append(f'<a href="{h}"{cls}>{html.escape(t)}</a>')
    nav.append(f'<div class="sec">Contacto</div><a href="{ISSUE}">Avisar de un fallo</a><a href="{REPO}">Código en GitHub</a>')
    nav.append('<div class="sec">Otros proyectos</div>'+''.join(f'<a href="{h}"'+(' class="act"' if h==nombre else '')+f'>{html.escape(t)}</a>' for h,t in OTROS))
    nav.append(f'<details class="sub"{" open" if zx else ""}><summary>Spectrum sin color clash</summary>'+''.join(f'<a href="{h}"'+(' class="act"' if h==nombre else '')+f'>{html.escape(t)}</a>' for h,t,_ in ZX)+'<a href="spectrum-sin-clash/index.html">Abrir el emulador</a></details>')
    if zx: i=[h for h,_,_ in ZX].index(nombre); body+='<p class="sigue">'+(f'<a href="{ZX[i-1][0]}">← {ZX[i-1][1]}</a>' if i else '<span></span>')+(f'<a href="{ZX[i+1][0]}">{ZX[i+1][1]} →</a>' if i+1<len(ZX) else '')+'</p>'
    pie='''No incluye ningún juego. ROM del Spectrum © Amstrad plc, distribuida con su permiso. Cobra y sus gráficos son de sus autores y titulares; si quieres que se retiren, <a href="%s">avisa</a>.\nEmulador hecho con Claude (Anthropic)'''%ISSUE if zx else '''Parches sin ningún fichero del juego: necesitas tu propia copia de las ROM. Los juegos son de sus autores (Alpha Denshi, Capcom, Data East, Irem, Konami, Namco, Sega, SNK, TAD, Taito, Tecmo, Toaplan).\nParches y herramientas hechos con Claude (Anthropic)'''
    pj='<script src="jszip.min.js"></script><script src="parcheador.js"></script>' if 'parcheador' in body else ''
    # Con el desplegable abierto, que el juego actual quede a la vista
    ver='<script>(function(){var n=document.querySelector("nav"),a=n.querySelector("a.act");if(a&&a.offsetTop+a.offsetHeight>n.clientHeight)n.scrollTop=a.offsetTop-n.clientHeight/2})()</script>' if juego or zx else ''
    out=f'''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(titulo)} · Arcades a 2 o 3 jugadores</title><link rel="stylesheet" href="estilo.css">
<link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 16 16'><text y='14' font-size='14'>🕹</text></svg>"></head>
<body><input type="checkbox" id="mn"><label for="mn" class="hamb">☰ Menú</label>
<nav><a class="logo" href="index.html">ARCADES<br><span>A 2 O 3 JUGADORES</span></a>{''.join(nav)}</nav>{ver}
<main>{body}<footer>{pie} · <a href="{REPO}">GitHub</a></footer></main>{pj}</body></html>'''
    open('docs/'+nombre,'w').write(out)
pagina('index.html','Inicio',open('contenido/inicio.md').read())
pagina('jugar.html','Jugar',open('contenido/jugar.md').read())
for g in JUEGOS: pagina('juego-%s.html'%g['id'],g['nombre'],open('contenido/juegos/%s.md'%g['id']).read(),g['id'])
pagina('guia.html','Cómo se hace',open('contenido/guia.md').read())
pagina('gng-editor-spectrum.html',"Ghosts'n Goblins: editor y Spectrum",open('contenido/proyectos/gng-editor-spectrum.md').read())
pagina('msx-scroll-suave.html','MSX con scroll suave',open('contenido/proyectos/msx-scroll-suave.md').read())
PH=re.search(r'const IA = `(.*?)`;',open('docs/spectrum-sin-clash/js/app.js',encoding='utf-8').read(),re.S)[1] # el mismo texto que copia el boton del emulador
for h,t,f in ZX: pagina(h,('Spectrum sin color clash' if f[0]=='1' else t+' · Spectrum sin color clash'),open(f'contenido/proyectos/zx/{f}.md',encoding='utf-8').read().replace('{{PROMPT_HOJA}}',PH))
import glob
PF=max(glob.glob('prompt/PROMPT_HACK_2JUGADORES_v*.md'),key=lambda f:int(re.search(r'_v(\d+)',f)[1])).replace(os.sep,'/')
p=open(PF,encoding='utf-8').read()
def listas(t):
    # Markdown exige una linea en blanco antes de una lista; en el prompt van pegadas al rotulo.
    o=[];cod=False;ant=''
    for l in t.split('\n'):
        if l.lstrip().startswith('```'): cod=not cod
        elif not cod and re.match(r'(- |\d+\. )',l) and ant.strip() and not re.match(r'(\s|- |\d+\. )',ant): o.append('')
        if not cod: l=re.sub(r'^- \[ \] ','- ☐ ',l)
        o.append(l); ant=l
    return '\n'.join(o)
p=listas(p)
pagina('prompt.html','El prompt',f"# El prompt\n\nEstas son las instrucciones que se le dan a la IA al empezar un juego nuevo, junto con el código de MAME y la ROM. Ha ido creciendo con cada juego: casi cada línea viene de un fallo real. [Descargar el fichero]({REPO}/blob/main/{PF}) · [versiones anteriores]({REPO}/tree/main/prompt).\n\n<div class=\"prompt\" markdown=\"1\">\n\n"+re.sub(r'^# ',r'## ',p,flags=re.M)+"\n\n</div>\n")
print('ok')
