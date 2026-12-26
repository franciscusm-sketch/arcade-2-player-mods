-- regresion a un jugador: vuelca un resumen de la RAM al empezar cada vuelta de logica (escritura de <06 = FF)
dofile('work/lib.lua')
local seed=tonumber(os.getenv('SEED') or '1'); local N=tonumber(os.getenv('N') or '6000')
local out=io.open(os.getenv('OUT'),'w')
local rs=seed*7919+13; local function rnd(n) rs=(rs*1103515245+12345)%2147483648; return (rs//65536)%n end
-- fuera de la comparacion: variables del hack, pilas, fila de sprites en construccion
local skip={}
local function sk(a,b) for i=a,b do skip[i]=true end end
sk(0x4180,0x41ff) sk(0x5607,0x5607) sk(0x560e,0x560f) sk(0x5000,0x533f) sk(0x5650,0x5655) sk(0x5662,0x566f) sk(0x5500,0x55ff) sk(0x56a0,0x56b4) sk(0x5619,0x5619) sk(0x5696,0x569f) sk(0x56b5,0x56bf) sk(0x56d3,0x56d7) sk(0x56dc,0x56df) sk(0x56ea,0x56ff) sk(0x5700,0x57ff) sk(0x54a0,0x54a0)
local regs={{0x4400,0x57ff}}
local FS=tonumber(os.getenv("FAST") or "0") ; local n=0; local pads={"r","r","r","r","r","rj","rj","rf","f","rf","r","df","l","lf","u","uj","r","r"}
local sec=''
tap=m1:install_write_tap(0x5606,0x5606,'t',function(o,d) if d==0xff and r(0x5602)==6 then n=n+1; if n==1 or frame()-(LF or 0)>20 then w(0x560e,0) w(0x560f,1) end LF=frame() if FS>0 and n==1 then cpu1.clock_scale=FS cpu2.clock_scale=FS end local h=0; if n%2==0 then
  local t={}; for _,g in ipairs(regs) do for a=g[1],g[2] do if not skip[a] then local v=r(a); if a>=0x4900 and a<0x4c00 and a%16==8 then v=0 end; h=(h*31+v)%4294967291 end end end end
  out:write(string.format('%d %08x P1 %02x x%04x y%04x cam %04x area %d/%d pts %02x%02x%02x en %02x\n',n,h,r(0x4411),r16(0x440a),r16(0x440c),r16(0x5680),r(0x56c2),r(0x56c4),r(0x5454),r(0x5455),r(0x5456),r(0x56c1)))
  if os.getenv('INF') then w(0x56c1,0x40) end
  if n%8==1 then vpad(1,pads[rnd(#pads)+1]) end
  if DUMP and n==DUMP then local f=io.open(os.getenv('OUT')..'.ram','wb'); for a=0x4000,0x5fff do f:write(string.char(r(a))) end for a=0x2000,0x3fff do f:write(string.char(r(a))) end f:close() end
 end end)
if os.getenv("SL") then dofile("work/slot.lua") end
DUMP=tonumber(os.getenv('DUMP') or '0')
run(function() vinit() wait(400); press(K.coin); wait(40); press(K.st1); wait(90); press(K.st1)
 while n<N and frame()<N*2+4000 do wait(1); if r(0x5602)==5 or r(0x5602)==2 then if frame()%200==0 then press(K.coin); wait(20); press(K.st1) end end if r(0x5602)==6 and r(0x5604)==2 and frame()%100==0 then press(K.st1) end end
 out:close(); pr('vueltas %d fot %d',n,frame()); quit() end)
