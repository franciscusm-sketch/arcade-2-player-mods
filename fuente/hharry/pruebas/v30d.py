# desensamblador recursivo V30 (capstone x86-16 + 0F xx de NEC)
import sys,capstone,struct
md=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_16)
rom=open('/home/claude/hh/work/'+('orig.bin'),'rb').read()
R8=['al','cl','dl','bl','ah','ch','dh','bh'];R16=['ax','cx','dx','bx','sp','bp','si','di']
EA=['bx+si','bx+di','bp+si','bp+di','si','di','bp','bx']
def modrm(b,i,w):
    m=b[i];mod=m>>6;rm=m&7
    if mod==3: return (R16 if w else R8)[rm],1
    if mod==0 and rm==6: return '[0x%x]'%struct.unpack_from('<H',b,i+1),3
    if mod==0: return '[%s]'%EA[rm],1
    if mod==1:
        d=struct.unpack_from('b',b,i+1)[0];return '[%s%+#x]'%(EA[rm],d),2
    return '[%s+0x%x]'%(EA[rm],struct.unpack_from('<H',b,i+1)[0]),3
def one(lin,ip,b=None):
    b=b or rom
    pre='';i=lin
    while b[i] in(0x26,0x2e,0x36,0x3e) and b[i+1]==0x0f:
        pre={0x26:'es:',0x2e:'cs:',0x36:'ss:',0x3e:'ds:'}[b[i]];i+=1
    if b[i]==0x0f:
        o=b[i+1]
        N={0:'test1',1:'clr1',2:'set1',3:'not1'}
        if 0x10<=o<=0x1f:
            w=o&1;s,l=modrm(b,i+2,w);n=N[(o>>1)&3]
            if o&8: return (i-lin)+2+l+1,'%s %s %s%s,%d'%(n,'word' if w else 'byte',pre,s,b[i+2+l])
            return (i-lin)+2+l,'%s %s %s%s,cl'%(n,'word' if w else 'byte',pre,s)
        if o in(0x20,0x22,0x26): return i-lin+2,{0x20:'add4s',0x22:'sub4s',0x26:'cmp4s'}[o]
        if o in(0x28,0x2a): s,l=modrm(b,i+2,0);return i-lin+2+l,('rol4 ' if o==0x28 else 'ror4 ')+s
        if o in(0x31,0x33): return i-lin+3,'ins/ext'
        return 2,'db 0x0f,0x%02x ;??'%o
    for x in md.disasm(b[lin:lin+15],ip,1):
        return x.size,(x.mnemonic+' '+x.op_str).strip().replace(' ptr','')
    return 1,'db 0x%02x ;??'%b[lin]
if __name__=='__main__':
    # dis.py seg off n
    s=int(sys.argv[1],16);o=int(sys.argv[2],16);n=int(sys.argv[3],0)
    if len(sys.argv)>4: rom=open(sys.argv[4],'rb').read()
    for _ in range(n):
        l=s*16+o
        z,t=one(l,o,rom);print('%04x:%04x %-14s %s'%(s,o,rom[l:l+z].hex(),t));o+=z
