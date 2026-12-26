-- regresion a un jugador: un resumen de la RAM del juego por vuelta de logica
local OUT=io.open(os.getenv('OUT'),'w'); local N=tonumber(os.getenv('N') or 20000); local n=0; done=false
local RG={{0x204,0x210},{0x208,0x250},{0xb00,0xcf8},{0xf00,0x1000},{0x1100,0x1400},{0x3800,0x3d00},{0x4000,0x5000},{0x5000,0x6800}}
local keys={'R1','L1','U1','D1','A1','B1'}
FD=tonumber(os.getenv('FD') or 0)
function main()
 start(1)
 cbt=mem:install_write_tap(0x100cb6,0x100cb7,'t',function(o,d,m)
  if done then return end n=n+1 w32(0x204,n*4)
  local h={} for i,r in ipairs(RG) do local x=0 for a=r[1],r[2]-1,2 do x=((x*31)+mem:read_u16(B+a))&0xffffffff end h[i]=string.format('%x',x) end
  OUT:write(n,' ',r8(0xc05),' ',r8(0xc04),' ',r8(0x3b01),' ',table.concat(h,' '),'\n')
  if FD>0 and n>=FD and n<FD+2 then local f=io.open(os.getenv('OUT')..'.d'..(n-FD),'w') for a=0,0x6ffe,2 do f:write(string.format('%04x %04x\n',a,r16(a))) end f:close() end
  if n%7==0 then local k=rnd(10) hold('R1',k<6) hold('L1',k==7) local v=rnd(10) hold('U1',v<2) hold('D1',v==3 or v==4) hold('A1',rnd(2)==0) hold('B1',rnd(4)==0) end
  if r8(0x3b00)<3 then w8(0x3b00,5) end
  if n%400==0 then w8(0x3b07,3) end
  if n%5==0 and os.getenv('INV') then w8(0x3b09,4) end
  if n%2500==0 and r8(0xc04)==1 then w8(0xc04,2) end
  if n%700==0 and r8(0x3823)==1 and r8(0xc04)==1 then local t={5,6,7,10,11,15,0} w8(0x3b05,t[1+rnd(7)]) w8(0x3823,3) end
  if n>=N then done=true end end)
 while not done and frame<N*6 do F() end OUT:close() pf('vueltas %d fr %d fase %x',n,frame,r8(0xc05))
end
