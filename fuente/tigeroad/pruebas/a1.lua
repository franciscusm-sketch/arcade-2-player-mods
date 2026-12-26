V=0x3a00
function go(two) -- empieza partida y elige fase con el botón
 F(260) tap('C1') F(10) tap('C1') F(20) tap(two and 'S2' or 'S1')
 for i=1,60 do F(30) if r16(0)==8 and r16(6)==2 and r16(0xa)==2 then break end tap('A1') end F(5)
end
function info(t) pf('%s f%d a%x fase%04x cur%d st%d%d tm%d,%d | %x,%x e%x st%d/%d | O %x,%x e%x st%d/%d cam %x,%x vid %x/%x sc %x/%x',t,frame,r16(0xa),r16(0x9a),r8(V+1),r8(V+2),r8(V+3),r8(V+4),r8(V+5),r16(0x622),r16(0x626),r8(0x660),r8(0x61e),r8(0x61f),r16(V+0x46),r16(V+0x4a),r8(V+0x84),r8(V+0x42),r8(V+0x43),r16(0x2c56),r16(0x2c5a),r8(0x96),r8(V+0x193),r32(0x9e),r32(V+0x194)) end
