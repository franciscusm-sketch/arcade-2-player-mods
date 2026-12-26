dofile('work/lib.lua'); vinit()
run(function() empieza(true,tonumber(os.getenv('AREA') or 0)) local n=0
 for i=1,60 do w(0x56ef,60) w(0x56f0,60) wait(1) end
 local k=0 local last=-1
 for i=1,9000 do w(0x56ef,60) w(0x56f0,60) if i%16==1 then local p=(i//16)%7; vpad(1,(p<3 and 'r') or (p<5 and 'rj') or 'uj'); vpad(2,(p<3 and 'r') or (p<5 and 'rj') or 'uj') end wait(1)
  if r(0x54a0)<2 then w(0x54a0,2) end if r(0x56c0)<2 then w(0x56c0,2) end w(0x5611,1) w(0x5612,0x20)
  local c=r16(0x5680)//0x90; if c>last then last=c; k=k+1 snap(string.format('p%02d.png',k)) end end
 pr('fin %s',st()) quit() end)
