| Magician Lord (Neo Geo, maglord) - 2 jugadores simultaneos.  a6=$100000
| P = jugador principal (objeto $4000, contexto cargado); S = el otro (objeto $4080, contexto en SH)
| La identidad (mando, color, marcador, puntos) sale del numero de jugador, bit 7 de $3820, nunca del hueco.
	.equ	PO,0x4000
	.equ	SO,0x4080
	.equ	SIM,0x3d00	| 1 = los dos en partida a la vez
	.equ	G2,0x3d01	| la partida ha sido a dos (continuar y records)
	.equ	RUN,0x3d02	| dueno del objeto en curso (0 = enemigo, 1/2 = jugador)
	.equ	CUR,0x3d03	| 1 = esta cargado el contexto de S
	.equ	PN,0x3d04	| numero del principal (1/2)
	.equ	SN,0x3d05
	.equ	RT,0x3d06	| cuenta para reaparecer
	.equ	TY,0x3d08	| posicion del objetivo del enemigo en curso
	.equ	TX,0x3d0a
	.equ	FY,0x3d0c	| foco de la camara
	.equ	FX,0x3d0e
	.equ	AIR,0x3d10
	.equ	ALP,0x3d11	| vivos
	.equ	ALS,0x3d12
	.equ	STF,0x3d13	| recien salido del estado 0
	.equ	PT,0x3d14	| fotogramas empujando contra el tope
	.equ	OFT,0x3d16	| fotogramas fuera de pantalla
	.equ	SCY,0x3d18
	.equ	SCX,0x3d1a
	.equ	GOT,0x3d1c	| letrero GAME OVER del que ha salido
	.equ	GOS,0x3d1e
	.equ	LINK,0x3d1f
	.equ	HOF,0x3d20	| desplazamiento de los textos de $7796
	.equ	PUP,0x3d22	| este fotograma empuja P / S
	.equ	PUS,0x3d23
	.equ	SH,0x3d24	| contexto del otro (14 bytes)
	.equ	NP,0x3d34	| mitades de posicion (P: y,x  S: y,x)
	.equ	OWN,0x3d40	| dueno de cada objeto (128)
	.equ	SEPX,0x7c00
	.equ	TOP,0x6c00

	.text
	.globl _start
_start:
| ---------------------------------------------------------------- bucle de objetos ($9322)
h_loop:	move.w	(a0)+,d0
	move.w	(a0),d1
	addq.l	#4,sp
	lea	0x500(a6),a0
	adda.w	d0,a0
	sub.w	d0,d1
	lsr.w	#1,d1
1:	move.w	(a0)+,d0
	tst.b	0x28(a6,d0.w)
	beq.s	3f
	movem.l	d1/a0,-(sp)
	lea	(a6,d0.w),a5
	move.l	PO(a6),TY(a6)
	tst.b	SIM(a6)
	bne.s	sim
2:	movea.l	4(a5),a0
	jsr	(a0)
	movem.l	(sp)+,d1/a0
3:	dbra	d1,1b
	tst.b	CUR(a6)
	beq.s	4f
	bsr	swapctx
4:	rts
sim:	move.w	d0,d2
	subi.w	#0x4000,d2
	lsr.w	#7,d2
	lea	OWN(a6),a1
	move.b	(a1,d2.w),d2
	beq.s	enem
	bsr	curn		| d3 = numero cargado
	cmp.b	d3,d2
	beq.s	1f
	bsr	swapctx
1:	move.b	d2,RUN(a6)
	cmpi.w	#SO,d0
	bhi.s	3f
	bne.s	2f
	tst.l	0x39fc(a6)	| el reloj lo descuenta la rutina del jugador: una vez por fotograma
	beq.s	2f
	addq.l	#1,0x39fc(a6)
2:	move.w	(a5),d2		| fuera por arriba: congelado (no hay suelo que mirar)
	cmpi.w	#0x7200,d2
	bcs.s	3f
	cmpi.w	#0xd000,d2
	bcc.s	3f
	cmpi.l	#0xd190,4(a5)	| (si se esta muriendo, sigue)
	beq.s	4f
3:	movea.l	4(a5),a0
	jsr	(a0)
4:	clr.b	RUN(a6)
simx:	movem.l	(sp)+,d1/a0
	dbra	d1,simn
	tst.b	CUR(a6)
	beq.s	1f
	bsr	swapctx
1:	rts
simn:	move.w	(a0)+,d0
	tst.b	0x28(a6,d0.w)
	bne.s	1f
	dbra	d1,simn
	tst.b	CUR(a6)
	beq.s	2f
	bsr	swapctx
2:	rts
1:	movem.l	d1/a0,-(sp)
	lea	(a6,d0.w),a5
	bra	sim
enem:	tst.b	CUR(a6)
	beq.s	1f
	bsr	swapctx
1:	| objetivo: el vivo mas cercano
	move.l	PO(a6),TY(a6)
	tst.b	ALS(a6)
	beq.s	8f
	tst.b	ALP(a6)
	beq.s	7f
	move.w	(a5),d2
	addi.w	#0x2000,d2
	lsr.w	#1,d2
	move.w	2(a5),d3
	addi.w	#0x3000,d3
	lsr.w	#1,d3
	lea	NP(a6),a1
	bsr.s	dist
	move.w	d4,d5
	bsr.s	dist
	cmp.w	d5,d4
	bcc.s	8f
7:	move.l	SO(a6),TY(a6)
8:	movea.l	4(a5),a0
	jsr	(a0)
	bra	simx
dist:	move.w	(a1)+,d4
	sub.w	d2,d4
	bpl.s	1f
	neg.w	d4
1:	move.w	(a1)+,d1
	sub.w	d3,d1
	bpl.s	2f
	neg.w	d1
2:	add.w	d1,d4
	rts
curn:	move.b	PN(a6),d3
	tst.b	CUR(a6)
	beq.s	1f
	move.b	SN(a6),d3
1:	rts
| ---------------------------------------------------------------- contexto
swapctx: movem.l d0-d1/a0-a1,-(sp)
	lea	SH(a6),a0
	lea	0x3824(a6),a1
	move.l	(a0),d0
	move.l	(a1),(a0)+
	move.l	d0,(a1)+
	move.w	(a0),d0
	move.w	(a1),(a0)+
	move.w	d0,(a1)
	lea	0x3908(a6),a1
	move.l	(a0),d0
	move.l	(a1),(a0)+
	move.l	d0,(a1)
	lea	0x3920(a6),a1
	move.w	(a0),d0
	move.w	(a1),(a0)+
	move.w	d0,(a1)
	lea	0x3823(a6),a1
	move.b	(a0),d0
	move.b	(a1),(a0)
	move.b	d0,(a1)
	eori.b	#1,CUR(a6)
	bsr.s	tog
	movem.l	(sp)+,d0-d1/a0-a1
	rts
tog:	bchg	#7,0x3820(a6)
setf:	move.l	a4,-(sp)
	lea	0x3b00(a6),a4
	tst.b	0x3820(a6)
	bpl.s	1f
	lea	0x3c00(a6),a4
1:	move.l	a4,0x383c(a6)
	movea.l	(sp)+,a4
	rts
| cambio completo: S pasa a ser el principal (contexto cargado: el de P, y al salir, el del nuevo P)
fullswap: movem.l d0-d1/a0-a1,-(sp)
	lea	PO(a6),a0
	lea	SO(a6),a1
	moveq	#31,d1
1:	move.l	(a0),d0
	move.l	(a1),(a0)+
	move.l	d0,(a1)+
	dbra	d1,1b
	move.b	0x3826(a6),SH+2(a6)	| la marca de escena es de los dos
	bsr	swapctx
	clr.b	CUR(a6)
	move.w	PN(a6),d0
	ror.w	#8,d0
	move.w	d0,PN(a6)
	move.w	d0,OWN(a6)
	move.b	ALP(a6),d0
	move.b	ALS(a6),ALP(a6)
	move.b	d0,ALS(a6)
	move.w	PUP(a6),d0
	ror.w	#8,d0
	move.w	d0,PUP(a6)
	clr.w	PT(a6)
	move.l	PO(a6),SCY(a6)
	movem.l	(sp)+,d0-d1/a0-a1
	rts
| ---------------------------------------------------------------- crear objeto: apunta el dueno ($9390)
h_own:	move.w	d0,d2
	subi.w	#0x4000,d2
	lsr.w	#7,d2
	lea	OWN(a6),a1
	move.b	RUN(a6),(a1,d2.w)
	move.w	#0x80,d2
	lea	(a6,d0.w),a1
	move.l	(a0)+,(a1)+
	rts
| ---------------------------------------------------------------- disparos: huecos $4100-$4980, limite por jugador
cnt:	movem.l	d0/d2/a0-a1,-(sp)	| d1 = objetos propios vivos en los 18 huecos
	bsr	curn2
	lea	0x4128(a6),a0
	lea	OWN+2(a6),a1
	moveq	#17,d0
	moveq	#0,d1
1:	tst.b	(a0)
	beq.s	2f
	cmp.b	(a1),d2
	bne.s	2f
	addq.w	#1,d1
2:	addq.l	#1,a1
	lea	0x80(a0),a0
	dbra	d0,1b
	movem.l	(sp)+,d0/d2/a0-a1
	rts
curn2:	move.b	PN(a6),d2
	tst.b	CUR(a6)
	beq.s	1f
	move.b	SN(a6),d2
1:	rts
lim:	cmpi.w	#7,d0
	bls.s	1f
	moveq	#7,d0
1:	rts
h_shot:	andi.w	#0x1f,d0
	tst.b	SIM(a6)
	beq.s	1f
	bsr.s	lim
	bsr.s	cnt
	cmp.w	d0,d1
	bhi.s	shno
	moveq	#17,d0
1:	move.w	#0x4100,d1
2:	tst.b	0x28(a6,d1.w)
	beq.s	3f
	addi.w	#0x80,d1
	dbra	d0,2b
shno:	move.l	20(sp),d0	| cuatro disparos guardan d0-d1 antes de pedir hueco: si no hay, el original vuelve a basura
	cmpi.l	#0x11874,d0
	beq.s	4f
	cmpi.l	#0x118b8,d0
	beq.s	4f
	cmpi.l	#0x118fc,d0
	beq.s	4f
	cmpi.l	#0x11946,d0
	beq.s	4f
	moveq	#-1,d0
	rts
4:	addq.l	#4,sp
	movem.l	(sp)+,d4-d6/a3
	lea	12(sp),sp
	rts
3:	move.w	d1,d0
	subi.w	#0x4000,d0
	lsr.w	#7,d0
	lea	OWN(a6),a1
	move.b	RUN(a6),(a1,d0.w)
	lea	(a6,d1.w),a1
	moveq	#0,d0
	move.l	d0,(a1)
	move.l	d0,4(a1)
	move.l	d0,8(a1)
	move.l	d0,12(a1)
	move.l	d0,16(a1)
	move.w	#5,0x20(a1)
	move.l	d0,0x22(a1)
	move.l	#0xffff8000,0x26(a1)
	moveq	#0,d0
	rts
h_free:	tst.b	SIM(a6)
	bne.s	3f
	move.w	#0x4100,d1
	move.w	#0x80,d2
1:	tst.b	0x28(a6,d1.w)
	beq.s	2f
	add.w	d2,d1
	dbra	d0,1b
2:	rts
3:	bsr	lim
	bsr	cnt
	cmp.w	d0,d1
	bls.s	4f
	moveq	#1,d2
	rts
4:	moveq	#0,d2
	rts
h_clr:	tst.b	SIM(a6)
	bne.s	clown
	moveq	#0x11,d0
	lea	0x4100(a6),a0
1:	clr.b	0x28(a0)
	lea	0x80(a0),a0
	dbra	d0,1b
	rts
clown:	movem.l	d2/a1,-(sp)
	bsr	curn2
	lea	OWN+2(a6),a1
	lea	0x4100(a6),a0
	moveq	#0x11,d0
1:	cmp.b	(a1)+,d2
	bne.s	2f
	clr.b	0x28(a0)
2:	lea	0x80(a0),a0
	dbra	d0,1b
	movem.l	(sp)+,d2/a1
	rts
h_ac3c:	tst.b	SIM(a6)
	bne.s	1f
	jmp	0x2ac3c
1:	movem.l	d0/a0,-(sp)
	bsr.s	clown
	movem.l	(sp)+,d0/a0
	rts
| objeto del jugador cargado -> a0
curo:	lea	PO(a6),a0
	tst.b	CUR(a6)
	beq.s	1f
	lea	SO(a6),a0
1:	rts
h_ch28:	move.l	a0,-(sp)	| $117ac
	bsr.s	curo
	tst.b	0x28(a0)
	movea.l	(sp)+,a0
	rts
h_chy:	move.l	a0,-(sp)	| $117ce
	bsr.s	curo
	move.w	(a0),d0
	add.w	0x74(a0),d0
	movea.l	(sp)+,a0
	rts
h_chx:	move.l	a0,-(sp)	| $117da
	bsr.s	curo
	move.w	2(a0),d1
	sub.w	0x76(a0),d1
	movea.l	(sp)+,a0
	rts
h_ckp:	move.l	a2,-(sp)	| $2c652: punto de control de cada uno
	lea	PO(a6),a2
	tst.b	CUR(a6)
	beq.s	1f
	lea	SO(a6),a2
1:	move.l	(a2),(a0)+
	movea.l	(sp)+,a2
	move.b	0xc1e(a6),0xd(a1)
	rts
| ---------------------------------------------------------------- puntos y vida extra al autor ($2e90a)
h_score: clr.b	0x20(a5)
	tst.b	SIM(a6)
	beq.s	9f
	tst.b	RUN(a6)
	bne.s	9f
	move.b	0x31(a5),d0
	beq.s	9f
	move.b	0x3820(a6),d1
	eor.b	d0,d1
	bpl.s	9f
	addq.l	#4,sp
	bsr	tog
	bsr.s	8f
	move.w	sr,-(sp)
	bsr	tog
	move.w	(sp)+,ccr
	rts
8:	move.b	0x31(a5),d0
	jmp	0x2e912
9:	move.b	0x31(a5),d0
	rts
| ---------------------------------------------------------------- "quien me ha tocado" ($2e8b4): el que toca pasa a principal
h_door:	move.b	0x31(a5),d0
	tst.b	SIM(a6)
	beq.s	1f
	btst	#5,d0
	beq.s	1f
	move.w	d1,-(sp)
	move.b	0x3820(a6),d1
	eor.b	d0,d1
	bpl.s	2f
	tst.b	SO+0x28(a6)
	beq.s	2f
	bsr	fullswap
2:	move.w	(sp)+,d1
1:	btst	#5,d0
	rts
h_finj:	clr.b	SIM(a6)
	jmp	0x2328e
h_vuelo: move.l	#0x280f8,PO+4(a6)	| tras el jefe 7 los dos salen volando
	tst.b	SIM(a6)
	beq.s	1f
	move.l	#sube,SO+4(a6)
1:	rts
sube:	cmpi.b	#6,0xb01(a6)
	bcs.s	1f
	cmpi.w	#0xa000,(a5)
	bcc.s	1f
	move.w	#0x800,0xc(a5)
	jmp	0x943a
1:	rts
h_s1:	subq.w	#1,PO(a6)
	tst.b	SIM(a6)
	beq.s	1f
	subq.w	#1,SO(a6)
1:	rts
h_s80:	subi.w	#0x80,PO(a6)
	tst.b	SIM(a6)
	beq.s	1f
	subi.w	#0x80,SO(a6)
1:	rts
h_lift:	move.w	#0x2a,PO+0x70(a6)
	move.b	#1,LINK(a6)
	rts
h_unl:	clr.w	PO+0x70(a6)
	move.w	#0x300,PO+0xc(a6)
	rts
| ---------------------------------------------------------------- limites al moverse ($dab4)  d6,d7 = y,x de antes
h_move:	tst.b	SIM(a6)
	bne.s	1f
	move.w	(a5),d0
	subi.w	#0x1800,d0
	bcs.s	die
	move.w	2(a5),d0
	bpl.s	2f
	move.w	d7,2(a5)
2:	rts
die:	jmp	0xd5fe
1:	movem.l	d1-d3/a0-a1,-(sp)
	lea	SO(a6),a0
	lea	PUP(a6),a1
	move.b	ALS(a6),d3
	tst.b	CUR(a6)
	beq.s	1f
	lea	PO(a6),a0
	addq.l	#1,a1
	move.b	ALP(a6),d3
1:	move.w	(a5),d0
	cmpi.w	#0xd000,d0
	bcc.s	mdie
	cmpi.w	#0x1800,d0
	bcc.s	2f
	tst.w	0xc12(a6)	| mientras la camara aun puede bajar no es un foso
	beq.s	mdie
2:	cmpi.w	#TOP,d0
	bcs.s	3f
	cmp.w	d6,d0
	bls.s	3f
	move.w	d6,(a5)
	clr.w	0xc(a5)
	sub.w	(a0),d0
	cmpi.w	#0x3000,d0
	bcs.s	3f
	tst.b	d3
	beq.s	3f
	st	(a1)
3:	move.w	2(a5),d0
	cmp.w	d7,d0
	beq.s	9f
	move.w	d0,d1
	sub.w	d7,d1
	bmi.s	5f
	cmpi.w	#0x9c00,d0	| a la derecha
	bcc.s	8f
	tst.b	d3
	beq.s	9f
	sub.w	2(a0),d0
	bcs.s	9f
	bra.s	6f
5:	cmpi.w	#0xe000,d0	| a la izquierda
	bcc.s	8f
	cmpi.w	#0x400,d0
	bcs.s	8f
	tst.b	d3
	beq.s	9f
	move.w	2(a0),d1
	sub.w	d0,d1
	bcs.s	9f
	move.w	d1,d0
6:	cmpi.w	#SEPX,d0
	bls.s	9f
	st	(a1)
8:	move.w	d7,2(a5)
9:	movem.l	(sp)+,d1-d3/a0-a1
	rts
mdie:	movem.l	(sp)+,d1-d3/a0-a1
	jmp	0xd5fe
| ---------------------------------------------------------------- foco de la camara ($173d2)
h_cam:	clr.b	0xcac(a6)
	clr.w	0xc12(a6)
	move.l	PO(a6),FY(a6)
	move.b	0x3824(a6),AIR(a6)
	tst.b	SIM(a6)
	bne.s	1f
	rts
1:	movem.l	d0-d3/a0-a1,-(sp)
	clr.b	ALP(a6)
	clr.b	ALS(a6)
	bsr	fichas		| a0 = ficha P, a1 = ficha S
	tst.b	PO+0x28(a6)
	beq.s	2f
	tst.b	7(a0)
	sne	ALP(a6)
2:	tst.b	SO+0x28(a6)
	beq.s	3f
	tst.b	7(a1)
	sne	ALS(a6)
3:	lea	NP(a6),a0
	lea	PO(a6),a1
	bsr	half
	lea	SO(a6),a1
	bsr	half
	tst.b	LINK(a6)
	bne.s	9f
	tst.b	ALS(a6)
	beq.s	9f
	tst.b	ALP(a6)
	bne.s	4f
	move.l	SO(a6),FY(a6)
	move.b	SH(a6),AIR(a6)
	bra.s	9f
4:	move.w	PO+2(a6),d0
	add.w	SO+2(a6),d0
	roxr.w	#1,d0
	move.w	d0,FX(a6)
	move.w	PO(a6),d0
	bsr.s	noneg
	move.w	d0,d1
	move.w	SO(a6),d0
	bsr.s	noneg
	cmp.w	d0,d1		| d1 el de abajo, d0 el de arriba
	bls.s	5f
	exg	d0,d1
	bra.s	6f		| arriba P
5:	move.b	SH(a6),AIR(a6)	| arriba S
6:	add.w	d1,d0
	roxr.w	#1,d0
	move.w	d1,d2
	addi.w	#0x1800,d2
	cmp.w	d2,d0
	bls.s	7f
	move.w	d2,d0
7:	move.w	#0x2800,d2	| el de abajo no puede quedarse sin pantalla: baja mas deprisa
	sub.w	d1,d2
	bls.s	8f
	lsl.w	#2,d2
	sub.w	d2,d0
	bcc.s	8f
	moveq	#0,d0
8:	move.w	d0,FY(a6)
9:	cmpi.w	#0x7200,FY(a6)	| si todos estan por encima de la pantalla, sube aunque vayan por el aire
	bcs.s	1f
	cmpi.w	#0xd000,FY(a6)
	bcc.s	1f
	clr.b	AIR(a6)
1:	movem.l	(sp)+,d0-d3/a0-a1
	rts
half:	move.w	(a1)+,d0
	addi.w	#0x2000,d0
	lsr.w	#1,d0
	move.w	d0,(a0)+
	move.w	(a1),d0
	addi.w	#0x3000,d0
	lsr.w	#1,d0
	move.w	d0,(a0)+
	rts
noneg:	cmpi.w	#0xd000,d0
	bcs.s	1f
	moveq	#0,d0
1:	rts
fichas:	lea	0x3b00(a6),a0
	lea	0x3c00(a6),a1
	cmpi.b	#1,PN(a6)
	beq.s	1f
	exg	a0,a1
1:	rts
| ---------------------------------------------------------------- estado 0 ($c2fa) y partida nueva ($c25e)
h_st0:	clr.b	SIM(a6)
	clr.w	HOF(a6)
	clr.b	LINK(a6)
	clr.w	RT(a6)
	move.b	#1,STF(a6)
	tst.b	0x3820(a6)
	bpl.s	1f
	move.l	#0xc30a,(sp)
1:	rts
h_card:	move.b	0x3820(a6),d0	| con los dos en partida, la tarjeta no dice de quien es el turno
	andi.b	#3,d0
	cmpi.b	#3,d0
	bne.s	1f
	move.l	#0xcc9a,(sp)
	rts
1:	tst.b	0x3820(a6)
	bpl.s	2f
	move.l	#0xcc86,(sp)
2:	rts
h_new:	clr.l	0xc24(a6)
	clr.b	0xc05(a6)
	clr.w	SIM(a6)
	clr.w	GOT(a6)
	rts
| ---------------------------------------------------------------- una vez por fotograma en partida ($c77a). Z=1: han caido todos
h_mgr:	bsr	setf
	tst.b	SIM(a6)
	bne	msim
	jsr	pal2
	jsr	gotxt
	move.b	0x3820(a6),d0
	andi.b	#3,d0
	cmpi.b	#3,d0
	bne.s	8f
	tst.b	PO+0x28(a6)
	beq.s	8f
	tst.b	0x3826(a6)
	bne.s	8f
	movea.l	0x383c(a6),a0
	tst.b	7(a0)
	beq.s	8f
	bsr	activa
8:	clr.b	STF(a6)
	tst.b	PO+0x28(a6)
	rts
activa:	lea	SIM(a6),a0
	move.b	STF(a6),-(sp)
	moveq	#47,d0
1:	clr.l	(a0)+
	dbra	d0,1b
	move.w	#0x0102,d0
	tst.b	0x3820(a6)
	bpl.s	2f
	move.w	#0x0201,d0
2:	move.w	d0,PN(a6)
	move.w	d0,OWN(a6)
	move.w	#0x0101,SIM(a6)
	ori.b	#3,0xc6f(a6)
	move.l	PO(a6),SCY(a6)
	jsr	0x776e
	bsr	coloca
	tst.b	(sp)+
	beq.s	3f
	cmpi.w	#0x1400,SO+2(a6)	| al empezar fase, un poco detras
	bcs.s	4f
	subi.w	#0x0a00,SO+2(a6)
3:	rts
4:	addi.w	#0x0a00,SO+2(a6)
	rts
| coloca a S junto a P (nuevo, reaparecido o reunido)
coloca:	bsr	swapctx
	lea	SO(a6),a5
	movea.l	a5,a0
	moveq	#31,d0
1:	clr.l	(a0)+
	dbra	d0,1b
	move.l	PO(a6),(a5)
	move.l	#0xd190,4(a5)
	move.w	#6,0x20(a5)
	move.l	#0xffff8000,0x26(a5)
	move.b	PO+0x6c(a6),d0
	move.b	d0,0x6c(a5)
	beq.s	5f
	bset	#7,0x21(a5)
5:	movea.l	0x383c(a6),a4
	tst.b	7(a4)
	bne.s	2f
	move.b	0xb(a4),5(a4)
	moveq	#0,d0
	move.b	0xc63(a6),d0
	lea	0x14d5e,a0
	move.b	(a0,d0.w),7(a4)
	clr.b	4(a4)
2:	clr.b	0xf(a4)
	clr.b	0xa(a4)
	move.b	#0xa0,9(a4)
	clr.l	0x3824(a6)
	clr.b	0x3828(a6)
	clr.w	0x3920(a6)
	clr.l	0x3908(a6)
	jsr	0xd752
	move.w	PO+0x6e(a6),d0	| si el otro esta en una escalera, tambien
	cmpi.w	#0x1e,d0
	beq.s	3f
	cmpi.w	#0xe,d0
	bcs.s	4f
	cmpi.w	#0x11,d0
	bhi.s	4f
3:	move.w	d0,0x6e(a5)
4:	clr.w	PT(a6)
	clr.w	OFT(a6)
	bsr	swapctx
	rts

msim:	jsr	pal2
	jsr	gotxt
	bsr	fichas
	move.b	9(a0),d0	| escena de victoria: los dos a salvo
	cmpi.b	#0xff,d0
	bne.s	1f
	tst.b	7(a0)
	beq.s	1f
	move.b	d0,9(a1)
1:	tst.b	PO+0x28(a6)
	bne.s	pviva
	| P ya no esta
	tst.b	SO+0x28(a6)
	beq	ambos
	tst.b	7(a1)
	beq	vivo		| S se esta muriendo: espera
	tst.w	RT(a6)
	bne	vivo
	bsr	fullswap
	bsr	fichas
	bra.s	sfuera
pviva:	tst.b	SO+0x28(a6)
	bne.s	dos
	tst.b	7(a1)
	beq.s	sfuera
	tst.b	0x3826(a6)	| lo borro un cambio de sala, no una muerte
	bne	vivo
	bsr	coloca
	bra	vivo
| S esta muerto y P no
sfuera:	tst.b	7(a0)
	beq	vivo		| P se esta muriendo
	tst.w	RT(a6)
	bne.s	2f
	tst.b	(a1)
	bne.s	1f
	move.w	PO(a6),d0
	bsr	arriba
	bne	vivo
	bra	sale
1:
	subq.b	#1,(a1)
	move.w	#200,RT(a6)
2:	tst.b	0x3826(a6)
	bne	vivo
	subq.w	#1,RT(a6)
	beq.s	4f
	cmpi.w	#140,RT(a6)
	bhi	vivo
	tst.b	0x3824(a6)	| espera a que el otro pise suelo (como mucho, el resto de la cuenta)
	bne	vivo
	cmpi.w	#0x2400,PO(a6)
	bcs	vivo
4:	clr.w	RT(a6)
	bsr	coloca
	bra	vivo
| los dos en pantalla
dos:	clr.w	RT(a6)
	tst.b	0x3826(a6)
	beq.s	2f
	tst.b	SH+2(a6)
	bne.s	1f
	tst.b	SH(a6)		| si va por el aire, que antes caiga
	bne.s	1f
	move.b	#1,SH+2(a6)
1:	tst.b	0xcbc(a6)
	bne.s	3f
	cmpi.b	#5,0xc1e(a6)
	bne	escx
3:	move.w	PO(a6),d0	| puerta o salida: S hace lo mismo que P
	sub.w	SCY(a6),d0
	add.w	d0,SO(a6)
	move.w	PO+2(a6),d0
	sub.w	SCX(a6),d0
	add.w	d0,SO+2(a6)
	move.w	PO+0x26(a6),SO+0x26(a6)
	bra	escx
2:	tst.b	SH+2(a6)
	beq.s	4f
	clr.b	SH+2(a6)
	bsr	coloca		| fin de la escena: juntos otra vez
	bra	escx
4:	tst.b	LINK(a6)
	beq.s	6f
	tst.w	PO+0x70(a6)
	beq.s	5f
	move.l	PO(a6),SO(a6)
	subi.w	#0x600,SO+2(a6)
	move.w	#0x2a,SO+0x70(a6)
	clr.w	SO+0xc(a6)
	bra	escx
5:	clr.b	LINK(a6)
	clr.w	SO+0x70(a6)
	move.w	#0x300,SO+0xc(a6)
	bra.s	escx
6:	tst.b	7(a0)
	beq.s	escx
	tst.b	7(a1)
	beq.s	escx
	| fuera por arriba
	move.w	PO(a6),d0
	bsr.s	arriba
	beq.s	7f
	addq.w	#1,OFT(a6)
	cmpi.w	#40,OFT(a6)
	bcs.s	escx
	tst.b	SH(a6)		| el de abajo aun cae: puede ser un foso
	bne.s	escx
	bsr	fullswap
	bsr	coloca
	bra.s	escx
7:	move.w	SO(a6),d0
	bsr.s	arriba
	beq.s	8f
	addq.w	#1,OFT(a6)
	cmpi.w	#40,OFT(a6)
	bcs.s	escx
	tst.b	0x3824(a6)
	bne.s	escx
	bsr	coloca
	bra.s	escx
8:	clr.w	OFT(a6)
	| uno empuja contra el tope y el otro no
	move.b	PUP(a6),d0
	move.b	PUS(a6),d1
	eor.b	d0,d1
	beq.s	9f
	addq.w	#1,PT(a6)
	cmpi.w	#45,PT(a6)
	bcs.s	escx
	tst.b	d0
	bne.s	1f
	bsr	fullswap
1:	bsr	coloca
	bra.s	escx
9:	clr.w	PT(a6)
escx:	clr.w	PUP(a6)
	move.l	PO(a6),SCY(a6)
vivo:	clr.b	STF(a6)
	moveq	#1,d0
	rts
arriba:	cmpi.w	#0x7200,d0
	bcs.s	1f
	cmpi.w	#0xd000,d0
	bcc.s	1f
	moveq	#1,d0
	rts
1:	moveq	#0,d0
	rts
| S se queda sin vidas y P sigue
sale:	bsr	fuera
	bsr	unsim
	bra.s	vivo
fuera:	moveq	#0,d1		| fuera S: puede volver con START y credito
	move.b	SN(a6),d1
	move.b	d1,GOS(a6)
	move.w	#360,GOT(a6)
	subq.b	#1,d1
	bclr	d1,0x3820(a6)
	lea	0x10fdb6,a4
	move.b	#2,(a4,d1.w)
	clr.b	0xf(a1)
	rts
unsim:	clr.b	SIM(a6)
	clr.b	RUN(a6)
	clr.w	RT(a6)
	clr.b	SO+0x28(a6)
	jsr	0x776e
	rts
| han caido los dos
ambos:	bsr	fichas
	tst.b	7(a1)
	bne.s	6f		| (S vivo pero borrado por un cambio de sala)
	bsr	igual		| el punto de control, el del ultimo
	tst.w	RT(a6)
	bne.s	1f		| S ya habia pagado su vida
	tst.b	(a1)
	beq.s	3f
	subq.b	#1,(a1)
1:	tst.b	(a0)
	bne.s	5f
	addq.b	#1,(a1)		| P sin vidas: sigue S (el juego le descuenta esta vida)
	bsr	fullswap
	bsr	fichas
3:	bsr	fuera
	clr.w	GOT(a6)
5:	bsr	setf
	clr.b	SIM(a6)
	clr.w	RT(a6)
	jsr	0x776e
	moveq	#0,d0
	rts
6:	bsr	fullswap
	bra	vivo
| copia de la ficha a0 a la a1 lo que es del tramo, no del jugador
igual:	movem.l	d0/a0-a1,-(sp)
	move.b	0xf(a0),0xf(a1)
	move.b	0xc(a0),0xc(a1)
	move.b	0xd(a0),0xd(a1)
	move.b	0xe(a0),0xe(a1)
	lea	0x10(a0),a0
	lea	0x10(a1),a1
	moveq	#38,d0
1:	move.l	(a0)+,(a1)+
	dbra	d0,1b
	movem.l	(sp)+,d0/a0-a1
	rts
| ---------------------------------------------------------------- continuar y final de la partida
h_cont:	clr.b	0xc9a(a6)
	moveq	#2,d0
	tst.b	G2(a6)
	beq.s	1f
	andi.b	#0xfc,0x3820(a6)
ambosm:	move.b	d0,0x10fdb6
	move.b	d0,0x10fdb7
	rts
1:	jmp	0xbf0e
h_go:	moveq	#3,d0
	tst.b	G2(a6)
	beq.s	1f
	andi.b	#0xfc,0x3820(a6)	| se acaba para los dos (tambien tras el final)
	bra.s	ambosm
1:	jmp	0xbf0e
h_cchk:	tst.b	G2(a6)
	bne.s	1f
	tst.b	0x3820(a6)
	bpl.s	9f
	move.l	#0x278b0,(sp)
9:	rts
1:	move.l	0xb7c(a6),d0		| el boton de cualquiera acelera la cuenta
	or.l	d0,0xb78(a6)
	move.l	0xb78(a6),0xb7c(a6)
	move.b	0x3820(a6),d0
	andi.b	#3,d0
	bne.s	2f
	move.l	#0x278bc,(sp)
	rts
2:	move.l	#0x27976,(sp)
	btst	#0,d0
	beq.s	3f
	tst.b	0x3820(a6)
	bpl.s	9b
	bclr	#7,0x3820(a6)
	lea	0x10b000,a0
	lea	0x107000,a1
	bra.s	4f
3:	tst.b	0x3820(a6)
	bmi.s	9b
	bset	#7,0x3820(a6)
	lea	0x107000,a0
	lea	0x10b000,a1
4:	move.w	#0x2900/4-1,d0
5:	move.l	(a0)+,(a1)+
	dbra	d0,5b
	bra	setf
h_end:	cmpi.b	#1,G2(a6)
	bne.s	1f
	move.b	#2,G2(a6)
	bchg	#7,0x3820(a6)	| el otro tambien puede entrar en la tabla
	jsr	0x29650
	tst.w	d0
	bne.s	1f
	move.b	#0xa,0xc04(a6)
	rts
1:	clr.b	0x3820(a6)
	clr.b	G2(a6)
	move.b	#8,0xc04(a6)
	rts
	.globl	fin1
fin1:
	.section .b,"ax"
| ---------------------------------------------------------------- color de P2
pal2:	movem.l	d0-d3/a0-a1,-(sp)
	lea	PO(a6),a0
	tst.b	SIM(a6)
	bne.s	1f
	tst.b	0x3820(a6)
	bmi.s	2f
	bra.s	9f
1:	cmpi.b	#2,PN(a6)
	beq.s	2f
	lea	SO(a6),a0
2:	move.b	#PALN,0x20(a0)
	moveq	#0,d0
	move.b	0x3c01(a6),d0
	cmpi.w	#6,d0
	bls.s	3f
	moveq	#0,d0
3:	lsl.w	#5,d0
	lea	paltab(pc),a0
	adda.w	d0,a0
	lea	0x400000+PALN*32,a1
	moveq	#7,d0
4:	move.l	(a0)+,(a1)+
	dbra	d0,4b
9:	movem.l	(sp)+,d0-d3/a0-a1
	rts
	.equ	PALN,0xe7
paltab:	.space	7*32		| lo rellena el montador a partir de la ROM original
| ---------------------------------------------------------------- letrero del que ha salido
gotxt:	tst.w	GOT(a6)
	beq.s	9f
	subq.w	#1,GOT(a6)
	movem.l	d0-d7/a0-a5,-(sp)
	move.w	GOT(a6),d7
	clr.w	HOF(a6)
	cmpi.b	#1,GOS(a6)
	beq.s	1f
	move.w	#0x320,HOF(a6)
1:	tst.w	d7
	beq.s	2f
	andi.w	#15,d7
	bne.s	3f
	jsr	0x7796
	.byte	0x70,0x68,0xfc,0x05
	.ascii	"GAME OVER"
	.byte	0xff
	.even
	bra.s	3f
2:	jsr	0x7796
	.byte	0x70,0x68,0xfc,0x05
	.ascii	"         "
	.byte	0xff
	.even
3:	clr.w	HOF(a6)
	movem.l	(sp)+,d0-d7/a0-a5
9:	rts
| ---------------------------------------------------------------- marcador a dos ($c688)
h_hud:	tst.b	SIM(a6)
	bne.s	1f
	jmp	0x16ae8
1:	tst.b	0xc9b(a6)
	bne.s	9b
	lea	0x3b00(a6),a4
	lea	hof1(pc),a3
	btst	#3,0xcb7(a6)
	beq.s	2f
	lea	0x3c00(a6),a4
	lea	hof2(pc),a3
2:	move.b	0xcb7(a6),d0
	andi.w	#6,d0
	beq.s	hs
	subq.w	#4,d0
	bcs.s	ho
	beq.s	hh
	move.w	(a3),HOF(a6)	| fuerza y vidas
	jsr	0x16ecc
	move.w	2(a3),HOF(a6)
	jsr	0x7796
	.byte	0x73,0x63,0xfc,0x07,0x4b,0xfc,0x05,0x78,0xff
	.even
	move.w	2(a3),d0
	addi.w	#0x73a3,d0
	movea.l	a4,a0
	moveq	#1,d1
	move.w	#0x500,d2
	jsr	0x76ec
	bra.s	hx
ho:	move.w	4(a3),HOF(a6)
	jsr	0x16b56
	bra.s	hx
hh:	move.w	6(a3),HOF(a6)
	jsr	0x16c7e
	bra.s	hx
hs:	jsr	0x16abc
	move.w	8(a3),HOF(a6)
	bne.s	1f
	jsr	0x7796
	.byte	0x70,0x63,0xfc,0x05
	.ascii	"1UP 0000000"
	.byte	0xff
	.even
	lea	0xca1(a6),a0
	bra.s	2f
1:	jsr	0x7796
	.byte	0x70,0x63,0xfc,0x05
	.ascii	"2UP 0000000"
	.byte	0xff
	.even
	lea	0xca5(a6),a0
2:	move.w	8(a3),d0
	addi.w	#0x70e3,d0
	moveq	#6,d1
	move.w	#0x500,d2
	jsr	0x76ec
hx:	clr.w	HOF(a6)
	rts
|	fuerza, vidas, orbes, energia, puntos
hof1:	.word	-0x321,-0x21e,-0x37f,0,0
hof2:	.word	0x1f,0x22,0x21,0x300,0x300
	.globl	fin2
fin2:
