-- P1 (original) contra P2 a solas (hack): misma partida, mismas entradas
function main()
 local two=os.getenv('TWO')=='1' local seed=tonumber(os.getenv('SEED'))
 if two then hooks[#hooks+1]=function() if r16(0xf0)~=4 and r8(0x3f00)==1 then w16(0x3f01,0x100) w8(0xa47,0) end end end
 start(tonumber(os.getenv('ST')),two) RND=seed
 local q=two and '2' or '1' local P=two and 0x490 or 0
 local out=io.open(os.getenv('OUT'),'wb') local b={t=0} local lf
 T=mem:install_write_tap(0xa00f2,0xa00f3,'t',function(o,d,m) if (d&0xff)==0xff and out then
   local a=0xbe0 if two and r8(0x361a)~=1 then a=0x3490 end

   out:write(mem:read_range(0xa0000,0xa00ff,8)) out:write(mem:read_range(0xa0000+a,0xa0000+a+0x5f,8))
   out:write(mem:read_range(0xa0cc0,0xa2cbf,8)) out:write(mem:read_range(two and 0xa0a54 or 0xa0a44,(two and 0xa0a54 or 0xa0a44)+0xf,8))
   NV=(NV or 0)+1 if os.getenv('VR') and NV==tonumber(os.getenv('VR')) then local v=io.open(os.getenv('OUT')..'.vr','wb') v:write(mem:read_range(0xd0000,0xd3fff,8)) v:write(mem:read_range(0xd8000,0xdbfff,8)) v:close() end
   local f=r16(0xf4) if lf and f>lf and r16(0xf0)==4 then SEG=(SEG or 0)+1 RND=seed+SEG*77 b.t=0 end lf=f
   if not GO0 and f<=0xffd0 and f>0x8000 then GO0=true RND=seed b.t=0 end
   if GO0 then if b.t<=0 then b.t=8+rnd(30); b.m=rnd(10); b.u=rnd(6) end b.t=b.t-1
   hold('R'..q,b.m<7) hold('L'..q,b.m==7) hold('U'..q,b.u==0) hold('D'..q,b.u==1)
   hold('A'..q,(b.t%8)<4 and b.m%2==0) hold('B'..q,(b.t%16)<8 and b.m%3==0) end end end)
 F(tonumber(os.getenv('N'))) out:close() out=nil
end
