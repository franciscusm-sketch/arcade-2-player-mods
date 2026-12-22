# Crea docs/parches/<juego>/*.ips y docs/parches/juegos.json a partir de las ROM originales y las modificadas
import zipfile,json,os,sys
sys.path.insert(0,os.path.dirname(__file__)); import ips
U='/mnt/user-data/uploads/'
def zfile(zp,name):
    z=zipfile.ZipFile(zp)
    for i in z.infolist():
        if i.filename==name or i.filename.endswith('/'+name) and name.count('/')==0 and False: return z.read(i)
    return z.read(name)
J=[]
def add(id,set_,files,mod):  # files: [(nombre_en_set, ruta_zip_original+entrada, bytes_modificados)]
    os.makedirs('docs/parches/'+id,exist_ok=True); L=[]
    for name,orig,new in files:
        p=ips.make(orig,new); assert ips.apply(orig,p)==new
        open('docs/parches/%s/%s.ips'%(id,name),'wb').write(p)
        L.append(dict(rom=name,size=len(orig),crc_original=ips.crc(orig),crc_parcheado=ips.crc(new),ips=name+'.ips'))
    J.append(dict(id=id,set=set_,ficheros=L,**mod)); print(id,[ (f['rom'],f['crc_original'],f['crc_parcheado']) for f in L])
def z(p): return zipfile.ZipFile(p)
# Hammerin' Harry
H='/home/claude/hh/'
add('hharry','hharry',[(f,open(H+'roms/hharry/'+f,'rb').read(),open(H+'h2/hharry/'+f,'rb').read()) for f in ('gen=m81=_a-h0-v.ic59','gen=m81=_a-l0-v.ic68')],{})
# Commando
o=z(U+'COMMANDO/commando.zip'); m=z(U+'COMMANDO/COMMANDO_2P/roms/commando.zip')
add('commando','commando',[(f,o.read(f),m.read(f)) for f in ('cm04.9m','cm03.8m')],{})
# RoboCop
o=z(U+'ROBOCOP/robocop.zip'); m=z(U+'ROBOCOP/roms/robocop.zip')
add('robocop','robocop',[(f,o.read(f),m.read(f)) for f in ('ep05-4.11c','ep01-4.11b','ep04-3','ep00-3')],{})
# Ghosts'n Goblins (set gngb)
o=z(U+'GNG/gng.zip'); m=z(U+'GNG/2p/roms/gngb.zip')
def find(zz,name):
    for n in zz.namelist():
        if n==name or n.endswith('/'+name): return zz.read(n)
add('gng','gngb',[(f,find(o,f),m.read(f)) for f in ('gg3.bin','gg4.bin','gg5.bin')],{})
# Golden Axe (set goldnaxe1d)
o=z(U+'GOLDEN AXE/goldnaxe.zip'); m=z(U+'GOLDEN AXE/trabajo/salida/goldnaxe1d.zip')
add('goldnaxe','goldnaxe1d',[(f,find(o,f),m.read(f)) for f in ('bootleg_epr-12388.ic1','bootleg_epr-12389.ic2')],{})
# Shinobi: IPS del paquete
o=z(U+'Shinobi/shinobi.zip'); m=z('/tmp/sh/shinobi2p/roms/shinobi2p.zip')
fs=[]
for f in ('epr-12008.26','epr-12009.25','epr-12010.43','epr-12011.42'):
    a=o.read(f); b=ips.apply(a,open('/tmp/sh/shinobi2p/patches/'+f+'.ips','rb').read()); assert ips.crc(b)==ips.crc(m.read('sh2p_'+f.split('-')[1])); fs.append((f,a,b))
add('shinobi','shinobi',fs,{})
# Kicker
o=z(U+'KICKER/kicker.zip')
add('kicker','kicker',[(f,o.read(f),open(U+'KICKER/out/roms/kicker/'+f,'rb').read()) for f in ('477l03.d9','477l04.d10','477l05.d11')],{})
json.dump(J,open('docs/parches/juegos.json','w'),indent=1,ensure_ascii=False)
