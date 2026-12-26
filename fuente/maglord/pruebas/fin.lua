function main() local NJ=tonumber(os.getenv('NJ') or 2) start(NJ) PROT={true,NJ==2} F(60)
 if os.getenv('SOLO2') then w8(0x3b00,0) PROT={false,true} mata(1) F(200) pf('SIM %d 3820=%x',r8(0x3d00),r8(0x3820)) end
 w8(0xc05,15) w8(0xc04,7) for i=1,200 do F(60) if i%5==0 then snap() end if mem:read_u8(0x10fdaf)~=2 then pf('acaba en %d',i) break end end F(300) snap() pf('modo %d c04=%x',mem:read_u8(0x10fdaf),r8(0xc04)) end
