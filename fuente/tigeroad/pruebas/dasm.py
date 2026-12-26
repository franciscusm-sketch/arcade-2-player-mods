import capstone,struct,re,sys
p=open(sys.argv[1],'rb').read(); LIM=int(sys.argv[3],16) if len(sys.argv)>3 else 0x36000
md=capstone.Cs(capstone.CS_ARCH_M68K,capstone.CS_MODE_BIG_ENDIAN|capstone.CS_MODE_M68K_000)
L=lambda a:struct.unpack('>I',p[a:a+4])[0]; W=lambda a:struct.unpack('>H',p[a:a+2])[0]
SW=lambda a:struct.unpack('>h',p[a:a+2])[0]
own=set();code={}; refs={}; tabs=set()
def scan(todo):
  while todo:
    a=todo.pop()
    while a not in code and 0x400<=a<LIM and not a&1:
      try: i=next(md.disasm(p[a:a+10],a))
      except StopIteration: break
      if any(b in own for b in range(a,a+i.size)): break
      own.update(range(a,a+i.size))
      m=i.mnemonic; o=i.op_str; code[a]=(i.size,m+' '+o)
      t=None
      if re.match(r'(b(ra|sr|hi|ls|cc|cs|ne|eq|vc|vs|pl|mi|ge|lt|gt|le|hs|lo)(\.\w)?|db\w+)$',m):
        t=int(re.findall(r'\$([0-9a-f]+)$',o)[0],16)
      elif m in('jsr','jmp'):
        w=W(a)&0x3f
        if w==0x39: t=L(a+2)
        elif w==0x38: t=W(a+2)
        elif w==0x3a: t=a+2+SW(a+2)
      if t is not None:
        refs.setdefault(t,[]).append(a); todo.append(t)
      if m.startswith('lea') or m.startswith('movea.l') or m.startswith('pea'):
        w=W(a)&0x3f
        t2=None
        if m[0]!='m' or w in(0x3a,0x39,0x3c,0x3b):
          if w==0x3a: t2=a+2+SW(a+2)
          elif w==0x3b: t2=a+2+struct.unpack('b',p[a+3:a+4])[0]
          elif w in(0x39,0x3c): t2=L(a+2)
          elif w==0x38: t2=W(a+2)
        if t2 is not None and 0<t2<0x40000: refs.setdefault(t2,[]).append(a); tabs.add(t2)
      # tabla de palabras: move.w T(pc,dn),dn ; jsr/jmp B(pc,dn)
      if m in('jsr','jmp') and (W(a)&0x3f)==0x3b:
        B=a+2+struct.unpack('b',p[a+3:a+4])[0]
        T=None
        for back in (4,6,8,10,12,14):
          if (W(a-back)&0xf1ff)==0x303b: T=a-back+2+struct.unpack('b',p[a-back+3:a-back+4])[0];break
        if T is not None:
          q=T; mn=1<<30; k=0
          while q<mn and k<200:
            v=B+SW(q)
            if v&1 or v<0x400 or v>=LIM: break
            if v>=q: mn=min(mn,v)
            refs.setdefault(v,[]).append(a); todo.append(v); q+=2;k+=1
        elif B not in code: refs.setdefault(B,[]).append(a); todo.append(B)
      if m.startswith('move.l #$'):
        t2=L(a+2)
        if 0x400<=t2<LIM and not t2&1: refs.setdefault(t2,[]).append(a); tabs.add(t2)
      a+=i.size
      if m.startswith(('bra','rts','rte','jmp','rtr')): break
seeds=[L(i*4) for i in range(1,48) if 0x400<=L(i*4)<0x40000]
seeds+=[int(x,16) for x in open(sys.argv[4]).read().split()] if len(sys.argv)>4 else []
scan(seeds)
done=set()
def okcode(v):
  # valida: desensambla hasta 6 instr
  a=v
  for _ in range(6):
    try:i=next(md.disasm(p[a:a+10],a))
    except StopIteration:return False
    if i.mnemonic.startswith(('rts','bra','jmp','rte')):return True
    a+=i.size
  return True
def tryrun(a):
  st=a;n=0
  while a<LIM and a not in own and a not in tabown:
    try:i=next(md.disasm(p[a:a+10],a))
    except StopIteration:return 0
    m=i.mnemonic
    if m.startswith('dc') or W(a) in(0,0xffff): return 0
    if m.startswith('ori.b') and W(a)==0: return 0
    x=re.findall(r'\$([0-9a-f]+)$',i.op_str)
    if (re.match(r'b|db',m) and not m.startswith(('bt','bs','bc','bch'))) and x and int(x[0],16)&1: return 0
    n+=1;a+=i.size
    if m.startswith(('rts','bra','jmp','rte')): return n
  return 0

def settle():
  while 1:
    new=[]
    for t in sorted(tabs-done):
      done.add(t); q=t
      if t&1 or t in own or t<0x400: continue
      n=0
      while q+4<=len(p) and q not in own:
        v=L(q)
        if 0x400<=v<LIM and not v&1 and v!=t and (v in code or okcode(v)): new.append((t,v)); q+=4;n+=1
        else: break
        if q in tabs: break
      if n: tabown.update(range(t,q))
      elif tryrun(t)>=2: new.append((t,t))
    if not new: break
    for t,v in new:
      if t!=v: refs.setdefault(v,[]).append(t)
    scan([v for _,v in new if v not in tabown])
tabown=set()
settle()
spec=0
for rnd in range(6):
  a=0x400;ch=0
  while a<LIM:
    if a not in own and a not in tabown and (a-2 in own or a in tabs):
      if tryrun(a)>=3: scan([a]); ch+=1; settle()
    a+=2
  spec+=ch
  if not ch: break
print('especulativos',spec)
out=open(sys.argv[2],'w'); a=0x400
while a<LIM:
  if a in code:
    s,t=code[a]
    if a in refs: out.write('\n; <- %s\n'%' '.join('%x'%r for r in refs[a][:12]))
    out.write('%05x: %s\n'%(a,t)); a+=s
  else:
    b=a
    while b<LIM and b not in code and b-a<16 and not (b>a and b in refs): b+=1
    if a in refs: out.write('\n; data <- %s\n'%' '.join('%x'%r for r in refs[a][:12]))
    out.write('%05x: .. %s\n'%(a,p[a:b].hex())); a=b
print(len(code),'instr; bytes',sum(s for s,_ in code.values()))
