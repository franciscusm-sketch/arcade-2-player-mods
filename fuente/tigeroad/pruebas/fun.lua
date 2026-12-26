V=0x3a00
local function ok(c,m) print((c and 'OK    ' or 'FALLO ')..m) end
local function start(two) F(540) for i=1,(two and 2 or 1) do tap('C1') F(10) end F(20) tap(two and 'S2' or 'S1') wait(function() return r16(0)==8 end,300) end
local function toplay() local n=0 while not(r16(2)==2 and r16(6)==2 and (r16(0xa)==2 or r16(0xa)==12)) and n<4000 do hold('A1',n%20<6) F(1) n=n+1 end hold('A1',false) return n<4000 end
local function st() return r8(V+2)*16+r8(V+3) end
local function kill(p) if r8(V+1)==p then w8(0x660,0) w8(0x61e,4) w8(0x61f,0) w8(0x61c,1) else w8(V+0x84,0) w8(V+0x42,4) w8(V+0x43,0) w8(V+0x40,1) end end
local function lives(p) return r8(V+1)==p and r8(0x96) or r8(V+0x193) end
T={}
function T.basico()
 start(true) ok(r8(0x116)==0,'2 creditos gastados') ok(toplay(),'llega a jugar') wait(function() return st()==0x11 end,300) ok(st()==0x11,'los dos en juego')
 F(120) local m=r16(0x9c) kill(1) F(30) ok(wait(function() return st()==0x12 end,400),'P2 muere y espera') ok(lives(1)==2,'P2 pierde 1 vida ('..lives(1)..')') ok(lives(0)==3,'P1 conserva 3')
 ok(wait(function() return st()==0x11 end,400),'P2 reaparece') ok(r8(V+0x40)==2,'con inmunidad') F(200) ok(r8(V+0x40)==1,'la inmunidad acaba') snap()
 kill(0) ok(wait(function() return st()==0x21 end,400),'P1 muere y P2 sigue') ok(r8(V+1)==1,'cargado P2') snap() ok(r16(0xa)==2 and r16(6)==2,'sin reiniciar la fase')
 ok(wait(function() return st()==0x11 end,400),'P1 vuelve')
 F(200) kill(0) kill(1) ok(wait(function() return r16(6)==6 or r16(0xa)==4 end,600),'caen los dos: se repite el tramo') ok(toplay(),'y se vuelve a jugar') wait(function() return st()==0x11 end,300) ok(st()==0x11,'los dos') pf('      vidas %d %d',lives(0),lives(1))
 snap() F(200)
 for i=1,3 do if lives(1)>0 and st()&15~=0 then wait(function() return st()==0x11 end,600) F(200) kill(1) F(300) end end
 ok(st()==0x10,'P2 agota las vidas y queda fuera') snap()
 tap('S2') F(20) ok(st()==0x10,'sin credito no entra') tap('C1') F(20) tap('S2') ok(wait(function() return st()==0x11 end,400),'con credito vuelve') ok(lives(1)==3,'con 3 vidas') ok(r8(0x116)==0,'gasta el credito') snap()
end
function T.solo2()
 hooks[#hooks+1]=function() for _,q in ipairs{{0x76c,20,0x40},{0xc6c,20,0x30}} do for i=0,q[2]-1 do w8(q[1]+i*q[3],0) end end end
 start(true) toplay() wait(function() return st()==0x11 end,300) F(60)
 for i=1,3 do wait(function() return st()==0x11 end,600) F(200) kill(0) F(300) end
 ok(st()==0x01 and r8(V+1)==1,'P1 agota las vidas; sigue P2') snap() local x=r16(0x622) hold('R2',true) F(60) hold('R2',false) ok(r16(0x622)>x+20,'P2 solo se mueve con su mando') F(30) x=r16(0x622) hold('R1',true) F(40) hold('R1',false) ok(r16(0x622)==x,'el de P1 no hace nada')
 local s=r32(0x9e) snap()
 w8(0x96,1) if r8(V+1)==1 then w32(0x9e,0x00030000) w16(0xa2,0x9999) w32(V+0x194,0x00025000) w16(V+0x198,0x9999) end kill(1)
 ok(wait(function() return r16(2)==6 end,2500),'fin de partida: firma') pf('      firma jugador %d',r8(V+1)+1) local p=r8(V+1) snap() F(200)
 for i=1,30 do if r16(2)==6 and r8(V+1)==p then tap('A'..(p+1)) F(10) end end
 local n=wait(function() return r16(2)==6 and r8(V+1)~=p or r16(2)==8 end,3000) ok(r16(2)==6 or r8(V+1)~=p,'turno del otro jugador') snap()
 for i=1,40 do if r16(2)==6 then tap('A'..(r8(V+1)+1)) F(10) end end
 ok(wait(function() return r16(2)==8 end,3000),'pantalla de continue') F(120) snap() tap('C1') F(10) tap('S2') F(60)
 ok(toplay(),'continua') ok(r8(V+1)==1 and st()==0x01,'sigue P2, que pulso su START') ok(lives(1)==3,'3 vidas') F(100) snap()
 tap('C1') F(10) tap('S1') ok(wait(function() return st()==0x11 end,400),'P1 entra a mitad') F(60) snap()
end
function T.uno()
 start(false) toplay() F(100) ok(st()==0x10 and r8(V+6)==0,'partida de uno') snap() tap('C1') F(10) tap('S2') ok(wait(function() return st()==0x11 end,400),'P2 entra a mitad') F(200) snap()
 w16(0x9c,1) ok(wait(function() return r16(6)==6 end,1500),'tiempo agotado') F(5) pf('      vidas %d %d',lives(0),lives(1)) ok(lives(0)==2 and lives(1)==2,'los dos pierden una vida')
 toplay() ok(wait(function() return st()==0x11 end,400),'siguen los dos')
end
function main() T[os.getenv('T')]() end
