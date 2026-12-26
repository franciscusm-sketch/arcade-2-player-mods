-- dos robots por las areas. AREA, SEED, N vueltas, INM=1 inmunes, MODO: ambos|uno|otro|contra
dofile('work/libc.lua')
local seed=tonumber(os.getenv('SEED') or '1'); local N=tonumber(os.getenv('N') or '6000'); local INM=os.getenv('INM'); local MODO=os.getenv('MODO') or 'ambos'
local AREA=tonumber(os.getenv('AREA') or '0')
local rs=seed*7919+13; local function rnd(n) rs=(rs*1103515245+12345)%2147483648; return (rs//65536)%n end
local av={"r","r","r","r","rj","rj","rf","rf","f","r","df","l","uj","r","u","rj","dj","r"}
local re={"l","l","lj","lf","f","","u","uj"}
local n=0; vinit(); HN=0; HMAX=0
local ult,lastcam,parado=0,-1,0; local avis={}; local out,maxout={0,0},{0,0}; local muertes={0,0}; local prev={1,1}; local tr={0,0}
local areas={}; local frames0=0; local slow=0; local lf=0
local function aviso(s) avis[s]=(avis[s] or 0)+1; if avis[s]<=3 then pr('AVISO n%d %s | %s',n,s,st()) if os.getenv('SHOT') then snap('av_'..n..'.png') end end end
tap=m1:install_write_tap(0x5606,0x5606,'t',function(o,d) if d==0xff and r(0x5602)==6 then n=n+1
  local f=frame(); if lf>0 and f-lf>1 and f-lf<12 then slow=slow+(f-lf-1) end lf=f; frames0=frames0+1
  if os.getenv('UNO') and INM then w(0x441b,r(0x441b)|0x80) w(0x56c0,5) end
  if os.getenv('LIV') then if r(0x56c0)<3 then w(0x56c0,3) end if r(0x54a0)<3 then w(0x54a0,3) end end
  if INM then w(0x56ef,2) w(0x56f0,2) end
  if os.getenv('T') and r16(0x5611)<0x30 then w(0x5611,1) w(0x5612,0x50) end
  if n%8==1 then
    local a,b=av[rnd(#av)+1],av[rnd(#av)+1]
    if (n//400)%5==4 then a=re[rnd(#re)+1] if rnd(2)==0 then b=re[rnd(#re)+1] end end
    if n-HN>150 then local z=(n-HN-150)%420; local e=((n-HN-150)//420)%4; local t
      if z<40+e*30 then t={'l'} elseif z<60+e*30 then t={'uj','u',''} elseif z<230 then t=(e%2==0) and {'r','rj'} or {'r','r','r','rj'} elseif z<250 then t={'dj','','d'} else t={'r','rj'} end
      a=t[(n//8)%#t+1] b=(rnd(4)==0) and t[rnd(#t)+1] or a end
    if os.getenv('BOSS') and (n//200)%3~=0 then for q=0x4420,0x48c0,32 do if r(q+16)<0x80 and (r(q+16)&0x7c)==0x10 then if r(q+22)>1 then w(q+22,1) end
       a=((n//8)%5==0) and 'l' or ((n//8)%5==1) and 'r' or ((n//8)%2==0 and 'f' or '') b=a if r16(q+10)>0x700 and r16(q+10)<0x8000 and (n//8)%3==0 then a='r' b='r' end if os.getenv('KILL')=='2' then a='' elseif os.getenv('KILL')=='1' then b='' end end end end
    if MODO=='uno' then b='' elseif MODO=='otro' or os.getenv('SOLO') then a='' elseif MODO=='contra' then b=re[rnd(#re)+1] end
    vpad(1,a) vpad(2,b) end
  local key=r(0x56c2)*5+r(0x56c4); if key~=ult then pr('n%d area %d t %04x | %s',n,key,r16(0x5611),st()); ult=key; areas[#areas+1]=key end
  for p=1,2 do local q=P(p); if q.t<0x80 and r(0x5691)==0 and (q.st&0xf0)~=0x60 then
     if q.x<-0x80 or q.x>0x1180 or q.y>0xf80 or q.y<-0x200 then out[p]=out[p]+1 if out[p]==70 then aviso('P'..p..' fuera') end else out[p]=0 end
     if (q.st&0xfc)>=0x38 and (q.st&0xfc)<0x5c then tr[p]=tr[p]+1 end end
     local s=r(0x56ea+p); if s==2 and prev[p]==1 then muertes[p]=muertes[p]+1 end prev[p]=s end
  if r16(0x5680)>HMAX then HMAX=r16(0x5680) HN=n end if key~=UK then UK=key HMAX=0 HN=n end
  local c=r16(0x5680)+r(0x56c4)*0x1000; if c==lastcam then parado=parado+1 if parado==1500 then aviso('camara parada') parado=0 end else parado=0 end lastcam=c
  if r(0x56ea)==0 and not os.getenv('UNO') then aviso('modo a uno') end
end end)
wr=m2:install_write_tap(0x8000,0xffff,'rom',function(o,d) if o~=0x8000 and o~=0x8800 and o~=0xd803 then aviso(string.format('escribe ROM2 %04x pc %04x',o,cpu2.state['PC'].value)) end end)
run(function() if os.getenv('SOLO') then tpx=m1:install_write_tap(0x5604,0x5604,'q',function(o,d) if d>=2 and d<8 and r(0x5602)==6 then w(0x56eb,0) end end) end empieza(not os.getenv('UNO'),AREA)
 pr('empieza %s',st()); if os.getenv('T') then end
 local nn,tq=0,0 local lk='' local nb=0 while n<N do wait(1) if os.getenv('BOSS') then local k=string.format('%02x/%02x/%02x 1f%02x',r(0x5602),r(0x5604),r(0x5604)>8 and r(0x5606) or 0,r(0x561f)) if k~=lk then lk=k pr('f%d %s %s',frame(),k,st()) if r(0x561f)~=0 or r(0x5604)>8 then nb=nb+1 snap(string.format('b%02d.png',nb)) end end if r(0x5604)>8 and frame()%150==0 then nb=nb+1 snap(string.format('b%02d.png',nb)) end end if n==nn then tq=tq+1 if tq==(os.getenv('BOSS') and 12000 or 2500) then aviso('CUELGUE pc1 '..string.format('%04x pc2 %04x',cpu1.state['PC'].value,cpu2.state['PC'].value)) snap('cuelgue.png') break end else tq=0 nn=n end if r(0x5602)~=6 then pr('fin de partida n%d %s',n,st()) break end end
 pr('FIN n%d areas %d muertes %d/%d puertas %d/%d perdidos %.1f%% pts %02x%02x%02x %02x%02x%02x %s',n,#areas,muertes[1],muertes[2],tr[1],tr[2],100*slow/(slow+frames0),r(0x5454),r(0x5455),r(0x5456),r(0x5458),r(0x5459),r(0x545a),st()) quit() end)
local LG=io.open('/tmp/cw.txt','a') local A0,A1=tonumber(os.getenv('FA') or '0'),tonumber(os.getenv('FB') or '0')
local function cw(c,cs) return function(o,d) local f=frame() if f>=A0 and f<=A1 then LG:write(string.format('%s f%d pc%04x s%04x %04x=%02x t%.5f\n',cs,f,c.state['PC'].value,c.state['S'].value,o,d,manager.machine.time:as_double())) LG:flush() end end end
zz1=m2:install_write_tap(0x1630,0x1637,'x1',cw(cpu2,'c2')) zz2=m1:install_write_tap(0x5630,0x5637,'x2',cw(cpu1,'c1'))
zz3=m2:install_write_tap(0x0420,0x08ff,'x3',function(o,d) if o%32==0x10 then cw(cpu2,'c2')(o,d) end end) zz4=m1:install_write_tap(0x4420,0x48ff,'x4',function(o,d) if o%32==0x10 then cw(cpu1,'c1')(o,d) end end)
