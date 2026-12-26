function main() start(1) F(200) hold('R1',true) F(100) rel() pf('solo SIM%d 3820=%x',r8(0x3d00),r8(0x3820)) snap() tap('CO1') F(20) tap('S2') F(30) pf('entra P2 SIM%d 3820=%x hp %x/%x vidas %x/%x puntos %x',r8(0x3d00),r8(0x3820),r8(0x3b07),r8(0x3c07),r8(0x3b00),r8(0x3c00),r32(0xca4)) snap() PROT={true,true} hold('R2',true) F(60) rel() F(10) snap()
 -- sin tocar nada 1500 fotogramas
 F(1500) pf('quietos: SIM%d P(%x,%x) S(%x,%x)',r8(0x3d00),r16(0x4000),r16(0x4002),r16(0x4080),r16(0x4082)) snap() end
