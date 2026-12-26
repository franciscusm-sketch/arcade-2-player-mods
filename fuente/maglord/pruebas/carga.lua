-- velocidad real: fotogramas por vuelta con jugadores vivos; peor segundo
function main() local NJ=tonumber(os.getenv('NJ')) start(NJ) PROT={true,NJ==2} local n=0 local T={} local pf0,k=0,0 local worst=100 local win={}
 cbt=mem:install_write_tap(0x100cb6,0x100cb7,'t',function(o,d,m) n=n+1
  if n%8==0 then for p=1,NJ do local P=tostring(p) local r=rnd(10) hold('R'..P,r<8) hold('L'..P,r==9) local v=rnd(10) hold('U'..P,v<2) hold('D'..P,v==3) hold('A'..P,rnd(2)==0) hold('B'..P,rnd(4)==0) end end end)
 for f=0,7 do w8(0xc05,(f-1)&7) w8(0xc04,2) F(30) wait(function() return r8(0xc04)==1 end,3000) F(30) local a,fr=n,0 win={} local w=60 for i=1,3000 do local b=n F() if r8(0xc04)~=1 then break end fr=fr+1 win[#win+1]=n-b if #win>60 then table.remove(win,1) end if #win==60 then local s=0 for _,x in ipairs(win) do s=s+x end if s<w then w=s end end end
  T[#T+1]=string.format('f%d %.1f%% (peor %d/60, %d fot)',f,100*(n-a)/fr,w,fr) end pf('NJ%d %s',NJ,table.concat(T,'  ')) end
