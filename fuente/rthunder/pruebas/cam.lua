dofile('work/lib.lua'); local ko=0
local function im() w(0x56ef,2) w(0x56f0,2) w(0x5611,1) w(0x5612,0x30) w(0x56c1,0x40) w(0x56dc,0x40) end
local function wx(p) return P(p).x+r16(0x5680)*16 end
run(function() empieza(true,0) while r(0x4410)~=0 do im() wait(1) end
 for _,c in ipairs{{1,'r'},{2,'r'},{1,'l'},{2,'l'}} do
  local q=3-c[1]; local a0,b0=wx(c[1]),wx(q); local minx,maxx=9999,-9999; local s0=r16(0x5680); local dir,camb=0,0; local lc=s0
  pad(c[1],c[2]) for i=1,90 do im() wait(1) local x=P(q).x minx=math.min(minx,x) maxx=math.max(maxx,x) local k=r16(0x5680) local d=k>lc and 1 or k<lc and -1 or 0 if d~=0 then if dir~=0 and d~=dir then camb=camb+1 end dir=d end lc=k end pad(c[1],'') 
  pr('anda P%d %s: avance %d px, el quieto se mueve %d px (pantalla %d..%d), camara %d, cambios %d | %s',c[1],c[2],(wx(c[1])-a0)//16,(wx(q)-b0)//16,minx//16,maxx//16,r16(0x5680)-s0,camb,st())
  for i=1,20 do im() wait(1) end end
 -- bloqueo: P1 empuja y P2 quieto en el borde: reunion a los 0,6 s
 pad(1,'r') for i=1,400 do im() wait(1) end pad(1,'') pr('empuje largo: %s',st())
 -- los dos adelantados
 pad(1,'r') pad(2,'r') for i=1,6 do for j=1,20 do im() wait(1) end pr('%s',st()) end
 quit() end)
