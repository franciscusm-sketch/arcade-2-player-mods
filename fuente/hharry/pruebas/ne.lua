function main()
  start(0,true) F(60) w8(0xa45,0x99) w8(0xa46,0x01) w8(0xa55,0x99) w8(0xa56,0x03) w8(0xa47,1) w8(0xa57,1) snap()
  w16(0xbe0+0x28,r16(0xc08)|1) w8(0xc2c,0) F(150) w16(0xbe0+0x28,r16(0xc08)|1) 
  w8(0x3614,0) w8(0x3615,0) local b=r8(0x361a)==1 and 0xbe0 or 0x3490 w16(b+0x28,r16(b+0x28)|1)
  print('vidas',r8(0xa47),r8(0xa57),r8(0x3618),r8(0x3619))
  wait(function() return r16(0xf0)==6 end,1500) print('6 en',frame) F(60) snap()
  tap('R1') F(20) tap('A1') F(20) tap('A1',4) F(20) snap() for i=1,3 do tap('R2') F(10) end F(10) snap() 
  for i=1,9 do F(200) snap() tap('A1') F(5) tap('A2') print(i,string.format('%x %x %d%d',r16(0xf0),r16(0x99c),r8(0x3f01),r8(0x3f02))) end
end
