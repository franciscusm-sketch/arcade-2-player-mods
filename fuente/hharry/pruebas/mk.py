import sys
d='/home/claude/hh/roms/hharry/'
r=bytearray(0x80000)
r[0:0x40000:2]=open(d+'gen=m81=_a-l0-v.ic68','rb').read()
r[1:0x40000:2]=open(d+'gen=m81=_a-h0-v.ic59','rb').read()
r[0x60000::2]=open(d+'gen=m81=_a-l1-0.ic67','rb').read()
r[0x60001::2]=open(d+'gen=m81=_a-h1-0.ic58','rb').read()
open('/home/claude/hh/work/orig.bin','wb').write(r)
# runs
i=0
while i<0x80000:
    j=i
    while j<0x80000 and r[j]==r[i]: j+=1
    if j-i>=256: print(hex(i),hex(j),hex(r[i]),j-i)
    i=j
print(r[0x7fff0:].hex())
