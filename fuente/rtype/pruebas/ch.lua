local X=io.open('/home/claude/rt/pkg/cheat/rtype.xml'):read('a')
local D=manager.machine.debugger
local CH={}
for desc,body in X:gmatch('<cheat desc="(.-)">(.-)</cheat>') do local a={} for at,ex in body:gmatch('<action(.-)>(.-)</action>') do a[#a+1]={c=at:match('condition="(.-)"'),e=ex} end CH[desc]=a end
local function ev(e) D:command('print ('..e..')') local l=D.consolelog[#D.consolelog] local v=tonumber(l,16) if not v then print('CH ERROR EXPR',e,l) os.exit(1) end return v end
local function run1(n,par) assert(CH[n],n) for _,a in ipairs(CH[n]) do local c=a.c and a.c:gsub('param',par or '') if not c or ev(c)~=0 then D:command((a.e:gsub('param',par or ''))) end end end
function main()
 local on={'Vidas infinitas P1','Vidas infinitas P2 (partida a dos)','Creditos infinitos','Todo el equipo: force, bits, misiles y velocidad P1','Todo el equipo: force, bits, misiles y velocidad P2'}
 local PAR='0x3480'
 hooks[#hooks+1]=function() for _,k in ipairs(on) do run1(k) end if PAR then run1('Empezar en (ponlo antes de START y quitalo ya en la partida)',PAR) end end
 wait(function() return r16(0)==0xe2a end,3000) F(10) tap('S2',6) wait(function() return r16(0)==0x10fa end) PAR=nil F(60) print('CH empieza',string.format('%x fase %d',r16(0x2f4b),r8(0x2fcd)),r16(0x2f32),r16(0x2f3a)) snap()
 F(2) on[#on+1]='Invencible P1 (parpadea)' on[#on+1]='Invencible P2 (parpadea; partida a dos)' F(900) print('CH 900 fot',string.format('%x %x %x',r16(0x20),r16(0x3120),r16(0x2f4b)),r8(0x3e),r8(0x313e),r8(0x3c)) snap()
 for i=1,3 do run1('Saltar al siguiente tramo') F(400) print('CH salto',string.format('%x fase %d naves %x %x modo %x',r16(0x2f4b),r8(0x2fcd),r16(0x20),r16(0x3120),r16(0))) end
 run1('Volver al tramo anterior') F(400) print('CH atras',string.format('%x',r16(0x2f4b)))
end
