function main()
  local b=os.getenv('B') if b=='' then b=nil end local ph=os.getenv('PH') or 'intro'
  RND=7 if ph=='intro' then wait(function() return r16(0xf0)==6 end) F(30) STG=1536 tap('C1') F(10) tap('C1') F(40) tap('S2') else start(1536,true) end
  hooks[#hooks+1]=function() w8(0x3614,35) w8(0x3615,35) for i=0,60 do local o=0xc40+i*0x60 if r16(o)~=0 and s16(o+0x22)>1 and r16(0xf0)==4 then w16(o+0x22,1) end end end
  local t0=frame
  if ph=='intro' then F(60) if b then for i=1,6 do tap(b) F(20) end end wait(function() return r16(0xf0)==4 end,3000) print('RES intro',b,frame-t0) STG=nil return end
  bot(1,'R') bot(2,'R') wait(function() return r16(0xa48)==1 end,6000) bots={} for k in pairs(K) do hold(k,false) end
  t0=frame F(20) if b then for i=1,6 do tap(b) F(15) end end wait(function() return r16(0xf0)==4 end,3000) print('RES mapa',b,frame-t0)
end
