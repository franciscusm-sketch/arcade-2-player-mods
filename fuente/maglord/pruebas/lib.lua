M=manager.machine
cpu=M.devices[':maincpu']; mem=cpu.spaces['program']
B=0x100000
function r8(a) return mem:read_u8(B+a) end
function r16(a) return mem:read_u16(B+a) end
function r32(a) return mem:read_u32(B+a) end
function w8(a,v) mem:write_u8(B+a,v&0xff) end
function w16(a,v) mem:write_u16(B+a,v&0xffff) end
function w32(a,v) mem:write_u32(B+a,v) end
K={}
for pn,p in pairs(M.ioport.ports) do for n,f in pairs(p.fields) do
  local m={['P1 Up']='U1',['P1 Down']='D1',['P1 Left']='L1',['P1 Right']='R1',['P1 A']='A1',['P1 B']='B1',['P1 C']='C1',['P1 D']='D1b',
   ['P2 Up']='U2',['P2 Down']='D2',['P2 Left']='L2',['P2 Right']='R2',['P2 A']='A2',['P2 B']='B2',['P2 C']='C2',['P2 D']='D2b',
   ['1 Player Start']='S1',['2 Players Start']='S2',['Coin 1']='CO1',['Coin 2']='CO2',['P1 Start']='S1',['P2 Start']='S2',['P1 Button 1']='A1',['P1 Button 2']='B1',['P2 Button 1']='A2',['P2 Button 2']='B2'}
  if m[n] then K[m[n]]=f end end end
if os.getenv('DUMPK') then for pn,p in pairs(M.ioport.ports) do for n,f in pairs(p.fields) do print(pn,n,f.mask) end end end
function hold(k,on) K[k]:set_value(on and 1 or 0) end
function rel() for _,f in pairs(K) do f:set_value(0) end end
frame=0
function F(n) for i=1,(n or 1) do coroutine.yield() end end
function tap(k,n) hold(k,true);F(n or 5);hold(k,false);F(5) end
function snap() M.video:snapshot() end
function quit() io.stdout:flush() M:exit() ; coroutine.yield() end
function pf(...) print(string.format(...)) end
function wait(c,max) local n=0; while not c() and n<(max or 3000) do F();n=n+1 end return n<(max or 3000) end
hooks={}
RND=tonumber(os.getenv('SEED') or '1')*7919
function rnd(n) RND=(RND*1103515245+12345)&0x7fffffff return (RND>>8)%n end
-- excepciones del 68000: vectores 2..11 los lleva la BIOS; se vigila el PC fuera de zona
co=coroutine.create(function() F(2);main();quit() end)
sub=emu.add_machine_frame_notifier(function() frame=frame+1
  for _,h in ipairs(hooks) do h() end
  if coroutine.status(co)=='suspended' then local ok,e=coroutine.resume(co); if not ok then print('LUAERR',e);M:exit() end end end)
-- arranque comun: n jugadores
function start(n)
 wait(function() return mem:read_u8(0x10fdaf)==1 end,3000); F(30)
 tap('CO1'); F(20); if n==2 then tap('CO1'); F(20) end
 tap(n==2 and 'S2' or 'S1')
 wait(function() return mem:read_u8(0x10fdaf)==2 end,2000)
 -- salta el "como se juega"
 local k=0
 while r8(0xc04)~=1 and k<3000 do if r8(0xc04)==9 and k%16<6 then hold('A1',true) else hold('A1',false) end F() k=k+1 end
 hold('A1',false)
end
VR={}; local va,vm=0,0
function shadow()
 VT=mem:install_write_tap(0x3c0000,0x3c0005,'vr',function(o,d,m)
  if o==0x3c0000 then va=d elseif o==0x3c0004 then vm=d>=0x8000 and d-0x10000 or d else VR[va]=d; va=(va&0x8000)|((va+vm)&0x7fff) end end)
end

function obj(p) return (r8(0x3d00)==0 or r8(0x3d04)==p) and 0x4000 or 0x4080 end
function hp(p) return p==1 and 0x3b07 or 0x3c07 end
-- muerte de verdad: 1 de energia y un enemigo encima
function mata(p) local n=0 while r8(hp(p))~=0 and n<900 do w8(hp(p),1) w8(hp(p)+2,0) local o=obj(p) local k=0
  for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 and r8(a+0x26)>=0xc0 and k<6 then w16(a,r16(o)) w16(a+2,r16(o+2)) k=k+1 end end F() n=n+1 end if n>=900 then print('NO MUERE',p) end end

PROT={false,false}
hooks[#hooks+1]=function() for p=1,2 do if PROT[p] and r8(hp(p))>0 then w8(hp(p)+2,0xf0) if r8(hp(p))<2 then w8(hp(p),2) end end end end
