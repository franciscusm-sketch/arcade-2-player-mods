import subprocess,sys,os,tempfile,shutil,glob
W='/home/claude/hh/work'
def run(script,rom='/home/claude/hh/roms',snap=None,env=None,extra=[],t=570):
    f=tempfile.mktemp('.lua',dir='/tmp'); open(f,'w').write(open(W+'/lib.lua').read()+'\n'+(open(script).read() if os.path.exists(script) else script)+'\n')
    e=dict(os.environ,XDG_RUNTIME_DIR='/tmp'); e.update(env or {})
    d=tempfile.mkdtemp()
    sn=snap or d
    if snap: shutil.rmtree(snap,ignore_errors=True)
    r=subprocess.run(['/usr/games/mame','hharry','-rompath',rom,'-video','none','-sound','none','-nothrottle','-seconds_to_run','99999','-autoboot_delay','0','-autoboot_script',f,'-snapshot_directory',sn,'-snapname','%i','-skip_gameinfo','-nvram_directory',d,'-cfg_directory',d]+extra,capture_output=True,text=True,env=e,cwd=d,timeout=t)
    os.unlink(f)
    return '\n'.join(l for l in (r.stdout+r.stderr).split('\n') if l and 'ALSA' not in l and 'XDG' not in l)
def montage(snap,out,cols=4,scale=1,idx=None):
    from PIL import Image
    fs=sorted(glob.glob(snap+'/*.png'))
    if idx: fs=[fs[i] for i in idx]
    im=[Image.open(f).convert('RGB') for f in fs]
    if not im: return 0
    w,h=im[0].size;w=int(w*scale);h=int(h*scale)
    o=Image.new('RGB',(w*cols,h*((len(im)+cols-1)//cols)))
    for i,m in enumerate(im): o.paste(m.resize((w,h)) if scale!=1 else m,(i%cols*w,i//cols*h))
    o.save(out);return len(im)
if __name__=='__main__':
    print(run(sys.argv[1],rom=sys.argv[2] if len(sys.argv)>2 else '/home/claude/hh/roms',snap='/tmp/snap'))
    print(montage('/tmp/snap','/home/claude/hh/work/m.png'))
