local function T(n,c,x) print((c and '  OK    ' or '  FALLO ')..n..' '..(c and '' or tostring(x or ''))) end
function main()
 start(0,false) F(100) T('partida de uno',r8(0x360f)==0 and r8(0x3f00)==0) tap('S2') F(20) T('P2 sin credito no entra',r8(0x360f)==0)
 local sc=r16(0xa44) tap('C1') F(20) tap('S2') F(60) T('P2 entra a mitad',r8(0x360f)==1 and r8(0x3619)==1 and r8(0xa57)==3 and r8(0x29)==0) snap()
 F(120) local x=s16(0x3602) hold('R2',true) F(25) hold('R2',false) T('P2 se mueve',s16(0x3602)>x)
 bot(2) hooks[#hooks+1]=function() w8(0x3614,35) w8(0x3615,35) end F(1500) T('puntos solo para quien pega (P2 juega, P1 quieto)',r16(0xa44)==sc and r16(0xa54)>0,r16(0xa44)..' '..r16(0xa54))
 local s=r16(0x996) T('avanza de tramo con P1 parado (se reune)',s>0,s) snap() T('vivos',r8(0x3618)==1 and r8(0x3619)==1)
end
