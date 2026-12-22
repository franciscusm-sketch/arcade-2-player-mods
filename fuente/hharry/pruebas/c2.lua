function main()
  wait(function() return r16(0xf0)==6 end) F(30) tap('C1') F(10) tap('C1') F(60) snap() tap('S2') 
  for i=1,24 do F(35) if i%3==0 then snap() end if r16(0xf0)==4 then print('juego',i) break end end
  F(200) local function clr() w16(0xbe0,0x1dc1) w16(0x3400,0x1dc1) w16(0x3490,0x1dc1) w8(0x362d,1) end clr() for i=1,15 do F(45) snap() end
  wait(function() return r16(0xf0)==4 end) F(100) snap() print('stage',string.format('%x',r16(0x996)),r8(0xa45),r8(0xa55))
end
