local M=manager.machine
cpu=M.devices[':maincpu']; mem=cpu.spaces['program']; scr=M.screens[':screen']
A5=0xffc000
function r8(a) return mem:read_u8(A5+a) end
function r16(a) return mem:read_u16(A5+a) end
function r32(a) return mem:read_u32(A5+a) end
function s16(a) local v=r16(a); if v>=0x8000 then v=v-0x10000 end return v end
function w8(a,v) mem:write_u8(A5+a,v&0xff) end
function w16(a,v) mem:write_u16(A5+a,v&0xffff) end
function w32(a,v) mem:write_u32(A5+a,v) end
local P=M.ioport.ports
local function FF(port,mask) for n,f in pairs(P[port].fields) do if f.mask==mask then return f end end error(port..mask) end
K={R1=FF(':P1_P2',1),L1=FF(':P1_P2',2),D1=FF(':P1_P2',4),U1=FF(':P1_P2',8),A1=FF(':P1_P2',16),B1=FF(':P1_P2',32),
 R2=FF(':P1_P2',0x100),L2=FF(':P1_P2',0x200),D2=FF(':P1_P2',0x400),U2=FF(':P1_P2',0x800),A2=FF(':P1_P2',0x1000),B2=FF(':P1_P2',0x2000),
 S1=FF(':SYSTEM',0x100),S2=FF(':SYSTEM',0x200),C1=FF(':SYSTEM',0x4000)}
function dip(mask,v) FF(':DSW',mask).user_value=v end
function hold(k,on) K[k]:set_value(on and 1 or 0) end
function rel() for _,f in pairs(K) do f:set_value(0) end end
frame=0
function F(n) for i=1,(n or 1) do coroutine.yield() end end
function tap(k,n) hold(k,true);F(n or 5);hold(k,false);F(5) end
function snap() M.video:snapshot() end
function quit() io.stdout:flush() M:exit() ; coroutine.yield() end
function pf(...) print(string.format(...)) end
hooks={}
co=coroutine.create(function() F(2);main();quit() end)
sub=emu.add_machine_frame_notifier(function() frame=frame+1
  for _,h in ipairs(hooks) do h() end
  if coroutine.status(co)=='suspended' then local ok,e=coroutine.resume(co); if not ok then print('LUAERR',e);M:exit() end end end)
function wait(c,max) local n=0; while not c() and n<(max or 3000) do F();n=n+1 end return n<(max or 3000) end
-- excepciones: vector de error -> $402
trapn=0
TR=mem:install_read_tap(0x400,0x403,'trap',function(o,d,m) if frame>30 and trapn<1 then trapn=trapn+1
  local sp=cpu.state['SP'].value local s='' for i=0,20 do s=s..string.format('%04x ',mem:read_u16(sp+i*2)) end
  print('!!! EXCEPCION fr '..frame..string.format(' sp %x ',sp)..s) EXC=true
  local S=cpu.state local r='' for i=0,7 do r=r..string.format('d%d=%x ',i,S['D'..i].value) end for i=0,6 do r=r..string.format('a%d=%x ',i,S['A'..i].value) end print(r)
  local a=S['A6'].value local z='' for i=0,47 do z=z..string.format('%02x',mem:read_u8(a+i))..(i%4==3 and ' ' or '') end print('(a6)='..z)
  local z='' for i=0,24 do local v=mem:read_u32(0xfffff0-0x60+i*4) end local u=S['USP'] and S['USP'].value if u then for i=0,11 do z=z..string.format('%04x ',mem:read_u16(u+i*2)) end print('usp '..z) end end end)
RND=tonumber(os.getenv('SEED') or '1')*7919
function rnd(n) RND=(RND*1103515245+12345)&0x7fffffff return (RND>>8)%n end
