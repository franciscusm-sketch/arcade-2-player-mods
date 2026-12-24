# Añade o actualiza juegos: crea los IPS, el lanzador, los trucos y la entrada de juegos.json,
# comparando el zip original con las ROM modificadas. Después hay que ejecutar tools/web.py.
#   python tools/nuevos_juegos.py <carpeta ROMS> [juego ...]
import sys,os,json,re,zipfile,shutil
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,AQUI)
import ips; from info import JUEGOS
R=os.path.abspath(sys.argv[1]); os.chdir(os.path.join(AQUI,'..'))
# id: (zip original, carpeta o zip con lo modificado, trucos, {nombre original: nombre modificado})
D={
 '1942':('1942/1942.zip','1942/1942_2P/roms/1942','1942/1942_2P/cheat/1942.xml',['srb-03.m3','srb-04.m4','srb-05.m5','sb-8.k3']),
 'cabal':('CABAL/cabal.zip','CABAL/roms/cabal3p.zip','CABAL/cheat/cabal3p.xml',{'13.7h':'3p-13.7h','11.6h':'3p-11.6h','12.7j':'3p-12.7j','10.6j':'3p-10.6j'}),
 'ghouls':('GHOULS N GHOSTS/ghouls.zip','GHOULS N GHOSTS/roms/ghouls','GHOULS N GHOSTS/cheat/ghouls.xml',['dme_27.9h','dme_28.9j','dme_29.10h','dme_30.10j']),
 'gberet':('GREEN BERET/gberet.zip','GREEN BERET/GREEN_BERET_2P/roms/gberet.zip','GREEN BERET/GREEN_BERET_2P/cheat/gberet.xml',['577l01.7c','577l02.8c','577l03.10c']),
 'rtype':('R-TYPE/rtype.zip','R-TYPE/roms/rtype','R-TYPE/cheat/rtype.xml',['rt_r-h0-b.1b','rt_r-h1-b.1c','rt_r-l0-b.3b','rt_r-l1-b.3c']),
 'rastan':('RASTAN/rastan.zip','RASTAN/roms/rastan.zip','RASTAN/cheat/rastan.xml',['b04-39.8','b04-40.20','b04-42.21','b04-43-1.9']),
 'tigeroad':('TIGER ROAD/tigeroad.zip','TIGER ROAD/roms/tigeroad.zip','TIGER ROAD/cheat/tigeroad.xml',['tre_02.6j','tre_04.6k']),
 'trojan':('TROJAN/trojan.zip','TROJAN/roms/trojan','TROJAN/cheat/trojan.xml',['tb_04.10n','tb_05.12n','tb_06.13n']),
}
def lee(ruta,n):
    p=os.path.join(R,ruta)
    if p.endswith('.zip'): return zipfile.ZipFile(p).read(n)
    return open(os.path.join(p,n),'rb').read()
T=open('docs/kit/hharry/JUGAR_HAMMERIN_HARRY_2J.bat',encoding='latin-1',newline='').read().replace('\r\n','\n')
INFO={g['id']:g for g in JUEGOS}
J={g['id']:g for g in json.load(open('docs/parches/juegos.json',encoding='utf-8'))}
for id in sys.argv[2:] or D:
    zo,mod,tru,fs=D[id]; g=INFO[id]; fs=fs if isinstance(fs,dict) else {f:f for f in fs}
    os.makedirs('docs/parches/'+id,exist_ok=True); L=[]
    for n,m in fs.items():
        a,b=lee(zo,n),lee(mod,m); p=ips.make(a,b); assert ips.apply(a,p)==b
        open(f'docs/parches/{id}/{n}.ips','wb').write(p)
        L.append(dict(rom=n,size=len(a),crc_original=ips.crc(a),crc_parcheado=ips.crc(b),ips=n+'.ips')); print(id,n,len(p),'bytes',ips.crc(b))
    J[id]=dict(id=id,set=g['set'],ficheros=L)
    nom=re.sub(r'[^A-Za-z0-9]+','_',g['nombre'].split('/')[0].strip()).strip('_').upper(); n=f"{g['jug']}J"; bat=f'JUGAR_{nom}_{n}.bat'
    t=T.replace("Hammerin' Harry - 2 jugadores",f"{g['nombre']} - {g['jug']} jugadores")
    v=f"{g['nombre']} para {g['jug']} jugadores"; t=t.replace("Hammerin' Harry para 2 jugadores",v).replace(' --------------------------------',' '+'-'*len(v))
    ini=f'set "JUEGO={g["set"]}"\n'
    if g.get('set_mame'): ini=f'set "JUEGO={g["set_mame"]}"\n"%MAME%" -listfull {g["set_mame"]} >nul 2>&1\nif errorlevel 1 set "JUEGO={g["set"]}"\n'
    assert 'set "JUEGO=hharry"\n' in t; t=t.replace('set "JUEGO=hharry"\n',ini)
    if id=='cabal': t=t.replace('echo  5 = moneda','echo  Para el tercer jugador hace falta un MAME compilado con el set cabal3p.\necho  Con el MAME normal se juega a dos, como el original.\necho  5 = moneda')
    d='docs/kit/'+id; shutil.rmtree(d,ignore_errors=True); os.makedirs(d+'/cheat')
    open(f'{d}/{bat}','w',newline='\r\n',encoding='latin-1').write(t)
    for s in {g['set'],g.get('set_mame') or g['set']}: shutil.copyfile(os.path.join(R,tru),f'{d}/cheat/{s}.xml')
    open(d+'/PROBAR_CON_TRUCOS.bat','w',newline='\r\n').write(f'@echo off\ncall "%~dp0{bat}" trucos %1\n')
json.dump([J[g['id']] for g in JUEGOS if g['id'] in J],open('docs/parches/juegos.json','w',encoding='utf-8'),indent=1,ensure_ascii=False)
