-- dos robots por todas las fases. MODO: rr (los dos avanzan), rq (P1 avanza, P2 quieto), qr, rl (cada uno a un lado), az (azar)
local N=tonumber(os.getenv('N') or 20000); local n=0; local modo=os.getenv('MODO') or 'rr'
local st={m1=0,m2=0,fuera=0,cur=0,num=0,hof=0,sim=0,uno=0,reu=0,fases={},maxoff=0,rom=0}
local off={0,0}; local last={}; local fail={}
local function F1(s) if #fail<12 then fail[#fail+1]=string.format('n%d c05=%x c04=%x %s',n,r8(0xc05),r8(0xc04),s) end end
function main()
 start(tonumber(os.getenv('NJ') or 2))
 RTS={}
 romt=mem:install_write_tap(0x0,0x7ffff,'rom',function(o,d,m) if o~=0xfe then st.rom=st.rom+1; if st.rom==1 then local r='' for _,k in ipairs{'D0','D1','D2','D3','D4','D5','D6','D7','A0','A1','A2','A3','A4','A5','A6','SP','SR'} do r=r..string.format('%s=%x ',k,cpu.state[k].value) end local sp=cpu.state['SP'].value for i=0,31 do r=r..string.format('%04x ',mem:read_u16(sp+i*2)) end local a5=cpu.state['A5'].value r=r..'\n  obj ' for i=0,63 do r=r..string.format('%04x ',mem:read_u16(a5+i*2)) end r=r..string.format('\n ctx CUR%d RUN%d PN%d 3820=%x P28=%x S28=%x 3823=%x',r8(0x3d03),r8(0x3d02),r8(0x3d04),r8(0x3820),r8(0x4028),r8(0x40a8),r8(0x3823)) F1(r) end if st.rom<1 then F1(string.format('ESCRIBE ROM %x pc %x',o,cpu.state['CURPC'].value)) end end end)
 local quiet=0; local lastkey=''
 cbt=mem:install_write_tap(0x100cb6,0x100cb7,'t',function(o,d,m)
  n=n+1 local c4=r8(0xc04)
  st.fases[r8(0xc05)]=(st.fases[r8(0xc05)] or 0)+1
  if r8(0x3d03)~=0 then st.cur=st.cur+1 F1('CUR') end
  if r16(0x3d20)~=0 then st.hof=st.hof+1 F1('HOF') end
  if r8(0x3d00)==1 then st.sim=st.sim+1
   if r8(0x3d04)+r8(0x3d05)~=3 or (r8(0x3820)>=128)~=(r8(0x3d04)==2) then st.num=st.num+1 F1('NUM') end
   for i,a in ipairs{0x4000,0x4080} do if r8(a+0x28)~=0 then local x,y=r16(a+2),r16(a)
     if (x>=0x9f00 or (y>=0x7400 and y<0xd000)) then off[i]=off[i]+1 st.fuera=st.fuera+1 if off[i]>st.maxoff then st.maxoff=off[i] end if off[i]==150 then F1(string.format('FUERA %x: P(%x,%x hp%x 70=%x 28=%x) S(%x,%x hp%x 28=%x) 3826=%x cbc=%x c1e=%x cam %x,%x RT%d OFT%d LINK%d 7s %d %d',a,r16(0x4000),r16(0x4002),r8(0x3b07),r16(0x4070),r8(0x4028),r16(0x4080),r16(0x4082),r8(0x3c07),r8(0x40a8),r8(0x3826),r8(0xcbc),r8(0xc1e),r16(0x20a),r16(0x216),r16(0x3d06),r16(0x3d16),r8(0x3d1f),r8(0x3d04),r8(0x3d05))) snap() end else off[i]=0 end end end
  else st.uno=st.uno+1 end
  for i,a in ipairs{0x3b07,0x3c07} do local h=r8(a) if h==0 and (last[i] or 0)~=0 then if i==1 then st.m1=st.m1+1 else st.m2=st.m2+1 end end last[i]=h end
  if n%10==0 then for a=0x4a00,0x6700,128 do if r8(a+0x28)~=0 then local r=r32(a+4) RTS[r]=(RTS[r] or 0)+1 end end end
  if n%2000==0 and os.getenv('TRAZA') then pf('n%d c05=%x cam %d,%d c1e=%x',n,r8(0xc05),r16(0x216),r16(0x20a),r8(0xc1e)) snap() end
  if n%8==0 then
   for p=1,2 do local m=modo:sub(p,p) local P=tostring(p)
    local r=rnd(10)
    if m=='z' or m=='a' then hold('R'..P,r<4) hold('L'..P,r>5) elseif (m=='r' or m=='m') then hold('R'..P,r<8) hold('L'..P,r==9) elseif m=='l' then hold('L'..P,r<8) hold('R'..P,r==9) else hold('R'..P,false) hold('L'..P,false) end
    if m~='q' then local v=rnd(10) hold('U'..P,v<2) hold('D'..P,v==3 or v==4) hold('A'..P,m~='m' and rnd(2)==0) hold('B'..P,rnd(4)==0) else hold('A'..P,false) hold('B'..P,false) end
   end end
  if os.getenv('VIDAS') then for _,a in ipairs{0x3b00,0x3c00} do if r8(a)<3 then w8(a,5) end end end
  if os.getenv('INV') and n%5==0 then w8(0x3b09,4) w8(0x3c09,4) end
  local FF=tonumber(os.getenv('FF') or 0) if FF>0 and n%FF==0 and c4==1 then w8(0xc04,2) end
  if n%900==0 and c4==1 then local t={5,6,7,10,11,15,0} local k=t[1+rnd(7)] if r8(0x3d00)==1 and r8(0x3823)==1 then w8(r8(0x3d04)==1 and 0x3b05 or 0x3c05,k) w8(0x3823,3) end if r8(0x3d00)==1 and r8(0x3d30)==1 then w8(r8(0x3d05)==1 and 0x3b05 or 0x3c05,t[1+rnd(7)]) w8(0x3d30,3) end end
  local key=string.format('%x %x %x',r16(0x20a),r16(0x216),r8(0xc05)) if key==lastkey then quiet=quiet+1 else quiet=0 lastkey=key end
  if quiet==3000 then F1('3000 vueltas sin mover la camara') end
 end)
 local fr0,k0=frame,n; local jf,jn=0,0; local ln,q=0,0
 while n<N do local a=n F() if r8(0xc04)==1 then jf=jf+1 jn=jn+n-a end if n==ln then q=q+1 else q=0 ln=n end
  if q==1500 then if r8(0xc04)==4 then tap('CO1') tap('S1') q=0 else F1('SIN LOGICA') break end end
  if mem:read_u8(0x10fdaf)~=2 then F1('FUERA DE PARTIDA modo '..mem:read_u8(0x10fdaf)) break end end
 local fs='' for k,v in pairs(st.fases) do fs=fs..string.format('%x:%d ',k,v) end
 pf('puntos %x / %x',r32(0xca0),r32(0xca4)) pf('%s sem %s vueltas %d fotog %d vel %.1f%% muertes %d/%d a dos %d uno %d fuera %d(max %d) CUR %d NUM %d HOF %d ROM %d fases %s',modo,os.getenv('SEED') or '1',n,frame-fr0,100*jn/jf,st.m1,st.m2,st.sim,st.uno,st.fuera,st.maxoff,st.cur,st.num,st.hof,st.rom,fs)
 if os.getenv('RTS') then local l={} for r,c in pairs(RTS) do if (r>=0x34b00 and r<0x35900) or (r>=0x2c000 and r<0x2d400) or (r>=0x31c00 and r<0x32300) or (r>=0x1b400 and r<0x1b900) then l[#l+1]=string.format('%x:%d',r,c) end end pf('  rutinas %s',table.concat(l,' ')) end
 for _,s in ipairs(fail) do pf('   FALLO %s',s) end
end
