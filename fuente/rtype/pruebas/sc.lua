function main()
 dip('Invulnerability',0) start(true,0xfc0) local seen=false
 for i=1,12000 do
   for p=1,2 do if (i+p*5)%16==1 then local r=rnd(9) hold('U'..p,r==0 or r==1) hold('D'..p,r==2 or r==3) hold('L'..p,r==4) hold('R'..p,r==5) end
    hold('A'..p,(i+p)%6<3) hold('B'..p,(i+p*77)%300==0) end
   F() if r8(0x2fc1)~=0 then seen=true end
   if seen then N=(N or 0)+1 if N%45==0 then snap() end if N>45*16 then break end end
 end
 -- firma de los dos
 dip('Invulnerability',0x4000) w16(0x2f32,1) w16(0x2f3a,1) w8(0x2f37,0) w8(0x2f36,0x30) w8(0x2f3e,0x40) w8(0x2f06,0)
 for i=1,3000 do if r16(0)==0x10fa then w8(0x57,1) w8(0x3157,1) w16(0x370c,0) w16(0x370e,0) end F() if r16(0)==0x1660 then F(20) snap() for k=1,8 do tap(r8(0x2f20)==0 and 'A1' or 'A2',3) F(6) end if Z then break end Z=true end end
end
