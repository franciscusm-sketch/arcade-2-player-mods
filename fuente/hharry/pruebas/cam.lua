-- camara: MODO 1=P1 activo/P2 quieto 2=al reves 3=desacuerdo 4=trepadores (arriba/abajo alternos)
function main()
  local md=tonumber(os.getenv('MODO') or '1') RND=tonumber(os.getenv('SEED') or '7')
  local one=os.getenv('UNO') start(tonumber(os.getenv('STG') or '0'),not one) F(60)
  hooks[#hooks+1]=function() if one then w8(0xc2c,0x30) else w8(0x3614,35) w8(0x3615,35) end if r8(0x9a0) then end end
  if md==1 then bot(1,'R') elseif md==2 then bot(2,'R') elseif md==3 then bot(1,'R') bot(2,'L')
  else local t=0 hooks[#hooks+1]=function() t=t+1 local a=(t//90)%4
      for p=1,(one and 1 or 2) do local q=(a+2*p)%4 hold('U'..p,q<2 and true or false) hold('D'..p,q>=2 and p==2)
       hold('R'..p,(t//23+p)%3==0) hold('L'..p,(t//23+p)%5==0) end end end
  local rx,ry,lx,ly,lxt,lyt=0,0,0,0,-99,-99 local n,mv=0,0 local pw={} local sh=0 local reun=0 local ps=0
  T=mem:install_write_tap(0xa00f2,0xa00f3,'t',function(o,d,m) if (d&0xff)~=0xff then return end
    n=n+1 local dx,dy=s16(0x34),s16(0x3e)
    if dx>0 then mv=mv+dx//1 end if dx~=0 then local s=dx>0 and 1 or -1 if lx==-s and n-lxt<=12 then rx=rx+1 end lx=s lxt=n end
    if dy~=0 then local s=dy>0 and 1 or -1 if ly==-s and n-lyt<=12 then ry=ry+1 end ly=s lyt=n end
    end)
  -- desplazamiento aplicado al otro jugador en la fase de camara
  F(2200)
  print(string.format('CAM stg %3x modo %d n %d mov %d vuelcosX %d vuelcosY %d STA %x',r16(0xa48),md,n,mv//64,rx,ry,r16(0x3618)))
end
