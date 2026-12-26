-- banco repetible: mismas entradas por vuelta de logica; mide ciclos medios por vuelta
function main()
 local two=os.getenv('TWO')=='1' dip('Invulnerability',0) local cp=tonumber(os.getenv('CP') or '0')
 local tm=function() return manager.machine.time:as_double() end local t0,sum,n,over=nil,0,0,0 local go=false RND=777 local i=0
 T=mem:install_write_tap(0x42f18,0x42f19,'t',function(o,d,m) if (m&0xff)==0 then return end
  if (d&0xff)==1 then if r8(0x2f18)==0 then t0=tm()
    if r16(0)==0x10fa and go then i=i+1
     for p=1,two and 2 or 1 do if (i+p*5)%16==1 then local r=rnd(9) hold('U'..p,r==0 or r==1) hold('D'..p,r==2 or r==3) hold('L'..p,r==4) hold('R'..p,r==5) end
      hold('A'..p,(i+p)%6<3) hold('B'..p,(i+p*77)%300==0) end
     if i%800==1 then for k,b in ipairs(two and {0,0x3100} or {0}) do w8(b+0x3e,3) w8(b+0x33,2) w8(b+0x35,1) w8(b+0x3c,2*(1+(i//800+k)%3)) w8(b+0x36,3) end end end end
  elseif t0 then if go then local x=(tm()-t0)*5500 sum=sum+x n=n+1 if x>100 then over=over+1 end if n==400 then io.write(string.format('%x:%.0f/%.0f ',r16(0x2f4b),sum/n,over/4)) TS=(TS or 0)+sum TN=(TN or 0)+n TO=(TO or 0)+over sum=0 n=0 over=0 end end t0=nil end end)
 start(two,cp>0 and cp or nil) w16(0x2eb6,0x101) w8(0x2f28,5) w8(0x2f29,1) w8(0x2f2a,3) go=true
 F(tonumber(os.getenv('N') or '6000')) print(string.format('\nMEDIA %.1f%%  vueltas >100: %.1f%%',TS/TN,TO*100/TN))
end
