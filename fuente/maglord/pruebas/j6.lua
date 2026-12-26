function main() start(2) PROT={true,true} w8(0xc05,14) w32(0xc24,0) w8(0xc04,0) F(60) wait(function() return r8(0xc04)==1 end,2500) 
 W={} local lp=0
 tt=mem:install_write_tap(0x104000,0x104001,'y',function(o,d,m) local p=cpu.state['CURPC'].value W[p]=(W[p] or 0)+1 end)
 local t=0 while r8(0x3826)==0 and t<6000 do t=t+1 for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 and r8(a+0x32)<0xf0 and r8(a+0x31)==0 then w8(a+0x32,0xf0) end end
  if t%8==0 then local k=rnd(10) hold('R2',k<5) hold('L2',k>7) hold('U2',rnd(5)==0) hold('A2',t%16==0) hold('B2',rnd(3)==0) end F() end rel()
 W={} for i=1,14 do F(30) local s='' for p,n in pairs(W) do s=s..string.format('%x:%d ',p,n) end W={} pf('%d c04=%x P(%x,%x) S(%x,%x) 3826=%x cbc=%x c1e=%x c12=%x  %s',i,r8(0xc04),r16(0x4000),r16(0x4002),r16(0x4080),r16(0x4082),r8(0x3826),r8(0xcbc),r8(0xc1e),r16(0xc12),s) if i%2==0 then snap() end end
end
