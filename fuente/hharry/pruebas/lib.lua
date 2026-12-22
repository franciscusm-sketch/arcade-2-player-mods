-- banco de pruebas: el guion define function main() (corrutina; F() cede un fotograma)
local M=manager.machine
cpu=M.devices[':maincpu']; mem=cpu.spaces['program']; scr=M.screens[':screen']
function r8(a) return mem:read_u8(0xa0000+a) end
function r16(a) return mem:read_u16(0xa0000+a) end
function s16(a) local v=r16(a); if v>=0x8000 then v=v-0x10000 end return v end
function w8(a,v) mem:write_u8(0xa0000+a,v) end
function w16(a,v) mem:write_u16(0xa0000+a,v&0xffff) end
local fld={}
for pn,p in pairs(M.ioport.ports) do for fn,f in pairs(p.fields) do fld[pn..'|'..fn]=f end end
if os.getenv('LISTF') then for k,v in pairs(fld) do print(k) end end
local names={L='Left',R='Right',U='Up',D='Down',A='Button 1',B='Button 2'}
K={}
for p=1,2 do for k,n in pairs(names) do for fn,f in pairs(M.ioport.ports[':IN0'].fields) do
  if fn:find('P'..p..' ',1,true)==1 and fn:find(n,1,true) then K[k..p]=f end end end end
for fn,f in pairs(M.ioport.ports[':IN1'].fields) do
  if fn:find('1 Player') then K.S1=f elseif fn:find('2 Player') then K.S2=f elseif fn=='Coin 1' then K.C1=f elseif fn=='Coin 2' then K.C2=f end end
function dip(name,v) for fn,f in pairs(M.ioport.ports[':DSW'].fields) do if fn==name then f.user_value=v end end end
function hold(k,on) K[k]:set_value(on and 1 or 0) end
frame=0
function F(n) for i=1,(n or 1) do coroutine.yield() end end
function tap(k,n) hold(k,true);F(n or 4);hold(k,false);F(2) end
function snap(name) M.video:snapshot() end
function quit() M:exit() ; coroutine.yield() end
hooks={}
co=coroutine.create(function() F(2);main();quit() end)
sub=emu.add_machine_frame_notifier(function() frame=frame+1
  for _,h in ipairs(hooks) do h() end
  if coroutine.status(co)=='suspended' then local ok,e=coroutine.resume(co); if not ok then print('LUAERR',e);M:exit() end end end)
function wait(c,max) local n=0; while not c() and n<(max or 3000) do F();n=n+1 end return n<(max or 3000) end
STG=nil
hooks[#hooks+1]=function() if STG and r16(0xf0)~=4 then w16(0xa48,STG) end end
function start(st,two)
  wait(function() return r16(0xf0)==6 end) F(30)
  STG=st
  tap('C1') F(10) if two then tap('C1') F(10) end
  F(30) tap(two and 'S2' or 'S1')
  F(20)
  wait(function() return r16(0xf0)==4 end,3000) F(2) STG=nil
end
RND=12345
function rnd(n) RND=(RND*1103515245+12345)&0x7fffffff return (RND>>8)%n end
-- robot: avanza, salta, golpea
bots={}
function bot(p,dir) bots[p]={d=dir or 'R',t=0} end
hooks[#hooks+1]=function() for p,b in pairs(bots) do
  if b.t<=0 then b.t=8+rnd(30); b.m=rnd(10); b.u=rnd(6) end b.t=b.t-1
  local mv= b.m<7 and b.d or (b.m==7 and (b.d=='R' and 'L' or 'R'))
  for _,k in ipairs{'L','R'} do hold(k..p,mv==k) end
  hold('U'..p,b.u==0) hold('D'..p,b.u==1)
  hold('A'..p,(b.t%8)<4 and b.m%2==0) hold('B'..p,(b.t%16)<8 and b.m%3==0)
 end end
function inv(p) hooks[#hooks+1]=function() w8(0xc2c,0x30) end end
