-- robots en las escaleras. T=lista (escaleras del tramo) | rob (robots, sin enemigos): busca a quien no se mueve aunque pulse de todo
local V=0x3a00
local HK=os.getenv('HK')=='1'
function main()
 local seed=tonumber(os.getenv('SEED') or '1') RND=seed*7919 local stg,sub=tonumber(os.getenv('STG')),tonumber(os.getenv('SUB')) local N=tonumber(os.getenv('N') or '6000')
 F(540) tap('C1') F(10) tap('C1') F(20) tap(HK and 'S2' or 'S1') if not wait(function() return r16(0)==8 end,300) then print('NO ARRANCA') return end
 for i=1,900 do hold('A1',i%20<6) F(1) if r16(2)==2 and r16(6)==2 and r16(0xa)==0 then break end end hold('A1',false)
 w8(0x9a,stg) w8(0x9b,sub) wait(function() return r16(0xa)==2 end,600) F(200)
 if HK then print('st',r8(V+2),r8(V+3)) end
 if os.getenv('T')=='lista' then for i=0,11 do local a=0x144c+i*0x20 pf('%d act%d x%x y%x dir%d largo%d',i,r8(a),r16(a+6),r16(a+0xa),r8(a+0x1e),r8(a+0x1f)) end return end
 hooks[#hooks+1]=function() for _,q in ipairs{{0x76c,20,0x40},{0xc6c,20,0x30},{0x102c,22,0x30},{0x15cc,30,0x40},{0x1d4c,20,0x30},{0x236c,30,0x30}} do for i=0,q[2]-1 do w8(q[1]+i*q[3],0) end end
   if r8(0x9c)<1 or r16(0x9c)<0x200 then w16(0x9c,0x400) end end
 local b={{t=0},{t=0}} local pos={{0,0,0,0},{0,0,0,0}} local sub0=r16(0x9a) local tre={0,0} local mal=0 local ab={} 
 for i=1,N do F(1) if EXC then break end
  if r16(0x9a)~=sub0 or r16(6)~=2 then pf('sale del tramo en %d',i) break end
  for p=1,HK and 2 or 1 do local q=b[p] if q.t<=0 then q.t=10+rnd(60) q.h=rnd(5) q.v=rnd(4) q.a=rnd(6)==0 end q.t=q.t-1
   hold('R'..p,q.h==0 or q.h==3) hold('L'..p,q.h==1) hold('U'..p,q.v<2) hold('D'..p,q.v==2) hold('B'..p,q.a and q.t%16<8)
   local me=(not HK or r8(V+1)==p-1) and 0x61c or V+0x40 local s=pos[p] local x,y=r16(me+6),r16(me+0xa)
   if r8(me+3)==8 and s[4]~=8 then tre[p]=tre[p]+1 end
   if x==s[1] and y==s[2] then s[3]=s[3]+1 else s[3]=0 end s[1]=x s[2]=y s[4]=r8(me+3)
   if s[3]==240 then mal=mal+1 pf('  ATASCO P%d f%d x%x y%x st%x/%x/%x/%x suelo%d dir%d cam %x,%x otro %x,%x st%x', p,i,x,y,r8(me),r8(me+2),r8(me+3),r8(me+4),r8(me+0x25),r8(me+0x1e),r16(0x2c56),r16(0x2c5a),HK and r16((me==0x61c and V+0x40 or 0x61c)+6) or 0,HK and r16((me==0x61c and V+0x40 or 0x61c)+0xa) or 0,HK and r8((me==0x61c and V+0x40 or 0x61c)+3) or 0) if mal<4 then snap() end end
   end
 end
 pf('%d.%d s%d: atascos %d, subidas %d/%d',stg,sub,seed,mal,tre[1],tre[2])
end
