function main()
 local seed=tonumber(os.getenv('SEED')) local N=tonumber(os.getenv('N')) RND=seed*7919
 local stg=tonumber(os.getenv('STG') or '0') local sub=tonumber(os.getenv('SUB') or '0')
 local out=io.open(os.getenv('OUT'),'wb') local n=0 local b={t=0,m=0,u=0} local lastk=-1 fin=false
 T=mem:install_write_tap(0xffc016,0xffc017,'t',function(o,d,m) if fin or (m&0xff)==0 then return end n=n+1
   if n>200 then
    local s=mem:read_range(0xffc000,0xfff9ff,8) local v=mem:read_range(0xfe0800,0xfe0cff,8) local tx=mem:read_range(0xfec000,0xfec7ff,8)
    out:write(s) out:write(v) out:write(tx) end
   hold('C1',(r16(0)==4 and (n%350<8)) or (r16(0)==8 and r16(2)==8 and n%60<8))
   if n>380 and r16(0)==4 then hold('S1',n%40<4) else hold('S1',r16(0)==8 and r16(2)==8 and n%40<4)  end
   if stg+sub>0 and r16(0)==8 and r16(2)==2 and r16(6)==2 and r16(0xa)==0 and r16(0xe)==0 then w8(0x9a,stg) w8(0x9b,sub) end
   if n>400 then
    if b.t<=0 then b.t=8+rnd(30); b.m=rnd(10); b.u=rnd(6) end b.t=b.t-1
    hold('R1',b.m<7) hold('L1',b.m==7) hold('U1',b.u==0) hold('D1',b.u==1)
    hold('A1',(b.t%8)<4 and b.m%2==0) hold('B1',(b.t%16)<8 and b.m%3==0) end
   if n>=N then fin=true end end)
 while not fin do F(1) end out:close()
end
