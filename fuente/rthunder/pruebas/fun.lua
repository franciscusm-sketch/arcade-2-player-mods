-- pruebas de funciones
dofile('work/lib.lua')
local ok,ko=0,0
local function chk(n,c,x) if c then ok=ok+1 pr('OK    %s %s',n,x or '') else ko=ko+1 pr('FALLO %s %s | %s',n,x or '',st()) snap('fallo_'..ko..'.png') end end
local function reposo(n) for i=1,n do if r(0x56ef)<20 then w(0x56ef,40) end if r(0x56f0)<20 then w(0x56f0,40) end w(0x5611,1) w(0x5612,0x20) wait(1) end end
local function coin() press(K.coin) wait(15) end
local T=os.getenv('T')
run(function()
 if T=='1' then -- uno empieza, P2 entra a mitad con 1 credito
  empieza(false,0) coin() wait(60) local c0=r(0x41a5) chk('hay creditos',c0>=1,'cred '..c0)
  while r(0x4410)~=0 do wait(1) end wait(30)
  local x=r16(0x440a) press(K.st2,6) wait(30)
  chk('P2 entra',r(0x56ea)==1 and r(0x48f0)==0,st()) chk('gasta 1 credito',r(0x41a5)==c0-1,string.format('%d->%d',c0,r(0x41a5)))
  chk('puntos P2 a 0',r(0x5458)==0 and r(0x5459)==0 and r(0x545a)==0) chk('hombres P2 = 2',r(0x54a0)==2) snap('f1a.png')
  chk('inmunidad',r(0x56f0)>100) 
  -- mando de cada uno
  w(0x56ef,60) reposo(60) local a=P(1).x+r16(0x5680)*16; local b=P(2).x+r16(0x5680)*16 pad(2,'r') for i=1,40 do w(0x56ef,2) wait(1) end pad(2,'') chk('P2 anda y P1 no',P(2).x+r16(0x5680)*16>b+200 and P(1).x+r16(0x5680)*16==a,st())
  reposo(20) local ba=r16(0x56ca) local bb=r16(0x56d3) press(K[2].f,4) reposo(30) chk('P2 dispara con sus balas',r16(0x56ca)==ba and r16(0x56d3)<bb,string.format('%x %x',r16(0x56ca),r16(0x56d3)))
  -- muerte de P2 : no afecta a P1
  w(0x56ef,200) w(0x56f0,0) w(0x48f7,0x60) local t0=frame() for i=1,400 do w(0x56ef,100) wait(1) if r(0x56ec)==2 then break end end
  chk('P2 muere y espera',r(0x56ec)==2,st()) snap('f1b.png') for i=1,200 do w(0x56ef,100) wait(1) if r(0x56ec)==1 then break end end chk('P2 vuelve con un hombre menos',r(0x56ec)==1 and r(0x54a0)==1 and r(0x48f0)==0,st())
  chk('vuelve junto a P1',P(2).x==P(1).x and P(2).l==P(1).l and P(2).y==P(1).y) chk('energia llena',r(0x56dc)==0x40 and r16(0x56d3)==0x50)
  -- P1 pierde todas: P2 sigue
  w(0x56c0,0) w(0x56ef,0) w(0x4417,0x60) for i=1,500 do w(0x56f0,100) wait(1) if r(0x56eb)==0 then break end end
  chk('P1 fuera, P2 sigue',r(0x56eb)==0 and r(0x5604)==8 and r(0x48f0)<0x80,st()) reposo(60) snap('f1c.png') chk('sigue jugando',r(0x5604)==8)
  coin() local c=r(0x41a5) press(K.st1,6) wait(20) chk('P1 vuelve con START1',r(0x56eb)==1 and r(0x4410)<0x80,st()) chk('credito',r(0x41a5)==c-1) snap('f1d.png')
  -- mueren los dos a la vez
  w(0x56ef,0) w(0x56f0,0) w(0x4417,0x60) w(0x48f7,0x60) local h1,h2=r(0x56c0),r(0x54a0) for i=1,900 do wait(1) if r(0x5604)~=8 then break end end chk('caen los dos: se repite tramo',r(0x5604)~=8,st())
  for i=1,900 do wait(1) if r(0x5604)==8 then break end end wait(10) chk('un hombre menos cada uno',r(0x56c0)==h1-1 and r(0x54a0)==h2-1,string.format('%d>%d %d>%d',h1,r(0x56c0),h2,r(0x54a0))) wait(100) chk('los dos en pie',r(0x4410)==0 and r(0x48f0)==0,st())
 elseif T=='2' then -- los dos pierden todo: game over, firma de los dos, continuar
  empieza(true,0) while r(0x4410)~=0 do wait(1) end w(0x56c0,0) w(0x54a0,0) w(0x5455,9) w(0x5459,0x80) w(0x5454,5) w(0x5458,6) w(0x4417,0x60) w(0x48f7,0x60)
  for i=1,1500 do wait(1) if r(0x5604)==0xa then break end end chk('GAME OVER',r(0x5604)==0xa,st()) wait(60) snap('f2a.png')
  for i=1,1500 do wait(1) if r(0x5606)==2 and r(0x542d)==1 then break end end wait(30) chk('firma P1',r(0x56de)==0 and r(0x542d)==1,string.format('NP %d',r(0x56de))) snap('f2b.png')
  -- P2 no puede firmar por P1
  local l=r(0x542c) press(K[2].r,3) wait(3) chk('P2 no mueve la firma de P1',r(0x542c)==l) press(K[1].r,3) wait(3) chk('P1 si',r(0x542c)~=l)
  for i=1,3 do press(K[1].f,3) wait(10) press(K[1].j,3) wait(10) end wait(260) 
  chk('firma P2',r(0x56de)==1 and r(0x542d)==1,string.format('NP %d',r(0x56de))) snap('f2c.png') l=r(0x542c) press(K[1].r,3) wait(3) chk('P1 no mueve la de P2',r(0x542c)==l) press(K[2].r,3) wait(3) chk('P2 si',r(0x542c)~=l)
  for i=1,3 do press(K[2].f,3) wait(10) press(K[2].j,3) wait(10) end wait(300) snap('f2d.png') pr('%s d8 %02x d9 %02x db %02x sub %02x',st(),r(0x56d8),r(0x56d9),r(0x56db),r(0x5606))
  for i=1,900 do wait(1) if r(0x5604)==0xa and r(0x5606)>=8 then break end end wait(60) snap('f2e.png') pr('%s sub %02x',st(),r(0x5606))
  local q=os.getenv('Q') coin() if q~='2solo' then coin() end wait(30) snap('f2f.png') pr('cont %s cred %d',st(),r(0x41a5)) press(q=='1' and K.st1 or K.st2,8) wait(60) pr('tras start %s cred %d',st(),r(0x41a5))
  for i=1,1500 do wait(1) if r(0x5602)==6 and r(0x5604)==8 then break end end wait(150)
  chk('continua '..q,(q=='1' and r(0x56ea)==0 and r(0x4410)==0) or (q=='2' and r(0x56ea)==1 and r(0x4410)==0 and r(0x48f0)==0) or (q=='2solo' and r(0x4410)==0xff and r(0x48f0)==0),st()) snap('f2g.png')
 end
 pr('--- %d OK, %d FALLO',ok,ko) quit() end)
