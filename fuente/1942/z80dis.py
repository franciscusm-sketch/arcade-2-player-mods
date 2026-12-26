R=['b','c','d','e','h','l','(hl)','a'];RP=['bc','de','hl','sp'];RP2=['bc','de','hl','af']
CC=['nz','z','nc','c','po','pe','p','m'];ALU=['add a,','adc a,','sub ','sbc a,','and ','xor ','or ','cp ']
ROT=['rlc','rrc','rl','rr','sla','sra','sll','srl']
BLI={0xa0:'ldi',0xa1:'cpi',0xa2:'ini',0xa3:'outi',0xa8:'ldd',0xa9:'cpd',0xaa:'ind',0xab:'outd',0xb0:'ldir',0xb1:'cpir',0xb2:'inir',0xb3:'otir',0xb8:'lddr',0xb9:'cpdr',0xba:'indr',0xbb:'otdr'}
def dis(op,arg,pc):
    """op(a): byte como opcode; arg(a): byte como dato. -> (texto, longitud, [desplazamientos M1], tipo, destino)
    tipo: None, 'jp','jr','call','ret','cc-...' """
    o=op(pc);m1=[0];ix=None;p=pc+1
    if o in(0xdd,0xfd):
        ix='ix' if o==0xdd else 'iy';o=op(p);m1.append(1);p+=1
        if o in (0xdd,0xfd,0xed): return ('db 0%02xh'%(0xdd if ix=='ix' else 0xfd),1,[0],None,None)
    d=None
    def disp():
        nonlocal p
        v=arg(p);p+=1;v=v-256 if v>127 else v
        return '(%s%+d)'%(ix,v)
    def n():
        nonlocal p
        v=arg(p);p+=1;return '0%02xh'%v
    def nnv():
        nonlocal p
        v=arg(p)|arg(p+1)<<8;p+=2;return v
    def nn(): return '0%04xh'%nnv()
    def rr(i,mem=False):
        if i==6 and ix: return disp()
        if ix and i in(4,5) and not mem: return ix+('h' if i==4 else 'l')
        return R[i]
    hl=ix or 'hl'
    def rp(i): return hl if i==2 else RP[i]
    x,y,z=o>>6,(o>>3)&7,o&7;t=None;dst=None
    if o==0xcb:
        if ix: ds=disp();o=arg(p);p+=1
        else: o=op(p);m1.append(1);p+=1
        x,y,z=o>>6,(o>>3)&7,o&7
        r=ds if ix else R[z]
        ex='' if not ix or z==6 else ','+R[z]
        s=(ROT[y]+' '+r if x==0 else ['','bit','res','set'][x]+' %d,'%y+r)+(ex if x!=1 else '')
    elif o==0xed:
        o=op(p);m1.append(1);p+=1;x,y,z=o>>6,(o>>3)&7,o&7
        s='db 0edh,0%02xh'%o
        if x==1:
            if z==0:s='in %s,(c)'%(R[y] if y!=6 else 'f')
            elif z==1:s='out (c),%s'%(R[y] if y!=6 else '0')
            elif z==2:s=('adc' if y&1 else 'sbc')+' hl,'+RP[y>>1]
            elif z==3:
                a=nn();s='ld %s,(%s)'%(RP[y>>1],a) if y&1 else 'ld (%s),%s'%(a,RP[y>>1])
                if y>>1==2: s+=' ;ed'
            elif z==4:s='neg'
            elif z==5:s='reti' if y==1 else 'retn';t='ret'
            elif z==6:s='im '+['0','0','1','2'][y&3]
            else:s=['ld i,a','ld r,a','ld a,i','ld a,r','rrd','rld','nop','nop'][y]
        elif o in BLI:s=BLI[o]
    elif x==0:
        if z==0:
            if y==0:s='nop'
            elif y==1:s="ex af,af'"
            else:
                v=arg(p);p+=1;dst=(p+(v-256 if v>127 else v))&0xffff
                s=['djnz ','jr ','jr nz,','jr z,','jr nc,','jr c,'][y-2]+'0%04xh'%dst;t='jr' if y==3 else 'cjr'
        elif z==1:s='add %s,%s'%(hl,rp(y>>1)) if y&1 else 'ld %s,%s'%(rp(y>>1),nn())
        elif z==2:
            if y<4:s=['ld (bc),a','ld a,(bc)','ld (de),a','ld a,(de)'][y]
            else:
                a=nn();s=['ld (%s),'%a+hl,'ld %s,(%s)'%(hl,a),'ld (%s),a'%a,'ld a,(%s)'%a][y-4]
        elif z==3:s=('dec ' if y&1 else 'inc ')+rp(y>>1)
        elif z in(4,5):s=['inc ','dec '][z-4]+rr(y)
        elif z==6:r=rr(y);s='ld %s,%s'%(r,n())
        else:s=['rlca','rrca','rla','rra','daa','cpl','scf','ccf'][y]
    elif x==1:
        if o==0x76:s='halt'
        else:
            mem=6 in(y,z)
            a=rr(y,mem);b=rr(z,mem);s='ld %s,%s'%(a,b)
    elif x==2:s=ALU[y]+rr(z)
    else:
        if z==0:s='ret '+CC[y];t='cret'
        elif z==1:
            if y&1:
                s=['ret','exx','jp (%s)'%hl,'ld sp,'+hl][y>>1];t=['ret',None,'jpr',None][y>>1]
            else:s='pop '+(hl if y>>1==2 else RP2[y>>1])
        elif z==2:dst=nnv();s='jp %s,0%04xh'%(CC[y],dst);t='cjp'
        elif z==3:
            if y==0:dst=nnv();s='jp 0%04xh'%dst;t='jp'
            elif y==2:s='out (%s),a'%n()
            elif y==3:s='in a,(%s)'%n()
            else:s=['','','','','ex (sp),'+hl,'ex de,hl','di','ei'][y]
        elif z==4:dst=nnv();s='call %s,0%04xh'%(CC[y],dst);t='call'
        elif z==5:
            if y&1:dst=nnv();s='call 0%04xh'%dst;t='call'
            else:s='push '+(hl if y>>1==2 else RP2[y>>1])
        elif z==6:s=ALU[y]+n()
        else:s='rst 0%02xh'%(y*8);t='rst';dst=y*8
    return s,p-pc,m1,t,dst
