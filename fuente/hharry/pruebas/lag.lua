local function s() return string.format('x %d,%d y %d,%d cam %x,%x stc %d st %d%d',s16(0x3600)//64,s16(0x3602)//64,s16(0x3604)//64,s16(0x3606)//64,r16(0x2c),r16(0x36),r16(0x3610),r8(0x3618),r8(0x3619)) end
function main()
  hooks[#hooks+1]=function() if r16(0xf0)==4 then w8(0x3614,35) w8(0x3615,35) end end
  local stg=tonumber(os.getenv('STG') or '0') start(stg,true) F(80)
  local d=os.getenv('DIR') or 'R1' hold(d,true) local j=d:sub(2,2)
  local lx=nil
  for i=1,tonumber(os.getenv('N') or '18') do for k=1,30 do if os.getenv('J') then hold('B'..j,k%30<8) hold('A'..j,k%10<4) end F(1) local q=d=='R1' and s16(0x3602) or s16(0x3600) if lx and math.abs(q-lx)>0x1000 then print('REUNE',frame,s()) snap() end lx=q end print(s()) if i%3==0 then snap() end end
end
