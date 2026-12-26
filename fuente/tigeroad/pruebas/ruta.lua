V=0x3a00
-- recorre el juego de verdad: fuerza la fase inicial, teletransporta al jugador cargado a la salida y mata al jefe a golpes (energia a 1)
function main()
 local two=os.getenv('DOS') local stg=tonumber(os.getenv('STG')) RND=tonumber(os.getenv('SEED') or '1')*991 local sub=tonumber(os.getenv('SUB') or '0')
 F(540) tap('C1') F(10) tap('C1') F(20) tap(two and 'S2' or 'S1') if not wait(function() return r16(0)==8 end,300) then print('NO ARRANCA') return end
 local last='' local forced=false local t=0 local b={{t=0,m=0,u=0},{t=0,m=0,u=0}} local n=0 local s0=nil
 for i=1,tonumber(os.getenv('N') or '30000') do F(1) if EXC then break end
  if r16(2)==2 and r16(6)==2 and r16(0xa)==0 and r16(0xe)==0 and not forced then w8(0x9a,stg) w8(0x9b,sub) forced=true end
  local k=string.format('%d.%d m%d a%x af%d cf%d c9%x st%d%d',r8(0x9a),r8(0x9b),r16(6),r16(0xa),r8(0xaf),r8(0xcf),r8(0xc9),r8(V+2),r8(V+3))
  if k~=last then pf('%6d %s xy %x,%x p%x/%x o%x/%x d8%x cur%d',i,k,r16(0x622),r16(0x626),r8(0x61e),r8(0x61f),r8(V+0x42),r8(V+0x43),r8(0xd8),r8(V+1)) last=k t=0 if os.getenv('SN') then snap() end end t=t+1
  if os.getenv('SN') and t%200==0 then snap() end
  if r16(0)~=8 or r16(2)~=2 then print('fuera de partida',r16(0),r16(2)) break end
  if r8(0x9a)>stg+(stg==4 and 0 or 0) and r16(6)==2 and r16(0xa)==2 then pf('SIGUIENTE FASE en %d',i) break end
  if not(r16(6)==2 and (r16(0xa)==2 or r16(0xa)==0xc)) then local a=i%20<4 hold('A1',a) if two then hold('A2',a) end
  else
   w8(0x660,r8(0xb3)) if two then w8(V+0x84,r8(V+0x19f)) end w16(0x9c,0x130)
   for p=1,two and 2 or 1 do local q=b[p] if q.t<=0 then q.t=6+rnd(20); q.m=rnd(10); q.u=rnd(8) end q.t=q.t-1
    hold('R'..p,q.m<5) hold('L'..p,q.m>=5 and q.m<9) hold('U'..p,q.u==0) hold('D'..p,q.u==1) hold('A'..p,(i+p*3)%14<5) hold('B'..p,q.u==2 and q.t%16<8) end
   for _,o in ipairs{0x210c,0x214c} do if r8(o)>0 and r8(o+2)==2 and r8(o+0x2e)>1 then w8(o+0x2e,1) end end
   if r8(0xd0)>8 and r8(0xcf)~=0 then w8(0xd0,1) end
   if t>70 and t%30==0 and r8(0xcd)==0 and r8(0x61e)==2 and not (two and r8(V+0x42)==0xa) and r8(0xcf)==0 then -- a la salida
     w8(0xd8,0) local a=r32(0x64a) if a>0xaf00 and a<0x40000 then if r8(0x9a)==3 then a=a+2 end
      local x,y=mem:read_u16(a),mem:read_u16(a+2) if x~=0 and x<0x4000 then local f=r8(0x674)~=0  if r8(0x674)==0 then w8(0x61f,0) w8(0x620,0) end for _,q in ipairs{{0x76c,20,0x40},{0xc6c,20,0x30}} do for i=0,q[2]-1 do w8(q[1]+i*q[3],0) end end w8(0x7a,0) w16(0x7c,0xea86) w8(0x7b,0) if two then w8(V+0x1ac,0) w8(V+0x1ad,0) w16(V+0x1ae,0xea86) if r8(V+0x43)==10 then w8(V+0x43,0) w8(V+0x44,0) end end w16(0x622,x) w16(0x626,y) w8(0x641,1) w8(0x673,0) w8(0x61c,1) w8(0xd2,mem:read_u8(a+4)) w8(0xd3,mem:read_u8(a+5)) if r8(0x9a)==3 then w8(0xe5,mem:read_u8(a+9)) w32(0x64a,a) end local c=math.max(r16(0x312c),math.min(r16(0x312a),x-0x80)) w16(0x2c56,c) c=math.max(r16(0x3128),math.min(r16(0x3126),y-0x30)) w16(0x2c5a,c) w8(0xcd,1) end end end
  end
 end
end
