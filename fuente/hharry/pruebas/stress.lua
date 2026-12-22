local N=tonumber(os.getenv('N') or '9000') local invm=tonumber(os.getenv('INVM') or '1')
function main()
  RND=tonumber(os.getenv('SEED') or '7')
  local stg=tonumber(os.getenv('STG') or '0') start(stg,true) bot(1) bot(2)
  local lf=r16(0xf4) local lost,tot,wl,wt=0,0,0,1 local worst=0
  local out={0,0} local maxout=0 local cam0,camt=0,0 local maxstill=0 local ev={} local seen={} local dead=0 local loads={}
  local lastst=0x101
  for i=1,N do
    if invm>0 and i%600<400*invm then w8(0x3614,30) w8(0x3615,30) end
    if i%200==0 then hold('C1',true) elseif i%200==5 then hold('C1',false) end
    if i%150==10 then hold('S1',true) elseif i%150==16 then hold('S1',false) end
    if i%150==60 then hold('S2',true) elseif i%150==66 then hold('S2',false) end
    F(1)
    local f0=r16(0xf0)
    if f0==4 and r8(0x360f)==1 then
      local f=r16(0xf4) local d=(lf-f)&0xffff lf=f
      if d<=3 then tot=tot+1 wt=wt+1 if d==0 then lost=lost+1 wl=wl+1 end end
      if wt>=55 then if wl>worst then worst=wl end wl=0 wt=0 end
      if r8(0xf2)==0 then
       for p=0,1 do if r8(0x3618+p)==1 then local x=s16(0x3600+p*2) local y=s16(0x3604+p*2)
         if x>0x2d00 or x<-0x2d00 or y>0x2300 or y<-0x2000 then out[p+1]=out[p+1]+1 if out[p+1]>maxout then maxout=out[p+1] end else out[p+1]=0 end end end
      end
      local s=r16(0x996) if not seen[s] then seen[s]=true loads[#loads+1]=string.format('%x@%d',s,i) end
      local st=r16(0x3618) if st~=lastst then lastst=st if st&0xff==2 or st>>8==2 then dead=dead+1 end end
      if r8(0x3618)>3 or r8(0x3619)>3 or r8(0x361a)>1 then print('ESTADO MALO',frame) end
    elseif f0==4 and r8(0xa6b)==1 then ev[#ev+1]='demo@'..i start(stg,true) elseif f0==4 and r8(0x360f)==0 and r8(0x3f00)==1 then ev[#ev+1]='MPG0@'..i end
    if r16(0)~=0 or r16(2)~=0 then ev[#ev+1]='RESET' break end
    if i%tonumber(os.getenv('SN') or '100000')==0 then snap() end
  end
  print(string.format('fase %x seed %s: perdidos %.1f%% peor seg %d/55 fuera max %d muertes %d tramos %s %s',stg,os.getenv('SEED') or '7',lost*100/tot,worst,maxout,dead,table.concat(loads,' '),table.concat(ev,' ',1,math.min(#ev,6))))
end
