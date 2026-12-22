import sys
from run import *
for p in sys.argv[1:]:
    print('\n'.join(l for l in run('ch.lua',rom='/home/claude/hh/h2',env={'PAR':p},extra=['-debug','-debugger','none']).split('\n') if 'CH ' in l or 'ERR' in l))
print([l for l in run("function main() F(5) end",rom='/home/claude/hh/h2',extra=['-cheat','-cheatpath','/home/claude/hh/out/cheat']).split('\n') if 'heat' in l or 'xml' in l])
