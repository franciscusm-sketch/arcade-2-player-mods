-- dos robots invulnerables por todo el juego
function main()
 dip('Invulnerability',0) start(true) local ff=0
 T=mem:install_write_tap(0x42114,0x42133,'p',function() end)
 local lp=-1 local still=0 local s0=nil local ow={}
 local W=mem:install_write_tap(0x43b00,0x43dff,'w',function(o,d,m) ow[o]=cpu.state['CURPC'].value end)
 for i=1,150*600 do
   for p=1,2 do if (i+p*5)%16==1 then local r=rnd(9) hold('U'..p,r==0 or r==1) hold('D'..p,r==2 or r==3) hold('L'..p,r==4) hold('R'..p,r==5) end
    hold('A'..p,(i+p)%6<3) hold('B'..p,(i+p*77)%300==0) end
   F()
   if i%600==0 then local np=0 for k=0,15 do if r8(0x2114+2*k)~=0xff then np=np+1 end end
     io.write(string.format('%d:%x:%04x:%x p%d %d/%d s%x-%x | ',i//600,r8(0x2fcd),r16(0x2f4b),r16(0),np,r16(0x2f32),r16(0x2f3a),r16(0x20),r16(0x3120))) end
   if i%1500==0 then snap() end
   if r8(0x2fc1)~=0 and s0==0 then for q=1,1 do snap() end end s0=r8(0x2fc1)
   if r16(0)~=0x10fa then ff=ff+1 if ff%60==1 then snap() end end
   if ff>1500 then print('FIN') break end
 end
 for o,p in pairs(ow) do print(string.format('escribe %x pc %x',o,p)) end
end
