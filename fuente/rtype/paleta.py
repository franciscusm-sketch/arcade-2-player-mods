# Paleta de la nave de P2 (id 6C), a partir de la original (id 2).
# 2 blanco, 3-5 cabina, 6-7 rojos, 8-A casco, B-D dorados
G={2:(28,31,24),3:(18,6,0),4:(25,10,0),5:(31,20,2),6:(0,8,26),7:(12,20,31),8:(3,10,4),9:(6,17,7),10:(11,23,11)}
for i,c in G.items(): pal[i]=list(c)
# FORCE
# force y bits de P2 (id 6D), a partir de la comun (id 56): el nucleo naranja pasa a azul
for i,c in {7:(0,5,8),8:(0,8,12),10:(0,3,18),11:(1,10,26),12:(3,21,31),13:(13,28,31),14:(25,31,31)}.items(): pf[i]=list(c)
