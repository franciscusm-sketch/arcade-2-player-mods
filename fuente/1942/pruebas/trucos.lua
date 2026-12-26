-- ejecuta las expresiones del XML con el evaluador de MAME (depurador)
local m=manager.machine;local D=m.debugger;local X=io.open(os.getenv('XML')):read('a')
local mem=m.devices[":maincpu"].spaces["program"];local r=function(a) return mem:read_u8(a) end
local CH,N={}, {}
for d,b in X:gmatch('<cheat desc="(.-)">(.-)</cheat>') do local a={} for at,ex in b:gmatch('<action(.-)>(.-)</action>') do a[#a+1]={c=at:match('condition="(.-)"'),e=ex} end CH[d]=a;N[#N+1]=d end
local function ev(e) D:command('print ('..e..')') local l=D.consolelog[#D.consolelog] local v=tonumber(l,16) if not v then print('ERROR EXPR',e,l) m:exit() return 0 end return v end
local function run1(d,p) for _,a in ipairs(CH[d]) do if not a.c or ev(a.c)~=0 then for e in a.e:gmatch('[^,]+') do D:command((e:gsub('param',p or ''))) end end end end
print('trucos',#N)
local S=m.ioport.ports;local C1,S2=S[":SYSTEM"].fields["Coin 1"],S[":SYSTEM"].fields["2 Players Start"]
local n=0;local last=-1
sub=emu.add_machine_frame_notifier(function() n=n+1
 D:command('go')
 C1:set_value(((n>=300 and n<306) or (n>=330 and n<336)) and 1 or 0);S2:set_value((n>=380 and n<386) and 1 or 0)
 if n<2500 then for _,d in ipairs(N) do if d:match('^Jug') or d:match('^Cred') then run1(d) end end end
 if n==2600 then run1(N[#N],'0F') print('ir a fase 15 desde',r(0xe103)+1) end
 if n<7000 and n>=2500 then for _,d in ipairs(N) do if d:match('^Jug') then run1(d) end end end
 if r(0xe103)~=last then last=r(0xe103) print(n,'fase',last+1,'vidas',r(0xe101),r(0xe742),'doble',r(0xe164),r(0xe74b),'e0a5',r(0xe0a5),r(0xe732),'cred',r(0xe011)) end
 if n>=7000 then print('fin fase',r(0xe103)+1,'vivos',r(0xe0b0),r(0xe737),'rizos',r(0xe09b),r(0xe728),'vidas',r(0xe101),r(0xe742)) m:exit() end end)
