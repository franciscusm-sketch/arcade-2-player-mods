#!/usr/bin/env python3
"""publicar_fuente.py <carpeta con las ROM de spang> <salida.asm>
Copia spang3p.asm cambiando el texto original de cada parche por su huella (CRC32), para publicarlo sin nada de la ROM."""
import sys,os,re,zlib
H=os.path.dirname(os.path.abspath(__file__));R,O=sys.argv[1:3]
rd=lambda n:open(R+'/'+n,'rb').read()
raw=bytearray(0x50000);raw[0:0x8000]=rd('spe_06.11h');raw[0x10000:0x30000]=rd('spe_07.13h');raw[0x30000:]=rd('spe_08.14h')
def f(m):
    b,a,n,t=m[1],int(m[2],16),int(m[3]),m[4]
    if t=='*':return m[0]
    i=a if b=='f' or a<0x8000 else 0x10000+int(b,16)*0x4000+a-0x8000
    return '@%s:%s %d "%s~%08x"'%(b,m[2],n,'='*(t[0]=='='),zlib.crc32(raw[i:i+n]))
s=re.sub(r'(?m)^@(\w)[: ]\s*([0-9a-f]+)\s+(\d+)\s+"(.*)"\s*$',f,open(H+'/spang3p.asm',encoding='utf-8').read())
open(O,'w',encoding='utf-8').write(s)
