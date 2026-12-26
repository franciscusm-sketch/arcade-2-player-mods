"""Cifrado Kabuki de Pang (World). dec_op/dec_data y sus inversas, por tablas."""
K1=0x01234567;K2=0x76543210;AK=0x6548;XK=0x24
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
    import numpy as np
    A=np.concatenate([np.arange(0x8000),np.zeros(0x8000,int),0x8000+(np.arange(0x40000)&0x3fff)]);R=np.frombuffer(bytes(raw),np.uint8).astype(int)
    def sw(s,b,on):return np.where(on,(s&~(3<<b)&255)|((s>>b&1)<<(b+1))|((s>>(b+1)&1)<<b),s)
    def b1(s,k,sel):
        for i in range(4):s=sw(s,2*i,sel>>((k>>4*i)&7)&1)
        return s
    def b2(s,k,sel):
        for i in range(4):s=sw(s,2*i,sel>>((k>>4*(3-i))&7)&1)
        return s
    def d(sel):
        lo,hi=sel&255,sel>>8&255
        s=rol(b1(R,K1&0xffff,lo));s=b2(s,K1>>16,lo)^XK;s=b2(rol(s),K2&0xffff,hi);s=b1(rol(s),K2>>16,hi)
        s[0x8000:0x10000]=0;return s.astype(np.uint8).tobytes()
    return d(so(A)),d(sd(A))
