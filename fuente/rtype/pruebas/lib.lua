-- banco de pruebas: el guion define function main() (corrutina; F() cede un fotograma)
local M=manager.machine
cpu=M.devices[':maincpu']; mem=cpu.spaces['program']; scr=M.screens[':screen']
function r8(a) return mem:read_u8(0x40000+a) end
function r16(a) return mem:read_u16(0x40000+a) end
function s16(a) local v=r16(a); if v>=0x8000 then v=v-0x10000 end return v end
function w8(a,v) mem:write_u8(0x40000+a,v) end
function w16(a,v) mem:write_u16(0x40000+a,v&0xffff) end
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

function wst(v,max) return wait(function() return r16(0)==v end,max) end
-- arranca partida: cp = punto de control (x de fase) opcional
function start(two,cp,lives)
  wait(function() local m=r16(0); return m==0xa8b or m==0x7da or m==0x85a or m==0x94a end,3000)
  F(10) tap('C1') F(10) if two then tap('C2') F(10) end
  wait(function() local m=r16(0); return m==0xde0 or m==0xe2a end,3000) F(5)
  hold(two and 'S2' or 'S1',true)
  wait(function() return r16(0)==0xf03 or r16(0)==0xe65 end,300) hold('S1',false) hold('S2',false)
  if cp then CPH=cp hooks[#hooks+1]=function() if CPH then local m=r16(0) if m==0xf03 or m==0xfa1 or m==0xfb0 then w16(0x2f38,CPH) w16(0x2f40,CPH) w8(0x2f44,1) w8(0x2f45,1) end end end end
  wait(function() if r16(0)==0x10fa then CPH=nil return true end end,3000)
end
RND=12345
function rnd(n) RND=(RND*1103515245+12345)&0x7fffffff return (RND>>8)%n end
