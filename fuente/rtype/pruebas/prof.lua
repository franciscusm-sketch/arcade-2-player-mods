function main()
 dip('Invulnerability',0) local two=os.getenv('TWO')=='1' local cp=tonumber(os.getenv('CP')) start(two,cp>0 and cp or nil)
 local T=tonumber(os.getenv('T0'))
 for i=1,T do
   for p=1,two and 2 or 1 do
    if (i+p*5)%16==1 then local r=rnd(9) hold('U'..p,r==0 or r==1) hold('D'..p,r==2 or r==3) hold('L'..p,r==4) hold('R'..p,r==5) end
    hold('A'..p,(i+p)%6<3) hold('B'..p,(i+p*77)%300==0) end
   if i==200 then for _,b in ipairs(two and {0,0x3100} or {0}) do w8(b+0x3e,3) w8(b+0x33,2) w8(b+0x35,1) w8(b+0x3c,2) w8(b+0x36,3) end end
   if i==T-60 then local d=manager.machine.debugger d:command('trace /tmp/tr.txt,maincpu,noloop,{tracelog "~%d\\n",totalcycles}') end
   F()
 end
 manager.machine.debugger:command('trace off,maincpu')
end
