local function item(t,x,y) local a=nil for q=0x2c80,0xcc0,-0x40 do if r16(q)==0 then a=q break end end
  for i=0,0x3e,2 do w16(a+i,0) end w16(a,0x6d14) w8(a+2,1) w8(a+3,2) w16(a+0x18,t) w16(a+0x10,x) w16(a+0x12,y)
  local n=r16(0xc44) w16(a+4,n) w16(a+6,0xc40) w16(n+6,a) w16(0xc44,a) w8(0x3580+(a-0xcc0)//64,0) return a end
function main()
  start(tonumber(os.getenv('STG') or '0'),true) F(60)
  hooks[#hooks+1]=function() w8(0x3614,35) w8(0x3615,35) end
  hold('L1',true) F(8) hold('L1',false) hold('R2',true) F(30) hold('R2',false) F(5)
  for _,t in ipairs{1,2,3,4,5,7} do local who=(t%2==1) and 1 or 0
    if t==4 or t==7 then who=1 end
    local a=item(t,s16(0x3600+2*who),s16(0x3604+2*who)-0x800) local id=r16(a) 
    for k=1,3 do F(25) end snap()
    print('ITEM',t,'para P'..(who+1),string.format('P1 c08 %x P2 c08 %x  pal1 %x pal2 %x',r8(0x361a)==0 and r16(0xc08) or r16(0x3428),r8(0x361a)==1 and r16(0xc08) or r16(0x34b8),r8(0x234),r8(0x234+(r8(0x352e)&15))),'vidas',r8(0xa47),r8(0xa57))
    F(70) snap() end
  -- golpe con poder
  hold('A2',true) F(9) snap() hold('A2',false) F(30) hold('A1',true) F(9) snap() hold('A1',false)
end
