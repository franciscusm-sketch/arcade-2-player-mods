-- escaleras de verdad: P1 (QUIEN) sube y baja la mas alta que se vea, el otro quieto o saltando
function main()
  local q=tonumber(os.getenv('QUIEN') or '1') local one=os.getenv('UNO') start(tonumber(os.getenv('STG') or '1'),not one) F(60)
  RND=tonumber(os.getenv('SEED') or '3')
  hooks[#hooks+1]=function() if one then w8(0xc2c,0x30) else w8(0x3614,35) w8(0x3615,35) end end
  local function blk(p) local c=r8(0x361a) return (one or c==p-1) and 0xbe0 or (p==1 and 0x3400 or 0x3490) end
  local function at(x,y,seg,cx,cy) local tx=((x+0x3000+r16(cx))&0x7e00)>>9 local ty=((y+0x2000+r16(cy))&0x7e00)>>9
    return mem:read_u8(seg+ty*256+tx*4+2) end
  local function esc() local best,bx,by=0
    for x=-0x2800,0x2800,0x200 do local n,low=0 for y=-0x1400,0x1800,0x200 do
      if at(x,y,0xd0000,0x2c,0x36)&0x30==0x20 or at(x,y,0xd8000,0x40,0x4a)&0x30==0x20 then n=n+1 low=y end end
      if n>best then best,bx,by=n,x,low end end return best,bx,by end
  local n,x,y bot(1,'R') bot(2,'R')
  local ok=wait(function() n,x,y=esc() return n>=(tonumber(os.getenv('MIN') or '4')) end,2600) bots={} for k in pairs(K) do hold(k,false) end
  if not ok then print('ESC sin escalera') return end
  F(70) n,x,y=esc()
  local fl,mvd,ly,lt,k,mx={},0,0,-99,0,0 local tr={}
  T=mem:install_write_tap(0xa00f2,0xa00f3,'t',function(o,d,m) if (d&0xff)~=0xff then return end k=k+1 local dy=s16(0x3e)
    mvd=mvd+math.abs(dy) if math.abs(dy)>mx then mx=math.abs(dy) end
    if dy~=0 then local s=dy>0 and 1 or -1 if ly==-s and k-lt<=20 then fl[#fl+1]=k end ly=s lt=k end
    if k%20==0 then tr[#tr+1]=string.format('%d:%x y%d/%d cam%d',k,r16(blk(q)),s16(one and 0xbf2 or 0x3600+4+2*(q-1))//64,s16(0x3604+2*(2-q))//64,(r16(0x36))//64) end end)
  local b=blk(q) w16(b+0x10,x+0x500) w16(b+0x12,y) hold('U'..q,true) for i=1,3 do hold('A'..q,false) F(3) hold('A'..q,true) F(12) if r16(blk(q))==0x1bc0 then print('AGARRADO') break end end hold('A'..q,false)
  if os.getenv('SALTA') then hooks[#hooks+1]=function() hold('A'..(3-q),frame%40<6) end end
  F(170) hold('U'..q,false) F(60) hold('D'..q,true) F(170) hold('D'..q,false) F(40)
  print('ESC',n,'camino',mvd//64,'max/f',mx,'vuelcos',#fl,table.concat(fl,','))
  if os.getenv('TR') then print('TR',table.concat(tr,' | ')) end
end
