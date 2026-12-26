-- vuelo fantasma por el mapa de una fase (ROM original): tamano y objetos que se tocan
local FS=tonumber(os.getenv('FASE') or 0)
local function wx(a) return (r16(a+2)>>7)+((r16(0x216)+0)&0xffff) end
local function s16(v) return v>=0x8000 and v-0x10000 or v end
function main()
 start(1) PROT={true,false} hooks[#hooks+1]=function() w8(0x3b00,5) w8(0x3b09,0xf0) end
 if FS>0 then w8(0xc05,FS-1) w8(0xc04,2) F(60) wait(function() return r8(0xc04)==1 end,2000) F(60) end
 local seen={} local minx,maxx,miny,maxy=99999,-99999,99999,-99999 local tr={}
 local function look() local cx,cy=s16(r16(0x216)),s16(r16(0x20a)) if cx<minx then minx=cx end if cx>maxx then maxx=cx end if cy<miny then miny=cy end if cy>maxy then maxy=cy end
  for a=0x4a00,0x5d80,128 do if r8(a+0x28)~=0 then local r=r32(a+4) seen[r]=seen[r] or {n=0} seen[r].n=seen[r].n+1 if not seen[r].x then seen[r].x=cx+(s16(r16(a+2))//128) seen[r].y=cy+(r16(a)//128) seen[r].spr=r16(a+8) end end end end
 local function go(dx,dy,max) local still=0 local lx,ly=r16(0x216),r16(0x20a) for i=1,max do w16(0x4000,0x4000+dy) w16(0x4002,0x4000+dx) w16(0x400c,0) w16(0x400e,0) w8(0x3824,0) F() look() if r8(0xc04)~=1 then pf('estado %x en %d,%d',r8(0xc04),s16(r16(0x216)),s16(r16(0x20a))) wait(function() return r8(0xc04)==1 end,3000) return 'x' end
   if r16(0x216)==lx and r16(0x20a)==ly then still=still+1 else still=0 lx,ly=r16(0x216),r16(0x20a) end if still>30 then break end end end
 go(0,0x2000,400) snap()
 local dir=1
 for b=1,tonumber(os.getenv('B') or 10) do
  for i=1,60 do local x0=r16(0x216) if go(dir*0x2800,0,90)=='x' then break end if i%4==1 then snap() end if r16(0x216)==x0 then break end end
  local y0=r16(0x20a) go(0,-0x2000,60) go(0,-0x2000,20) dir=-dir pf(' banda %d cam %d,%d c05=%x',b,s16(r16(0x216)),s16(r16(0x20a)),r8(0xc05)) if r16(0x20a)==y0 then break end
 end
 pf('fase %d cam x %d..%d y %d..%d',r8(0xc05),minx,maxx,miny,maxy)
 local l={} for r,t in pairs(seen) do l[#l+1]={r,t} end table.sort(l,function(a,b) return a[1]<b[1] end)
 local s='' for _,e in ipairs(l) do s=s..string.format('%x@%d,%d(%x)x%d ',e[1],e[2].x,e[2].y,e[2].spr,e[2].n) end pf('%s',s)
end
