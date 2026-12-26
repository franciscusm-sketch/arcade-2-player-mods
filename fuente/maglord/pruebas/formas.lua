function main() start(2) PROT={true,true} F(60) hold('R2',true) F(40) rel() 
 for _,ix in ipairs{0,5,15,7,11,10,6} do w8(0x3b05,ix) w8(0x3c05,ix) w8(0x3823,3) w8(0x3d30,3) F(40) PROT={false,false} w8(0x3b09,0) w8(0x3c09,0) hold('A1',true) hold('A2',true) F(7) snap() rel() PROT={true,true} F(30) end end
