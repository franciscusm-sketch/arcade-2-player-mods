function main()
  local two=os.getenv('TWO')~='0' local who=os.getenv('WHO') or '1'
  start(tonumber(os.getenv('STG') or '0'),two) F(80)
  if two then hooks[#hooks+1]=function() w8(0x3614,35) w8(0x3615,35) end else hooks[#hooks+1]=function() w8(0xc2c,0x30) end end
  if two and os.getenv('GAP') then hold('L2',true) hold('R1',true) F(tonumber(os.getenv('GAP'))) hold('L2',false) hold('R1',false) F(20) end
  local L={} for c in who:gmatch('.') do hold('R'..c,true) end
  T=mem:install_write_tap(0xa00f2,0xa00f3,'t',function(o,d,m) if (d&0xff)==0xff and #L<tonumber(os.getenv('N') or '260') then
    local cam=r16(0x2c)+r8(0x2e)*65536
    if two then L[#L+1]={s16(0x3600),s16(0x3602),cam,s16(0x3608),r16(0x3610),r16(0xb98)} else L[#L+1]={s16(0xbf0),0,cam,0,0,r16(0xb98)} end end end)
  F(tonumber(os.getenv('N') or '260')+40)
  local s='' for i=2,#L do if i%8==0 then s=s..string.format('%d:P1 %d(%d) P2 %d(%d) cam %d v%d st%d\n',i,(L[i][1])//64,(L[i][1]+L[i][3])//64,L[i][2]//64,(L[i][2]+L[i][3])//64,L[i][3]//64,L[i][4]//64,L[i][5]) end end print(s)
end
