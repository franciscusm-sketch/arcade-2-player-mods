-- MAME real: guion de prueba a dos
local m=manager.machine;local mem=m.devices[":maincpu"].spaces["program"];local S=m.ioport.ports
local function f(p,n) for k,v in pairs(S[p].fields) do if k==n then return v end end print("sin campo",p,n) end
local C1,S1,S2=f(":SYSTEM","Coin 1"),f(":SYSTEM","1 Player Start"),f(":SYSTEM","2 Players Start")
local A,B={}, {}
for _,d in ipairs{"Right","Left","Down","Up"} do A[d]=S[":P1"].fields["P1 "..d];B[d]=S[":P2"].fields["P2 "..d] end
local F1,F2=S[":P1"].fields["P1 Button 1"],S[":P2"].fields["P2 Button 1"]
local n=0;math.randomseed(7);local r=function(a) return mem:read_u8(a) end
local MODE=os.getenv("MODO") or "";local log={}
sub=emu.add_machine_frame_notifier(function()
  n=n+1
  C1:set_value(((n>=300 and n<306) or (n>=330 and n<336)) and 1 or 0)
  S2:set_value((n>=380 and n<386) and 1 or 0)
  if n>400 then
    if n%8==0 then for _,t in ipairs{A,B} do for _,v in pairs(t) do v:set_value(math.random()<0.3 and 1 or 0) end end end
    F1:set_value((n//5)%2);F2:set_value((n//5)%2)
  end
  if n%300==0 and n>=300 then m.video:snapshot() end
  if n==2400 and MODE=="trucos" then
    for _,c in pairs(manager.plugins and {} or {}) do end
  end
  if n%1500==0 then print(n,"E000",r(0xe000),"TWOP",r(0xe0c8),"PST",r(0xe0b0),r(0xe737),"vidas",r(0xe101),r(0xe742),"fase",r(0xe103),r(0xe102),"vel") end
  if n>=tonumber(os.getenv("N") or 9000) then m:exit() end
end)
