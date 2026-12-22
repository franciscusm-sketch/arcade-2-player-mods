function main() local two=os.getenv('TWO')=='1' RND=7
  start(tonumber(os.getenv('STG')),two) bot(1) if two then bot(2) end
  hooks[#hooks+1]=function() if two then w8(0x3614,30) w8(0x3615,30) else w8(0xc2c,0x30) end end
  F(tonumber(os.getenv('T0') or '600'))
  manager.machine.debugger:command('trace /tmp/tr.txt,maincpu,noloop,{tracelog "~%d\n",totalcycles}') F(60) manager.machine.debugger:command('trace off') F(1) snap() end
