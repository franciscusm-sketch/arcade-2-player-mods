"""Cifrado Kabuki de Super Pang (World). dec_op/dec_data y sus inversas, por tablas."""
K1=0x45670123;K2=0x45670123;AK=0x5852;XK=0x43
def _sw(s,b): return (s&~(3<<b)&255)|((s>>b&1)<<(b+1))|((s>>(b+1)&1)<<b)
def _b1(s,k,sel):
    for i in range(4):
        if sel>>((k>>4*i)&7)&1:s=_sw(s,2*i)
    return s
def _b2(s,k,sel):
    for i in range(4):
        if sel>>((k>>4*(3-i))&7)&1:s=_sw(s,2*i)
    return s
rol=lambda s:(s<<1&255)|s>>7
def bd(s,sel):
    lo,hi=sel&255,sel>>8&255
    s=rol(_b1(s,K1&0xffff,lo));s=_b2(s,K1>>16,lo)^XK;s=_b2(rol(s),K2&0xffff,hi);return _b1(rol(s),K2>>16,hi)
_c={}
def tab(sel):
    sel&=0xffff
    if sel not in _c:
        d=bytes(bd(i,sel) for i in range(256));e=bytearray(256)
        for i,v in enumerate(d):e[v]=i
        _c[sel]=(d,bytes(e))
    return _c[sel]
so=lambda a:a+AK
sd=lambda a:(a^0x1fc0)+AK+1
dec_op=lambda b,a:tab(so(a))[0][b]
dec_data=lambda b,a:tab(sd(a))[0][b]
enc_op=lambda b,a:tab(so(a))[1][b]
enc_data=lambda b,a:tab(sd(a))[1][b]
def decode(raw):
    """raw: 0x50000 (region maincpu). -> (op,data) de 0x50000"""
    op=bytearray(0x50000);da=bytearray(0x50000)
    for i in range(0x8000):op[i]=dec_op(raw[i],i);da[i]=dec_data(raw[i],i)
    for i in range(0x10000,0x50000):
        a=0x8000+(i&0x3fff);op[i]=dec_op(raw[i],a);da[i]=dec_data(raw[i],a)
    return bytes(op),bytes(da)
