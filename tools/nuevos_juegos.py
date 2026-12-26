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
 'pang':('PANG/pang.zip','PANG/roms/pang3p.zip','PANG/cheat/pang3p.xml',{'pwe_06.11h':'pw3p_06.11h','pwe_07.13h':'pw3p_07.13h'}),
 'spang':('SUPER PANG/spang.zip','SUPER PANG/roms/spang3p.zip','SUPER PANG/cheat/spang3p.xml',{'spe_06.11h':'3p_06.11h','spe_07.13h':'3p_07.13h','spe_08.14h':'3p_08.14h'}),
 'ghouls':('GHOULS N GHOSTS/ghouls.zip','GHOULS N GHOSTS/roms/ghouls','GHOULS N GHOSTS/cheat/ghouls.xml',['dme_27.9h','dme_28.9j','dme_29.10h','dme_30.10j']),
 'gberet':('GREEN BERET/gberet.zip','GREEN BERET/GREEN_BERET_2P/roms/gberet.zip','GREEN BERET/GREEN_BERET_2P/cheat/gberet.xml',['577l01.7c','577l02.8c','577l03.10c']),
 'rtype':('R-TYPE/rtype.zip','R-TYPE/roms/rtype','R-TYPE/cheat/rtype.xml',['rt_r-h0-b.1b','rt_r-h1-b.1c','rt_r-l0-b.3b','rt_r-l1-b.3c']),
 'rastan':('RASTAN/rastan.zip','RASTAN/roms/rastan.zip','RASTAN/cheat/rastan.xml',['b04-39.8','b04-40.20','b04-42.21','b04-43-1.9']),
 'tigeroad':('TIGER ROAD/tigeroad.zip','TIGER ROAD/roms/tigeroad.zip','TIGER ROAD/cheat/tigeroad.xml',['tre_02.6j','tre_04.6k']),
 'arkanoid':('ARKANOID 1 y 2/arkanoid.zip','ARKANOID 1 y 2/ARKANOID 1/roms/arkanoid','ARKANOID 1 y 2/ARKANOID 1/cheat/arkanoid.xml',['a75__01-1.ic17','a75__11.ic16']),
 'arknoid2':('ARKANOID 1 y 2/arknoid2.zip','ARKANOID 1 y 2/ARKANOID 2/roms/arknoid2','ARKANOID 1 y 2/ARKANOID 2/cheat/arknoid2.xml',['b08__05.11c']),
 'bionicc':('BIONIC COMMANDO/bionicc.zip','BIONIC COMMANDO/roms/bionicc.zip','BIONIC COMMANDO/cheat/bionicc.xml',['tse_02.1a','tse_04.1b','tse_03.2a','tse_05.2b']),
 'blktiger':('BLACK TIGER/blktiger.zip','BLACK TIGER/roms/blktiger.zip','BLACK TIGER/cheat/blktiger.xml',['bdu-01a.5e','bdu-02a.6e','bdu-03a.8e']),
 'fshark':('FLYING SHARKS/fshark.zip','FLYING SHARKS/roms/fshark','FLYING SHARKS/cheat/fshark.xml',['b02_18-1.p8','b02_17-1.m8']),
 'rygar':('RYGAR/rygar.zip','RYGAR/roms/rygar','RYGAR/cheat/rygar.xml',['5.5p','cpu_5m.bin','cpu_5j.bin']),
 'slapfigh':('SLAP FIGHT/alcon.zip','SLAP FIGHT/roms/slapfigh','SLAP FIGHT/cheat/slapfigh.xml',['a77_00.8p','a77_01.8n','a77_02.12d']),
 'solomon':("SOLOMON'S KEY/solomon.zip","SOLOMON'S KEY/SOLOMON_2P/roms/solomon","SOLOMON'S KEY/SOLOMON_2P/cheat/solomon.xml",['6.3f','7.3h','8.3jk']),
 'kicker':('KICKER/kicker.zip','KICKER/out/roms/kicker','KICKER/cheat/kicker.xml',['477l03.d9','477l04.d10','477l05.d11']),
 'maglord':('MAGICIAN LORD/maglord.zip','MAGICIAN LORD/roms/maglord.zip','MAGICIAN LORD/cheat/maglord.xml',['005-pg1.p1']),
 'rthunder':('ROLLING THUNDER/rthunder.zip','ROLLING THUNDER/roms/rthunder.zip','ROLLING THUNDER/cheat/rthunder.xml',['rt3_1b.9c','rt3_2b.12c','rt3_4.6b']),
 'trojan':('TROJAN/trojan.zip','TROJAN/roms/trojan','TROJAN/cheat/trojan.xml',['tb_04.10n','tb_05.12n','tb_06.13n']),
 'shinobi':('Shinobi/shinobi.zip','Shinobi/trabajo/salida/shinobi','Shinobi/trabajo/cheat/shinobi.xml',['epr-12008.26','epr-12009.25','epr-12010.43','epr-12011.42']),
}
# La misma ROM con otro nombre, según la versión de MAME (con la suma cambiada ya no la encuentra por CRC)
OTROS={'b02_18-1.p8':['b02_18-1.m8'],'b02_17-1.m8':['b02_17-1.p8']}
# ROM interna del 68705: MAME la pide aparte, pero está dentro del volcado del propio chip
_B=[dict(destino='m68705p5/bootstrap.bin',crc='f70a8620',tam=2048,desde=0x785,largo=115)]
EXTRA={'arkanoid':_B,'slapfigh':_B}
SON=('pang','spang')   # placa de Mitchell: P3 con un boton y tabla del chip de musica
NEOGEO=('maglord',)     # la BIOS (neogeo.zip) puede estar en el paquete o en el MAME del usuario
def lee(ruta,n):
    p=os.path.join(R,ruta)
    if p.endswith('.zip'):
        z=zipfile.ZipFile(p); return z.read(n if n in z.namelist() else next(m for m in z.namelist() if m.endswith('/'+n)))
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
        L.append(dict(rom=n,size=len(a),crc_original=ips.crc(a),crc_parcheado=ips.crc(b),ips=n+'.ips',**({'otros_nombres':OTROS[n]} if n in OTROS else {}))); print(id,n,len(p),'bytes',ips.crc(b))
    J[id]=dict(id=id,set=g['set'],ficheros=L,**({'extra':EXTRA[id]} if id in EXTRA else {}))
    nom=re.sub(r'[^A-Za-z0-9]+','_',g['nombre'].split('/')[0].strip()).strip('_').upper(); n=f"{g['jug']}J"; bat=f'JUGAR_{nom}_{n}.bat'
    t=T.replace("Hammerin' Harry - 2 jugadores",f"{g['nombre']} - {g['jug']} jugadores")
    v=f"{g['nombre']} para {g['jug']} jugadores"; t=t.replace("Hammerin' Harry para 2 jugadores",v).replace(' --------------------------------',' '+'-'*len(v))
    ini=f'set "JUEGO={g["set"]}"\n'
    if g.get('set_mame'): ini=f'set "JUEGO={g["set_mame"]}"\n"%MAME%" -listfull {g["set_mame"]} >nul 2>&1\nif errorlevel 1 set "JUEGO={g["set"]}"\n'
    assert 'set "JUEGO=hharry"\n' in t; t=t.replace('set "JUEGO=hharry"\n',ini)
    if g.get('set_mame'): t=t.replace('echo  5 = moneda','echo  Para el tercer jugador hace falta mamehacks.exe (se descarga en la web).\necho  Con el MAME normal se juega a dos, como el original.\necho  P3: 3 = START, 7 = moneda, I K J L = mover, Ctrl der, Mayus der e Intro = botones.\necho  5 = moneda')
    if id in SON: t=t.replace(', Mayus der e Intro = botones',' = disparar').replace('-rompath "%AQUI%roms"','-rompath "%AQUI%roms;%DIRM%roms;%AQUI%roms_sonido"')
    if id in NEOGEO: t=t.replace('-rompath "%AQUI%roms"','-rompath "%AQUI%roms;%DIRM%roms"')
    d='docs/kit/'+id; shutil.rmtree(d,ignore_errors=True); os.makedirs(d+'/cheat')
    open(f'{d}/{bat}','w',newline='\r\n',encoding='latin-1').write(t)
    for s in {g['set'],g.get('set_mame') or g['set']}: shutil.copyfile(os.path.join(R,tru),f'{d}/cheat/{s}.xml')
    if id in SON:  # MAME 0.289 pide la tabla del YM2413: primero la del usuario; si no, esta, hecha con el codigo libre de MAME (ymfm, BSD)
        os.makedirs(d+'/roms_sonido/ym2413'); open(d+'/roms_sonido/ym2413/ym2413_instruments.bin','wb').write(lee(D[id][0].split('/')[0]+'/roms_sonido/ym2413.zip','ym2413_instruments.bin'))
    open(d+'/PROBAR_CON_TRUCOS.bat','w',newline='\r\n').write(f'@echo off\ncall "%~dp0{bat}" trucos %1\n')
json.dump([J[g['id']] for g in JUEGOS if g['id'] in J],open('docs/parches/juegos.json','w',encoding='utf-8'),indent=1,ensure_ascii=False)
