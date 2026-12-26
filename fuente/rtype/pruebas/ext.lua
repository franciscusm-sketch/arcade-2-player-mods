function ok(c,t) print((c and 'OK    ' or 'FALLO ')..t) end
function bots(i) for p=1,2 do if (i+p*5)%16==1 then local r=rnd(9) hold('U'..p,r==0 or r==1) hold('D'..p,r==2 or r==3) hold('L'..p,r==4) hold('R'..p,r==5) end hold('A'..p,(i+p)%6<3) hold('B'..p,(i+p*77)%300==0) end end
function main()
 local cab=os.getenv('CAB') if cab then dip('Cabinet',0x200) end
 dip('Invulnerability',0) start(true,0xfc0)
 for i=1,9000 do bots(i) F() if r16(0x2f4b)==0x148a and not KK and r8(0x2fc6)==0 then dip('Invulnerability',0x4000) for j=1,60 do w16(0x370e,0) w8(0x3157,1) F() if r16(0x3120)~=0x2027 then KK=true break end end dip('Invulnerability',0) end if KK then w16(0x370a,60) end if r8(0x2fc1)~=0 then break end end
 -- P2 cae justo cuando arranca el piloto automatico
 ok(r16(0x3120)~=0x2027,'P2 cae al acabar la fase') dip('Invulnerability',0)
 ok(wait(function() return r8(0x2fcd)==2 end,3000),'pasa a la fase 2 con uno') local t=0 ok(wait(function() return r16(0x3120)==0x2027 end,600),'P2 vuelve en la fase 2, vidas '..r16(0x2f3a)) snap()
 -- P1 fuera, P2 solo hasta el jefe
 dip('Invulnerability',0x4000) w16(0x2f32,1) for i=1,500 do w16(0x370c,0) w8(0x57,1) F() if r16(0x20)~=0x2027 then break end end dip('Invulnerability',0) F(200) ok(r16(0x2f32)==0,'P1 fuera')
 for i=1,14000 do bots(i) F() if r8(0x2fcd)==3 then break end end ok(r8(0x2fcd)==3,'P2 solo pasa la fase 2') F(300) snap()
 -- final de la segunda vuelta: 2FC2
 w16(0x2f32,3) w8(0x10,1) F(200) snap() ok(r16(0x20)==0x2027,'(P1 puesto a mano)') 
 w16(0x2f32,1) w16(0x2f3a,1) w8(0x2fc2,0xff) ok(wait(function() return r16(0)==0x1660 or r16(0)==0x132a or r16(0)==0x76c end,4000),string.format('fin de la segunda vuelta: %x %d %d',r16(0),r16(0x2f32),r16(0x2f3a))) snap()
end
