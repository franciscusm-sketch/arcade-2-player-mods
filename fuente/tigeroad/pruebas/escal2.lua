-- cada escalera de 0.1, subiendo y bajando, por P1 y P2, con el otro cerca, lejos o alejandose. Dice si se agarra, si llega y si despues anda
local V=0x3a00
local HK=os.getenv('HK')=='1'
function main()
 local stg,sub=tonumber(os.getenv('STG') or '0'),tonumber(os.getenv('SUB') or '1')
 F(540) tap('C1') F(10) tap('C1') F(20) tap(HK and 'S2' or 'S1') if not wait(function() return r16(0)==8 end,300) then print('NO ARRANCA') return end
 for i=1,900 do hold('A1',i%20<6) F(1) if r16(2)==2 and r16(6)==2 and r16(0xa)==0 then break end end hold('A1',false)
 w8(0x9a,stg) w8(0x9b,sub)
 hooks[#hooks+1]=function() if r16(0xa)~=2 then return end for _,q in ipairs{{0x76c,20,0x40},{0xc6c,20,0x30},{0x102c,22,0x30},{0x15cc,30,0x40},{0x1d4c,20,0x30},{0x236c,30,0x30}} do for i=0,q[2]-1 do w8(q[1]+i*q[3],0) end end w16(0x9c,0x400) end
 wait(function() return r16(0xa)==2 end,600) F(200)
 local function me(p) return (not HK or r8(V+1)==p-1) and 0x61c or V+0x40 end
 local function put(p,x,y) local m=me(p) w16(m+6,x) w16(m+0xa,y) w16(m+8,0) w16(m+0xc,0) w8(m,1) w8(m+2,2) w8(m+3,0) w16(m+4,0) w16(m+0x20,0) w8(m+0x25,1) w8(m+0x44,0x40) w8(m+0x57,0) w8(m+0x1e,2) w32(m+0x18,0xb1d2) end
 local ok,mal=0,0
 local esc={} for i=0,11 do local a=0x144c+i*0x20 if r8(a)~=0 and r8(a+0x1f)>0 then esc[#esc+1]={r16(a+6),r16(a+0xa),r8(a+0x1e),i} end end
 for _,e in ipairs(esc) do for p=1,HK and 2 or 1 do for _,c in ipairs(HK and {{0,0},{12,0},{-12,0},{-40,0},{40,0},{-90,0},{0,1},{0,2},{-60,1},{60,2}} or {{0,0}}) do
  local o=3-p local sube=not(e[3]>=2 and e[3]<=6) rel()
  local x,y=e[1],e[2] w16(0x2c56,math.max(x-0x80,0x1000)) w16(0x2c5a,math.max(0,math.min(y-0x50,0x120))) w16(V+28,y)
  put(p,x+4,y) if HK then put(o,x+c[1],y) w8(V+13,0) end F(3) put(p,x+4,y) if HK then put(o,x+c[1],y) end
  local k=(sube and 'U' or 'D')..p local ag=false local t=0
  if HK then if c[2]==1 then hold('L'..o,true) elseif c[2]==2 then hold('R'..o,true) end end
  hold(k,true) for i=1,60 do F(1) if r8(me(p)+3)==8 then ag=true break end end
  local s='' local bad=false
  if not ag then bad=true s='NO SE AGARRA' else
   while r8(me(p)+3)==8 and t<900 do F(1) t=t+1 end hold(k,false)
   local m=me(p) s=string.format('%d f, dx%d dy%d',t,r16(m+6)-x,r16(m+0xa)-y) F(30) m=me(p) local x1,y1=r16(m+6),r16(m+0xa)
   local d=0 for _,z in ipairs{'L','R'} do hold(z..p,true) F(25) hold(z..p,false) F(2) m=me(p) d=math.max(d,math.abs(r16(m+6)-x1)) end
   s=s..string.format(' | anda %d, y%x->%x, st%x/%x cam %x,%x otro %x,%x',d,y1,r16(me(p)+0xa),r8(me(p)+2),r8(me(p)+3),r16(0x2c56),r16(0x2c5a),HK and r16(me(o)+6) or 0,HK and r16(me(o)+0xa) or 0) if d<16 or t>=900 then bad=true end end
  if bad then mal=mal+1 else ok=ok+1 end
  if bad or os.getenv('VERB') then pf('%s esc%d x%x y%x dir%d P%d otro %d/%d: %s',bad and 'MAL' or 'ok ',e[4],x,y,e[3],p,c[1],c[2],s) if bad and mal<=8 then snap() end end
  rel() F(20)
 end end end
 pf('escaleras: bien %d, mal %d',ok,mal)
end
