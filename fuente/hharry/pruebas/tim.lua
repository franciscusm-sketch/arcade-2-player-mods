function main() start(0,true) F(60) if os.getenv('L') then w8(0xa47,1) w8(0xa57,2) end w8(0xfe,0) w8(0xfd,2) F(200) snap() print(r8(0x3618),r8(0x3619)) for i=1,12 do F(60) snap() end
 wait(function() return r16(0xf0)==4 end) F(60) snap() print('T',r8(0xa47),r8(0xa57),r8(0x3618),r8(0x3619),r8(0xfe)) end
