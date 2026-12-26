-- jefe de cada fase con golpes de verdad (la vida del jefe, casi a cero). ATACA: que jugador dispara; el otro, quieto al fondo
local J=tonumber(os.getenv('J')) local AT=tonumber(os.getenv('AT') or 2) local NJ=tonumber(os.getenv('NJ') or 2)
local function est(s) pf('%-14s fr%d c05=%x c04=%x 3820=%x SIM%d P%d cam %d,%d P(%x,%x 28=%x hp%x/%x 6e%x 70%x) S(%x,%x 28=%x) 3826=%x cbc=%x sc %x/%x',s,frame,r8(0xc05),r8(0xc04),r8(0x3820),r8(0x3d00),r8(0x3d04),r16(0x216),r16(0x20a),r16(0x4000),r16(0x4002),r8(0x4028),r8(0x3b07),r8(0x3c07),r16(0x406e),r16(0x4070),r16(0x4080),r16(0x4082),r8(0x40a8),r8(0x3826),r8(0xcbc),r32(0xca0),r32(0xca4)) end
function main()
 start(NJ) PROT={true,NJ==2} hooks[#hooks+1]=function() w8(0x3b00,5) w8(0x3c00,5) end
 w8(0xc05,J+8) w32(0xc24,0) w32(0x3b10,0) w32(0x3c10,0) w8(0xc04,0) F(60) wait(function() return r8(0xc04)==1 end,2500) F(30) est('jefe '..J) snap()
 local A=tostring(AT) local c0=r8(0xc05) local t=0 local lim=tonumber(os.getenv('MAX') or 9000) local form={0,5,6,7,10,11,15}
 while r8(0xc05)==c0 and t<lim and r8(0xc04)<4 or r8(0xc04)==9 do t=t+1
  for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 and r8(a+0x32)<0xf0 and r8(a+0x31)==0 then w8(a+0x32,0xf0) end end
  if t%600==0 and r8(0x3d00)==1 and r8(0x3823)==1 and r8(0x3d30)==1 then local f=form[1+(t//600)%7] w8(AT==1 and 0x3b05 or 0x3c05,f) if r8(0x3d04)==AT then w8(0x3823,3) else w8(0x3d30,3) end end
  if t%8==0 then local k=rnd(10) hold('R'..A,k<5) hold('L'..A,k>7) hold('U'..A,rnd(5)==0) hold('A'..A,t%16==0) hold('B'..A,rnd(3)==0) end
  if t%1500==0 then est('  t'..t) snap() end
  F() end rel() est('sale') snap() PROT={true,NJ==2}
 local f=frame if wait(function() return r8(0xc04)==1 and r8(0xc05)~=c0 end,6000) then F(60) est('fase nueva tras '..(frame-f)) else est('NO SIGUE') end snap() F(120) snap()
end
