-- recorre las fases a dos volando, cruza cada puerta con el jugador Q, mata lo que haya (tambien jefes) a nombre de Q
Q=tonumber(os.getenv('Q') or 2); NJ=tonumber(os.getenv('NJ') or 2); FS=tonumber(os.getenv('FASE') or 0); local MAX=tonumber(os.getenv('MAX') or 9000)
local function s16(v) return v>=0x8000 and v-0x10000 or v end
local function cam() return s16(r16(0x216)),s16(r16(0x20a)) end
local function O() return NJ==2 and obj(Q) or 0x4000 end
local L7=0 local TOCA={[0x2c4d2]=1,[0x32084]=1,[0x31fac]=1}
function est(s) local a,b=cam() pf('%-20s fr%d c05=%x c04=%x 3820=%x SIM%d P%d cam %d,%d P(%x,%x 28=%x hp%x/%x 70=%x) S(%x,%x 28=%x) 3826=%x cbc=%x c1e=%x',s,frame,r8(0xc05),r8(0xc04),r8(0x3820),r8(0x3d00),r8(0x3d04),a,b,r16(0x4000),r16(0x4002),r8(0x4028),r8(0x3b07),r8(0x3c07),r16(0x4070),r16(0x4080),r16(0x4082),r8(0x40a8),r8(0x3826),r8(0xcbc),r8(0xc1e)) end
VI={}
local function pon(o,y,x) w16(o,y) w16(o+2,x) w16(o+12,0) w16(o+14,0) end
function vuela(dx,dy) pon(0x4000,0x4000+dy,0x4000+dx) w8(0x3824,0) if NJ==2 and r8(0x3d00)==1 then pon(0x4080,0x4000+dy,0x4000+dx) w8(0x3d24,0) end end
KILL=true
function tick() -- 1 fotograma; mata enemigos a nombre de Q
 for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 then local r=r32(a+4) VI[r]=(VI[r] or 0)+1
   if KILL and frame%8==0 and r8(a+0x31)==0 and not TOCA[r] and not (r>=0x34b00 and r<0x35900) then w8(a+0x32,0xff) w8(a+0x31,Q==2 and NJ==2 and 0x81 or 1) end end end
 F() end
function main()
 start(NJ) PROT={true,NJ==2} hooks[#hooks+1]=function() w8(0x3b00,5) w8(0x3c00,5) w8(0x3b09,0xf0) w8(0x3c09,0xf0) end
 if FS>0 then w8(0xc05,FS-1) w8(0xc04,2) F(60) wait(function() return r8(0xc04)==1 end,2000) end F(60) est('inicio') snap()
 local t0=frame local prev=nil local dir,vd=1,-1 local lx,ly,still=0,0,0 local cool=0 local room=0 local c5=r8(0xc05) local done={}
 local mode='h' local cnt=0
 while frame-t0<MAX do
  if r8(0xc04)~=1 then est('sale del estado 1') snap() local f=frame if not wait(function() return r8(0xc04)==1 or mem:read_u8(0x10fdaf)~=2 end,16000) then est('NO VUELVE') break end if mem:read_u8(0x10fdaf)~=2 then est('FIN DE PARTIDA modo '..mem:read_u8(0x10fdaf)) break end F(90) est('vuelve') snap() done={} dir,vd=1,-1 still=0 mode='h' cool=60 end
  local hit=nil
  if cool>0 then cool=cool-1 else for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 and TOCA[r32(a+4)] then local cx,cy=cam() local k=string.format('%x:%d:%d',r8(0xc05),(cx+s16(r16(a+2))//128)//24,(cy+r16(a)//128)//24)
     local x=r16(a+2) local y=r16(a) if not done[k] and x>0x1000 and x<0x9000 and y>0x1800 and y<0x6800 then hit={a,k} break end end end end
  if hit then local a,k=hit[1],hit[2] done[k]=true est('toca '..string.format('%x',r32(a+4))..' '..k) snap()
    local U=Q==2 and NJ==2 and 'U2' or 'U1' local n=0 for i=1,40 do for off=0,1 do end pon(O(),r16(a)+0x400,r16(a+2)) if NJ==2 and r8(0x3d00)==1 and i<2 then pon(obj(3-Q),r16(a)+0x800,math.max(0x1000,r16(a+2)-0x3000)) end if i<30 then vy=1 end tick() if i>30 then break end end
    while n<160 and r8(0x3826)==0 and r8(0xc04)==1 do n=n+1 if n>30 then hold(U,n%12<8) end if n%40==0 then w16(O()+2,r16(a+2)) end tick() end hold(U,false)
    if r8(0x3826)==0 and r8(0xc04)==1 then est(' NO ENTRA') snap() else F(40) snap() est(' entrando') wait(function() return r8(0x3826)==0 or r8(0xc04)~=1 end,1500) F(4) est(' dentro') snap()
     if NJ==2 and r8(0xc04)==1 and r8(0x3d00)==1 then F(30) local d=math.abs(r16(0x4002)-r16(0x4082))+math.abs(r16(0x4000)-r16(0x4080)) if d>0x2000 then est(' FALLO separados') end end
     cool=40 still=0 dir,vd=1,-1 mode='h' cnt=0 end
    -- la puerta de vuelta queda anotada
    for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 and TOCA[r32(a+4)] then local cx,cy=cam() done[string.format('%x:%d:%d',r8(0xc05),(cx+s16(r16(a+2))//128)//24,(cy+r16(a)//128)//24)]=true end end
  else
   if mode=='h' then vuela(dir*0x2000,0) else vuela(0,vd*0x2000) end tick()
   local cx,cy=cam() if cx==lx and cy==ly then still=still+1 else still=0 lx,ly=cx,cy end
   if mode=='v' then cnt=cnt+1 if cnt>45 then mode='h' still=0 end end
   if still>25 then if mode=='h' then dir=-dir mode='v' cnt=0 else vd=-vd mode='h' end still=0 end
  end
  if r8(0xc05)~=c5 then c5=r8(0xc05) est('FASE') snap() end
 end est('fin') snap()
 local l={} for r,n in pairs(VI) do l[#l+1]=r end table.sort(l) local s='' for _,r in ipairs(l) do s=s..string.format('%x:%d ',r,VI[r]) end pf('%s',s)
end
