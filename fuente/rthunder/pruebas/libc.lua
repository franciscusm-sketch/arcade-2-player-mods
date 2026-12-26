-- biblioteca de pruebas Rolling Thunder
cpu1=manager.machine.devices[":cpu1"]; cpu2=manager.machine.devices[":cpu2"]
m1=cpu1.spaces["program"]; m2=cpu2.spaces["program"]
scr=manager.machine.screens[":screen"]
function r(a) return m1:read_u8(a) end
function w(a,v) m1:write_u8(a,v) end
function r16(a) return m1:read_u16(a) end
function s16(a) local v=r16(a); if v>=0x8000 then v=v-0x10000 end; return v end
F={}
for t,p in pairs(manager.machine.ioport.ports) do for n,f in pairs(p.fields) do F[t..'/'..n]=f end end
function key(n) for k,f in pairs(F) do if k:find(n,1,true) then return f end end error('no '..n) end
K={coin=key('Coin 1'),st1=key('1 Player Start'),st2=key('2 Players Start')}
for p=1,2 do local P='P'..p..' '; K[p]={u=key(P..'Up'),d=key(P..'Down'),l=key(P..'Left'),r=key(P..'Right'),f=key(P..'Button 1'),j=key(P..'Button 2')} end
function hold(k,v) k:set_value(v and 1 or 0) end
function pad(p,s) for c,k in pairs(K[p]) do hold(k, s:find(c,1,true)~=nil) end end
function wait(n) for i=1,n do coroutine.yield() end end
function press(k,n) hold(k,true); wait(n or 5); hold(k,false); wait(4) end
function frame() return scr:frame_number() end
function snap(n) scr:snapshot(n) end
function pr(...) print(string.format(...)); io.stdout:flush() end
function run(f) co=coroutine.create(f); emu.register_frame_done(function() if co and coroutine.status(co)~='dead' then local ok,e=coroutine.resume(co); if not ok then print('ERR',e); manager.machine:exit() end end end) end
function quit() manager.machine:exit(); wait(10) end
function start2(two,noskip)
 wait(400); press(K.coin); wait(20); if two then press(K.coin); wait(20) end wait(20)
 press(two and K.st2 or K.st1); wait(90); if not noskip then press(K.st1) end
 local n=0; while r(0x5604)~=8 do wait(1); n=n+1; if n>2500 then pr('NO ENTRA mode %02x/%02x/%02x',r(0x5602),r(0x5604),r(0x5606)); break end end
end
function P(p) local b=p==1 and 0x4400 or 0x48e0; return {t=r(b+16),st=r(b+17),x=s16(b+10),y=s16(b+12),nx=r(b+23),l=r(b+21)} end
function st() local a,b=P(1),P(2); return string.format('f%d m%02x/%02x two%d st%d,%d P1[%02x %02x x%04x y%04x] P2[%02x %02x x%04x y%04x] cam %04x en %02x/%02x hom %02x/%02x',frame(),r(0x5602),r(0x5604),r(0x56ea),r(0x56eb),r(0x56ec),a.t,a.st,a.x&0xffff,a.y&0xffff,b.t,b.st,b.x&0xffff,b.y&0xffff,r16(0x5680),r(0x56c1),r(0x56dc),r(0x56c0),r(0x54a0)) end
-- mando escrito por la prueba, sin pasar por el microcontrolador: vpad(p,'rjf...')
VB={[1]=0x4276,[2]=0x426a}; VO={j=0,f=2,u=4,d=6,r=8,l=10}; VCUR={'',''}; VPREV={'',''}; VAL={}
function vinit() for p=1,2 do for o=0,11 do VAL[VB[p]+o]=0 end end
 vt1=m1:install_read_tap(0x426a,0x4281,'vp',function(o,d) return VAL[o] or d end)
 vt2=m1:install_write_tap(0x5600,0x5600,'vf',function(o,d) if r(0x5602)==6 and cpu1.state['PC'].value<0x8200 then for p=1,2 do for c,of in pairs(VO) do local now=VCUR[p]:find(c,1,true) and 1 or 0; local was=VPREV[p]:find(c,1,true) and 1 or 0; VAL[VB[p]+of]=(now==1 and was==0) and 1 or 0; VAL[VB[p]+of+1]=now end VPREV[p]=VCUR[p] end end end) end
function vpad(p,s) VCUR[p]=s end

-- elegir area (0-9): START mantenido y derecha, como el juego
function elige(area)
 for i=1,200 do if r(0x5604)==2 and r(0x5606)>=1 then break end wait(1) end
 hold(K.st1,true) wait(12)
 w(0x56c4,area%5) w(0x56c5,(area%5)+1) w(0x56d1,(r(0x56d1)+area%5)&255)
 if os.getenv('CF') then w(0x56cf,1) end
 if area>=5 then w(0x56c2,1) w(0x56c3,2) end
 hold(K.st1,false) wait(5)
end
function empieza(two,area)
 wait(400) press(K.coin) wait(20) press(K.coin) wait(40)
 press(two and K.st2 or K.st1) wait(80) elige(area or 0)
 local n=0 while r(0x5604)~=8 do wait(1) n=n+1 if n>2500 then pr('NO ENTRA %02x/%02x/%02x',r(0x5602),r(0x5604),r(0x5606)) quit() end end
end

if os.getenv('F0') then local F0=tonumber(os.getenv('F0')) function wait(n) for i=1,n do local f=frame() if f>F0 and f<F0+600 then local ok,e=pcall(function()
 local h=io.open('/tmp/cr.txt','a') h:write(string.format('f%d pc1 %04x s%04x pc2 %04x s%04x sem %02x %02x dec %02x %02x en %02x %02x %02x %02x vis %02x %02x ba %02x %02x fu %02x %02x col %02x %02x q2 %02x %02x q1 %02x %02x %s| %s\n',f,cpu1.state['PC'].value,cpu1.state['S'].value,cpu2.state['PC'].value,cpu2.state['S'].value,r(0x5606),r(0x5607),r(0x5650),r(0x5651),r(0x5630),r(0x5631),r(0x5636),r(0x5637),r(0x5632),r(0x5633),r(0x5640),r(0x5641),r(0x5645),r(0x5646),r(0x56b3),r(0x56b4),r(0x5667),r(0x5668),r(0x566e),r(0x566f),(function() local t='' for a=0x4430,0x48f0,32 do if r(a)~=0xff then t=t..string.format('%x:%02x.%02x x%04x ',(a-0x4430)//32,r(a),r(a+1),r16(a-6)) end end return ' SL '..t end)(),st())) h:close() end) if not ok then print('ERR',e) end end coroutine.yield() end end end
