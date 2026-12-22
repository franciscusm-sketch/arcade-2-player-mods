import os,sys,shutil,re
sys.path.insert(0,os.path.dirname(__file__)); from info import JUEGOS
U='/mnt/user-data/uploads/'
CHEATS={'hharry':'/home/claude/hh/pkg/cheat/hharry.xml','commando':U+'COMMANDO/COMMANDO_2P/cheat/commando.xml','robocop':U+'ROBOCOP/cheat/robocop.xml',
 'gng':U+'GNG/2p/cheat/gngb.xml','shinobi':U+'Shinobi/trabajo/cheat/shinobi.xml','kicker':U+'KICKER/cheat/kicker.xml'}
T=open('/home/claude/hh/pkg/JUGAR_HHARRY_2P.bat',encoding='latin-1').read().replace('\r\n','\n')
for g in JUEGOS:
    d='docs/kit/'+g['id']; os.makedirs(d,exist_ok=True)
    nom=re.sub(r'[^A-Za-z0-9]+','_',g['nombre'].split('/')[0].strip()).strip('_').upper()
    n=f"{g['jug']}J"; bat=f"JUGAR_{nom}_{n}.bat"
    t=T.replace("Hammerin' Harry - 2 jugadores",f"{g['nombre']} - {g['jug']} jugadores").replace("Hammerin' Harry para 2 jugadores",f"{g['nombre']} para {g['jug']} jugadores")
    t=t.replace(' --------------------------------',' '+'-'*len(f"{g['nombre']} para {g['jug']} jugadores"))
    t=t.replace('"%MAME%" hharry ','"%MAME%" %JUEGO% ')
    alt=g.get('alt')
    ini=f'set "JUEGO={g["set"]}"\n'+(f'"%MAME%" -listfull {g["set"]} >nul 2>&1 || set "JUEGO={alt}"\n' if alt else '')
    t=t.replace('pushd "%DIRM%"\n','pushd "%DIRM%"\n'+ini).replace('de dos ROM no coincide','de algunas ROM no coincide')
    if g['id']=='goldnaxe': t=t.replace('echo  5 = moneda','echo  Para el tercer jugador hace falta un MAME compilado con el driver goldnaxe3p.\necho  5 = moneda')
    open(d+'/'+bat,'w',newline='\r\n',encoding='latin-1').write(t)
    if g['id'] in CHEATS:
        os.makedirs(d+'/cheat',exist_ok=True); shutil.copy(CHEATS[g['id']],d+'/cheat/%s.xml'%g['set'])
        open(d+'/PROBAR_CON_TRUCOS.bat','w',newline='\r\n').write(f'@echo off\ncall "%~dp0{bat}" trucos %1\n')
    g['bat']=bat
    print(g['id'],bat,os.listdir(d))
