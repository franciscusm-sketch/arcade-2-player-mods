| Ghouls'n Ghosts (ghouls, World) - 2 jugadores simultaneos
| GNU as, sintaxis motorola. A5=$FF8000 en todo el juego.
	.text
	.macro V n
	.equ v\n, 0x\n-0x8000
	.endm
	.irp n,0632,0646,0676,0678,0688,069e,06a8,06ce,06cf,06d0,0768,076e,085a,085e,0868,086c,086e,0872,0876,0877,0920,0922,092c,092d,092e,092f,0930,0931,0932,0934,0936,0938,0939
	V \n
	.endr
	.irp n,093c,093e,0940,0942,094a,094e,0952,0956,095c,095d,095e,0962,0963,0964,0966,0992,09a2,0a08
	V \n
	.endr
	.macro W n
	.equ v\n, 0x\n-0x8000
	.endm
	.irp n,b627,b628,b62a,b63c,b63e,b648,ba24,bfd8,c050,c051,c052,c05e,c434,d00a,d00b,d00c,d024,d040,d0ac,d0d6,d106,d120,d12c,d586,d588,d58c,d591,d592,d596,d59a,d59e,d5ba,d6ea,d84a,d852,d854,d856,d858,d85c,d868,d87a
	W \n
	.endr
	.equ P1S, 0xff079a
	.equ P2S, 0xff07fa
| ---- RAM propia ($FFE000-) ----
	.equ RAM,   0xffe000
	.equ SIM,   0xffe000	| b: partida a dos (o P2 solo)
	.equ CUR,   0xffe001	| b: contexto cargado
	.equ PST,   0xffe002	| b[2]: 0 fuera,1 jugando,2 espera reaparecer,3 pendiente de fase
	.equ RT,    0xffe004	| w[2]: temporizador de reaparicion
	.equ PASS,  0xffe008	| b: pasada (0/1) o $ff sin filtro
	.equ FIRSTP,0xffe009	| b: primera pasada de enemigos del fotograma
	.equ SPWN,  0xffe00a	| b: corre el generador de enemigos
	.equ FRZ,   0xffe00b	| b: quien congelo (armadura dorada)
	.equ KEYP,  0xffe00c	| b: quien cogio la llave
	.equ STPRV, 0xffe00d	| b: START anterior
	.equ PX,    0xffe00e	| w[2]: x anterior
	.equ STK,   0xffe012	| w: atasco horizontal
	.equ USTK,  0xffe014	| w: atasco vertical
	.equ IDLE,  0xffe016	| w[2]: fotogramas sin mando
	.equ BIGT,  0xffe01a	| w: intercambio grande activo
	.equ LASTST,0xffe01c	| b: ultimo START en continuar
	.equ REENT, 0xffe01d	| b: reentrada (contacto/plataforma del otro)
	.equ SAVL,  0xffe01e	| l
	.equ BIGF,  0xffe022	| b: BIGT congelado para este fotograma
	.equ INVT,  0xffe024	| w: inmunidad que pondra SPAWN
	.equ KEEP,  0xffe026	| b: SPAWN conserva armadura
	.equ OVR,   0xffe027	| b: hay que rehacer el marcador
	.equ SIMSV, 0xffe028	| b: SIM guardado durante el final y los creditos
	.equ P2PRV, 0xffe029	| b: mando de P2 en la vuelta anterior (solo en el mapa)
	.equ O939,  0xffe02a	| b[2]: [0939] del fotograma anterior (la camara original usa ese)
	.equ FAKE,  0xffe040	| jugador ficticio de la camara ($60)
	.equ CTX0,  0xffe100
	.equ CTX1,  0xffe400
	.equ CTXSZ, 0x300
	.equ TGT,   0xffe700	| b[266]: objetivo de cada objeto (bit7 = por decidir)
	.equ HIT,   0xffe820	| b[266]: ultimo que le pego (n+1)
	.equ OSHOT, 0xffe940	| dueno de disparos  (a1-0a08)>>5
	.equ OEFF,  0xffe980	| dueno de efectos   (a1-c05e)>>5
	.equ OMAG,  0xffe9c0	| dueno de magia     (a1-c434)>>5
	.equ DUOF,  0xffea00	| b[266]: bandera "montado" del otro jugador por objeto
	.equ DUOG,  0xffeb20	| b[266]: byte $0f de las lenguas para el otro
	.equ DUOH,  0xffec40	| b[266]: byte $1f, igual
	.equ RAMEND,0xffed60

| ---- desplazamientos dentro del bloque de contexto (mismo orden que REGS) ----
	.equ c085a, 0
	.equ c0868, c085a+0x0e
	.equ c086c, c085a+0x12
	.equ c0930, 32
	.equ c0931, c0930+1
	.equ c0932, c0930+2
	.equ c0934, c0930+4
	.equ c0936, c0930+6
	.equ c0938, c0930+8
	.equ c094a, c0930+26
	.equ c094e, c0930+30
	.equ c0952, c0930+34
	.equ c0956, c0930+38
	.equ c095e, c0930+44
	.equ c0963, c095e+5
	.equ c0966, c095e+6
	.equ c0992, c0966+4
	.equ c_052, c0992+16
	.equ c_0ac, c_052+8
	.equ c_0d6, c_0ac+16

	.equ c_120, c_0d6+14
	.equ c_588, c_120+12		| banderas "montado en" que el juego guarda en globales
	.equ c_58c, c_588+2
	.equ c_591, c_58c+2
	.equ c_592, c_591+1
	.equ c_596, c_592+1
	.equ c_59a, c_596+2
	.equ c_59e, c_59a+2
	.equ c_5ba, c_59e+2
	.equ c_6ea, c_5ba+2		| que lengua lo lleva / esta agarrado
	.equ cBIG,  c_6ea+2
	.equ BIGN,  0x144

	.macro MV src, off, len	| memoria viva -> (a0)+   (dir=0)
	.set i,0
	.rept (\len)/4
	.if dir
	move.l	(%a0)+,\src+i(%a5)
	.else
	move.l	\src+i(%a5),(%a0)+
	.endif
	.set i,i+4
	.endr
	.if (\len)&2
	.if dir
	move.w	(%a0)+,\src+i(%a5)
	.else
	move.w	\src+i(%a5),(%a0)+
	.endif
	.endif
	.endm
	.macro MVB src
	.if dir
	move.b	(%a0)+,\src(%a5)
	.else
	move.b	\src(%a5),(%a0)+
	.endif
	.endm
	.macro REGS
	MV v085a,0,32
	MV v0930,0,44
	MV v095e,0,6
	MV v0966,0,4
	MV v0992,0,16
	MV vc052,0,8
	MV vd0ac,0,16
	MV vd0d6,0,14
| ojo: d106-d11d es de los esqueletos (cuantos hay), no del jugador
	MV vd120,0,12
	MV vd588,0,2
	MV vd58c,0,2
	MVB vd591
	MVB vd592
	MV vd596,0,2
	MV vd59a,0,2
	MVB vd59e
	addq.l	#1,%a0
	MV vd5ba,0,2
	MV vd6ea,0,2
	.endm
	.macro BIGCP
	moveq	#(BIGN/32)-1,%d0
1:
	.rept 8
	.if dir
	move.l	(%a0)+,(%a1)+
	.else
	move.l	(%a1)+,(%a0)+
	.endif
	.endr
	dbra	%d0,1b
	.if dir
	move.l	(%a0)+,(%a1)+
	.else
	move.l	(%a1)+,(%a0)+
	.endif
	.endm

| ==== guarda el contexto vivo en (a0) ====
SAVECTX:
	.set dir,0
	REGS
	tst.b	BIGF
	beq.s	9f
	movem.l	%d0/%a1,-(%sp)
	lea	vd12c(%a5),%a1
	BIGCP
	movem.l	(%sp)+,%d0/%a1
9:	rts
LOADCTX:
	.set dir,1
	REGS
	tst.b	BIGF
	beq.s	9f
	movem.l	%d0/%a1,-(%sp)
	lea	vd12c(%a5),%a1
	BIGCP
	movem.l	(%sp)+,%d0/%a1
9:	rts

| ==== carga el contexto d0 (0/1). Conserva todos los registros ====
SETCTX:
	cmp.b	CUR,%d0
	beq.s	9f
	movem.l	%d0/%a0,-(%sp)
	bsr.s	CTXA
	bsr	SAVECTX
	move.l	(%sp),%d0
	move.b	%d0,CUR
	move.b	%d0,v06d0(%a5)
	bsr.s	CTXA
	bsr	LOADCTX
	movem.l	(%sp)+,%d0/%a0
9:	rts
CTXA:	lea	CTX0,%a0		| a0 = bloque de CUR
	tst.b	CUR
	beq.s	9f
	lea	CTX1,%a0
9:	rts
| a0 = estructura del jugador d0
STRA:	lea	P1S,%a0
	tst.b	%d0
	beq.s	9f
	lea	P2S,%a0
9:	rts
| a1 = estructura, a0 = la del companero, segun CUR
BOTHA:	lea	P1S,%a1
	lea	P2S,%a0
	tst.b	CUR
	beq.s	9f
	exg	%a0,%a1
9:	rts

| ==== entrada del bucle de juego (sustituye a jsr $396a) ====
FRAME:
	tst.b	SIM
	bne.s	1f
	bsr	JOINCHK
	tst.b	SIM
	bne.s	1f
	jmp	0x396a
1:	tst.b	vd00a(%a5)
	beq.s	2f
	jmp	0x396a
2:	jsr	0x9c20
	addq.b	#1,vb627(%a5)
	move.b	#-1,v0632(%a5)
| --- generador de enemigos: usa la posicion de la camara ---
	move.l	v086c(%a5),-(%sp)
	bsr	SPPOS
	move.b	#1,SPWN
	jsr	0x18e34
	move.l	v094a(%a5),-(%sp)
	jsr	0x1ae04
	move.l	(%sp)+,%d0
	cmp.l	v094a(%a5),%d0		| el viento de la fase empuja a los dos
	beq.s	0f
	bsr	OTHB
	move.l	v094a(%a5),c094a(%a3)
0:	clr.b	SPWN
	move.l	(%sp)+,v086c(%a5)
| --- jugadores ---
	moveq	#0,%d0
	bsr	PLAYER
	moveq	#1,%d0
	bsr	PLAYER
| --- camara y fondo ---
	bsr	CAMERA
	jsr	0x5486a
	tst.b	v095c(%a5)
	beq.s	3f
	move.b	#0xff,PASS
	jsr	0xd97c
	jsr	0xde4a
	bra	TAIL
| --- disparos (cada uno con su dueno), luego enemigos por objetivo ---
3:	move.b	#1,PASS
	moveq	#1,%d0
	bsr	SETCTX
	jsr	0xdf0e
	clr.b	PASS
	moveq	#0,%d0
	bsr	SETCTX
	jsr	0xdf0e
	move.b	#1,FIRSTP
	moveq	#0,%d0
	bsr	ENEMS
	moveq	#1,%d0
	bsr	ENEMS
TAIL:	move.b	#0xff,PASS
	moveq	#0,%d0
	bsr	SETCTX
	move.b	v06d0(%a5),-(%sp)
	jsr	0xe5a2
	move.b	(%sp)+,v06d0(%a5)
	clr.b	vb648(%a5)
	bsr	STATES
	rts

| posicion que ve el generador: la del jugador si hay uno; con dos, el centro de la camara,
| y en los topes de la camara el que este mas adelantado
SPPOS:	bsr	MAINA
	cmp.w	#0x0101,PST
	beq.s	1f
	move.w	(%a0),v086c(%a5)
	move.w	4(%a0),v086e(%a5)
	rts
1:	move.w	v069e(%a5),%d0
	move.w	%d0,%d1
	add.w	#0xc0,%d0
	cmp.w	vd854(%a5),%d1
	blt.s	3f
	cmp.w	P1S,%d0
	bge.s	2f
	move.w	P1S,%d0
2:	cmp.w	P2S,%d0
	bge.s	5f
	move.w	P2S,%d0
	bra.s	5f
3:	cmp.w	vd852(%a5),%d1
	bgt.s	5f
	cmp.w	P1S,%d0
	ble.s	4f
	move.w	P1S,%d0
4:	cmp.w	P2S,%d0
	ble.s	5f
	move.w	P2S,%d0
5:	move.w	%d0,v086c(%a5)
	move.w	FAKE+4,v086e(%a5)
	rts

| pasada de enemigos, magia y efectos con el contexto d0
ENEMS:	bsr	SETCTX
	move.b	%d0,PASS
	lea	PST,%a0
	move.b	(%a0),%d1
	or.b	1(%a0),%d1
	btst	#0,%d1			| alguien jugando (1 o 3)?
	beq.s	1f
	tst.w	%d0
	beq.s	0f
	addq.l	#1,%a0
0:	cmp.b	#1,(%a0)
	bne.s	2f
	bra.s	3f
1:	tst.w	%d0			| nadie: los enemigos con el contexto 0
	bne.s	2f
3:	jsr	0xd96c
	jsr	0xd97c
	clr.b	FIRSTP
	bsr	DEADCHK
2:	jsr	0xe138
	jsr	0xde4a
	jsr	0x640be
	rts

| estructura de quien manda (el primero que juega) en a0, numero en d0
MAINA:	moveq	#0,%d0
	cmp.b	#1,PST
	beq.s	1f
	cmp.b	#1,PST+1
	bne.s	1f
	moveq	#1,%d0
1:	bra	STRA

| ==== un jugador ====
PLAYER:	lea	PST,%a0
	cmp.b	#1,(%a0,%d0.w)
	beq.s	1f
	rts
1:	bsr	SETCTX
	move.w	%d0,-(%sp)
	jsr	0x79b6
	move.w	(%sp),%d0
	add.w	%d0,%d0
	lea	IDLE,%a0
	addq.w	#1,(%a0,%d0.w)
	tst.b	v0876(%a5)
	beq.s	2f
	clr.w	(%a0,%d0.w)
2:	tst.b	vc051(%a5)		| tiempo agotado: los dos
	beq.s	3f
	move.l	v0868(%a5),%a0
	btst	#3,8(%a0)
	bne.s	3f
	move.l	#0xd4a0,v0952(%a5)
	move.b	#-1,v0931(%a5)
3:	tst.b	v095d(%a5)		| el otro se esta transformando: quieto
	beq.s	4f
	move.w	(%sp),%d0
	cmp.b	FRZ,%d0
	bne.s	8f
4:	move.b	v095d(%a5),-(%sp)
	jsr	0xb574
	move.b	(%sp)+,%d1
	bne.s	5f
	tst.b	v095d(%a5)
	beq.s	5f
	move.b	1(%sp),FRZ
5:	moveq	#0,%d0
	move.b	CUR,%d0
	lea	O939,%a0
	move.b	v0939(%a5),(%a0,%d0.w)
	jsr	0x29c2
	tst.b	v092c(%a5)
	beq.s	6f
	move.b	1(%sp),KEYP
6:	bsr	DEADCHK
8:	move.w	(%sp)+,%d0
	rts

| el contexto cargado ha terminado de morir ([092d])
DEADCHK:
	tst.b	v092d(%a5)
	bne.s	1f
	rts
1:	clr.b	v092d(%a5)
	moveq	#0,%d0
	move.b	CUR,%d0
	lea	PST,%a0
	cmp.b	#1,(%a0,%d0.w)
	bne.s	9f
	move.b	#2,(%a0,%d0.w)
	add.w	%d0,%d0
	lea	RT,%a0
	move.w	#40,(%a0,%d0.w)
	move.l	v0868(%a5),%a1
	subq.b	#1,0x13(%a1)
	bne.s	2f
	moveq	#0,%d0
	move.b	CUR,%d0
	lea	PST,%a0
	clr.b	(%a0,%d0.w)		| sin vidas: fuera (puede volver con START)
2:	bsr	HLIVES
9:	rts

| ==== camara: jugador ficticio ====
CAMERA:	movem.l	%d2-%d7/%a2-%a4,-(%sp)
	move.l	v0868(%a5),-(%sp)
	move.b	v0939(%a5),-(%sp)
	lea	P1S,%a0
	lea	P2S,%a1
	moveq	#0,%d7			| bit0/1 = cuentan para la camara
	cmp.b	#1,PST
	bne.s	1f
	btst	#3,8(%a0)
	bne.s	1f
	bset	#0,%d7
1:	cmp.b	#1,PST+1
	bne.s	2f
	btst	#3,8(%a1)
	bne.s	2f
	bset	#1,%d7
2:	tst.w	%d7
	bne.s	3f
	moveq	#1,%d7			| nadie: el que este muriendo
	cmp.b	#1,PST
	beq.s	3f
	cmp.b	#1,PST+1
	bne.s	3f
	moveq	#2,%d7
3:	cmp.w	#3,%d7
	beq	CAM2
	btst	#0,%d7
	bne.s	4f
	move.l	%a1,%a0
4:	move.w	(%a0),%d0		| uno solo: centrar con velocidad maxima
	sub.w	v069e(%a5),%d0
	sub.w	#0xc0,%d0
	cmp.w	#7,%d0
	ble.s	5f
	moveq	#7,%d0
5:	cmp.w	#-7,%d0
	bge.s	6f
	moveq	#-7,%d0
6:	move.w	4(%a0),%d1
	clr.w	STK
	clr.w	USTK
	move.w	%d7,%d2
	lsr.w	#1,%d2			| numero del jugador
	bra	CAMGO
| --- dos jugadores: d0 = avance pedido ---
CAM2:	move.w	v069e(%a5),%d6
	lea	PX,%a2
	bsr	WANT
	move.w	%d0,%d2
	exg	%a0,%a1
	addq.l	#2,%a2
	bsr	WANT
	exg	%a0,%a1
	tst.w	%d0
	beq.s	1f
	tst.w	%d2
	beq.s	3f
	move.w	%d0,%d3
	eor.w	%d2,%d3
	bmi.s	2f			| tiran en sentidos contrarios
	tst.w	%d0
	bmi.s	0f
	cmp.w	%d2,%d0
	bge.s	3f
	bra.s	1f
0:	cmp.w	%d2,%d0
	ble.s	3f
1:	move.w	%d2,%d0
	bra.s	3f
2:	moveq	#0,%d0
3:	move.w	%d0,%d5			| pedido
	beq.s	8f
	move.w	(%a0),%d3
	sub.w	%d6,%d3
	move.w	(%a1),%d4
	sub.w	%d6,%d4
	cmp.w	%d4,%d3
	ble.w	4f
	exg	%d3,%d4			| d3 = izquierdo, d4 = derecho (pantalla)
4:	tst.w	%d0
	bmi.s	6f
	sub.w	#0x24,%d3
	bpl.s	5f
	moveq	#0,%d3
5:	cmp.w	%d3,%d0
	ble.s	8f
	move.w	%d3,%d0
	bra.s	8f
6:	sub.w	#0x15c,%d4
	bmi.s	7f
	moveq	#0,%d4
7:	cmp.w	%d4,%d0
	bge.s	8f
	move.w	%d4,%d0
8:	| atasco: alguien pide avanzar, la camara puede, y el otro no deja
	tst.w	%d5
	beq.s	20f
	tst.w	%d0
	bne.s	20f
	tst.w	%d5
	bmi.s	21f
	cmp.w	vd854(%a5),%d6
	bge.s	20f
	bra.s	22f
21:	cmp.w	vd852(%a5),%d6
	ble.s	20f
22:	addq.w	#1,STK
	bra.s	23f
20:	clr.w	STK
23:	| vertical: manda el de abajo, subiendo lo que quepan los dos
	move.w	4(%a0),%d1
	moveq	#0,%d2
	move.w	4(%a1),%d3
	cmp.w	%d3,%d1
	ble.s	24f
	exg	%d1,%d3
	moveq	#1,%d2			| d1 = bajo, d3 = alto, d2 = quien esta abajo
24:	move.w	%d3,%d4
	sub.w	%d1,%d4
	sub.w	#0x50,%d4
	ble.s	26f
	move.w	vd868(%a5),%d5
	sub.w	#0x24,%d5
	bpl.s	25f
	moveq	#0,%d5
25:	cmp.w	%d5,%d4
	ble.s	27f
	move.w	%d5,%d4
27:	add.w	%d4,%d1
26:	sub.w	v06a8(%a5),%d3		| el de arriba, fuera de la pantalla
	cmp.w	#0xd8,%d3
	blt.s	28f
	addq.w	#1,USTK
	bra.s	CAMGO
28:	clr.w	USTK
| d0 = avance x, d1 = y del foco, d2 = jugador del que sale el estado
CAMGO:	lea	FAKE,%a2
	add.w	v069e(%a5),%d0
	add.w	#0xc0,%d0
	move.w	%d0,(%a2)
	move.w	%d1,4(%a2)
	move.w	%d2,%d0
	bsr	STRA
	move.b	8(%a0),8(%a2)
	move.b	9(%a0),9(%a2)
	move.l	0x2e(%a0),0x2e(%a2)
	move.b	0x3b(%a0),0x3b(%a2)
	lea	O939,%a0
	move.b	(%a0,%d0.w),v0939(%a5)
1:	move.l	%a2,v0868(%a5)
	move.b	0x2f(%a2),-(%sp)
	jsr	0x39de
	lea	FAKE,%a2
	move.b	(%sp)+,%d0
	cmp.b	0x2f(%a2),%d0		| ha cambiado el tramo de la fase
	beq.s	2f
	move.b	0x2f(%a2),P1S+0x2f
	move.b	0x2f(%a2),P2S+0x2f
2:	move.b	(%sp)+,v0939(%a5)
	move.l	(%sp)+,v0868(%a5)
	move.w	P1S,PX
	move.w	P2S,PX+2
	movem.l	(%sp)+,%d2-%d7/%a2-%a4
	rts
| d0 = lo que pide el jugador (a0) con x anterior en (a2); d6 = camara
WANT:	move.w	(%a0),%d1
	move.w	%d1,%d3
	sub.w	(%a2),%d3		| lo que se ha movido
	sub.w	%d6,%d1
	sub.w	#0xc0,%d1		| distancia al centro
	moveq	#0,%d0
	tst.w	%d3
	beq.s	9f
	bmi.s	1f
	tst.w	%d1
	ble.s	9f
	addq.w	#1,%d3
	cmp.w	#7,%d3
	ble.s	3f
	moveq	#7,%d3
3:	move.w	%d1,%d0
	cmp.w	%d3,%d0
	ble.s	9f
	move.w	%d3,%d0
	rts
1:	tst.w	%d1
	bge.s	9f
	subq.w	#1,%d3
	cmp.w	#-7,%d3
	bge.s	4f
	moveq	#-7,%d3
4:	move.w	%d1,%d0
	cmp.w	%d3,%d0
	bge.s	9f
	move.w	%d3,%d0
9:	rts

| ==== fin de fotograma: reapariciones, entradas, reunion, fin de fase ====
STATES:	tst.b	v092c(%a5)		| fase terminada
	bne	CLEAR
	bsr	SYNC
	tst.b	v095c(%a5)
	bne.s	9f
	cmp.b	#1,PST
	beq.s	1f
	cmp.b	#1,PST+1
	bne	NOBODY
1:	moveq	#0,%d0
	bsr	RESP
	moveq	#1,%d0
	bsr	RESP
	bsr	JOINCHK
	bsr	REGROUP
	bsr	KEYWAIT
	bsr	HUDFIX
9:	moveq	#0,%d0
	bra	SETCTX

| el tramo de la fase es comun; bloque grande solo si alguien lleva oro
SYNC:	move.b	P1S+0x2f,%d0
	cmp.b	#1,PST
	bne.s	1f
	cmp.b	#1,PST+1
	bne.s	2f
	cmp.b	P2S+0x2f,%d0
	bcc.s	2f
1:	move.b	P2S+0x2f,%d0
2:	move.b	%d0,P1S+0x2f
	move.b	%d0,P2S+0x2f
	cmp.b	#3,P1S+0x12
	beq.s	3f
	cmp.b	#3,P2S+0x12
	beq.s	3f
	tst.b	vc434-0+0xc681-0xc434(%a5)	| objetos de magia vivos
	bne.s	3f
	tst.w	BIGT
	beq.s	4f
	subq.w	#1,BIGT
	bra.s	5f
3:	move.w	#300,BIGT
5:	move.b	#1,BIGF
	rts
4:	clr.b	BIGF
	rts

| reaparicion del jugador d0
RESP:	lea	PST,%a0
	cmp.b	#2,(%a0,%d0.w)
	bne.s	9f
	move.w	%d0,%d1
	add.w	%d1,%d1
	lea	RT,%a0
	tst.w	(%a0,%d1.w)
	beq.s	1f
	subq.w	#1,(%a0,%d1.w)
	bne.s	9f
1:	bsr	MATEOK
	bne.s	9f
	lea	PST,%a0
	move.b	#1,(%a0,%d0.w)
	bsr	SETCTX
	move.w	#180,INVT
	clr.b	KEEP
	bsr	SPAWN
9:	rts

| Z=1 si el companero de d0 esta en buen sitio (en pie, sin escalera ni plataforma)
MATEOK:	movem.l	%d0-%d1/%a0-%a1,-(%sp)
	eor.w	#1,%d0
	lea	PST,%a0
	cmp.b	#1,(%a0,%d0.w)
	bne.s	8f
	bsr	STRA
	move.b	8(%a0),%d1
	and.b	#0x0d,%d1
	bne.s	8f			| en el aire, golpeado o muerto
	lea	v0966(%a5),%a1
	cmp.b	CUR,%d0
	beq.s	1f
	lea	CTX0+c0966,%a1
	tst.b	%d0
	beq.s	1f
	lea	CTX1+c0966,%a1
1:	move.l	(%a1),%d1
	cmp.l	#0xb714,%d1		| escalera: b714..c01c
	bcs.s	7f
	cmp.l	#0xc01c,%d1
	bcs.s	8f
7:	moveq	#0,%d1
	bra.s	9f
8:	moveq	#1,%d1
9:	movem.l	(%sp)+,%d0-%d1/%a0-%a1
	rts

| ==== coloca al jugador del contexto cargado junto al companero ====
SPAWN:	movem.l	%d0-%d7/%a0-%a4,-(%sp)
	bsr	BOTHA
	move.l	(%a0),(%a1)
	move.l	4(%a0),4(%a1)
	move.b	8(%a0),%d1
	and.b	#0x80,%d1
	move.b	%d1,8(%a1)
	move.b	#0x81,9(%a1)
	tst.b	KEEP
	bne.s	2f
	move.b	#1,0x10(%a1)
	move.b	#1,0x11(%a1)
	cmp.b	#3,0x12(%a1)
	beq.s	2f
	move.b	#2,0x12(%a1)
2:	btst	#2,0x11(%a1)
	beq.s	3f
	bclr	#2,0x11(%a1)
3:	clr.l	0x14(%a1)
	clr.l	0x18(%a1)
	clr.b	0x0e(%a1)
	bsr	ANIMB
	move.l	%a2,0x28(%a1)
	move.l	%a2,0x34(%a1)
	move.l	#0xe212,0x24(%a1)
	btst	#4,8(%a0)		| va en una plataforma: se le deja caer encima
	beq.s	4f
	bset	#0,8(%a1)
	add.w	#0x18,4(%a1)
	move.w	#-133,0x18(%a1)
	move.l	#0xe44e,0x24(%a1)
4:	move.l	#0xb62a,v0966(%a5)
	move.l	#0xc352,v0872(%a5)
	move.l	%a1,v0868(%a5)
	clr.b	v0956(%a5)
	clr.w	v0876(%a5)
	clr.b	v085a+3(%a5)
	jsr	0x2852
	clr.b	0x0f(%a1)
	btst	#0,8(%a1)
	bne.s	5f
	jsr	0x30dc
5:	jsr	0x29c2
	jsr	0x2682
	clr.b	v0963(%a5)
	clr.l	v094a(%a5)
	clr.w	vd588(%a5)
	clr.w	vd58c(%a5)
	clr.b	vd591(%a5)
	clr.b	vd592(%a5)
	clr.w	vd596(%a5)
	clr.w	vd59a(%a5)
	clr.b	vd59e(%a5)
	clr.w	vd5ba(%a5)
	clr.w	vd6ea(%a5)
	bsr	LENGCLR
	bsr	SETINV
	bsr	HUDALL
	moveq	#0,%d0
	move.b	CUR,%d0
	add.w	%d0,%d0
	lea	PX,%a0
	move.w	(%a1),(%a0,%d0.w)
	lea	IDLE,%a0
	clr.w	(%a0,%d0.w)
	clr.w	STK
	clr.w	USTK
	movem.l	(%sp)+,%d0-%d7/%a0-%a4
	rts
| inmunidad con parpadeo durante INVT fotogramas (rutina del propio juego, $bd14)
SETINV:	move.b	#2,v093c(%a5)
	move.w	0x0a(%a1),v093e(%a5)
	move.w	0x0c(%a1),v0940(%a5)
	move.w	INVT,v0932(%a5)
	move.b	#-1,v0931(%a5)
	move.l	#0xbd14,v0952(%a5)
	rts
| a2 = animaciones segun la armadura del jugador a1
ANIMB:	moveq	#0,%d1
	move.b	0x12(%a1),%d1
	mulu	#0x180,%d1
	move.l	#0x1417a,%a2
	add.l	%d1,%a2
	rts

| ==== contexto nuevo para d0 a partir del vivo (el otro jugador) ====
INITCTX:
	movem.l	%d0-%d2/%a0-%a2,-(%sp)
	move.b	BIGF,-(%sp)
	move.b	#1,BIGF
	lea	CTX0,%a0
	tst.b	%d0
	beq.s	1f
	lea	CTX1,%a0
1:	move.l	%a0,%a2
	bsr	SAVECTX
	move.b	(%sp)+,BIGF
	bsr	STRA
	move.l	%a0,c0868(%a2)
	lea	c0992(%a2),%a0		| de aqui al final, a cero
	move.w	#(cBIG+BIGN-c0992)/2-1,%d1
2:	clr.w	(%a0)+
	dbra	%d1,2b
	lea	c095e(%a2),%a0
	clr.l	(%a0)+
	clr.w	(%a0)+
	movem.l	(%sp)+,%d0-%d2/%a0-%a2
	rts

| fase y dificultad del companero para la estructura a1 (a0 = companero)
CPSTG:	move.w	0x2e(%a0),0x2e(%a1)
	move.l	0x30(%a0),0x30(%a1)
	move.b	0x3b(%a0),0x3b(%a1)
	rts

| ==== gancho en $38ba: el jugador principal ya esta en la fase ====
JOINALL:
	move.b	#1,vd00b(%a5)
	tst.b	SIM
	bne.s	1f
	rts
1:	movem.l	%d0-%d7/%a0-%a4,-(%sp)
	moveq	#0,%d0
	move.b	v06d0(%a5),%d0
	move.b	%d0,CUR
	clr.b	BIGF
	clr.w	BIGT
	move.w	%d0,%d4
	bsr	HUDALL
	bsr	CLRTAB
	lea	PST,%a0
	move.b	#1,(%a0,%d0.w)
	eor.w	#1,%d0
	bsr	INITCTX
	cmp.b	#3,(%a0,%d0.w)
	bne.s	2f
	move.b	#1,(%a0,%d0.w)
	bsr	SETCTX
	bsr	BOTHA
	bsr	CPSTG
	move.w	#1,INVT
	clr.b	KEEP
	bsr	SPAWN
	move.l	#0xb594,v0952(%a5)
	clr.b	v0931(%a5)
	clr.w	v0932(%a5)
	bsr	BOTHA
	move.w	4(%a0),4(%a1)		| sin flotar mientras dura el READY GO
	sub.w	#24,(%a1)
	move.w	(%a1),%d1		| si no cabe a la izquierda, a la derecha
	sub.w	v069e(%a5),%d1
	cmp.w	#0x20,%d1
	bge.s	3f
	add.w	#48,(%a1)
3:	jsr	0x29c2
	bra.s	4f
2:	bsr	SETCTX
	bsr	HUDALL
4:	move.w	%d4,%d0			| el resto de la presentacion sigue con el principal
	bsr	SETCTX
	move.w	P1S,PX
	move.w	P2S,PX+2
	movem.l	(%sp)+,%d0-%d7/%a0-%a4
	rts

| tablas de dueno y objetivo a cero
CLRTAB:	movem.l	%d1/%a0,-(%sp)
	lea	TGT,%a0
	move.w	#(RAMEND-TGT)/4-1,%d1
1:	clr.l	(%a0)+
	dbra	%d1,1b
	move.b	#0xff,PASS
	movem.l	(%sp)+,%d1/%a0
	rts

| ==== entrar (o volver) con START y un credito ====
JOINCHK:
	moveq	#0,%d1
	move.b	vb63e(%a5),%d1
	move.b	STPRV,%d2
	move.b	%d1,STPRV
	not.b	%d2
	and.b	%d2,%d1			| pulsaciones nuevas
	and.b	#3,%d1
	bne.s	1f
	rts
1:	tst.b	v06ce(%a5)
	beq	9f
	tst.b	vd040(%a5)
	bne	9f
	tst.b	v0964(%a5)
	bne	9f
	tst.b	v092c(%a5)
	bne	9f
	tst.b	vc051(%a5)
	bne	9f
	tst.b	vd024(%a5)
	bne.s	2f
	tst.w	v0646(%a5)
	beq	9f
2:	tst.b	SIM
	bne.s	3f
	btst	#1,%d1			| partida de uno: solo puede entrar P2
	beq	9f
	tst.b	v092d(%a5)
	bne	9f
	move.l	v0868(%a5),%a0
	btst	#3,8(%a0)
	bne	9f
	moveq	#1,%d0
	bsr	SIMON
	bra.s	5f
3:	moveq	#0,%d0
	btst	#0,%d1
	beq.s	4f
	tst.b	PST
	beq.s	5f
4:	moveq	#1,%d0
	btst	#1,%d1
	beq	9f
	tst.b	PST+1
	bne	9f
5:	tst.b	vd024(%a5)
	bne.s	6f
	subq.w	#1,v0646(%a5)
6:	bsr	NEWPL
	lea	PST,%a0
	move.b	#2,(%a0,%d0.w)
	add.w	%d0,%d0
	lea	RT,%a0
	move.w	#1,(%a0,%d0.w)
9:	rts

| pone en marcha el modo a dos con el jugador 1 (contexto vivo)
SIMON:	movem.l	%d0/%a0,-(%sp)
	move.b	#1,SIM
	clr.b	CUR
	move.b	#1,PST
	clr.b	PST+1
	clr.b	BIGF
	move.w	#300,BIGT
	clr.l	STK
	clr.l	IDLE
	bsr	CLRTAB
	moveq	#1,%d0
	bsr	INITCTX
	move.w	P1S,PX
	move.w	P1S,PX+2
	move.b	#1,OVR			| rehacer el marcador
	movem.l	(%sp)+,%d0/%a0
	rts

| estructura nueva para el jugador d0 (vidas, puntos y arma de salida)
NEWPL:	movem.l	%d0-%d1/%a0-%a1,-(%sp)
	bsr	STRA
	move.l	%a0,%a1
	moveq	#23,%d1
1:	clr.l	(%a1)+
	dbra	%d1,1b
	move.l	%a0,%a1
	move.b	v0920(%a5),0x13(%a1)
	move.l	v0922(%a5),%a0
	move.w	(%a0),0x3c(%a1)
	eor.w	#1,%d0
	bsr	STRA
	bsr	CPSTG
	movem.l	(%sp)+,%d0-%d1/%a0-%a1
	rts

| ==== reunion del rezagado ====
REGROUP:
	cmp.b	#1,PST
	bne.s	9f
	cmp.b	#1,PST+1
	bne.s	9f
	tst.b	v0964(%a5)
	bne.s	9f
	cmp.w	#36,STK
	bcc.s	1f
	cmp.w	#50,USTK
	bcs.s	9f
1:	moveq	#0,%d0			| se mueve el que lleva mas tiempo sin tocar el mando
	move.w	IDLE,%d1
	cmp.w	IDLE+2,%d1
	bhi.s	2f
	bne.s	3f
	move.w	P1S,%d1			| empate: el de atras
	cmp.w	P2S,%d1
	ble.s	2f
3:	moveq	#1,%d0
2:	bsr	MATEOK
	bne.s	9f
	bsr	STRA
	move.b	8(%a0),%d1
	and.b	#0x0c,%d1
	bne.s	9f
	bsr	SETCTX
	cmp.l	#0xb5e4,v0966(%a5)	| agarrado: no se le puede arrancar
	beq.s	9f
	move.w	#90,INVT
	move.b	#1,KEEP
	bsr	SPAWN
9:	rts

| ==== uno ha cogido la llave: el otro queda a salvo, en pose de espera ====
KEYWAIT:
	tst.b	v0964(%a5)
	beq.s	9f
	cmp.w	#0x0101,PST
	bne.s	9f
	bsr	OTHB
	lea	v0952(%a5),%a0
	lea	c0952(%a3),%a1
	bsr.s	5f			| el cargado tiene la llave: espera el otro
	beq.s	2f
	exg	%a0,%a1
	bsr.s	5f
	bne.s	9f
	lea	v0931(%a5),%a2
	bra.s	3f
2:	lea	c0931(%a3),%a2
3:	move.l	(%a1),%d1
	cmp.l	#0xb594,%d1		| solo si sigue jugando normal
	beq.s	4f
	cmp.l	#0xbd14,%d1
	bne.s	9f
4:	move.b	#-1,(%a2)
	move.l	#WAITPOSE,(%a1)
9:	rts
5:	move.l	(%a0),%d1		| Z=1 si (a0) es la secuencia de la llave
	cmp.l	#0xc1bc,%d1
	bcs.s	6f
	cmp.l	#0xc352,%d1
	bcc.s	6f
	cmp.b	%d0,%d0
	rts
6:	moveq	#1,%d1
	rts
WAITPOSE:				| rutina de jugador: cae y se queda quieto
	clr.w	v0876(%a5)
	cmp.w	#0x3f,0x0a(%a1)
	bne.s	1f
	move.w	v093e(%a5),0x0a(%a1)
	move.w	v0940(%a5),0x0c(%a1)
1:	btst	#0,8(%a1)
	beq.s	2f
	jsr	0xbac4
	rts
2:	bclr	#1,8(%a1)
	and.b	#0xc0,9(%a1)
	or.b	#1,9(%a1)
	clr.b	0x0e(%a1)
	move.l	%a2,0x28(%a1)
	btst	#2,0x11(%a1)
	bne.s	3f
	jsr	0x2852
3:	rts

| ==== nadie en juego: repetir tramo o fin de partida ====
NOBODY:	addq.l	#8,%sp			| direcciones de STATES y FRAME
	jsr	0x449a
	moveq	#0,%d0
	tst.b	P1S+0x13
	bne.s	1f
	moveq	#1,%d0
	tst.b	P2S+0x13
	beq	GAMEOV
1:	bsr	MAIN
	lea	PST,%a0
	clr.w	(%a0)
	tst.b	P1S+0x13
	beq.s	2f
	move.b	#3,(%a0)
2:	tst.b	P2S+0x13
	beq.s	3f
	move.b	#3,1(%a0)
3:	move.b	#1,(%a0,%d0.w)
	jsr	0x2b0c
	jmp	0xb342
| d0 pasa a ser el jugador principal, sin cargar contexto (la fase se inicia entera)
MAIN:	move.b	%d0,CUR
	move.b	%d0,v06d0(%a5)
	move.l	%a0,-(%sp)
	bsr	STRA
	move.l	%a0,v0868(%a5)
	move.l	(%sp)+,%a0
	rts

GAMEOV:	moveq	#0,%d0			| firma el de mas puntos
	move.l	P1S+0x58,%d1
	cmp.l	P2S+0x58,%d1
	bcc.s	1f
	moveq	#1,%d0
1:	bsr	MAIN
	clr.w	PST
	clr.b	SIM
	move.b	%d0,LASTST
	clr.b	KEEP
	move.w	#3,%d0
	move.l	#0x67524,%a0
	jsr	0x696
	move.b	#-1,v092f(%a5)
2:	jsr	0x830
	moveq	#0,%d1
	move.b	vb63e(%a5),%d1
	and.b	#3,%d1
	beq.s	3f
	tst.b	KEEP			| ya decidido quien sigue
	bne.s	3f
	lsr.b	#1,%d1
	and.b	#1,%d1
	move.b	%d1,LASTST
	move.b	v092e(%a5),KEEP
3:	tst.b	v092f(%a5)
	bne.s	2b
	tst.b	v092e(%a5)
	bne.s	4f
	jmp	0xb496
4:	moveq	#0,%d0
	move.b	LASTST,%d0
	bsr	MAIN
	bsr	STRA
	jsr	0x2adc
	clr.w	PST
	lea	PST,%a0
	moveq	#0,%d0
	move.b	LASTST,%d0
	move.b	#1,(%a0,%d0.w)
	move.b	%d0,SIM			| P1 solo = juego original; P2 solo = modo a dos
	move.b	#0xff,STPRV
	jmp	0xb342

| ==== fase terminada ====
CLEAR:	moveq	#0,%d0
	move.b	KEYP,%d0
	lea	PST,%a0
	cmp.b	#1,(%a0)
	bne.s	1f
	cmp.b	#6,P1S+0x2c		| el arma final cuenta aunque la lleve el otro
	bne.s	1f
	moveq	#0,%d0
1:	cmp.b	#1,1(%a0)
	bne.s	2f
	cmp.b	#6,P2S+0x2c
	bne.s	2f
	moveq	#1,%d0
2:	bsr	SETCTX
	move.w	%d0,%d1
	eor.w	#1,%d1
	tst.b	(%a0,%d1.w)
	beq.s	3f
	move.b	#3,(%a0,%d1.w)
3:	move.b	#1,(%a0,%d0.w)
	rts

| ==== inicio de partida: tras jsr $2a78 en $b33e ====
START:	jsr	0x2a78
	movem.l	%d0-%d1/%a0,-(%sp)
	lea	RAM,%a0
	move.w	#(RAMEND-RAM)/4-1,%d1
1:	clr.l	(%a0)+
	dbra	%d1,1b
	move.b	#0xff,PASS
	move.b	#0xff,STPRV
	clr.b	P2S+0x38		| la escena inicial solo sale una vez: despues, el mapa
	move.b	#1,PST
	tst.b	v06cf(%a5)
	beq.s	2f
	clr.b	v06cf(%a5)
	clr.b	P2S+0x39
	move.b	#1,SIM
	move.b	#3,PST+1
2:	movem.l	(%sp)+,%d0-%d1/%a0
	rts

| ==== filtros de los bucles de objetos ====
| macro: a1 objeto; salta a skip (vacio), dec (es de la otra pasada) o cont
	.macro FILT name,skip,dec,cont,tab,base,sh,end
| los objetos con partes descuentan ellos mismos d7; al saltarlos hay que parar en el fin de la tabla
\name:	cmp.l	#0xff0000+\end,%a1
	bcs.s	0f
	rts
0:	tst.b	8(%a1)
	bne.s	1f
	jmp	\skip
1:	move.b	PASS,%d0
	bmi.s	2f
	move.l	%a1,%d1
	sub.l	#0xff0000+\base,%d1
	lsr.w	#\sh,%d1
	lea	\tab,%a0
	add.w	%d1,%a0
	.if \sh==7
	bsr	PICK
	.endif
	cmp.b	(%a0),%d0
	bne.s	3f
2:	jmp	\cont
3:	jmp	\dec
	.endm
	FILT F_ENA,0xda10,0xda0c,0xd9dc,TGT,0x1a72,7,0x4272
	FILT F_ENB,0xda4e,0xda4a,0xda32,TGT,0x1a72,7,0x5a72
	FILT F_ENC,0xda84,0xda80,0xda68,TGT,0x1a72,7,0x7372
	FILT F_END,0xdabc,0xdab8,0xda9e,TGT,0x1a72,7,0x8172
	FILT F_ENE,0xd9c2,0xd9be,0xd98e,TGT,0x1a72,7,0x9f72
	FILT F_SHO,0xdf24,0xe12c,0xdf2a,OSHOT,0x0a08,5,0x10c8
	FILT F_MAG,0xe14e,0xe1a8,0xe154,OMAG,0xc434,5,0xc674
	FILT F_EFF,0xde5e,0xdea4,0xde64,OEFF,0xc05e,5,0xc3be

| elige objetivo (solo en la primera pasada): el mas cercano. a0=entrada, d1=indice
PICK:	tst.b	FIRSTP
	beq	9f
	tst.b	(%a0)
	bmi.s	1f
	add.b	vb627(%a5),%d1
	and.b	#15,%d1
	bne.s	8f
1:	cmp.w	#0x0101,PST
	bne	8f
	tst.b	(%a0)
	bmi.s	7f
	tst.b	DUOF-TGT(%a0)		| el otro tambien lo esta usando
	bne.s	8f
	cmp.l	#0x493a0,0x34(%a1)	| lengua con alguien encima
	bne.s	6f
	tst.b	0x41(%a1)
	bne.s	8f
6:	bsr	LOCKED			| el que va montado o arrastrado no cambia de objeto
	bne.s	8f
7:	movem.l	%d0/%d2/%a2,-(%sp)
	lea	P1S,%a2
	bsr.s	DIST
	move.w	%d0,%d2
	lea	P2S,%a2
	bsr.s	DIST
	cmp.w	%d0,%d2
	shi	%d0			| P2 mas cerca
	and.b	#1,%d0
	move.b	%d0,(%a0)
	movem.l	(%sp)+,%d0/%d2/%a2
	rts
8:	bclr	#7,(%a0)
	cmp.w	#0x0101,PST		| objetivo que no juega: el otro
	beq.s	9f
	clr.b	(%a0)
	cmp.b	#1,PST
	beq.s	9f
	cmp.b	#1,PST+1
	bne.s	9f
	move.b	#1,(%a0)
9:	rts
DIST:	btst	#3,8(%a2)
	bne.s	3f
	move.w	(%a1),%d0
	sub.w	(%a2),%d0
	bpl.s	1f
	neg.w	%d0
1:	move.w	4(%a1),%d1
	sub.w	4(%a2),%d1
	bpl.s	2f
	neg.w	%d1
2:	add.w	%d1,%d0
	rts
3:	move.w	#0x7000,%d0
	rts

| ==== reserva de objetos: anota dueno u objetivo ====
	.macro ALLOC name,free,tab,base,sh
\name:	subq.b	#1,\free-0x8000(%a5)
	tst.b	SIM
	beq.s	9f
	movem.l	%d1/%a1,-(%sp)
	move.l	%a0,%d1
	sub.l	#0xff0000+\base,%d1
	lsr.w	#\sh,%d1
	lea	\tab,%a1
	add.w	%d1,%a1
	move.b	CUR,(%a1)
	.if \sh==7
	clr.b	HIT-TGT(%a1)
	clr.b	DUOF-TGT(%a1)
	tst.b	SPWN
	beq.s	8f
	move.b	#0x80,(%a1)
8:
	.endif
	movem.l	(%sp)+,%d1/%a1
9:	moveq	#1,%d0
	rts
	.endm
	ALLOC A_E1,0xa3ae,TGT,0x1a72,7
	ALLOC A_E2,0xa3af,TGT,0x1a72,7
	ALLOC A_E3,0xa3b0,TGT,0x1a72,7
	ALLOC A_E4,0xa3b1,TGT,0x1a72,7
	ALLOC A_E5,0xa3b2,TGT,0x1a72,7
A_SHO:	move.b	0x096a-0x8000(%a5),0x27(%a0)	| $2170
	tst.b	SIM
	beq.s	9f
	movem.l	%d1/%a1,-(%sp)
	move.l	%a0,%d1
	sub.l	#0xff0a08,%d1
	lsr.w	#5,%d1
	lea	OSHOT,%a1
	add.w	%d1,%a1
	move.b	CUR,(%a1)
	movem.l	(%sp)+,%d1/%a1
9:	moveq	#1,%d0
	rts
A_EFF:	addq.b	#1,0x09a8-0x8000(%a5)		| $21c8
	tst.b	SIM
	beq.s	9f
	movem.l	%d1/%a1,-(%sp)
	move.l	%a0,%d1
	sub.l	#0xffc05e,%d1
	lsr.w	#5,%d1
	lea	OEFF,%a1
	add.w	%d1,%a1
	move.b	CUR,(%a1)
	movem.l	(%sp)+,%d1/%a1
9:	moveq	#1,%d0
	rts
| sin huecos de efectos: el original no lo comprueba y escribiria en cualquier sitio
A_EFF0:	tst.b	SIM
	beq.s	1f
	lea	FAKE+0x60,%a0
1:	moveq	#0,%d0
	rts
A_MAG:	addq.b	#1,vc681x(%a5)			| $2236
	tst.b	SIM
	beq.s	9f
	movem.l	%d1/%a1,-(%sp)
	move.l	%a0,%d1
	sub.l	#0xffc434,%d1
	lsr.w	#5,%d1
	lea	OMAG,%a1
	add.w	%d1,%a1
	move.b	CUR,(%a1)
	movem.l	(%sp)+,%d1/%a1
9:	moveq	#1,%d0
	rts
	.equ vc681x, 0xc681-0x8000

| ==== quien pega a quien (a0 disparo, a1 enemigo) ====
HITA:	or.b	#0x10,0x13(%a1)
	tst.b	SIM
	beq.s	9f
	movem.l	%d0-%d1/%a2,-(%sp)
	move.l	%a0,%d0
	sub.l	#0xff0a08,%d0
	lsr.w	#5,%d0
	cmp.w	#54,%d0
	bcc.s	8f
	lea	OSHOT,%a2
	move.b	(%a2,%d0.w),%d1
	addq.b	#1,%d1
	move.l	%a1,%d0
	sub.l	#0xff1a72,%d0
	bmi.s	8f
	lsr.l	#7,%d0
	cmp.l	#266,%d0
	bcc.s	8f
	lea	HIT,%a2
	move.b	%d1,(%a2,%d0.w)
8:	movem.l	(%sp)+,%d0-%d1/%a2
9:	rts

| ==== sumar puntos ($5e08): al autor de la baja, o al contexto ====
SCORE:	move.b	v06ce(%a5),%d1
	bne.s	1f
	rts
1:	tst.b	SIM
	bne.s	2f
	jmp	0x5e10
2:	move.b	v06d0(%a5),-(%sp)
	movem.l	%d0/%a2,-(%sp)
	move.l	%a1,%d0
	sub.l	#0xff1a72,%d0
	bmi.s	3f
	lsr.l	#7,%d0
	cmp.l	#266,%d0
	bcc.s	3f
	lea	HIT,%a2
	move.b	(%a2,%d0.w),%d0
	beq.s	3f
	subq.b	#1,%d0
	move.b	%d0,v06d0(%a5)
3:	movem.l	(%sp)+,%d0/%a2
	jsr	0x5e10
	move.b	(%sp)+,v06d0(%a5)
	rts

| ==== contacto enemigo-jugador ($509c): tambien con el otro ====
TOUCH:	tst.b	SIM
	beq	TOUCH1
	cmp.w	#0x0101,PST
	bne	TOUCH1
	bsr	TOUCH1
	movem.l	%d5/%a2-%a3,-(%sp)
	lea	P2S,%a2
	lea	CTX1,%a3
	tst.b	CUR
	beq.s	1f
	lea	P1S,%a2
	lea	CTX0,%a3
1:	move.w	(%a2),%d0		| descarte rapido
	sub.w	(%a1),%d0
	add.w	#0x80,%d0
	cmp.w	#0x100,%d0
	bhi.s	2f
	move.l	v0868(%a5),-(%sp)
	move.l	v0930(%a5),-(%sp)
	move.l	v0934(%a5),-(%sp)
	move.l	%a2,v0868(%a5)
	move.l	c0930(%a3),v0930(%a5)
	move.l	c0934(%a3),v0934(%a5)
	bsr.s	TOUCH1
	move.l	v0930(%a5),c0930(%a3)
	move.l	(%sp)+,v0934(%a5)
	move.l	(%sp)+,v0930(%a5)
	move.l	(%sp)+,v0868(%a5)
2:	movem.l	(%sp)+,%d5/%a2-%a3
	rts
TOUCH1:	tst.b	0x25(%a1)
	bmi.s	1f
	jmp	0x50a4
1:	jmp	0x50ac

| ==== dibujo de los jugadores ($ec7e) ====
DRAWP:	tst.b	SIM
	bne.s	2f
	tst.b	v0963(%a5)
	bne.s	1f
	jmp	0xec84
1:	rts
2:	move.l	v0868(%a5),-(%sp)
	cmp.b	#1,PST+1
	bne.s	5f
	lea	v0963(%a5),%a2
	tst.b	CUR
	bne.s	3f
	lea	CTX1+c0963,%a2
3:	tst.b	(%a2)
	bne.s	5f
	move.l	#P2S,v0868(%a5)
	move.l	%a0,-(%sp)
	jsr	0xec84
	move.l	(%sp)+,%d2
	cmp.l	%a0,%d2
	beq.s	5f
	bsr	RECOL
5:	cmp.b	#1,PST
	bne.s	7f
	lea	v0963(%a5),%a2
	tst.b	CUR
	beq.s	6f
	lea	CTX0+c0963,%a2
6:	tst.b	(%a2)
	bne.s	7f
	move.l	#P1S,v0868(%a5)
	jsr	0xec84
7:	move.l	(%sp)+,v0868(%a5)
	bra	PALP2
| paleta del sprite recien escrito en -8(a0)
RECOL:	move.w	-2(%a0),%d2
	and.w	#0x1f,%d2
	beq.s	1f
	cmp.w	#0x11,%d2
	beq.s	2f
	cmp.w	#0x1c,%d2		| doble de la daga: rosa en P1, el rojo de P2 en el suyo
	beq.s	3f
	rts				| los huesos ($0f), como el original
1:	add.w	#0x1a,-2(%a0)
	rts
2:	add.w	#0x0a,-2(%a0)
	rts
3:	subq.w	#1,-2(%a0)
	rts
| colores de P2 en las paletas 1a y 1b, con el brillo que lleve ahora la 0
PALP2:	movem.l	%d0-%d2/%a0-%a2,-(%sp)
	lea	PALTAB(%pc),%a0
	lea	0x910000+0x1a*32,%a1
	move.w	0x910016,%d2
	and.w	#0xf000,%d2
	moveq	#31,%d1
1:	move.w	(%a0)+,%d0
	or.w	%d2,%d0
	move.w	%d0,(%a1)+
	dbra	%d1,1b
	movem.l	(%sp)+,%d0-%d2/%a0-%a2
	rts
PALTAB:	.word 0x111,0x082,0xeca,0xb97,0x860,0x750,0x7c8,0x5a6,0x384,0xaa7,0xcc9,0xefe,0x9db,0xc60,0x06c,0x111
	.word 0x111,0x028,0xeca,0xb97,0x860,0x750,0xf95,0xc62,0x940,0x0ab,0x06a,0xfed,0xeb8,0xa50,0x04c,0x111

| $e690: con dos jugadores no se borra el marcador al morir uno
DEADHUD:
	tst.b	SIM
	beq.s	1f
	cmp.b	%d0,%d0
	rts
1:	btst	#3,8(%a0)
	rts

| $ed0c dibuja un objeto (a1). Los trozos de armadura ($c8c6) llevan los colores de su dueno
H_OBJ:	tst.b	SIM
	beq.s	1f
	cmp.l	#0xc8c6,0x34(%a1)
	beq.s	2f
	cmp.l	#0x20228,0x30(%a1)	| doble de Arthur (magia de la daga)
	beq.s	2f
1:	move.w	(%a1),%d0
	sub.w	0xbfda-0x8000(%a5),%d0
	jmp	0xed14
2:	move.l	%a1,%d1
	sub.l	#0xffc05e,%d1
	bcs.s	1b
	cmp.l	#9*0x60,%d1
	bcc.s	1b
	lsr.w	#5,%d1
	lea	OEFF,%a2
	tst.b	(%a2,%d1.w)
	beq.s	1b
	move.l	%a0,-(%sp)
	bsr.s	1b
	move.l	(%sp)+,%a2
3:	cmp.l	%a0,%a2
	bcc.s	4f
	move.l	%a0,-(%sp)
	lea	8(%a2),%a0
	bsr	RECOL
	move.l	%a0,%a2
	move.l	(%sp)+,%a0
	bra.s	3b
4:	rts

| ==== escenas: el dibujante $68252 (a6 = figura, a4 = sprites) repite a Arthur en verde ====
| figuras: 0 caballo, 2 y 3 caballero, 5 mapa (solo a dos); $0d rey y $0f jinete de la presentacion
H_ENT:	move.l	18(%a6),%a1
	moveq	#0x1f,%d2
	and.w	4(%a1),%d2
	moveq	#-32,%d3
	move.b	0x1f(%a6),%d1
	cmp.b	#0x0f,%d1
	beq.s	2f
	cmp.b	#0x0d,%d1
	beq.s	2f
	tst.b	SIM
	beq.s	ENTO
	tst.b	PST+1			| P2 fuera: solo P1
	beq.s	ENTO
	cmp.b	#5,%d1
	beq.s	1f
	tst.b	%d1
	beq.s	4f
	cmp.b	#2,%d1
	beq.s	3f
	cmp.b	#3,%d1
	beq.s	3f
ENTO:	move.l	18(%a6),%a1		| lo que habia en $68252
	move.w	(%a1)+,%d0
	jmp	0x68258
1:	moveq	#MAPDX,%d3
	bra.s	3f
2:	cmp.b	#0x0d,%d2
	bne.s	ENTO
	bra.s	5f
4:	cmp.b	#2,%d2
	bne.s	ENTO
	bra.s	5f
3:	tst.b	%d2
	bne.s	ENTO
5:	btst	#5,5(%a1)		| mira a la izquierda: P2 va detras, a la derecha
	beq.s	6f
	neg.w	%d3
6:	tst.b	SIM
	beq.s	61f
	tst.b	PST			| P1 fuera: solo P2, en el sitio de P1
	bne.s	61f
	moveq	#0,%d3
	movem.l	%d2-%d3,-(%sp)
	bra.s	62f
61:	movem.l	%d2-%d3,-(%sp)
	bsr.s	ENTO
62:
	move.l	%a4,%a1
	move.l	%a1,-(%sp)
	move.w	10(%sp),%d3
	add.w	%d3,6(%a6)
	bsr.s	ENTO
	move.w	10(%sp),%d3
	sub.w	%d3,6(%a6)
	move.l	(%sp)+,%a1
	movem.l	(%sp)+,%d2-%d3
	bra.s	8f
7:	cmp.w	#0x200,(%a1)		| lo que se sale no debe asomar por el otro lado
	bcs.s	71f
	clr.w	(%a1)
71:	moveq	#0x1f,%d1
	and.w	6(%a1),%d1
	beq.s	72f
	cmp.w	#0x0d,%d1
	bne.s	73f
72:	and.w	#0xffe0,6(%a1)
	or.w	#0x1a,6(%a1)
73:	addq.l	#8,%a1
8:	cmp.l	%a4,%a1
	bcs.s	7b
	lea	PALTAB(%pc),%a1
	move.w	0x910016,%d1
	cmp.w	#0x0d,%d2
	bne.s	9f
	move.w	0x9101b6,%d1
	cmp.b	#0x0f,0x1f(%a6)		| el jinete que vuelve sale en color: verde
	bne.s	91f
	tst.w	%d3
	bmi.s	9f
91:	lea	PALGRIS(%pc),%a1
9:	and.w	#0xf000,%d1
	lea	0x910000+0x1a*32,%a2
	moveq	#15,%d3
10:	move.w	(%a1)+,%d2
	or.w	%d1,%d2
	move.w	%d2,(%a2)+
	dbra	%d3,10b
	rts
	.equ MAPDX, 9
PALGRIS: .word 0x111,0x766,0xdcc,0xa99,0x877,0x766,0x988,0x766,0x544,0xbaa,0xdcc,0xdcc,0x988,0xa99,0x877,0x111

| P2 tambien salta la escena inicial ($8760) y el mapa ($4326) con sus botones
SKIP1:	tst.b	SIM
	bne.s	1f
	move.b	0x0876-0x8000(%a5),%d0
	and.b	#0x30,%d0
	rts
1:	bsr.s	SKIP2			| a dos: pulsacion nueva, no boton mantenido
	cmp.w	#0x21b,0xb62a-0x8000(%a5)	| la primera lectura solo toma nota
	bne.s	2f
	moveq	#0,%d0
2:	and.b	#0x30,%d0
	rts
SKIP2:	move.b	0x0877-0x8000(%a5),%d0
	not.b	%d0
	and.b	0x0876-0x8000(%a5),%d0
	tst.b	SIM
	beq.s	1f
	movem.l	%d1-%d2,-(%sp)
	move.b	0x0678-0x8000(%a5),%d1
	not.b	%d1
	move.b	P2PRV,%d2
	move.b	%d1,P2PRV
	not.b	%d2
	and.b	%d1,%d2
	or.b	%d2,%d0
	movem.l	(%sp)+,%d1-%d2
1:	rts

| ==== marcador ====
| desplazamiento (columnas*128) del cuadro de arma en modo texto, en d1
WOFF:	move.w	#-21*128,%d1
	tst.b	v06d0(%a5)
	beq.s	9f
	move.w	#21*128,%d1
9:	rts
H671C:	tst.b	SIM
	beq.s	1f
	cmp.b	#0x20,%d0
	bcs.s	2f
1:	lsl.b	#1,%d0
	lea	0x67a0,%a0
	jmp	0x6722
2:	movem.l	%d6-%d7,-(%sp)
	bsr	WOFF
	move.w	%d1,%d7
	and.w	#0x1f,%d0
	add.w	%d0,%d0
	lea	0x67a0,%a0
	move.w	(%a0,%d0.w),%d0
	lea	(%a0,%d0.w),%a0
10:	moveq	#0,%d2			| copia de $672a con base desplazada
	moveq	#0,%d1
	lea	0x900000,%a2
	move.b	(%a0)+,%d2
	lsl.w	#7,%d2
	move.b	(%a0)+,%d1
	add.w	%d1,%d2
	add.w	%d7,%d2
	lea	(%a2,%d2.w),%a2
	move.l	%a2,%a3
	move.w	(%a0)+,%d1
11:	move.l	%a3,%a2
	addq.l	#4,%a3
12:	move.w	(%a0)+,%d2
	beq.s	15f
	cmp.w	#-3,%d2
	beq.s	13f
	cmp.w	#-1,%d2
	beq.s	10b
	cmp.w	#-2,%d2
	beq.s	11b
	add.w	#0x2000,%d2
	move.w	%d2,(%a2)
	move.w	%d1,2(%a2)
	lea	0x80(%a2),%a2
	bra.s	12b
13:	move.w	(%a0)+,%d2
	add.w	#0x2000,%d2
	moveq	#1,%d6
14:	move.w	%d2,(%a2)
	move.w	%d1,2(%a2)
	addq.w	#1,%d2
	move.w	%d2,0x80(%a2)
	move.w	%d1,0x82(%a2)
	addq.l	#4,%a2
	add.w	#0x0f,%d2
	dbra	%d6,14b
15:	movem.l	(%sp)+,%d6-%d7
	rts

| $5728: el texto $12 (borrar arma y barra) va a cada lado
H5728:	tst.b	SIM
	beq.s	1f
	move.b	%d0,%d2
	and.b	#0x7f,%d2
	cmp.b	#0x12,%d2
	beq.s	3f
1:	lsl.b	#1,%d0
	bcs.s	2f
	lea	0x57b2,%a0
	jmp	0x5730
2:	jmp	0x5770
3:	bsr	WOFF			| cuadro del arma: 4x4 desde col 22, fila 26
	lea	0x901668,%a2
	add.w	%d1,%a2
	moveq	#3,%d2
4:	moveq	#3,%d1
5:	move.l	#0x24200001,(%a2)+
	dbra	%d1,5b
	lea	0x70(%a2),%a2
	dbra	%d2,4b
	lea	0x90036c,%a2		| barra: 16 columnas x 2 filas
	bsr	BOFF
	add.w	%d1,%a2
	moveq	#15,%d2
6:	move.l	#0x24200001,(%a2)
	move.l	#0x24200001,4(%a2)
	lea	0x80(%a2),%a2
	dbra	%d2,6b
	rts
BOFF:	moveq	#0,%d1
	tst.b	SIM
	beq.s	9f
	tst.b	v06d0(%a5)
	beq.s	9f
	move.w	#20*128,%d1
9:	rts
HBAR:	move.l	%d1,-(%sp)		| $63aa
	bsr	BOFF
	lea	0x90036c,%a0
	add.w	%d1,%a0
	move.l	(%sp)+,%d1
	rts
| --- modo sprites ---
H64DC:	tst.b	SIM			| dibuja el grupo a0 en la lista a2; d5 no cero = es arma
	beq.s	1f
	tst.b	OVR+0x10
	bne.s	2f
1:	jmp	0x64dc
2:	movem.l	%d4-%d5,-(%sp)
	moveq	#0,%d4
	move.w	#-168,%d5
	tst.b	v06d0(%a5)
	beq.s	3f
	move.w	#0xe8,%d4
	move.w	#168,%d5
3:	move.w	(%a0)+,%d0
	add.w	%d4,%d0
	lea	(%a2,%d0.w),%a4
	move.w	(%a0)+,%d0
	add.w	%d5,%d0
	move.w	(%a0)+,%d1
	move.w	(%a0)+,%d2
4:	move.w	(%a0)+,%d3
	beq.s	5f
	cmp.w	#-1,%d3
	beq.s	3b
	move.w	%d0,(%a4)+
	move.w	%d1,(%a4)+
	move.w	%d3,(%a4)+
	move.w	%d2,(%a4)+
	addq.w	#8,%d0
	bra.s	4b
5:	movem.l	(%sp)+,%d4-%d5
	rts
H64BA:	clr.b	OVR+0x10
	cmp.b	#0x13,%d0
	bcc.s	1f
	cmp.b	#0x0d,%d0
	beq.s	1f
	move.b	#1,OVR+0x10
1:	lsl.b	#1,%d0
	bcs.s	2f
	lea	0x6552,%a0
	move.w	(%a0,%d0.w),%d0
	lea	(%a0,%d0.w),%a0
	move.l	%a0,%a3
	lea	0x920000,%a2
	bsr	H64DC
	lea	0x928000,%a2
	move.l	%a3,%a0
	bra	H64DC
2:	jmp	0x6502
H60E2:	moveq	#0,%d0			| $60e2: borra arma y barra (lista a0)
	move.l	#0x1f200000,%d1
	moveq	#7,%d2
	tst.b	SIM
	beq.s	1f
	tst.b	v06d0(%a5)
	beq.s	1f
	lea	0x208(%a0),%a0
	move.l	%d0,(%a0)+
	move.l	%d1,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d1,(%a0)+
	bra.s	2f
1:	move.l	%d0,0x120(%a0)
	move.l	%d1,0x124(%a0)
	move.l	%d0,0x128(%a0)
	move.l	%d1,0x12c(%a0)
	lea	0x1a0(%a0),%a0
2:	jmp	0x6104
H636A:	moveq	#0,%d0			| $636a: barra en sprites
	move.b	vc052+5(%a5),%d0
	add.b	%d0,%d0
	lea	0x714c,%a0
	move.w	(%a0,%d0.w),%d1
	lea	(%a0,%d1.w),%a0
	lea	0x1a0(%a2),%a2
	move.w	#0x70,%d1
	tst.b	SIM
	beq.s	1f
	tst.b	v06d0(%a5)
	beq.s	1f
	lea	0x78(%a2),%a2
	add.w	#160,%d1
1:	jmp	0x6386

| vidas ($74e8)
H74E8:	tst.b	SIM
	bne.s	HLIVES
	lea	P1S,%a4
	jmp	0x74ee
HLIVES:	movem.l	%d0-%d5/%a0-%a4,-(%sp)
	moveq	#0,%d5
	move.b	v06d0(%a5),%d5
	move.w	%d5,%d0
	bsr	STRA
	move.l	%a0,%a4
	moveq	#0,%d0
	move.b	0x13(%a4),%d0
	subq.w	#1,%d0
	bpl.s	1f
	moveq	#0,%d0
1:	cmp.w	#4,%d0
	ble.s	2f
	moveq	#4,%d0
2:	tst.b	v0768(%a5)
	bne	SLIVES
	lea	0x900410,%a0		| limpia el rotulo de su lado
	tst.w	%d5
	beq.s	20f
	lea	0x901310,%a0
20:	moveq	#8,%d1
21:	move.l	#0x24200001,(%a0)
	lea	0x80(%a0),%a0
	dbra	%d1,21b
	lea	0x900410,%a0		| col 8, fila 2
	move.w	#0x100,%d4
	tst.w	%d5
	beq.s	3f
	lea	0x901690,%a0		| col 45, fila 2 (hacia la izquierda)
	neg.w	%d4
3:	moveq	#3,%d3
4:	tst.w	%d0
	beq.s	5f
	subq.w	#1,%d0
	move.l	#0x26200004,(%a0)
	move.l	#0x26300004,4(%a0)	| la fila siguiente es tile+$10; la columna, tile+1
	move.l	#0x26210004,0x80(%a0)
	move.l	#0x26310004,0x84(%a0)
	bra.s	6f
5:	move.l	#0x24200001,%d1
	move.l	%d1,(%a0)
	move.l	%d1,4(%a0)
	move.l	%d1,0x80(%a0)
	move.l	%d1,0x84(%a0)
6:	add.w	%d4,%a0
	dbra	%d3,4b
	lea	PST,%a1			| GAME OVER en su lado
	tst.b	(%a1,%d5.w)
	bne.s	9f
	lea	0x900410,%a0
	tst.w	%d5
	beq.s	7f
	lea	0x901310,%a0
7:	lea	GOTXT(%pc),%a1
8:	moveq	#0,%d1
	move.b	(%a1)+,%d1
	beq.s	9f
	add.w	#0x2400,%d1
	move.w	%d1,(%a0)
	move.w	#1,2(%a0)
	lea	0x80(%a0),%a0
	bra.s	8b
9:	movem.l	(%sp)+,%d0-%d5/%a0-%a4
	rts
SLIVES:	lea	0x920000,%a1
	bsr.s	1f
	lea	0x928000,%a1
	bsr.s	1f
	bra.s	9b
1:	lea	0x1e0(%a1),%a0
	move.w	#128,%d1
	moveq	#16,%d4
	tst.w	%d5
	beq.s	2f
	lea	0x258(%a1),%a0
	move.w	#424,%d1
	moveq	#-16,%d4
2:	move.w	%d0,%d2
	moveq	#3,%d3
3:	tst.w	%d2
	beq.s	4f
	subq.w	#1,%d2
	move.w	%d1,(%a0)+
	move.w	#32,(%a0)+
	move.w	#0x3e,(%a0)+
	clr.w	(%a0)+
	bra.s	5f
4:	clr.l	(%a0)+
	move.l	#0x1f200000,(%a0)+
5:	add.w	%d4,%d1
	dbra	%d3,3b
	rts
GOTXT:	.asciz	"GAME OVER"
	.even
| arma y vidas del contexto cargado
HUDALL:	movem.l	%d0-%d7/%a0-%a4,-(%sp)
	jsr	0x60a2
	bsr	HLIVES
	movem.l	(%sp)+,%d0-%d7/%a0-%a4
	rts
| al activarse el modo a dos en marcha: borra el marcador central y pinta los dos
HUDFIX:	tst.b	OVR
	beq.s	9f
	clr.b	OVR
	movem.l	%d0-%d7/%a0-%a4,-(%sp)
	clr.b	SIM
	jsr	0x60cc+0		| borra arma y barra en el centro
	move.b	#1,SIM
	lea	0x9014f0,%a0		| vidas de abajo a la derecha
	moveq	#5,%d1
1:	move.l	#0x24200001,(%a0)
	move.l	#0x24200001,4(%a0)
	lea	0x80(%a0),%a0
	dbra	%d1,1b
	lea	0x920200,%a0
	clr.l	(%a0)
	lea	0x928200,%a0
	clr.l	(%a0)
	moveq	#1,%d0
	bsr	SETCTX
	bsr	HUDALL
	moveq	#0,%d0
	bsr	SETCTX
	bsr	HUDALL
	movem.l	(%sp)+,%d0-%d7/%a0-%a4
9:	rts

| texto de la pantalla del mapa: READY neutro
READYT:	tst.b	SIM
	beq.s	1f
	move.w	#0x0c,vb63c(%a5)
	rts
1:	move.w	#0x0b,vb63c(%a5)
	rts

| ==================================================================
|  Plataformas, muros y corrientes: tambien para el otro jugador
| ==================================================================
| a3 = bloque de contexto del que NO esta cargado; a2 = su estructura
OTHB:	lea	CTX1,%a3
	lea	P2S,%a2
	tst.b	CUR
	beq.s	9f
	lea	CTX0,%a3
	lea	P1S,%a2
9:	rts
| Z=0 si el objetivo actual (a0) esta montado en algo o arrastrado por una corriente
LOCKED:	movem.l	%d0/%a1-%a3,-(%sp)
	moveq	#0,%d0
	move.b	(%a0),%d0
	lea	P1S,%a1
	lea	CTX0+c094a,%a2
	tst.b	%d0
	beq.s	1f
	lea	P2S,%a1
	lea	CTX1+c094a,%a2
1:	cmp.b	CUR,%d0
	bne.s	2f
	lea	v094a(%a5),%a2
2:	btst	#4,8(%a1)
	bne.s	9f
	lea	c0966-c094a(%a2),%a3	| en memoria viva la distancia es otra
	cmp.l	#v094a+0xff8000,%a2
	bne.s	3f
	lea	v0966(%a5),%a3
3:	cmp.l	#0xb5e4,(%a3)		| agarrado por un enemigo
	seq	%d0
	tst.b	%d0
	bne.s	9f
	tst.b	vbfd8(%a5)		| viento de la fase: no cuenta
	bne.s	8f
	tst.l	(%a2)
	bra.s	9f
8:	cmp.b	%d0,%d0
9:	movem.l	(%sp)+,%d0/%a1-%a3
	rts

| intercambio ligero con el bloque a3 (llamarlo dos veces lo deshace)
	.macro XL v,c
	move.l	\v(%a5),%d0
	move.l	\c(%a3),\v(%a5)
	move.l	%d0,\c(%a3)
	.endm
	.macro XW v,c
	move.w	\v(%a5),%d0
	move.w	\c(%a3),\v(%a5)
	move.w	%d0,\c(%a3)
	.endm
	.macro XB v,c
	move.b	\v(%a5),%d0
	move.b	\c(%a3),\v(%a5)
	move.b	%d0,\c(%a3)
	.endm
SWAPL:	XL v0868,c0868
	XL v086c,c086c
	XW v0938,c0938
	XL v094a,c094a
	XL v0952,c0952
	XW vd588,c_588
	XW vd58c,c_58c
	XB vd591,c_591
	XB vd592,c_592
	XW vd596,c_596
	XW vd59a,c_59a
	XB vd59e,c_59e
	XW vd5ba,c_5ba
	XW vd6ea,c_6ea
	XW v0956,c0956
	eor.b	#1,v06d0(%a5)
	rts
| Z=1 si hay que repetir para el otro: los dos juegan y |dx| < d1
NEARO:	tst.b	SIM
	beq.s	8f
	cmp.w	#0x0101,PST
	bne.s	9f
	bsr	OTHB
	btst	#3,8(%a2)
	bne.s	9f
	move.w	(%a2),%d0
	sub.w	(%a1),%d0
	bpl.s	1f
	neg.w	%d0
1:	cmp.w	%d1,%d0
	bcc.s	8f
	cmp.b	%d0,%d0
	rts
8:	moveq	#1,%d0
9:	rts
| entrada de DUOF del objeto a1 en a4
DUOA:	move.l	%a1,%d0
	sub.l	#0xff1a72,%d0
	lsr.w	#7,%d0
	lea	DUOF,%a4
	add.w	%d0,%a4
	rts
| macro: llama a \body con el jugador cargado y luego con el otro.
| \flag = desplazamiento del byte de estado del objeto que es por jugador (0 = ninguno)
	.macro TWICE name,body,dist,flag
\name:	movem.l	%d1/%a0,-(%sp)		| parametros de entrada
	bsr	\body
	move.w	#\dist,%d1
	bsr	NEARO
	bne.s	9f
	move.l	(%sp),%d1
	move.l	4(%sp),%a0
	movem.l	%d2-%d7/%a1/%a3-%a4/%a6,-(%sp)
	bsr	SWAPL
	.if \flag
	bsr	DUOA
	move.l	%a4,-(%sp)
	move.b	\flag(%a1),-(%sp)
	move.b	(%a4),\flag(%a1)
	.endif
	move.l	%a1,-(%sp)
	move.l	%a3,-(%sp)
	bsr	\body
	move.l	(%sp)+,%a3
	move.l	(%sp)+,%a1
	.if \flag
	move.b	(%sp)+,%d0
	move.l	(%sp)+,%a4
	move.b	\flag(%a1),(%a4)
	move.b	%d0,\flag(%a1)
	.endif
	bsr	SWAPL
	movem.l	(%sp)+,%d2-%d7/%a1/%a3-%a4/%a6
9:	addq.l	#8,%sp
	rts
	.endm
	.macro ENTA2 name,cont
\name:	move.l	v0868(%a5),%a2
	moveq	#0,%d0
	jmp	\cont
	.endm
	ENTA2 O_B1,0x27a06
	ENTA2 O_B2,0x281f6
	ENTA2 O_B3,0x289e6
	ENTA2 O_B4,0x29370
	ENTA2 O_H,0x3c0c0
O_C:	move.l	v0868(%a5),%a2
	tst.b	0x42(%a1)
	jmp	0x2d806
O_D:	move.l	v0868(%a5),%a2
	tst.b	0x42(%a1)
	jmp	0x36668
O_E:	move.l	v0868(%a5),%a2
	moveq	#0,%d0
	move.b	0x41(%a1),%d0
	lea	0x2edb4,%a0
	add.w	(%a0,%d0.w),%a0
	jmp	(%a0)
O_F:	moveq	#0,%d0
	move.b	0x0b(%a1),%d0
	jmp	0x3b6f0
O_G:	move.l	v0868(%a5),%a2
	moveq	#0,%d0
	move.b	0x41(%a1),%d0
	lea	0x434a6,%a0
	add.w	(%a0,%d0.w),%a0
	jmp	(%a0)
O_I1:	move.l	v0868(%a5),%a2
	move.w	0x50(%a1),0x44(%a1)
	jmp	0x34eae
O_I2:	move.l	v0868(%a5),%a2
	move.w	#0x10,0x50(%a1)
	jmp	0x3546a
O_I3:	move.l	v0868(%a5),%a2
	move.w	0x50(%a1),0x44(%a1)
	jmp	0x35cb4
O_J:	jsr	0x3af82
	move.b	v0939(%a5),0x48(%a1)
	rts
	TWICE H_B1,O_B1,0x28,0
	TWICE H_B2,O_B2,0x28,0
	TWICE H_B3,O_B3,0x28,0
	TWICE H_B4,O_B4,0x28,0
	TWICE H_C,O_C,0x30,0
	TWICE H_D,O_D,0x30,0
	TWICE H_E,O_E,0x7fff,0x41
	TWICE H_F,O_F,0x90,0x46
	TWICE H_G2,O_G,0x7fff,0x41
	TWICE H_H,O_H,0x60,0x41
	TWICE H_I1,O_I1,0x80,0
	TWICE H_I2,O_I2,0x80,0
	TWICE H_I3,O_I3,0x80,0
	TWICE H_J,O_J,0x7fff,0x48
| el puente tiene dos tramos (estados 0/2 y 4/6): el del otro sigue al tramo
H_G:	tst.b	SIM
	beq	O_G
	bsr	DUOA
	move.b	0x41(%a1),%d0
	and.b	#4,%d0
	and.b	#2,(%a4)
	or.b	%d0,(%a4)
	bra	H_G2

| lengua larga ($270..): el otro tambien se sube; [d586] = ya se mueve
H_A:	move.w	#0x100,%d1
	bsr	NEARO
	bne	9f
	bsr	DUOA
	move.w	(%a2),%d0
	cmp.w	(%a1),%d0
	bcs.s	3f
	cmp.w	#0x928,%d0
	bcc.s	3f
	move.w	4(%a1),%d1
	add.w	#0x1b,%d1
	btst	#2,0x11(%a2)
	beq.s	1f
	subq.w	#8,%d1
1:	sub.w	4(%a2),%d1
	tst.b	(%a4)
	bne.s	2f
	tst.b	0x50(%a1)		| solo la punta lleva gente
	beq.s	9f
	tst.w	%d1			| aun no: sube si la pisa
	bmi.s	9f
	add.w	%d1,4(%a2)
	clr.l	0x14(%a2)
	clr.l	0x18(%a2)
	bset	#4,8(%a2)
	bclr	#0,8(%a2)
	move.b	#1,(%a4)
	move.b	#1,vd586(%a5)
	bra.s	9f
2:	tst.b	c0938+1(%a3)		| ha saltado
	bne.s	4f
	add.w	%d1,4(%a2)
	tst.b	vd87a(%a5)
	bne.s	9f
	add.l	#0xcc00,(%a2)
	bra.s	9f
3:	tst.b	(%a4)
	beq.s	9f
4:	clr.b	(%a4)
	bclr	#4,8(%a2)
9:	jmp	0x27218

| muros invisibles de los jefes: ninguno pasa de la x del objeto
H_K1:	lea	P1S,%a0
	bsr.s	1f
	lea	P2S,%a0
	tst.b	SIM
	beq.s	9f
1:	move.w	(%a0),%d0
	btst	#7,9(%a1)
	bne.s	2f
	cmp.w	(%a1),%d0
	bcs.s	9f
	move.w	(%a1),(%a0)
	rts
2:	cmp.w	(%a1),%d0
	bcc.s	9f
	move.w	(%a1),(%a0)
9:	rts
H_K2:	lea	P1S,%a0
	bsr.s	1f
	lea	P2S,%a0
	tst.b	SIM
	beq.s	9f
1:	move.w	(%a0),%d0
	cmp.w	(%a1),%d0
	bcs.s	9f
	move.w	(%a1),(%a0)
9:	rts

| ==== musica de muerte ($4544): solo si no queda nadie en pie ====
H_DIE:	tst.b	SIM
	beq.s	1f
	movem.l	%d0/%a0,-(%sp)
	moveq	#1,%d0
	sub.b	v06d0(%a5),%d0
	lea	PST,%a0
	cmp.b	#1,(%a0,%d0.w)
	bne.s	0f
	bsr	STRA
	btst	#3,8(%a0)
	bne.s	0f
	movem.l	(%sp)+,%d0/%a0
	rts
0:	movem.l	(%sp)+,%d0/%a0
1:	move.w	#8,%d0
	jmp	0x446a

| ==== final del juego ($9c66..$9ec8): escenas de un solo personaje ====
H_ENDS:	jsr	0x830
	move.b	SIM,SIMSV
	clr.b	SIM
	rts
H_ENDE:	move.b	#1,v06ce(%a5)
	move.b	SIMSV,SIM
	clr.b	SIMSV
	rts

| ==== vuelta al titulo ($b496): se acaba el modo a dos ====
H_END:	clr.b	vd00c(%a5)
	clr.b	SIM
	clr.w	PST
	clr.b	SIMSV
	rts

| ==== lenguas de la fase 4 ($493d4): arrastran a los dos ====
| Cada jugador lleva su propio estado en cada lengua: bytes $41, $0f y $1f del objeto,
| con los del otro en DUOF, DUOG y DUOH.
O_K:	tst.b	vd6ea+1(%a5)
	bne.s	1f
	moveq	#0,%d0
	move.b	0x41(%a1),%d0
	jmp	0x493e0
1:	rts
XLENG:	move.b	0x41(%a1),%d0
	move.b	(%a4),0x41(%a1)
	move.b	%d0,(%a4)
	move.b	0x0f(%a1),%d0
	move.b	DUOG-DUOF(%a4),0x0f(%a1)
	move.b	%d0,DUOG-DUOF(%a4)
	move.b	0x1f(%a1),%d0
	move.b	DUOH-DUOF(%a4),0x1f(%a1)
	move.b	%d0,DUOH-DUOF(%a4)
	rts
H_K:	bsr	O_K
	tst.b	SIM
	beq.s	9f
	bsr	DUOA
	move.w	#0x100,%d1		| lejos y sin usarla: nada que hacer
	tst.b	(%a4)
	beq.s	1f
	move.w	#0x7fff,%d1
1:	bsr	NEARO
	bne.s	9f
	movem.l	%d2-%d7/%a1/%a3-%a4/%a6,-(%sp)
	bsr	SWAPL
	bsr	XLENG
	movem.l	%a1/%a3-%a4,-(%sp)
	bsr	O_K
	movem.l	(%sp)+,%a1/%a3-%a4
	bsr	XLENG
	bsr	SWAPL
	movem.l	(%sp)+,%d2-%d7/%a1/%a3-%a4/%a6
9:	rts
| al recolocar al jugador cargado, ninguna lengua se acuerda de el
LENGCLR:
	movem.l	%d0-%d1/%a0-%a1,-(%sp)
	lea	0xff1a72,%a1
	lea	TGT,%a0
	move.w	#265,%d1
1:	cmp.l	#0x493a0,0x34(%a1)
	bne.s	3f
	move.b	(%a0),%d0
	and.b	#1,%d0
	cmp.b	CUR,%d0
	bne.s	2f
	clr.b	0x41(%a1)
	bra.s	3f
2:	clr.b	DUOF-TGT(%a0)
3:	lea	0x80(%a1),%a1
	addq.l	#1,%a0
	dbra	%d1,1b
	movem.l	(%sp)+,%d0-%d1/%a0-%a1
	rts
