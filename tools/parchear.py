#!/usr/bin/env python3
"""Parchea tu romset y crea el paquete listo para jugar, igual que la web.

    python tools/parchear.py <juego> <tu.zip> [otro.zip ...]

<juego>: 1942, arkanoid, arknoid2, bionicc, blktiger, cabal, commando, fshark, gberet,
         ghouls, gng, goldnaxe, hharry, kicker, maglord, pang, rastan, robocop, rthunder, rtype, rygar,
         shinobi, slapfigh, solomon, spang, tigeroad, trojan  (o "auto")
Crea <Juego>_2J.zip en la carpeta actual. Solo usa Python 3, sin nada más.
"""
import sys,os,json,zipfile,zlib,io
AQUI=os.path.dirname(os.path.abspath(__file__)); DOCS=os.path.join(AQUI,'..','docs')
def crc(d): return '%08x'%(zlib.crc32(d)&0xffffffff)
def ips(a,p):
    c=bytearray(a); assert p[:5]==b'PATCH'; k=5
    while p[k:k+3]!=b'EOF':
        off=int.from_bytes(p[k:k+3],'big'); l=int.from_bytes(p[k+3:k+5],'big'); k+=5
        if l==0: rl=int.from_bytes(p[k:k+2],'big'); c[off:off+rl]=bytes([p[k+2]])*rl; k+=3
        else: c[off:off+l]=p[k:k+l]; k+=l
    return bytes(c)
def main():
    if len(sys.argv)<3: sys.exit(__doc__)
    J=json.load(open(os.path.join(DOCS,'parches','juegos.json'),encoding='utf-8'))
    zips=[(os.path.basename(f).lower(),zipfile.ZipFile(f)) for f in sys.argv[2:]]
    tam={f['size'] for g in J for f in g['ficheros']}; hall={}
    for zn,z in zips:
        for i in z.infolist():
            if i.file_size in tam: hall['%08x'%i.CRC]=(zn,i.filename)
    cand=J if sys.argv[1]=='auto' else [g for g in J if g['id']==sys.argv[1]]
    if not cand: sys.exit('Juego desconocido: '+sys.argv[1])
    g=next((g for g in cand if all(f['crc_original'] in hall or f['crc_parcheado'] in hall for f in g['ficheros'])),None)
    if not g:
        g=cand[0]; print('Faltan ROM de',g['nombre'],'(set %s):'%g['set'])
        for f in g['ficheros']: print('  ','ok   ' if f['crc_original'] in hall else 'FALTA',f['rom'],f['crc_original'])
        sys.exit('Puede que tu romset sea de otra versión, o que sea "split" y falte el zip del juego padre.')
    nuevo={}; otros={}
    for f in g['ficheros']:
        if f['crc_original'] not in hall: continue
        zn,en=hall[f['crc_original']]; d=dict(zips)[zn].read(en)
        d=ips(d,open(os.path.join(DOCS,'parches',g['id'],f['ips']),'rb').read())
        if crc(d)!=f['crc_parcheado']: sys.exit(f['rom']+': el resultado no es el esperado')
        nuevo[(zn,en)]=d
        for o in f.get('otros_nombres',[]): otros.setdefault(zn,{})[en.rpartition('/')[0]+'/'*('/' in en)+o]=d
        print('  parcheado',f['rom'])
    raiz=g['carpeta']+'/'; out=zipfile.ZipFile(g['carpeta']+'.zip','w',zipfile.ZIP_DEFLATED)
    for zn,z in zips:
        b=io.BytesIO(); zo=zipfile.ZipFile(b,'w',zipfile.ZIP_DEFLATED)
        for i in z.infolist(): zo.writestr(i.filename,nuevo.get((zn,i.filename)) or z.read(i))
        for n,d in otros.get(zn,{}).items():
            if n not in zo.namelist(): zo.writestr(n,d)
        zo.close(); names=[zn]
        if g.get('alt') and zn in (g['set']+'.zip',g['alt']+'.zip'): names.append((g['alt'] if zn==g['set']+'.zip' else g['set'])+'.zip')
        for n in names: out.writestr(raiz+'roms/'+n,b.getvalue())
    for x in g.get('extra',[]):  # piezas que MAME pide aparte y que están dentro de otra ROM del zip
        t=next((c for _,z in zips for i in z.infolist() if i.file_size==x['tam'] for c in [z.read(i)[x['desde']:x['desde']+x['largo']]] if crc(c)==x['crc']),None)
        if t: out.writestr(raiz+'roms/'+x['destino'],t)
        else: print('Aviso: no encuentro',x['destino'],'en tu zip')
    for k in g['kit']: out.write(os.path.join(DOCS,'kit',g['id'],k),raiz+k)
    out.writestr(raiz+'LEEME.txt',g['leeme'].replace('\n','\r\n')); out.close()
    print('Listo:',g['carpeta']+'.zip  (descomprímelo y abre',g['bat']+')')
main()
