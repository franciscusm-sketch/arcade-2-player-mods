function main() local two=os.getenv('TWO')=='1' RND=tonumber(os.getenv('SEED') or '7')
  start(tonumber(os.getenv('STG')),two) bot(1) if two then bot(2) end
  local lf=r16(0xf4) local lost,tot,wl,wt,worst=0,0,0,0,0
  local t0,sum,n=0,0,0
  T4=mem:install_write_tap(0xa00f2,0xa00f3,'t2',function(o,d,m) local now=manager.machine.time:as_double()
   if (d&0xff)==0xff then t0=now elseif t0>0 then sum=sum+(now-t0)*55.0;n=n+1; t0=0 end end)
  for i=1,6000 do if two then w8(0x3614,30) w8(0x3615,30) else w8(0xc2c,0x30) end F(1)
    if r16(0xf0)==4 then local f=r16(0xf4) local d=(lf-f)&0xffff lf=f if d<=3 then tot=tot+1 wt=wt+1 if d==0 then lost=lost+1 wl=wl+1 end end
     if wt>=55 then if wl>worst then worst=wl end wl=0 wt=0 end end end
  print(string.format('CARGA fase %s two %s: carga media %.2f perdidos %.1f%% peor %d/55 obj',os.getenv('STG'),tostring(two),sum/n,lost*100/tot,worst))
end
