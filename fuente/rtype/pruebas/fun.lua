SND={}
function ok(c,t) print((c and 'OK    ' or 'FALLO ')..t) end
SAFE=true hooks[#hooks+1]=function() if SAFE and r8(0x3700)==1 then for _,a in ipairs{0x370c,0x370e} do if r16(a)<9 then w16(a,9) end end end end
function kill(p) -- marca la caja como tocada, como hace un enemigo
  w16(p==1 and 0x370c or 0x370e,0)
  for i=1,20 do w16(p==1 and 0x370c or 0x370e,0) w8(p==1 and 0x57 or 0x3157,1) F() if st(p)~=0x2027 then return end end print('NO MUERE',p,r8(0x2fc6),r8(0x3711),r8(0x3710),pos()) end
function L(p) return r16(p==1 and 0x2f32 or 0x2f3a) end
function st(p) return r16(p==1 and 0x20 or 0x3120) end
function FL(p) return r8(p==1 and 0x10 or 0x3110) end
function pos() return r16(0x2f4b) end
SNDTAP=mem:install_write_tap(0x42020,0x4203f,'s',function(o,d,m) local v=(m&0xff)~=0 and d&0xff or d>>8 SND[#SND+1]=v end)
function had(v) for _,x in ipairs(SND) do if x==v then return true end end return false end
function noinm() end
function main()
 start(true) wait(function() return st(1)==0x2027 and st(2)==0x2027 end) F(200)
 ok(L(1)==3 and L(2)==3,'empiezan los dos con 3 vidas, creditos '..r8(0x2f06))
 local x1,y1=r16(0x24),r16(0x28) hold('U1',true) hold('D2',true) F(15) hold('U1',false) hold('D2',false)
 ok(r16(0x28)>y1 and r16(0x3128)<y1-0x20,'cada uno con su mando')
 F(30) local p0=pos() SND={} kill(1) F(3) ok(st(1)~=0x2027 and st(2)==0x2027,'cae P1, P2 sigue') snap()
 F(60) ok(L(1)==2 and L(2)==3,'una vida menos solo a P1') ok(not had(0),'la musica no se corta') snap()
 local ok1=wait(function() return st(1)==0x2027 end,400) ok(ok1,'P1 reaparece') ok(pos()>p0,'el avance no se para ni retrocede')
 ok(math.abs(r16(0x24)-r16(0x3124))<8 and math.abs(r16(0x28)-r16(0x3128))==0x20,'junto al companero') snap()
 ok(r16(0x370c)>100 and r16(0x370e)<10,'P1 inmune y P2 no') w8(0x57,1) F(3) ok(st(1)==0x2027,'inmunidad aguanta un golpe') 
 F(190) ok(r16(0x370c)<10,'la inmunidad acaba '..r16(0x370c)..' '..string.format('%x',st(1))) 
 SND={} kill(2) F(100) ok(L(2)==2 and not had(0),'cae P2: vida y musica') wait(function() return st(2)==0x2027 end,400) noinm() F(5)
 -- los dos casi a la vez
 p0=pos() SND={} kill(1) F(20) ok(had(0)==false,'cae el primero') kill(2) F(5) ok(had(0),'cae el segundo: se corta la musica') ok(r16(0x2eec)==0,'se para el avance')
 snap() wait(function() return r16(0)~=0x10fa end,600) local t=0 
 wait(function() return st(1)==0x2027 and st(2)==0x2027 and r16(0)==0x10fa end,1200) ok(L(1)==1 and L(2)==1,'los dos pierden una vida: '..L(1)..' '..L(2)) ok(pos()<p0,'se repite el tramo') F(60) snap()
 -- P1 agota
 F(80) SND={} kill(1) F(100) ok(L(1)==0 and FL(1)==0 and FL(2)==1,'P1 sin vidas, P2 sigue') ok(not had(0x22),'sin musica de GAME OVER') F(200) snap() F(64) snap()
 ok(r16(0)==0x10fa,'la partida sigue') 
 w8(0x2f34,0x55) w8(0x2f35,0x33) tap('C1') F(20) local c=r8(0x2f06) tap('S1') F(5) ok(L(1)==3 and r8(0x2f06)==c-1,'P1 vuelve con START y credito: '..r8(0x2f06)) ok(r16(0x2f34)==0,'puntos a 0') F(20) ok(st(1)==0x2027,'P1 vuela '..L(2)) snap()
 -- P2 agota y P1 cae: partida acabada
 w16(0x2f32,1) noinm() w8(0x2f06,0) F(5) kill(2) F(150) ok(L(2)==0 and st(1)==0x2027,'P2 sin vidas '..L(2)..' '..L(1)..string.format(' %x %x',st(1),r16(0))) noinm() w32=0
 w8(0x2f37,0) w8(0x2f36,0x20) w8(0x2f35,0) w8(0x2f3e,0x30) w8(0x2f3d,0)
 SND={} kill(1) F(30) ok(had(0x22),'musica de GAME OVER') snap()
 ok(wait(function() return r16(0)==0x1660 and r8(0x2f20)==0 end,2500),'firma P1') hold('A2',true) F(20) hold('A2',false) ok(r16(0x0c)==0,'P2 no escribe en la firma de P1') snap() for i=1,8 do tap('A1',3) F(6) end
 ok(wait(function() return r16(0)==0x1660 and r8(0x2f20)==1 end,3000),'firma P2') hold('A1',true) F(20) hold('A1',false) ok(r16(0x0c)==0,'P1 no escribe en la de P2') tap('U2',4) F(20) snap() for i=1,8 do tap('A2',3) F(6) end
 ok(wait(function() return r16(0)==0x132a or r16(0)==0x136e end,3000),'CONTINUE') snap() tap('C1') F(30) tap('C1') F(20)
 local cr=r8(0x2f06) tap('S2') ok(wait(function() return r16(0)==0x10fa end,900),'sigue la partida') F(30) ok(L(1)==0 and L(2)==3 and FL(1)==0 and r8(0x2f20)==0,'sigue P2 solo: '..L(1)..' '..L(2)..' cred '..cr..'>'..r8(0x2f06)) F(150) snap()
 tap('S1') F(30) ok(L(1)==3 and st(1)==0x2027,'entra P1 otra vez')F(10) snap()
 -- fin total
 w16(0x2f32,1) w16(0x2f3a,1) noinm() w8(0x2f06,0) F(5) kill(1) kill(2) ok(wait(function() return r16(0)==0x76c or r16(0)==0x7da end,9000),'sin creditos: al titulo') ok(r8(0x3700)==0,'modo a dos apagado')
 F(300) snap() wait(function() return r16(0)==0xa8b end,4000) F(300) snap() ok(st(2)~=0x2027,'P2 no sale en la demo')
 -- uno solo, y P2 entra a mitad
 start(false) wait(function() return st(1)==0x2027 end) F(100) ok(r8(0x3700)==0 and r8(0x3701)==0,'partida de uno limpia') snap() tap('C1') F(20) print('cred',r8(0x2f06)) tap('S2') print(r8(0x2f06),r8(0x3700),r8(0x2fc1),r8(0x2fc2),r8(0x3705),r8(0x10)) F(40) ok(st(2)==0x2027 and L(2)==3 and L(1)==3,'P2 entra a mitad') snap()
end
