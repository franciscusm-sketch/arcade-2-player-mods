-- un jugador: vuelca RAM y sprites al empezar cada vuelta de logica
function main()
 local seed=tonumber(os.getenv('SEED')) local two=os.getenv('TWO')=='1' local q=two and '2' or '1'
 if os.getenv('INV') then dip('Invulnerability',0) end
 dip('Lives',tonumber(os.getenv('LIV') or '3'))
 if two then SOLO=true end
 local cp=tonumber(os.getenv('CP') or '0')
 if two then hooks[#hooks+1]=function() local m=r16(0) if m~=0x10fa and r8(0x3700)==1 then w16(0x2f32,0) end end end
 local out=io.open(os.getenv('OUT'),'wb') local b={t=0} local go=false local c0
 T=mem:install_write_tap(0x42f18,0x42f19,'t',function(o,d,m) if (m&0xff)~=0 and (d&0xff)==1 and r8(0x2f18)==0 and out then
   if r16(0)==0x10fa and not go then go=true RND=seed c0=r16(0x2eb6) end
   if not go then return end
   out:write(string.pack('<I4',(r16(0x2eb6)-c0)&0xffff)) out:write(mem:read_range(0x40000,0x430ff,8)) out:write(mem:read_range(0xc0000,0xc03ff,8))
   if two then out:write(mem:read_range(0x43110,0x4361f,8)) out:write(mem:read_range(0x43640,0x436ff,8)) end
   if b.t<=0 then b.t=4+rnd(24); b.m=rnd(8); b.u=rnd(6);b.a=rnd(4) end b.t=b.t-1
   hold('R'..q,b.m<2) hold('L'..q,b.m==3 or b.m==4) hold('U'..q,b.u<2) hold('D'..q,b.u==2 or b.u==3)
   hold('A'..q,b.a<3 and (b.t%8)<4 or b.a==3) hold('B'..q,b.m==7 and b.t%8<4)
 end end)
 start(two,cp>0 and cp or nil)
 F(tonumber(os.getenv('N') or '6000')) out:close() out=nil
end
