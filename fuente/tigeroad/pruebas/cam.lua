function main() F(280) go(true) wait(function() return r8(V+2)==1 and r8(V+3)==1 end,600)
 hooks[#hooks+1]=function() for _,q in ipairs{{0x76c,20,0x40},{0xc6c,20,0x30}} do for i=0,q[2]-1 do w8(q[1]+i*q[3],0) end end end
 for c=1,2 do local mv,qu=(c==1) and 0x622 or V+0x46,(c==1) and V+0x46 or 0x622 F(40) local q0,m0=r16(qu),r16(mv) hold('R'..c,true) F(60) hold('R'..c,false) pf('mueve P%d: avanza %d px, el quieto %d px, camara %x',c,r16(mv)-m0,r16(qu)-q0,r16(0x2c56)) end end
