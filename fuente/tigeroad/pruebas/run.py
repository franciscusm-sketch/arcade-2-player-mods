import subprocess,sys,os,tempfile,shutil,glob
# Rutas: salen de la carpeta del juego. TR_ORIG y TR_HACK (carpetas con tigeroad.zip) y MAME las cambian si hace falta.
W=os.path.dirname(os.path.abspath(__file__)); JUEGO=os.path.dirname(os.path.dirname(W))
R0=os.environ.get('TR_ORIG',JUEGO); R1=os.environ.get('TR_HACK',JUEGO+'/roms'); MAME=os.environ.get('MAME','/usr/games/mame')
OUT='/tmp/tr_out'; os.makedirs(OUT,exist_ok=True)
def monedero():
    """Original con SOLO el monedero abierto: la referencia de la regresion a un jugador."""
    import zipfile
    d='/tmp/tr_monedero'; os.makedirs(d,exist_ok=True)
    zi=zipfile.ZipFile(R0+'/tigeroad.zip'); a=bytearray(zi.read('tre_04.6k'))
    for ad in(0x2b518,0x2c254,0x2c2d8): assert a[(ad+3)//2]==0x38; a[(ad+3)//2]=0x46
    with zipfile.ZipFile(d+'/tigeroad.zip','w') as zo:
        for n in zi.namelist():
            if '/' not in n: zo.writestr(n,bytes(a) if n=='tre_04.6k' else zi.read(n))
    return d
def run(script,rom=R0,snap=None,env=None,extra=[],t=570):
    d=tempfile.mkdtemp(); f=d+'/s.lua'
    open(f,'w').write(open(W+'/lib.lua').read()+'\n'+(open(script).read() if os.path.exists(script) else script)+'\n')
    e=dict(os.environ,XDG_RUNTIME_DIR='/tmp',HOME=d); e.update({k:str(v) for k,v in (env or {}).items()})
    if snap: shutil.rmtree(snap,ignore_errors=True); os.makedirs(snap)
    r=subprocess.run([MAME,'tigeroad','-rompath',rom,'-video','none','-sound','none','-nothrottle','-seconds_to_run','99999','-autoboot_delay','0','-autoboot_script',f,'-snapshot_directory',snap or d,'-snapname','%i','-skip_gameinfo','-nvram_directory',d,'-cfg_directory',d]+extra,capture_output=True,text=True,env=e,cwd=d,timeout=t)
    shutil.rmtree(d,ignore_errors=True)
    return '\n'.join(l for l in (r.stdout+r.stderr).split('\n') if l and not any(x in l for x in('ALSA','XDG','WRONG','EXPECTED','FOUND','incorrect','WARNING','audio','Average')))
def montage(snap,out,cols=4,scale=1,idx=None):
    from PIL import Image
    fs=sorted(glob.glob(snap+'/*.png'))
    if idx: fs=[fs[i] for i in idx]
    im=[Image.open(f).convert('RGB') for f in fs]
    if not im: return 0
    w,h=im[0].size;w=int(w*scale);h=int(h*scale)
    o=Image.new('RGB',(w*cols,h*((len(im)+cols-1)//cols)))
    for i,m in enumerate(im): o.paste(m.resize((w,h),0) if scale!=1 else m,(i%cols*w,i//cols*h))
    o.save(out);return len(im)
if __name__=='__main__':
    print(run(sys.argv[1],rom=R1 if len(sys.argv)>2 and sys.argv[2]=='h' else R0,snap='/tmp/snap'))
    print(montage('/tmp/snap',OUT+'/m.png'))
