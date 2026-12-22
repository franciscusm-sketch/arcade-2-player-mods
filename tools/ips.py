import struct,zlib
def make(a,b):
    assert len(a)==len(b)
    o=bytearray(b'PATCH'); i=0; n=len(a)
    while i<n:
        if a[i]==b[i]: i+=1; continue
        j=i
        while j<n and j-i<0xffff and (a[j]!=b[j] or (j+3<n and (a[j+1]!=b[j+1] or a[j+2]!=b[j+2]))): j+=1
        s=i
        if s==0x454f46: s-=1
        o+=s.to_bytes(3,'big')+(j-s).to_bytes(2,'big')+b[s:j]; i=j
    return bytes(o+b'EOF')
def apply(a,p):
    c=bytearray(a); assert p[:5]==b'PATCH'; k=5
    while p[k:k+3]!=b'EOF':
        off=int.from_bytes(p[k:k+3],'big'); l=int.from_bytes(p[k+3:k+5],'big'); k+=5
        if l==0:
            rl=int.from_bytes(p[k:k+2],'big'); c[off:off+rl]=bytes([p[k+2]])*rl; k+=3
        else: c[off:off+l]=p[k:k+l]; k+=l
    return bytes(c)
crc=lambda d:'%08x'%(zlib.crc32(d)&0xffffffff)
