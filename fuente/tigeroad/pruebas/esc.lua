V=0x3a00
function main() -- capturas a intervalos de una fase concreta
 local seed=tonumber(os.getenv('SEED') or '1') RND=seed*7919 local stg=tonumber(os.getenv('STG')) local sub=tonumber(os.getenv('SUB'))
 F(540) tap('C1') F(10) tap('C1') F(20) tap('S2') if not wait(function() return r16(0)==8 end,300) then print('NO ARRANCA') return end
 for i=1,900 do hold('A1',i%20<6) F(1) if r16(2)==2 and r16(6)==2 and r16(0xa)==0 then break end end hold('A1',false)
 w8(0x9a,stg) w8(0x9b,sub) if os.getenv('AF') then w8(0xaf,1) end
 local every=tonumber(os.getenv('EV') or '60')
 for i=1,tonumber(os.getenv('N') or '720') do F(1) if i>140 then
   local a=i%200 hold('R1',a<150) hold('R2',a<140) hold('B1',a%50<4) hold('B2',a%60<4) hold('A1',a%16<4) hold('A2',a%18<4) end
   if r16(6)==2 then w8(0x660,0x40) w8(V+0x84,0x40) end
   if i%every==0 then snap() end end
end
