function st(s) pf('%-26s fr%d c04=%x c05=%x 3820=%x SIM=%x G2=%x P%d 28=%x/%x hp%x/%x vidas %x/%x puntos %x/%x mod %x/%x',s or '',frame,r8(0xc04),r8(0xc05),r8(0x3820),r8(0x3d00),r8(0x3d01),r8(0x3d04),r8(0x4028),r8(0x40a8),r8(0x3b07),r8(0x3c07),r8(0x3b00),r8(0x3c00),r32(0xca0),r32(0xca4),mem:read_u8(0x10fdb6),mem:read_u8(0x10fdb7)) end
function mata(p) local h=p==1 and 0x3b07 or 0x3c07 -- muerte de verdad: baja a 1 y le toca un enemigo... o caida forzada
  local o=(r8(0x3d00)==0 or r8(0x3d04)==p) and 0x4000 or 0x4080 w8(h,1) w8(h+2,0) w16(o,0x1000) end
function main()
 start(2) F(60) st('dos'); w32(0xca0,0x1230) w32(0xca4,0x4560)
 w8(0x3b00,0) mata(1) F(20) st('P1 sin vidas cae'); snap() F(120) st('P1 fuera') snap() F(60) snap()
 hold('R2',true) F(60) hold('R2',false) st('P2 anda') snap()
 tap('CO1') F(20) tap('S1') F(40) st('P1 vuelve') snap()
 w8(0x3c00,0) mata(2) F(200) st('P2 fuera') snap()
 tap('CO1') F(20) tap('S2') F(40) st('P2 vuelve') snap()
 w8(0x3c00,1) w8(0x3b00,1) mata(2) F(5) mata(1) F(400) st('caen los dos, 1 vida') snap() wait(function() return r8(0xc04)==1 and r8(0x3d00)==1 end,1500) F(60) st('siguen') snap()
 w8(0x3c00,0) w8(0x3b00,1) mata(2) F(5) mata(1) wait(function() return r8(0xc04)==1 and r8(0x3b00)==0 end,1500) F(30) st('solo P1 tenia') snap()
 tap('CO1') F(20) tap('S2') F(60) st('P2 vuelve') 
 w8(0x3c00,2) w8(0x3b00,0) mata(1) F(3) mata(2) F(300) wait(function() return r8(0xc04)==1 end,1500) F(60) st('solo P2 tenia') snap()
 tap('CO1') F(20) tap('S1') F(60) st('P1 vuelve') 
 w8(0x3c00,0) w8(0x3b00,0) mata(1) F(3) mata(2) wait(function() return r8(0xc04)==4 end,900) F(200) st('continuar') snap()
 tap('CO1') F(30) snap() tap('S2') F(100) wait(function() return r8(0xc04)==1 end,1500) F(60) st('sigue P2') snap()
 tap('CO1') F(20) tap('S1') F(60) st('P1 entra') snap()
 w8(0x3c00,0) w8(0x3b00,0) mata(2) F(3) mata(1) wait(function() return r8(0xc04)==4 end,900) F(100) tap('CO1') F(30) tap('S1') F(100) wait(function() return r8(0xc04)==1 end,1500) F(60) st('sigue P1') snap()
 tap('CO1') F(20) tap('S2') F(60) w32(0xca0,0x700000) w32(0xca4,0x800000) w8(0x3c00,0) w8(0x3b00,0) mata(2) F(3) mata(1) wait(function() return r8(0xc04)==4 end,900) F(60)
 for i=1,40 do F(60) if i%2==0 then st('fin') snap() end if i>12 then tap('A1') tap('A2') end if mem:read_u8(0x10fdaf)~=2 then break end end st('fin') F(300) st('') snap()
end
