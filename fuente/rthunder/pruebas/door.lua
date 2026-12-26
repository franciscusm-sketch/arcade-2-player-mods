dofile('work/lib.lua')
local function im() w(0x56ef,2) w(0x56f0,2) w(0x5611,1) w(0x5612,0x30) end
local function w16(a,v) w(a,(v>>8)&255) w(a+1,v&255) end
local function ims(n) for i=1,n do im() wait(1) end end
local function puertas() local s={} for a=0x5000,0x52f0,16 do if r(a)<0x80 and (r(a)&0x7c)==0x40 then s[#s+1]={a=a,x=s16(a+10),y=s16(a+12),l=r(a+4),t=r(a),f=r(a+1)} end end return s end
run(function() empieza(true,tonumber(os.getenv('AREA') or 0)) while r(0x4410)~=0 do im() wait(1) end ims(20)
 local tipo=os.getenv('TIPO') or '0'
 -- buscar una puerta en el piso del jugador
 local d for i=1,900 do im() pad(1,'r') pad(2,'r') wait(1) for _,q in ipairs(puertas()) do if q.x>0x200 and q.x<0xe00 and q.y-P(1).y==0x470 or q.x>0x200 and q.x<0xe00 and q.y-P(1).y==0x3f0 then if tipo=='0' or (q.f&0x18)~=0 then d=q end end end if d then break end end
 pad(1,'') pad(2,'') ims(20) if not d then pr('sin puerta %s',st()) quit() end
 for _,q in ipairs(puertas()) do if q.a==d.a then d=q end end
 pr('puerta tipo %02x f %02x x%04x y%04x | %s',d.t,d.f,d.x,d.y,st())
 w16(0x440a,d.x+0xe0) w16(0x48ea,d.x+0xe0+(tipo=='sep' and -0x300 or 0)) w16(0x56d3,0x10) w16(0x56ca,0x10) ims(6)
 pad(2,'u') ims(12) if os.getenv('DOS') then pad(1,'u') ims(6) pad(1,'') end pad(2,'')
 for i=1,40 do ims(12) if i%3==0 then snap(string.format('d%02d.png',i//3)) end pr('%d %s bal %04x/%04x mg %04x/%04x arma %x/%x puerta %02x %02x',i,st():sub(20,110),r16(0x56ca),r16(0x56d3),r16(0x56cc),r16(0x56d5),r(0x56ce),r(0x56d7),r(d.a+1),r(d.a+2)) if i==15 then pad(1,'d') pad(2,'d') elseif i==17 then pad(1,'') pad(2,'') elseif i==25 then pad(1,'r') pad(2,'l') end end
 quit() end)
