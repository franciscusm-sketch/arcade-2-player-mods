-- lecciones de otros juegos: GAME OVER del ultimo, firma en los dos ordenes, jugadores quietos
function ok(c,t) print((c and 'OK    ' or 'FALLO ')..t) end
function txt(c) local s='' for i=0,16 do local v=mem:read_u16(0xd0000+0x20+(c+i)*4)&0xff s=s..((v>=65 and v<=90) and string.char(v) or ' ') end return s end
function die(p) for i=1,400 do w16(p==1 and 0x370c or 0x370e,0) w8(p==1 and 0x57 or 0x3157,1) F() if r16(p==1 and 0x20 or 0x3120)~=0x2027 then return true end end end
function main()
 for _,o in ipairs{{1,2,0x30,0x40},{2,1,0x40,0x30},{1,2,0x00,0x40},{2,1,0x40,0x00}} do
  start(true) wait(function() return r16(0x20)==0x2027 and r16(0x3120)==0x2027 end) F(150)
  w16(0x2f32,1) w16(0x2f3a,1) w8(0x2f36,o[3]) w8(0x2f3e,o[4]) w8(0x2f06,0) F(2)
  die(o[1]) F(120) ok(r16(0)==0x10fa,'cae P'..o[1]..', sigue el otro') die(o[2])
  local a,b=false,false for i=1,500 do F() if txt(4):find('GAME OVER') then a=true end if txt(27):find('GAME OVER') then b=true end if r16(0)==0x1446 then break end end
  ok(a and b,'los dos con GAME OVER en su lado') snap()
  local seen={} for i=1,6000 do F() if r16(0)==0x1660 then seen[r8(0x2f20)]=true local k=r8(0x2f20)==0 and 'A1' or 'A2' tap(k,3) F(5) end if r16(0)==0x132a or r16(0)==0x76c or r16(0)==0x6a0 then break end end
  ok((seen[0]==true)==(o[3]>0) and (seen[1]==true)==(o[4]>0),string.format('puntos %x/%x: firman %s %s',o[3],o[4],tostring(seen[0]),tostring(seen[1])))
  ok(wait(function() return r16(0)==0x76c or r16(0)==0x7da end,4000),'llega al titulo') F(60)
 end
 -- sin tocar nada: ninguna espera se queda colgada
 start(true) local m=wait(function() return r16(0)==0x7da end,30000) ok(m,'dos jugadores quietos: la partida acaba y vuelve al titulo') 
end
