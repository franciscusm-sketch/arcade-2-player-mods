function main()
 local seed=tonumber(os.getenv('SEED') or '1')
 start(tonumber(os.getenv('ST') or '0')) RND=seed
 local out=io.open(os.getenv('OUT'),'wb') local n=0 local b={t=0}
 T=mem:install_write_tap(0xa00f2,0xa00f3,'t',function(o,d,m) if (d&0xff)==0xff and out then n=n+1
   out:write(mem:read_range(0xa0000,0xa33ff,8)) out:write(mem:read_range(0xc0000,0xc03ff,8))
   local f=r16(0xf4) if lf and f>lf and r16(0xf0)==4 then SEG=(SEG or 0)+1 RND=seed+SEG*77 b.t=0 end lf=f
   if os.getenv('INV') then w8(0xc2c,0x30) end
   if b.t<=0 then b.t=8+rnd(30); b.m=rnd(10); b.u=rnd(6) end b.t=b.t-1
   hold('R1',b.m<7) hold('L1',b.m==7) hold('U1',b.u==0) hold('D1',b.u==1)
   hold('A1',(b.t%8)<4 and b.m%2==0) hold('B1',(b.t%16)<8 and b.m%3==0) end end)
 F(tonumber(os.getenv('N') or '6000')) out:close() out=nil
end
