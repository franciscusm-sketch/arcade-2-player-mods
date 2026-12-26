local V=0x3a00
function main()
 local seed=tonumber(os.getenv('SEED')) local N=tonumber(os.getenv('N')) RND=seed*7919
 local stg=tonumber(os.getenv('STG')) local sub=tonumber(os.getenv('SUB')) local inv=os.getenv('INV') local modo=os.getenv('MODO') or 'dos'
 F(540) tap('C1') F(10) tap('C1') F(20) tap('S2') if not wait(function() return r16(0)==8 end,300) then print('NO ARRANCA') return end
 local b={{t=0,m=0,u=0},{t=0,m=0,u=0}} local seen={} local list={} local out={0,0} local mo=0 local lost,tot=0,0 local lt,lv=r8(0x17),r8(0x16)
 local st0=0 local ev={} local maxs={} local ld=0 local still=0 local px=0 local join=0 local w1,w2,worst=0,0,0 local dead=0 local pl1,pl2
 local forced=false local warps=0 local lastfar=0
 for i=1,N do F(1)
  if EXC then break end
  local play=r16(0)==8 and r16(2)==2 and r16(6)==2
  if play and r16(0xa)==0 and r16(0xe)==0 and not forced then w8(0x9a,stg) w8(0x9b,sub) forced=true end
  if r16(0)==8 and i%300==0 then hold('C1',true) elseif i%300==8 then hold('C1',false) end
  hold('S1',(i%180)<4) hold('S2',(i%180)>=90 and (i%180)<94)
  for p=1,2 do local q=b[p]
   if q.t<=0 then q.t=8+rnd(30); q.m=rnd(10); q.u=rnd(6) end q.t=q.t-1
   local mv=q.m<7
   if modo=='quieto1' and p==1 then mv=false q.m=9 q.u=5 end
   if modo=='quieto2' and p==2 then mv=false q.m=9 q.u=5 end
   if modo=='opuestos' and p==1 then hold('R1',false) hold('L1',q.m<8) else hold('R'..p,mv) hold('L'..p,q.m==7) end
   hold('U'..p,q.u==0) hold('D'..p,q.u==1)
   hold('A'..p,(q.t%8)<4 and q.m%2==0) hold('B'..p,(q.t%16)<8 and q.m%3==0) end
  if play then
   if inv then w8(0x660,0x40) w8(V+0x84,0x40) w16(0x9c,0x130) end
   local k=string.format('%d.%d%s',r8(0x9a),r8(0x9b),r16(0xa)>=0xc and 'b' or '') if not seen[k] then seen[k]=true list[#list+1]=k if os.getenv('SN') then snap() end end
   if r8(V+2)==1 and r8(V+3)==1 and (r16(0xa)==2 or r16(0xa)==0xc) then
     local dt=(r8(0x17)-lt)&255 local dv=(r8(0x16)-lv)&255 if dv<8 then tot=tot+dv lost=lost+dv-dt w1=w1+dv w2=w2+dv-dt if w1>=60 then if w2>worst then worst=w2 end w1=0 w2=0 end end
     local cx,cy=s16(0x2c56),s16(0x2c5a)
     for q,o in ipairs{0x622,V+0x46} do local x=s16(o)-cx local y=s16(o+4)-cy if x<-4 or x>0x104 or y>0x100 or y<-8 then out[q]=out[q]+1 if out[q]>mo then mo=out[q] end else out[q]=0 end end
     local f=r8(V+13) if f==0 and lastfar>=58 then warps=warps+1 end lastfar=f
   end
   if r8(V+1)>1 or r8(V+2)>3 or r8(V+3)>3 or r8(V+7)~=0 then ev[#ev+1]='MAL@'..i end
   local d=r8(V+2)*16+r8(V+3) if d~=ld then if (d>>4)==2 or (d&15)==2 then dead=dead+1 end ld=d end
  end
  lt,lv=r8(0x17),r8(0x16)
  if os.getenv('SNI') and i%tonumber(os.getenv('SNI'))==0 then snap() end
 end
 pf('%d.%d s%d %s: %s| lento %.1f%% peor %d/60 fuera %d muertes %d reunio %d fin st%d/%d %s',stg,sub,seed,modo,table.concat(list,' '),lost*100/math.max(tot,1),worst,mo,dead,warps,r16(0),r16(2),table.concat(ev,' ',1,math.min(3,#ev)))
end
