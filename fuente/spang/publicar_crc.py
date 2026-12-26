#!/usr/bin/env python3
"""publicar_crc.py <carpeta con la ROM montada> <parches/spang3p.py> <salida roms/spang3p.zip>
Pone los CRC y SHA1 en el parche de MAME y hace el zip con los nombres 3p_."""
import sys,re,zlib,hashlib,zipfile
d,py,z=sys.argv[1:4]
R=[('3p_06.11h','spe_06.11h',0,0x8000),('3p_07.13h','spe_07.13h',0x10000,0x20000),('3p_08.14h','spe_08.14h',0x30000,0x20000)]
t='';Z=zipfile.ZipFile(z,'w',zipfile.ZIP_DEFLATED)
for n,o,a,l in R:
    b=open(d+'/'+o,'rb').read();assert len(b)==l
    t+="    ('%s', 0x%05x, 0x%05x, '%08x', '%s'),\n"%(n,a,l,zlib.crc32(b),hashlib.sha1(b).hexdigest())
    i=zipfile.ZipInfo(n,(2026,12,26,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;Z.writestr(i,b)
Z.close();s=open(py,newline='').read()
s=re.sub(r'#ROMS-INICIO\n.*?#ROMS-FIN','#ROMS-INICIO\n'+t+'#ROMS-FIN',s,flags=re.S);open(py,'w',newline='').write(s);print(t)
