-- robots con enemigos que usan las escaleras; busca a quien queda metido en el suelo
local V=0x3a00
local HK=os.getenv('HK')=='1'
local rom=manager.machine.devices[':maincpu'].spaces['program']
function solid(x,y) x=x&0xffff y=y&0xffff local a=rom:read_u32(0x13f92+((y&0xf00)>>2)+((x&0xf00)>>6)) local d=rom:read_u32(a+(((y&0xff)>>1)&0x7c)) return (d>>((x&0xff)>>3))&1==1 end
function main()
 local seed=tonumber(os.getenv('SEED') or '1') RND=seed*7919 local stg,sub=tonumber(os.getenv('STG') or '0'),tonumber(os.getenv('SUB') or '1') local N=tonumber(os.getenv('N') or '9000')
 F(540) tap('C1') F(10) tap('C1') F(20) tap(HK and 'S2' or 'S1') if not wait(function() return r16(0)==8 end,300) then print('NO ARRANCA') return end
 for i=1,900 do hold('A1',i%20<6) F(1) if r16(2)==2 and r16(6)==2 and r16(0xa)==0 then break end end hold('A1',false)
 w8(0x9a,stg) w8(0x9b,sub) wait(function() return r16(0xa)==2 end,600) F(150)
 local function me(p) return (not HK or r8(V+1)==p-1) and 0x61c or V+0x40 end
 local X,Y=0x1150,0x138 w16(0x2c56,X-0x80) w16(0x2c5a,Y-0x50) w16(V+28,Y) for p=1,HK and 2 or 1 do local m=me(p) w16(m+6,X+p*12) w16(m+0xa,Y) end F(5)
 local b={{t=0,u=0},{t=0,u=0}} local n={0,0} local ag={0,0} local mag=0 local hist={{},{}} local mal=0 local sub_=0 local pr={0,0}
 for i=1,N do F(1) if EXC then for p=1,HK and 2 or 1 do print('hist P'..p..' '..table.concat(hist[p],' ',math.max(1,#hist[p]-45))) end break end
  if r16(6)~=2 then pf('fuera del juego en %d',i) break end
  if r16(0x9a)~=stg*256+sub then pf('cambia de tramo en %d',i) break end
  for k in (os.getenv('QUITA') or ''):gmatch('%x+') do local t={['1d4c']={20,0x30},['c6c']={20,0x30},['76c']={20,0x40},['15cc']={30,0x40},['218c']={10,0x30},['102c']={22,0x30}} local z=t[k] for j=0,z[1]-1 do w8(tonumber(k,16)+j*z[2],0) end end
  w16(0x9c,0x400) w8(0x660,0x40) if HK then w8(V+0x84,0x40) end
  local esc={} for k=0,11 do local a=0x144c+k*0x20 if r8(a)~=0 and r8(a+0x1f)>0 then esc[#esc+1]={r16(a+6),r16(a+0xa),r8(a+0x1e)} end end
  for p=1,HK and 2 or 1 do local q=b[p] local m=me(p) local x,y=r16(m+6),r16(m+0xa)
   if q.t<=0 then q.t=10+rnd(50) q.h=rnd(5) q.v=rnd(6) q.a=rnd(5)==0 q.f=rnd(3)==0 if rnd(2)==0 and #esc>0 then q.e=esc[1+rnd(#esc)] end end q.t=q.t-1 q.u=q.u-1
   local st3=r8(m+3) local cerca=nil for _,e in ipairs(esc) do if math.abs(e[1]-x)<8 and math.abs(e[2]-y)<20 then cerca=e end end
   if cerca and q.u<=0 and rnd(3)==0 then q.u=60 q.k=(cerca[3]>=2 and cerca[3]<=6) and 'D' or 'U' end
   if st3==8 and q.u<=0 then q.u=40 q.k=rnd(8)==0 and (rnd(2)==0 and 'U' or 'D') or q.k or 'U' end
   local R,L=q.h==0 or q.h==3,q.h==1
   if q.e and math.abs(q.e[2]-y)<20 then R=q.e[1]>x+2 L=q.e[1]<x-2 end
   if q.u>0 then R=false L=false end
   hold('R'..p,R) hold('L'..p,L) hold('U'..p,q.u>0 and q.k=='U') hold('D'..p,(q.u>0 and q.k=='D') or (q.u<=0 and q.v==0)) hold('B'..p,q.u<=0 and q.a and q.t%16<8) hold('A'..p,q.f and q.t%14<5)
   if st3==8 and pr[p]~=8 then sub_=sub_+1 end pr[p]=st3
   if os.getenv('TR') and i%300==0 then pf('%d P%d %x,%x st%x/%x/%x cam %x esc%d',i,p,x,y,r8(m+2),st3,r8(m+4),r16(0x2c56),#esc) end
   local h=hist[p] h[#h+1]=string.format('%d:%x,%x/%x.%x.%x.%x e%x t%x%s',i,x,y,r8(m+2),st3,r8(m+4),r8(m+5),r8(m+0x44),r8(m+0x24),r8(m+0x25)==1 and 's' or '-') if #h>400 then table.remove(h,1) end
   if st3==0xa and r8(m+4)>=8 and r8(m+5)==0 then ag[p]=ag[p]+1 if ag[p]>mag then mag=ag[p] end else ag[p]=0 end
   -- hundido: andando o quieto, con suelo macizo 8 px por encima de los pies
   local o=rom:read_u32(0x2e32+r8(m+0x17)*8) local dy=(o&0xffff) if dy>=0x8000 then dy=dy-0x10000 end
   if r8(m)>0 and st3==0 and r8(m+2)==2 and solid(x,y+dy+9) then n[p]=n[p]+1 else n[p]=0 end
   if n[p]==20 then mal=mal+1 if mal<=4 then snap() local s='' for k=1,#h do local a=h[k]:match(':(.*)') local z=k>1 and h[k-1]:match(':(.*)') if a~=z then s=s..h[k]..' ' end end pf('HUNDIDO P%d f%d cam %x,%x otro %x,%x: %s',p,i,r16(0x2c56),r16(0x2c5a),HK and r16(me(3-p)+6) or 0,HK and r16(me(3-p)+0xa) or 0,s:sub(-1500)) end end
  end
 end
 pf('%d.%d s%d: hundidos %d, subidas %d, agarre mas largo %d',stg,sub,seed,mal,sub_,mag)
end
