function main() local two=os.getenv('TWO')=='1' RND=7
  start(tonumber(os.getenv('STG')),two) bot(1) if two then bot(2) end
  hooks[#hooks+1]=function() if two then w8(0x3614,30) w8(0x3615,30) else w8(0xc2c,0x30) end end
  local t0,sum,n=0,0,0
  T4=mem:install_write_tap(0xa00f2,0xa00f3,'t2',function(o,d,m) local now=manager.machine.time:as_double()
   if (d&0xff)==0xff then t0=now elseif t0>0 then sum=sum+(now-t0)*55.0;n=n+1; t0=0 end end)
  local s='' for i=1,25 do F(200) s=s..string.format('%d:%.2f ',i*200,sum/n) sum=0 n=0 end print(s) end
