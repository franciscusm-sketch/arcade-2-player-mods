-- P2 solo en el hack contra P1 en el original, mismas entradas
dofile('work/lib.lua')
local HACK=os.getenv('HACK')=='1'; local PL=HACK and 2 or 1; local BASE=HACK and 0x48e0 or 0x4400
local seed=tonumber(os.getenv('SEED') or '1'); local N=tonumber(os.getenv('N') or '4000'); local LV=os.getenv('LV')
local out=io.open(os.getenv('OUT'),'w'); local rs=seed*7919+13
local function rnd(n) rs=(rs*1103515245+12345)%2147483648; return (rs//65536)%n end
local pads={"r","r","r","r","r","rj","rj","rf","f","rf","r","df","l","lf","u","uj","r","r","u","d"}
local n=0; vinit()
local function b(a,z) local s='' for i=a,z do s=s..string.format('%02x',r(i)) end return s end
tap=m1:install_write_tap(0x5606,0x5606,'t',function(o,d) if d==0xff and r(0x5602)==6 then n=n+1
 if r(0x5604)==8 and not SY then SY=true; w(0x560e,0) w(0x560f,1) end if n==1 then cpu1.clock_scale=2 cpu2.clock_scale=2 end
 local en={} for a=0x4420,0x48c0,32 do if r(a+16)<(os.getenv('TODO') and 0xff or 0x80) then en[#en+1]=string.format('%02x%02x%02x%02x%04x%04x:%02x%02x%02x',r(a+16),r(a+17),r(a+19),r(a+22),r16(a+10),r16(a+12),r(a+28),r(a+29),r(a+30)) end end table.sort(en)
 local bu={} for a=0x4900,0x4bf0,16 do if r(a)<0x80 then bu[#bu+1]=string.format('%02x%02x%04x%04x',r(a),r(a+1),r16(a+10),r16(a+12)) end end table.sort(bu)
 local pt=HACK and b(0x5458,0x545a) or b(0x5454,0x5456)
 local e=HACK and 0x56dc or 0x56c1; local ca=HACK and 0x56d3 or 0x56ca
 out:write(string.format('J %s %s %s %s 4=%s 13=%s | cam %04x %04x | E %s | B %s | pts %s en %02x bal %04x %04x arma %02x | t %04x area %d/%d hom %02x\n',b(BASE+4,BASE+15),b(BASE+16,BASE+18),b(BASE+21,BASE+23),b(BASE+25,BASE+27),b(BASE+28,BASE+28),b(BASE+29,BASE+29),r16(0x5680),r16(0x5682),table.concat(en,' '),table.concat(bu,' '),pt,r(e),r16(ca),r16(ca+2),r(HACK and 0x56d7 or 0x56ce),r16(0x5611),r(0x56c2),r(0x56c4),r(HACK and 0x54a0 or 0x56c0)))
 if os.getenv('INF') then w(e,0x40) end
 if n%8==1 then vpad(PL,pads[rnd(#pads)+1]) end
end end)
run(function() wait(400); press(K.coin); wait(20) if HACK then press(K.coin) wait(20) else wait(29) end wait(40)
 press(HACK and K.st2 or K.st1); wait(90) if HACK then w(0x56eb,0) end
 elige(tonumber(LV or '0')) if HACK then w(0x56eb,0) end
 while n<N and frame()<N*2+4000 do wait(1); if r(0x5602)==5 then break end end
 out:close(); pr('vueltas %d',n); quit() end)
