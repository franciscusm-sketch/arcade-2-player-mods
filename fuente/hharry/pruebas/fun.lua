local ok,bad=0,0
local function T(n,c,x) if c then ok=ok+1 print('  OK    '..n) else bad=bad+1 print('  FALLO '..n..' '..tostring(x or '')) end end
local io_=cpu.spaces['io'] local snd={}
local function p(i) return {st=r8(0x3618+i),x=s16(0x3600+2*i),y=s16(0x3604+2*i),l=r8(0xa47+16*i),inn=r8(0x3f01+i),sc=string.format('%02x%02x%02x',r8(0xa46+16*i),r8(0xa45+16*i),r8(0xa44+16*i)),inv=r8(0x3614+i)} end
local function blk(i) if r8(0x361a)==i then return 0xbe0 else return 0x3400+0x90*i end end
local function hurt(i) local a=blk(i)+0x28; w8(0x3614+i,0) w16(a,r16(a)&~0x100|1) if r8(0x361a)==i then w8(0xc2c,0) else w8(blk(i)+0x4c,0) end end
local function has(v) for _,s in ipairs(snd) do if s==v then return true end end return false end
function main()
 Tp=io_:install_write_tap(0,1,'s',function(o,d,m) if m&0xff~=0 then snd[#snd+1]=d&0xff end end)
 local only=os.getenv('ONLY')
 wait(function() return r16(0xf0)==6 end) F(30) tap('C1') F(10) tap('C1') F(10) tap('C1') F(40)
 T('3 creditos',r8(0x29)==3,r8(0x29)) tap('S2') F(20) T('START2 gasta 2',r8(0x29)==1,r8(0x29))
 wait(function() return r16(0xf0)==4 end) F(30)
 T('los dos en juego',p(0).st==1 and p(1).st==1 and p(0).l==3 and p(1).l==3)
 F(60) local function W(i) return p(i).x+r16(0x2c) end local x1,x2=W(0),W(1) hold('R2',true) F(30) hold('R2',false) T('mando de P2 mueve a P2 y P1 no se mueve del sitio',W(1)>x2+0x400 and math.abs(W(0)-x1)<64,(W(1)-x2)..' '..(W(0)-x1))
 -- muerte de P1 con P2 vivo
 snd={} local f=r16(0xf4) local cam=r16(0x2c) hurt(0) F(5) T('P1 muere',p(0).st==2,p(0).st)
 local t0=r8(0xfd) local lv=r16(0x996) local maxst=0 
 wait(function() return p(0).st==3 or p(0).st==0 end,600) T('P1 pierde una vida',p(0).l==2 and p(1).l==3,p(0).l)
 T('el reloj sigue',r8(0xfd)~=t0) T('sin silencio general',r16(0x99a)&0x40==0)
 local s='' for _,v in ipairs(snd) do s=s..string.format('%02x ',v) end print('    sonidos',s) JING=snd
 wait(function() return p(0).st==1 end,200) F(2) T('P1 reaparece junto a P2',math.abs(p(0).x-p(1).x)<0x600,p(0).x) T('con inmunidad',p(0).inv>100) T('la fase no se recarga',r16(0xf4)<f and r16(0xf0)==4) snap()
 hurt2=r8(0x3614) F(170) T('la inmunidad acaba',p(0).inv==0)
 -- muerte de P2 con P1 vivo
 hurt(1) wait(function() return p(1).st==3 end,600) wait(function() return p(1).st==1 end,200) T('P2 muere y reaparece',p(1).l==2 and p(1).st==1 and p(0).l==2) F(170)
 -- los dos
 snd={} f=r16(0xf4) hurt(0) F(3) hurt(1) F(5) T('mueren los dos',p(0).st==2 and p(1).st==2) 
 wait(function() return r16(0xf0)~=4 end,900) T('se recarga el tramo',r16(0xf0)~=4) wait(function() return r16(0xf0)==4 end) F(40) T('cada uno pierde una',p(0).l==1 and p(1).l==1,p(0).l..','..p(1).l) T('los dos vivos',p(0).st==1 and p(1).st==1)
 local s='' for _,v in ipairs(snd) do s=s..string.format('%02x ',v) end print('    sonidos (los dos)',s)
 -- P1 se queda sin vidas
 F(60) hurt(0) wait(function() return p(0).st==0 end,600) F(100) snap() T('P1 fuera, P2 sigue',p(0).st==0 and p(0).inn==0 and p(1).st==1 and r16(0xf0)==4) F(64) snap()
 T('queda 1 credito',r8(0x29)==1) w8(0xa45,0x99) tap('S1') F(60) T('P1 vuelve con START',p(0).st==1 and p(0).l==3 and p(0).sc=='000000' and r8(0x29)==0,p(0).st..' '..p(0).sc) snap()
 -- P2 fuera, sin creditos no entra
 F(170) hurt(1) wait(function() return p(1).st==0 end,600) tap('S2') F(30) T('sin credito no entra',p(1).st==0)
 -- P1 agota
 for k=1,3 do w8(0x3614,0) F(20) hurt(0) wait(function() return r16(0xf0)~=4 end,900) if k<3 then wait(function() return r16(0xf0)==4 end) F(60) T('P1 solo: repite tramo '..k,p(0).l==3-k and p(1).st==0,p(0).l) end end
 F(30) for k=1,12 do F(25) snap() end
 tap('C1') F(10) tap('C1') F(30) T('sin jugadores',p(0).inn==0 and p(1).inn==0) tap('S2') wait(function() return r16(0xf0)==4 end,2500) F(60) snap()
 T('continue con START2: sigue P2',r8(0x3f02)==1 and p(1).st==1 and p(0).st==0 and p(1).l==3,p(1).st..p(0).st) T('credito gastado',r8(0x29)==1,r8(0x29))
 x2=p(1).x hold('R2',true) F(20) hold('R2',false) T('P2 se mueve con su mando',p(1).x>x2,p(1).x)
 tap('S1') F(80) T('P1 entra despues',p(0).st==1 and p(1).st==1) snap()
 print(string.format('TOTAL %d bien, %d mal',ok,bad))
end
local main1=main
function main() main1() end
