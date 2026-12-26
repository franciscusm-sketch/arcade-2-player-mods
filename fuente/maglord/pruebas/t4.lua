function st(s) pf('%-22s fr%d c04=%x 3820=%x SIM=%x P%d (%x,%x)(%x,%x) 28=%x/%x hp%x/%x vidas %x/%x RT%d',s or '',frame,r8(0xc04),r8(0x3820),r8(0x3d00),r8(0x3d04),r16(0x4000),r16(0x4002),r16(0x4080),r16(0x4082),r8(0x4028),r8(0x40a8),r8(0x3b07),r8(0x3c07),r8(0x3b00),r8(0x3c00),r16(0x3d06)) end
function mu(p) return (r16(obj(p)+2)>>7)+r16(0x216) end
function main()
 start(2) F(60) hold('R1',true) hold('R2',true) PROT={true,true} F(200) rel() F(20) st('dos') 
 for q=1,2 do local o=3-q PROT={q==2,q==1} mata(q) st('P'..q..' golpeado') local f=frame while r8(obj(q)+0x28)~=0 do F() end st(' borrado tras '..(frame-f)) f=frame while r8(obj(q)+0x28)==0 or r8(hp(q))==0 do F() if frame-f>600 then break end end F(2) st(' vuelve tras '..(frame-f)) snap() F(100) snap() end
 PROT={true,true}
 for _,c in ipairs{{1,2,'R2'},{2,1,'R1'},{1,2,'L2'},{2,1,'L1'}} do local q,a,k=c[1],c[2],c[3]
  local m0,ma=mu(q),mu(a) hold(k,true) local jump=0 local prev=m0 local mv=0
  local s='' for i=1,260 do F() local m=mu(q) if math.abs(m-prev)>1 then jump=jump+1 s=s..string.format(' salto en %d de %d a %d',i,prev,m) end prev=m end hold(k,false) F(30)
  pf('%s: quieto P%d mundo %d -> %d (%d reuniones%s); P%d %d -> %d',k,q,m0,mu(q),jump,s,a,ma,mu(a)) snap() end
end
