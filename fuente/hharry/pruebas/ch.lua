-- ejecuta las expresiones del XML con el mismo evaluador que usa MAME (depurador)
local X=io.open('/home/claude/hh/out/cheat/hharry.xml'):read('a')
local D=manager.machine.debugger
local CH={}
for desc,body in X:gmatch('<cheat desc="(.-)">(.-)</cheat>') do local a={} for at,ex in body:gmatch('<action(.-)>(.-)</action>') do a[#a+1]={c=at:match('condition="(.-)"'),e=ex} end CH[desc]=a end
local function ev(e) D:command('print ('..e..')') local l=D.consolelog[#D.consolelog] local v=tonumber(l,16) if not v then print('CH ERROR EXPR',e,l) os.exit(1) end return v end
local function run1(n,par) for _,a in ipairs(CH[n]) do local c=a.c and a.c:gsub('param',par or '') if not c or ev(c)~=0 then for e in a.e:gmatch('[^,]+') do D:command((e:gsub('param',par or ''))) end end end end
function main()
 local on={'Vidas infinitas P1','Vidas infinitas P2','Invencible P1','Invencible P2','Tiempo infinito','Creditos infinitos'}
 hooks[#hooks+1]=function() for _,k in ipairs(on) do run1(k) end if PARAM then run1('Empezar en la fase (ponlo antes de pulsar START)',PARAM) end end
 PARAM=os.getenv('PAR') 
 wait(function() return r16(0xf0)==6 end) F(40) tap('C1') F(40) tap('S2') F(30) wait(function() return r16(0xf0)==4 end) F(30) print('CH fase',string.format('%x',r16(0x996)),'creditos',r8(0x29))
 bot(1) bot(2) F(600) print('CH tras 600: tramo',string.format('%x',r16(0x996)),'vidas',r8(0xa47),r8(0xa57),'tiempo',string.format('%x:%02x',r8(0xfe),r8(0xfd)),'estado',r8(0x3618),r8(0x3619))
 for i=1,8 do local b=r16(0x996) run1('Saltar al tramo siguiente') F(20) wait(function() return r16(0xf0)==4 end) F(60) print('CH salto',string.format('%x -> %x',b,r16(0x996)),r8(0x3618),r8(0x3619)) end
 run1('Terminar la fase') F(60) wait(function() return r16(0xf0)==4 end,3000) F(60) print('CH fin fase',string.format('%x',r16(0x996)))
end
