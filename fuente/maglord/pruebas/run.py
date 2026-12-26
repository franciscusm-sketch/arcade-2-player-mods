import subprocess,sys,os,tempfile,shutil,glob
W=os.path.dirname(os.path.abspath(__file__)); J=os.path.dirname(os.path.dirname(W))
R0=os.environ.get('ML_ORIG',J); R1=os.environ.get('ML_HACK',J+'/roms'); MAME=os.environ.get('MAME','/usr/games/mame')
def run(script,rom=R0,snap=None,env=None,extra=[],t=580):
    d=tempfile.mkdtemp(); f=d+'/s.lua'
    open(f,'w').write(open(W+'/lib.lua').read()+'\n'+(open(script).read() if os.path.exists(script) else script)+'\n')
    e=dict(os.environ,XDG_RUNTIME_DIR='/tmp',HOME=d); e.update({k:str(v) for k,v in (env or {}).items()})
    if snap: shutil.rmtree(snap,ignore_errors=True); os.makedirs(snap)
    nv=d+'/nv'; os.makedirs(nv)
    if os.path.isdir(W+'/nvram'): shutil.copytree(W+'/nvram',nv,dirs_exist_ok=True)
    r=subprocess.run([MAME,'maglord','-rompath',rom,'-video','none','-sound','none','-nothrottle','-seconds_to_run','99999','-autoboot_delay','0','-autoboot_script',f,'-snapshot_directory',snap or d,'-snapname','%i','-skip_gameinfo','-nvram_directory',nv,'-cfg_directory',d]+extra,capture_output=True,text=True,env=e,cwd=d,timeout=t)
    if os.environ.get('KEEPNV'): shutil.copytree(nv,W+'/nvram',dirs_exist_ok=True)
    shutil.rmtree(d,ignore_errors=True)
    return '\n'.join(l for l in (r.stdout+r.stderr).split('\n') if l and not any(x in l for x in('ALSA','XDG','WRONG','EXPECTED','FOUND','incorrect','WARNING','audio','Average','WRONG')))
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
    h=len(sys.argv)>2 and sys.argv[2]=='h'
    print(run(sys.argv[1],rom=R1 if h else R0,snap='/tmp/snap')[:6000])
    print(montage('/tmp/snap','/tmp/m.png'))
