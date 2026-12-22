function main() RND=7
  start(tonumber(os.getenv('STG')),true) bot(1) bot(2)
  hooks[#hooks+1]=function() w8(0x3614,30) w8(0x3615,30) end
  F(tonumber(os.getenv('T0')))
  local ev={} local acc={} local cnt=0 local sw=0 local seq={}
  local function now() return manager.machine.time:as_double()*55*100 end
  local last,ln=nil,nil
  local function mk(n) local t=now() if last then local k=ln..'>'..n acc[k]=(acc[k] or 0)+t-last end last=t ln=n end
  A=mem:install_write_tap(0xa00f2,0xa00f3,'a',function(o,d,m) if (d&0xff)==0xff then cnt=cnt+1 mk('INI') elseif last then mk('FIN') last=nil end end)
  B=mem:install_write_tap(0xa362c,0xa362d,'b',function(o,d,m) if m&0xff~=0 and last then mk('ph'..(d&0xff)) end end)
  C=mem:install_write_tap(0xa363a,0xa363b,'c',function(o,d,m) if m&0xff00~=0 and last and (d>>8)==0 and ln~='split' then mk('split') end end)
  D=mem:install_write_tap(0xa361a,0xa361b,'d',function(o,d,m) if m&0xff~=0 then sw=sw+1 end end)
  E1=mem:install_write_tap(0xa2cc2,0xa2cc3,'e',function(o,d,m) if last and cpu.state.CURPC.value==0x2b3c then mk('enem') end end)
  G=mem:install_write_tap(0xa3632,0xa3633,'g',function(o,d,m) if last then mk('ini_draw') end end)
  F(300)
  local tot=0 for k,v in pairs(acc) do seq[#seq+1]=k tot=tot+v end table.sort(seq,function(a,b) return acc[a]>acc[b] end)
  local s='' for _,k in ipairs(seq) do s=s..string.format('%s %.1f  ',k,acc[k]/cnt) end
  local nobj=0 for a=0xcc0,0x2c80,0x40 do if r16(a)~=0 then nobj=nobj+1 end end
  print('BRK',cnt,string.format('total %.1f cambios %.1f objetos %d',tot/cnt,sw/cnt,nobj),s) end
