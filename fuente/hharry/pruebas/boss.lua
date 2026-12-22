-- jefe muerto de verdad: se le baja la vida y el propio juego llama a 061E
function main()
  RND=tonumber(os.getenv('SEED') or '7') local one=os.getenv('UNO') local md=os.getenv('MD') or 'bots'
  start(tonumber(os.getenv('STG')),not one) F(30)
  local called,done,adv=0,0,0
  hooks[#hooks+1]=function() if r16(0xf0)==4 and called==0 then if one then w8(0xc2c,0x30) else w8(0x3614,35) w8(0x3615,35) end
    if frame%2==0 then for a=0x3e0,0x3300,1 do end end
    for _,o in ipairs(OBJS or {}) do if r16(o)~=0 and s16(o+0x22)>1 then w16(o+0x22,1) end end end end
  if OBJS==nil then OBJS={} for i=0,60 do OBJS[#OBJS+1]=0xc40+i*0x60 end end
  T=mem:install_read_tap(0x61e,0x61f,'t',function(o) if cpu.state.CURPC.value==0x61e and called==0 then called=frame print('MUERE',frame,'sta',string.format('%x',r16(0x3618))) end end)
  bot(1,'R') bot(2,os.getenv('D2') or 'R')
  local g0=r16(0x996)
  if not wait(function() return called>0 end,3500) then
    if one then print('BOSS nunca') return end
    print('FORZADO') wait(function() return r16(0x3618)==0x101 end,500)
    local c=r8(0x361a) w8(0x3648,0) w8(0x3649,0) w16(0xbe0,0x1dc1) w16(c==0 and 0x3490 or 0x3400,0x1dc1) w8(0x362d,1) called=frame end
  if os.getenv('KILL') then w8(0x3614,0) w8(0x3615,0) end
  local t0=frame local h1,h2={}, {}
  local function add(h,v) if h[#h]~=v then h[#h+1]=v end end
  for i=1,1500 do F() local c=r8(0x361a)
    local b1=(one or c==0) and 0xbe0 or 0x3400 local b2=c==1 and 0xbe0 or 0x3490
    add(h1,string.format('%x@%d',r16(b1),i)) if not one then add(h2,string.format('%x@%d',r16(b2),i)) end
    if i%60==0 then add(h1,string.format('[x%d y%d]',s16(b1+0x10)//64,s16(b1+0x12)//64)) if not one then add(h2,string.format('[x%d y%d]',s16(b2+0x10)//64,s16(b2+0x12)//64)) end if os.getenv('SN') and i<900 then snap() end end
    if r16(0xf0)~=4 or (r16(0x99c)&0x20)~=0 then print('FIN',i,string.format('f0 %x 99c %x',r16(0xf0),r16(0x99c))) break end end
  print('P1',table.concat(h1,' ')) print('P2',table.concat(h2,' '))
end
if os.getenv('XT') then hooks[#hooks+1]=function() if BT then BT=BT+1 if BT<40 then local c=r8(0x361a) local b=c==1 and 0xbe0 or 0x3490 print('XT',BT,string.format('%x x%d y%d vx%d vy%d',r16(b),s16(b+0x10),s16(b+0x12),s16(b+0x14),s16(b+0x16))) end elseif r8(0x362d)==1 and r16(0xf0)==4 then BT=0 end end end
