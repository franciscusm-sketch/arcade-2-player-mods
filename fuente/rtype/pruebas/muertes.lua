-- dos robots con muertes de verdad, entrando y saliendo; busca bloqueos y naves perdidas
function main()
 RND=tonumber(os.getenv('SEED')) local cp=tonumber(os.getenv('CP')) start(true,cp>0 and cp or nil)
 local last,ls=-1,0 local cnt={} local resp=0 local lp1,lp2=0,0 local gone={0,0} local maxgone=0
 for i=1,40000 do
   for p=1,2 do if (i+p*5)%16==1 then local r=rnd(9) hold('U'..p,r==0 or r==1) hold('D'..p,r==2 or r==3) hold('L'..p,r==4) hold('R'..p,r==5) end
    hold('A'..p,(i+p)%6<3) hold('B'..p,(i+p*77)%300==0) end
   w8(0x2f06,9) local m=r16(0)
   if i%400==0 then hold('S1',rnd(2)==0) elseif i%400==6 then hold('S1',false) end
   if i%400==200 then hold('S2',rnd(2)==0) elseif i%400==206 then hold('S2',false) end
   F() cnt[m]=(cnt[m] or 0)+1
   if r16(0x2eb6)==last then ls=ls+1 if ls>120 then print('CONGELADO',i,m) snap() return end else ls=0 last=r16(0x2eb6) end
   for p=0,1 do local b=p*0x3100 local L=r16(p==0 and 0x2f32 or 0x2f3a) local s=r16(b+0x20) if m==0x10fa and L>0 and s~=0x2027 and r8(0x3700)==1 and r8(0x2fc1)==0 then gone[p+1]=gone[p+1]+1 if gone[p+1]>maxgone then maxgone=gone[p+1] end if gone[p+1]==700 then print('P'..(p+1)..' no vuelve',i,string.format('st %x flag %d dead %d tmr %d doom %d otro %x',s,r8(b+0x10),r8(0x3706+p),r16(0x3708+2*p),r8(0x3705),r16(0x20+(1-p)*0x3100))) end else gone[p+1]=0 end
     if s==0x2027 and m==0x10fa then local x,y=r16(b+0x24),r16(b+0x28) if x<0x150 or x>0x2a8 or y<0x90 or y>0x17c then print('FUERA',p+1,x,y) end end
     local q=(p==0) and lp1 or lp2 if L<q then resp=resp+1 end if p==0 then lp1=L else lp2=L end end
   if r8(0x3700)==0 and m==0xe2a then hold('S2',true) F(6) hold('S2',false) end
 end
 local s='' for m,c in pairs(cnt) do if c>400 then s=s..string.format('%x:%d ',m,c) end end
 print('FIN semilla',os.getenv('SEED'),'vidas perdidas',resp,'max ausente',maxgone,'pos',string.format('%x',r16(0x2f4b)),s)
end
