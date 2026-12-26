| TIGER ROAD 2 JUGADORES SIMULTANEOS  (68000, GNU as)
| Contexto simetrico: $61C-$76B (jugador, arma, efectos, sombra) + variables sueltas. "cur" = jugador cargado;
| el otro vive en OS/OG. Dos intercambios por fotograma. A5 = $FFC000 siempre.
        .equ PL,    0x61c
        .equ V,     0x3a00
        .equ mode,  V+0            | 1 = partida de verdad en marcha
        .equ cur,   V+1            | jugador cargado (0/1)
        .equ st,    V+2            | por jugador: 0 fuera, 1 jugando, 2 muerto esperando, 3 llegando (copia)
        .equ tm,    V+4            | temporizador de cada uno
        .equ vis,   V+6            | P2 ha participado en esta partida (marcador)
        .equ inb,   V+7            | fotograma a dos en curso
        .equ lastf, V+8
        .equ pslot, V+9            | paleta que usa P2 este fotograma (<0 ninguna)
        .equ lslot, V+10
        .equ pend,  V+11           | falta que el otro firme su record
        .equ cdc,   V+12           | quien provoco la salida (n+1)
        .equ far,   V+13
        .equ dead,  V+14           | .b x2
        .equ ps,    V+16
        .equ pe,    V+20
        .equ px,    V+24           | .w x2
        .equ fy,    V+28
        .equ ph,    V+30
        .equ bsc,   V+32           | puntos antes del bonus
        .equ esp,   V+36           | .w lista de escaleras de la primera pasada
        .equ esn,   V+38           | .b cuantas
        .equ hl,    V+40           | .b x2: fotogramas que lleva cada uno agarrado por el gigante
        .equ OS,    V+0x40         | 0x150
        .equ OG,    V+0x190        | 0x40
        .equ TB,    V+0x1d0        | 0x21a: bit0 objetivo, bit2 golpeado, bit3 por quien
        .equ gIN,   OG+0
        .equ gCOC,  OG+2
        .equ gLIV,  OG+3
        .equ gSC,   OG+4           | 9e..a6
        .equ gB2,   OG+14
        .equ gB3,   OG+15
        .equ gB7,   OG+17          | b7..bd
        .equ gB8,   OG+18
        .equ g31,   OG+24
        .equ g34,   OG+26
        .equ g7A,   OG+28
        .equ g7C,   OG+30
        .equ gL1,   OG+32          | 290c..2911
        .equ gL2,   OG+38          | 2a76..2a85
        .equ CX,    0x2c56
        .equ CY,    0x2c5a

        .macro XL a,b
        move.l  \a(a5),d1
        move.l  \b(a5),\a(a5)
        move.l  d1,\b(a5)
        .endm
        .macro XW a,b
        move.w  \a(a5),d1
        move.w  \b(a5),\a(a5)
        move.w  d1,\b(a5)
        .endm
        .macro XB a,b
        move.b  \a(a5),d1
        move.b  \b(a5),\a(a5)
        move.b  d1,\b(a5)
        .endm

        .text
        .globl _start
_start:
|---------------------------------------------------------------- contexto
swapG:  move.l  d1,-(sp)                | solo variables sueltas
        XW 0x2a,gIN
        XB 0x8c,gCOC
        XB 0x96,gLIV
        XL 0x9e,gSC
        XL 0xa2,gSC+4
        XB 0xa6,gSC+8
        XW 0xb2,gB2
        XB 0xb7,gB7
        XL 0xb8,gB8
        XW 0xbc,gB8+4
        XB 0x31,g31
        XW 0x34,g34
        XW 0x7a,g7A
        XW 0x7c,g7C
        XL 0x290c,gL1
        XW 0x2910,gL1+4
        move.l  (sp)+,d1
        rts

swapo:  movem.l d0-d7/a0-a3,-(sp)       | cambia de jugador cargado
        jbsr    swapG
        XL 0x2a76,gL2
        XL 0x2a7a,gL2+4
        XL 0x2a7e,gL2+8
        XL 0x2a82,gL2+12
        lea     PL(a5),a0
        lea     OS(a5),a1
        lea     PL+0x150(a5),a2
1:      movem.l (a0),d0-d3
        movem.l (a1),d4-d7
        movem.l d4-d7,(a0)
        movem.l d0-d3,(a1)
        lea     16(a0),a0
        lea     16(a1),a1
        cmpa.l  a2,a0
        jbcs    1b
        eori.b  #1,cur(a5)
        movem.l (sp)+,d0-d7/a0-a3
        rts

sto:    lea     st(a5),a1               | a1 -> st del otro
        tst.b   cur(a5)
        jbne    1f
        addq.l  #1,a1
1:      rts

inp:    move.b  0x2a(a5),0x2b(a5)       | mando del cargado
        move.b  0x24(a5),0x2a(a5)
        tst.b   cur(a5)
        jbeq    1f
        move.b  0x26(a5),0x2a(a5)
1:      rts

|---------------------------------------------------------------- inicio, continue y fin
h_start:move.w  #0x14,2(a5)
        clr.l   mode(a5)                | mode,cur,st
        clr.l   tm(a5)                  | tm,vis,inb
        clr.l   lastf(a5)
        clr.l   lastf+4(a5)
        move.b  #1,mode(a5)
        move.b  #1,st(a5)
        move.b  0x119(a5),st+1(a5)
        move.b  0x119(a5),vis(a5)
        move.b  #0xff,pslot(a5)
        move.b  #10,lslot(a5)
        clr.b   0x119(a5)               | adios al modo alterno
        lea     TB(a5),a0
        move.w  #0x10c,d0
1:      clr.w   (a0)+
        dbra    d0,1b
        rts

h_init: jsr     0x3a0e.w                | bloque inicial de los dos
        jbsr    initG
        move.w  #0x2006,d0
        rts
initG:  move.b  0x82(a5),gLIV(a5)
        move.l  0x9e(a5),d0
        clr.l   gSC(a5)
        clr.l   gSC+4(a5)
        clr.b   gSC+8(a5)
        movea.l 0x84(a5),a0
        move.w  (a0),gSC+4(a5)
        move.w  0xb2(a5),gB2(a5)        | energia maxima: la del equipo
        clr.b   gB7(a5)
        clr.l   gB8(a5)
        clr.w   gB8+4(a5)
        move.b  0xb8(a5),gB8(a5)
        clr.w   gIN(a5)
        move.b  0x8c(a5),d0
        eori.b  #1,d0
        move.b  d0,gCOC(a5)
        rts

h_life: move.b  d0,0x96(a5)             | tras quitar una vida al cargado
        jbne    8f
        tst.b   mode(a5)
        jbeq    9f
        jbsr    sto
        tst.b   0xa9(a5)                | fin del juego: acaban los dos
        jbne    7f
        tst.b   (a1)
        jbeq    7f
        tst.b   gLIV(a5)
        jbeq    7f
        jbsr    swapo
        move.b  #1,(a1)
        jbsr    sto
        clr.b   (a1)
8:      move.l  #0x2c06a,(sp)
        rts
7:      clr.w   st(a5)
        move.b  vis(a5),pend(a5)
9:      rts

h_c8:   tst.w   6(a5)                   | continue: antes firma el otro
        jbne    1f
        tst.b   pend(a5)
        jbeq    1f
        clr.b   pend(a5)
        jbsr    swapo
        move.w  #4,2(a5)
        addq.l  #4,sp
        rts
1:      move.w  6(a5),d0
        lea     0x2c0f2,a0
        move.w  (a0,d0.w),d0
        rts

h_cont: move.w  #0xc,6(a5)              | sigue el que pulsa START
        moveq   #0,d0
        btst    #1,0x20(a5)
        jbeq    1f
        moveq   #1,d0
        st      vis(a5)
1:      cmp.b   cur(a5),d0
        jbeq    2f
        jbsr    swapo
2:      jbsr    sto
        clr.w   st(a5)
        lea     st(a5),a0
        move.b  #1,(a0,d0.w)
        rts

h_end:  move.w  #4,(a5)
        clr.l   mode(a5)
        clr.b   vis(a5)
        move.b  #0xff,pslot(a5)
        rts

h_tover:jsr     0x4cce.w                | tiempo agotado: los dos pierden vida
        jsr     0x3cb8.w
        tst.b   mode(a5)
        jbeq    1f
        jbsr    sto
        cmpi.b  #1,(a1)
        jbne    1f
        jbra    loseo
1:      rts

loseo:  move.b  gLIV(a5),d0             | el otro pierde una vida
        moveq   #1,d1
        andi.b  #0xef,ccr
        sbcd    d1,d0
        move.b  d0,gLIV(a5)
        jbsr    sto
        move.b  #240,2(a1)
        move.b  #2,(a1)
        tst.b   gLIV(a5)
        jbne    1f
        clr.b   (a1)
        lea     0xfec104,a0             | GAME OVER en su linea
        tst.b   gCOC(a5)
        jbeq    2f
        lea     0x40(a0),a0
2:      movea.l a0,a1
        moveq   #23,d0
3:      move.w  #0x20,(a1)+
        dbra    d0,3b
        addq.l  #4,a0
        lea     tgo(pc),a1
        moveq   #8,d0
4:      move.b  #7,(a0)+
        move.b  (a1)+,(a0)+
        dbra    d0,4b
1:      move.w  #0x4004,d0
        jmp     0x2db6.w
tgo:    .ascii  "GAME OVER"
        .even

|---------------------------------------------------------------- fotograma de juego
h_play: tst.b   0x8d(a5)
        jbne    1f
        tst.b   mode(a5)
        jbne    play2
1:      jsr     0x2d16.w
        jmp     0x2c33c
play2:  jbsr    joins
        jbsr    suelta
        jbsr    sto
        move.b  0x17(a5),d0             | si no venimos del fotograma anterior, se reagrupan
        move.b  d0,d1
        sub.b   lastf(a5),d1
        move.b  d0,lastf(a5)
        cmpi.b  #1,d1
        jbeq    3f
        cmpi.b  #1,(a1)
        jbne    2f
        move.b  #3,(a1)
        move.b  #120,2(a1)
2:      cmpi.b  #150,2(a1)
        jbls    3f
        move.b  #150,2(a1)
3:      cmpi.b  #1,(a1)
        jbeq    both
        tst.b   (a1)
        jbeq    4f
        jbsr    arrive
4:      jbsr    inp
        jmp     0x2c33c

arrive: tst.b   2(a1)
        jbeq    1f
        subq.b  #1,2(a1)
1:      tst.w   0xc8(a5)                | c8/c9: muerte o fin de fase
        jbne    9f
        tst.b   0xcd(a5)
        jbne    9f
        cmpi.b  #150,2(a1)
        jbhi    9f
        cmpi.b  #3,PL(a5)
        jbeq    9f
        cmpi.b  #2,PL+2(a5)
        jbne    9f
        move.b  PL+3(a5),d0
        cmpi.b  #8,d0                   | en la cuerda o cayendo por el pozo: esperar
        jbeq    9f
        cmpi.b  #0x10,d0
        jbeq    9f
        cmpi.b  #6,d0
        jbne    1f
        tst.b   PL+0x58(a5)             | tramo de vuelo
        jbne    2f
1:      tst.b   2(a1)
        jbeq    2f
        tst.b   d0
        jbne    9f
        tst.b   PL+0x25(a5)
        jbeq    9f
2:      move.b  (a1),d7
        move.b  #1,(a1)
        jbra    spawn
9:      rts

| El gigante es el unico que suelta a quien agarra. Si desaparece (camara, muerte), se le suelta aqui.
suelta: tst.b   vis(a5)
        jbeq    9f
        moveq   #0,d0
        move.b  cur(a5),d0
        lea     PL(a5),a0
        jbsr    1f
        eori.b  #1,d0
        lea     OS(a5),a0
1:      lea     hl(a5),a1
        adda.w  d0,a1
        cmpi.b  #0xa,3(a0)
        jbne    2f
        cmpi.b  #8,4(a0)
        jbcs    2f
        tst.b   5(a0)
        jbne    2f
        addq.b  #1,(a1)
        cmpi.b  #100,(a1)               | un agarre normal dura 72
        jbcs    9f
        move.b  #0xa,4(a0)
        move.b  #2,5(a0)                | cae desde un poco mas arriba, para no quedar dentro del suelo
        addi.w  #0x28,0xa(a0)
2:      clr.b   (a1)
9:      rts

h_gig:  subq.b  #1,0x24(a6)             | pasos del agarre del gigante
        jbeq    1f
        addq.l  #4,sp
        rts
1:      tst.b   vis(a5)
        jbeq    2f
        cmpi.b  #0xa,PL+3(a5)           | ya no lo tiene: que no mueva ni golpee al que este cargado
        jbeq    2f
        addq.l  #4,sp
        jmp     0x1883e
2:      rts

joins:  jbsr    sto
        tst.b   (a1)
        jbne    9f
        tst.w   0xc8(a5)
        jbne    9f
        move.b  0x21(a5),d0
        not.b   d0
        and.b   0x20(a5),d0
        moveq   #1,d1
        sub.b   cur(a5),d1
        btst    d1,d0
        jbeq    9f
        tst.b   0x118(a5)
        jbne    1f
        move.b  0x116(a5),d0
        jbeq    9f
        moveq   #1,d1
        andi.b  #0xef,ccr
        sbcd    d1,d0
        move.b  d0,0x116(a5)
        move.w  #0x4000,d0
        jsr     0x2db6.w
1:      jbsr    initG
        move.b  #2,(a1)
        move.b  #150,2(a1)
        st      vis(a5)
        movem.l a1,-(sp)
        jbsr    h_hudv                  | rotulos, puntos y vidas de los dos
        movem.l (sp)+,a1
9:      rts

| el otro aparece junto al cargado. d7 = estado anterior (2 = energia llena)
spawn:  lea     PL(a5),a4
        moveq   #-20,d6
        tst.b   0x27(a4)
        jbeq    1f
        neg.w   d6
1:      jbsr    pisa
        jbeq    3f
        neg.w   d6
        jbsr    pisa
        jbeq    3f
        moveq   #0,d6
3:      move.w  6(a4),d0
        add.w   d6,d0
        swap    d0
        move.w  0xa(a4),d0
        move.l  d0,-(sp)                | x:y
        move.b  0x27(a4),-(sp)          | sentido
        move.w  0x1c(a4),d3
        move.b  0x1f(a4),d4
        move.b  0x58(a4),d2
        jbeq    4f
        move.b  0x26(a4),(sp)
4:        cmpi.b  #4,d7
        jbeq    4f
        move.b  0xb3(a5),d0
        cmp.b   0x44(a4),d0
        jbne    4f
        moveq   #2,d7
4:      jbsr    swapo
        lea     PL(a5),a6
        move.b  0x44(a6),d6
        jbeq    5f
        cmpi.b  #2,d7
        jbne    6f
5:      move.b  0xb3(a5),d6
6:      lea     PL(a5),a0
        moveq   #83,d0
7:      clr.l   (a0)+
        dbra    d0,7b
        move.b  #3,0x31(a5)
        move.w  #0xe90c,0x34(a5)
        lea     PL+0x90+0x1d(a5),a0
        moveq   #2,d0
8:      move.b  #0x14,(a0)
        lea     0x30(a0),a0
        dbra    d0,8b
        move.l  #0xc70cc6dc,0x290c(a5)
        move.w  #0xc6ac,0x2910(a5)
        clr.w   0x7a(a5)
        move.w  #0xea86,0x7c(a5)
        move.w  d3,0x1c(a6)
        move.b  d4,0x1f(a6)
        move.b  d2,0x58(a6)
        move.b  (sp)+,d0
        andi.b  #1,d0                   | trepando vale 2-3
        move.b  d0,0x1e(a6)
        move.b  d0,0x27(a6)
        move.w  (sp)+,6(a6)
        move.w  (sp)+,0xa(a6)
        move.w  6(a6),PL+0x126(a5)
        move.w  0xa(a6),d0
        subi.w  #0x10,d0
        move.w  d0,PL+0x12a(a5)
        move.b  #1,PL+0x120(a5)
        move.b  d6,0x44(a6)
        move.b  d6,0x46(a6)
        move.b  0xb3(a5),0x49(a6)
        move.b  0xba(a5),0x56(a6)
        cmpi.b  #0xc,0xb7(a5)
        jbeq    1f
        move.b  0xb7(a5),0xb9(a5)
1:      move.b  #1,0x4c(a6)
        cmpi.b  #2,0xb8(a5)
        jbls    1f
        move.b  #2,0x4c(a6)
1:      jsr     0x8304
        move.l  #0xb1d2,0x18(a6)
        move.b  #1,0x25(a6)
        move.b  #2,2(a6)
        move.b  #2,(a6)                 | inmune mientras dure $57
        move.b  #180,0x57(a6)
        cmpi.b  #2,d7
        jbeq    1f
        move.b  #70,0x57(a6)
1:      moveq   #0,d0
        move.b  0x27(a6),d0
        tst.b   0x1c(a6)
        jbne    2f
        moveq   #0,d3
        jsr     0xb28a
        tst.b   0x58(a6)                | vuela: su propia rutina se inicia sola
        jbeq    3f
        move.b  #6,3(a6)
        move.b  0x27(a6),0x26(a6)
        jbra    3f
2:      lea     0xa728,a0
        jsr     0x2c66.w
3:      jsr     0x1e5c.w
        jbsr    swapo
        clr.b   far(a5)
        move.w  PL+0xa(a5),fy(a5)
        jbra    setpx

| hay suelo en x+d6 y no hay pared? Z=1 si vale
pisa:   move.w  6(a4),d0
        add.w   d6,d0
        move.w  d0,d1
        sub.w   CX(a5),d1
        subi.w  #0x12,d1
        cmpi.w  #0xdc,d1
        jbhi    9f
        tst.b   0x58(a4)                | volando no hace falta suelo
        jbne    1f
        move.w  0xa(a4),d1
        subi.w  #0x12,d1
        jsr     0x2ef6.w
        tst.w   d5
        jbne    9f
1:      move.w  6(a4),d0
        add.w   d6,d0
        move.w  0xa(a4),d1
        jsr     0x2ef6.w
        eori.b  #1,d5
9:      rts

setpx:  move.w  PL+6(a5),d0
        move.w  OS+6(a5),d1
        tst.b   cur(a5)
        jbeq    1f
        exg     d0,d1
1:      move.w  d0,px(a5)
        move.w  d1,px+2(a5)
        rts

|---------------------------------------------------------------- los dos a la vez
both:   addq.l  #4,sp                   | hacemos el fotograma entero
        st      inb(a5)
        clr.b   cdc(a5)
        clr.w   dead(a5)
        clr.b   ph(a5)
        jbsr    phase
        jbsr    swapo
        st      ph(a5)
        jbsr    phase
        jsr     0x2f626
        jbsr    chkcd
        move.b  0x17(a5),d0
        andi.b  #3,d0
        jbne    1f
        jsr     0x2bbc.w                | vida extra
1:      jbsr    swapo
        jsr     0x2f626
        jbsr    chkcd
        jbsr    camara
        jsr     0x55b4.w
        jsr     0x3ef0.w
        jsr     0x2d630
        jbsr    lejos
        jsr     0x31fa8
        clr.b   inb(a5)
| muertes
        moveq   #0,d2
        move.b  cur(a5),d2
        lea     dead(a5),a0
        move.b  (a0,d2.w),d3            | cargado
        eori.b  #1,d2
        move.b  (a0,d2.w),d4            | el otro
        jbeq    2f
        jbsr    loseo
2:      tst.b   d3
        jbeq    3f
        tst.b   d4
        jbne    4f
        jbsr    swapo
        jbsr    loseo
        jbra    3f
4:      move.b  #1,0xc8(a5)             | han caido los dos: como el original
3:      move.b  cdc(a5),d0              | sale el que provoco la salida
        jbeq    5f
        subq.b  #1,d0
        cmp.b   cur(a5),d0
        jbeq    5f
        jbsr    sto
        cmpi.b  #1,(a1)
        jbne    5f
        jbsr    swapo
5:      rts

chkcd:  tst.b   0xcd(a5)                | salida, o fin de fase por jefe
        jbne    2f
        tst.b   0xc9(a5)
        jbeq    1f
2:      tst.b   cdc(a5)
        jbne    1f
        move.b  cur(a5),d0
        addq.b  #1,d0
        move.b  d0,cdc(a5)
1:      rts

        .macro LOOP base,n,size,body
        lea     \base(a5),a6
        moveq   #\n-1,d7
101:    tst.b   (a6)
        jbeq    102f
        jbsr    tag
        jbne    102f
        jbsr    \body
102:    lea     \size(a6),a6
        dbra    d7,101b
        .endm

phase:  jbsr    inp
        tst.b   ph(a5)                  | escaleras: son de los dos. La rutina del jugador gasta la lista ($53)
        jbne    2f
        lea     0x144c(a5),a6
        moveq   #11,d7
1:      tst.b   (a6)
        jbeq    3f
        jbsr    b_e4d0
3:      lea     0x20(a6),a6
        dbra    d7,1b
        move.w  0x56(a5),esp(a5)
        move.b  0x53(a5),esn(a5)
2:      move.w  esp(a5),0x56(a5)
        move.b  esn(a5),0x53(a5)
        LOOP 0x210c,2,0x40,b_231a
        move.b  0xd8(a5),-(sp)
        cmpi.b  #0xa,OS+2(a5)           | el otro esta en la escena de victoria: este no puede salir
        jbne    1f
        move.b  #1,0xd8(a5)
1:      jsr     0x80d0
        move.b  (sp)+,0xd8(a5)
        tst.b   0xc8(a5)
        jbeq    1f
        clr.b   0xc8(a5)
        moveq   #0,d0
        move.b  cur(a5),d0
        lea     dead(a5),a0
        st      (a0,d0.w)
1:      jsr     0xbc4c
        jsr     0xcd90
        LOOP 0x236c,30,0x30,b_fce6
        LOOP 0x76c,20,0x40,b_14aa
        LOOP 0x102c,22,0x30,b_d6e2
        LOOP 0x15cc,30,0x40,b_e520
        LOOP 0xc6c,20,0x30,b_fed4
        LOOP 0x218c,10,0x30,b_fe18
        LOOP 0x1d4c,20,0x30,b_1802
        jbra    chkcd

jl:     moveq   #0,d0
        move.b  0x1c(a6),d0
        movea.l (a0,d0.w),a0
        jmp     (a0)
jw:     move.w  (a0,d0.w),d1
        jmp     (a0,d1.w)
b_14aa: lea     0x14ac6,a0
        jbra    jl
b_231a: lea     0x231d0,a0
        jbra    1f
b_fce6: lea     0xfd0e,a0
1:      jbsr    jl
2:      jmp     0x3080.w
b_e520: lea     0xe556,a0
        jbsr    jl
        cmpi.b  #0x10,0x1c(a6)
        jbne    2b
        jmp     0x31ac.w
b_fed4: lea     0xff0a,a0
        jbsr    jl
        cmpi.b  #0xc,0x1c(a6)
        jbne    2b
        jmp     0x31ac.w
b_d6e2: moveq   #0,d0
        move.b  0x1c(a6),d0
        lsr.b   #1,d0
        lea     0xd70e,a0
        jbsr    jw
        jbra    2b
b_1802: moveq   #0,d0
        move.b  0x1c(a6),d0
        lea     0x18052,a0
        jbra    jw
b_e4d0: jsr     0x3080.w
        moveq   #0,d0
        move.b  2(a6),d0
        lea     0xe4fa,a0
        jbra    jw
b_fe18: moveq   #0,d0
        jmp     0xfe36

| Z=1 si este objeto va con el jugador cargado; en la 1a pasada reelige al mas cercano
tag:    move.w  a6,d0
        subi.w  #0xc76c,d0
        lsr.w   #4,d0
        lea     TB(a5),a0
        adda.w  d0,a0
        move.b  (a0),d1
        tst.b   ph(a5)
        jbne    9f
        move.b  0x17(a5),d0
        add.b   d7,d0
        andi.b  #7,d0
        jbne    9f
        lea     PL+3(a5),a1             | si su objetivo esta agarrado, no lo suelta por otro
        move.b  cur(a5),d0
        eor.b   d1,d0
        btst    #0,d0
        jbeq    1f
        lea     OS+3(a5),a1
1:      cmpi.b  #0xa,(a1)
        jbeq    9f
        move.w  6(a6),d0
        move.w  d0,d2
        sub.w   PL+6(a5),d0
        jbpl    1f
        neg.w   d0
1:      sub.w   OS+6(a5),d2
        jbpl    1f
        neg.w   d2
1:      move.w  0xa(a6),d3
        move.w  d3,d4
        sub.w   PL+0xa(a5),d3
        jbpl    1f
        neg.w   d3
1:      add.w   d3,d0                   | al cargado
        sub.w   OS+0xa(a5),d4
        jbpl    1f
        neg.w   d4
1:      add.w   d4,d2                   | al otro
        move.b  cur(a5),d3
        eor.b   d1,d3
        btst    #0,d3
        jbeq    1f
        exg     d0,d2
1:      addi.w  #24,d2                  | histeresis
        cmp.w   d0,d2
        jbge    9f
        bchg    #0,d1
        move.b  d1,(a0)
9:      move.b  cur(a5),d0
        eor.b   d1,d0
        btst    #0,d0
        rts

        .section .lo,"ax"
|---------------------------------------------------------------- camara
mur:    cmpi.b  #4,2(a0)                | Z=1 si se esta muriendo
        jbeq    1f
        cmpi.b  #6,2(a0)
1:      rts
camara: move.w  PL+0x25-1(a5),d6        | byte bajo = $25 (en el suelo)
        move.w  OS+0x25-1(a5),d7
        move.w  PL+6(a5),d2
        move.w  OS+6(a5),d3
        move.w  PL+0xa(a5),d4
        move.w  OS+0xa(a5),d5
        lea     PL(a5),a0
        jbsr    mur
        jbne    1f
        move.w  d3,d2
        move.w  d5,d4
        move.w  d7,d6
1:      lea     OS(a5),a0
        jbsr    mur
        jbne    1f
        move.w  d2,d3
        move.w  d4,d5
        move.w  d6,d7
1:      cmp.w   d4,d5                   | manda el de abajo
        jbge    1f
        move.w  d5,d4
        move.w  d7,d6
1:      move.w  d4,d0                   | foco vertical, a 8 px como mucho
        sub.w   fy(a5),d0
        cmpi.w  #8,d0
        jble    1f
        moveq   #8,d0
1:      cmpi.w  #-8,d0
        jbge    1f
        moveq   #-8,d0
1:      add.w   d0,fy(a5)
| horizontal: d2,d3 posiciones; d4,d5 lo que se ha movido cada uno
        move.w  PL+6(a5),d4
        move.w  OS+6(a5),d5
        tst.b   cur(a5)
        jbne    1f
        sub.w   px(a5),d4
        sub.w   px+2(a5),d5
        jbra    2f
1:      sub.w   px+2(a5),d4
        sub.w   px(a5),d5
2:      sub.w   CX(a5),d2
        sub.w   CX(a5),d3
        cmp.w   d3,d2
        jbge    1f
        exg     d2,d3
        exg     d4,d5
1:      moveq   #0,d0                   | d2/d4 el de la derecha, d3/d5 el de la izquierda
        cmpi.w  #0x80,d3
        jble    1f
        move.w  d3,d0
        subi.w  #0x80,d0
        cmpi.w  #6,d0
        jble    8f
        moveq   #6,d0
        jbra    8f
1:      cmpi.w  #0x80,d2
        jbge    1f
        move.w  d2,d0
        subi.w  #0x80,d0
        cmpi.w  #-6,d0
        jbge    8f
        moveq   #-6,d0
        jbra    8f
1:      tst.w   d4
        jble    3f
        tst.w   d5
        jbmi    8f                      | cada uno tira para su lado
        cmpi.w  #0x90,d2
        jble    8f
        move.w  d4,d0
        addq.w  #1,d0
        subi.w  #0x18,d3
        jbpl    2f
        moveq   #0,d3
2:      cmp.w   d3,d0
        jble    8f
        move.w  d3,d0
        jbra    8f
3:      tst.w   d5
        jbpl    8f
        cmpi.w  #0x70,d3
        jbge    8f
        move.w  d5,d0
        subq.w  #1,d0
        subi.w  #0xe8,d2
        jbmi    2f
        moveq   #0,d2
2:      cmp.w   d2,d0
        jbge    8f
        move.w  d2,d0
8:      add.w   CX(a5),d0
        addi.w  #0x80,d0
        move.w  PL+6(a5),-(sp)
        move.w  PL+0xa(a5),-(sp)
        move.b  PL+0x25(a5),-(sp)
        move.w  d0,-(sp)
        move.w  d0,PL+6(a5)
        move.w  fy(a5),PL+0xa(a5)
        move.b  d6,PL+0x25(a5)
        jsr     0xcf70
        move.w  PL+6(a5),d0             | lo que la camara empuja (avance automatico), a los dos
        sub.w   (sp)+,d0
        move.w  PL+0xa(a5),d1
        sub.w   fy(a5),d1
        move.b  (sp)+,PL+0x25(a5)
        move.w  (sp)+,PL+0xa(a5)
        move.w  (sp)+,PL+6(a5)
        add.w   d0,PL+6(a5)
        add.w   d0,OS+6(a5)
        add.w   d1,PL+0xa(a5)
        add.w   d1,OS+0xa(a5)
        jbra    setpx

| rezagado: demasiado separados 1 s -> el que esta mas lejos de la salida se reune con el otro
lejos:  cmpi.b  #0xa,PL+2(a5)           | escena de victoria: no se interrumpe
        jbeq    8f
        cmpi.b  #0xa,OS+2(a5)
        jbeq    8f
        lea     PL(a5),a0
        jbsr    mur
        jbeq    8f
        lea     OS(a5),a0
        jbsr    mur
        jbeq    8f
        tst.b   0xcd(a5)
        jbne    8f
        move.w  PL+6(a5),d0
        sub.w   OS+6(a5),d0
        jbpl    1f
        neg.w   d0
1:      cmpi.w  #0xcc,d0
        jbcc    2f
        move.w  PL+0xa(a5),d0
        sub.w   OS+0xa(a5),d0
        jbpl    1f
        neg.w   d0
1:      cmpi.w  #0xb0,d0
        jbcs    8f
2:      addq.b  #1,far(a5)
        cmpi.b  #60,far(a5)
        jbcs    9f
        movea.l PL+0x2e(a5),a1
        cmpi.b  #3,0x9a(a5)
        jbne    1f
        addq.l  #2,a1
1:      lea     PL(a5),a0
        jbsr    dsal
        move.w  d1,d2
        lea     OS(a5),a0
        jbsr    dsal
        cmp.w   d2,d1
        jbcc    1f                      | el otro esta mas lejos: viene el
        jbsr    swapo
1:      moveq   #4,d7                   | 4: reunion, conserva su energia
        jbsr    spawn
8:      clr.b   far(a5)
9:      rts
dsal:   move.w  6(a0),d1
        sub.w   (a1),d1
        jbpl    1f
        neg.w   d1
1:      move.w  0xa(a0),d0
        sub.w   2(a1),d0
        jbpl    1f
        neg.w   d0
1:      add.w   d0,d1
        rts

        .text
| limites de pantalla del jugador, mas anchos a dos
h_cly:  tst.b   inb(a5)
        jbne    1f
        move.w  0xa(a6),d0
        sub.w   CY(a5),d0
        jmp     0x84f6
1:      move.w  0xa(a6),d0
        sub.w   CY(a5),d0
        subi.w  #0xe0,d0
        jble    h_clx
        sub.w   d0,0xa(a6)
h_clx:  tst.b   inb(a5)
        jbne    clamp
        moveq   #0,d0
        move.w  6(a6),d0
        sub.w   CX(a5),d0
        jmp     0x8516
h_clb:  tst.b   inb(a5)
        jbne    clamp
        moveq   #0,d0
        move.w  6(a6),d0
        sub.w   CX(a5),d0
        jmp     0x9f7c
clamp:  move.w  6(a6),d0                | C=1 si ha tocado un borde
        sub.w   CX(a5),d0
        subi.w  #0x10,d0
        jbmi    1f
        subi.w  #0xe0,d0
        jble    2f
1:      sub.w   d0,6(a6)
        ori.b   #1,ccr
        rts
2:      andi.b  #0xfe,ccr
        rts
h_edge: tst.b   0x34(a6)
        jbne    9f
        tst.b   inb(a5)
        jbne    1f
        jmp     0xaf04
1:      jbsr    clamp
        jbcc    2f
        move.b  #1,0x34(a6)
9:      rts
2:      move.w  0xa(a6),d0
        sub.w   CY(a5),d0
        cmpi.w  #0xe0,d0
        jbls    9b
        move.b  #2,0x34(a6)
        rts

|---------------------------------------------------------------- mando en menus y escenas
h_in:   move.b  0x2a(a5),0x2b(a5)
        tst.b   mode(a5)
        jbeq    9f
        tst.b   0x8d(a5)
        jbne    9f
        addq.l  #4,sp
        cmpi.w  #6,2(a5)                | firma del record: cada uno la suya
        jbeq    1f
        tst.b   vis(a5)
        jbeq    1f
        move.b  0x24(a5),d0
        or.b    0x26(a5),d0
        move.b  d0,0x2a(a5)
9:      rts
1:      move.b  0x24(a5),0x2a(a5)
        tst.b   cur(a5)
        jbeq    9b
        move.b  0x26(a5),0x2a(a5)
        rts

|---------------------------------------------------------------- puntos
h_enq:  tst.b   mode(a5)
        jbeq    1f
        move.w  d0,d1
        andi.w  #0xff00,d1
        cmpi.w  #0x6000,d1
        jbne    1f
        moveq   #0,d1
        move.b  cur(a5),d1
        tst.b   inb(a5)
        jbeq    2f
        cmpa.l  #0xffffc76c,a6
        jbcs    2f
        cmpa.l  #0xffffe90c,a6
        jbcc    2f
        move.l  d0,-(sp)
        move.w  a6,d0
        subi.w  #0xc76c,d0
        lsr.w   #4,d0
        lea     TB(a5),a4
        move.b  (a4,d0.w),d0
        btst    #2,d0
        jbeq    3f
        lsr.b   #3,d0
        andi.b  #1,d0
        move.b  d0,d1
3:      move.l  (sp)+,d0
2:      lsl.w   #8,d1
        or.w    d1,d0
1:      lea     0x11c(a5),a4
        move.w  0x18(a5),d1
        rts

h_score:move.w  0x10(a0),d0
        tst.b   mode(a5)
        jbeq    1f
        move.b  0x13(a0),d1
        andi.b  #1,d1
        cmp.b   cur(a5),d1
        jbeq    1f
        jbsr    swapG
        jsr     0x1d68.w
        jbra    swapG
1:      jmp     0x1d68.w

h_hit:  tst.b   inb(a5)
        jbeq    1f
        move.w  a2,d0
        subi.w  #0xc76c,d0
        jbcs    1f
        cmpi.w  #0x21a0,d0
        jbcc    1f
        lsr.w   #4,d0
        lea     TB(a5),a0
        adda.w  d0,a0
        andi.b  #0xf7,(a0)
        ori.b   #4,(a0)
        tst.b   cur(a5)
        jbeq    1f
        ori.b   #8,(a0)
1:      jsr     0x3752.w
        dbra    d0,2f
        rts
2:      move.l  #0x30cce,(sp)
        rts

| bonus de tiempo y de fase: lo que gana el cargado, tambien el otro
h_bon0: move.l  0x9e(a5),bsc(a5)
        jsr     0xce0.w
        move.w  #0x1c,d0
        rts
h_bon1: jsr     0x1d68.w
        tst.b   mode(a5)
        jbeq    9f
        jbsr    sto
        tst.b   (a1)
        jbeq    9f
        move.l  0x9e(a5),-(sp)
        lea     4(sp),a0                | diferencia en BCD
        lea     bsc+4(a5),a1
        moveq   #3,d1
        andi.b  #0xef,ccr
1:      move.b  -(a0),d0
        move.b  -(a1),d2
        sbcd    d2,d0
        move.b  d0,(a0)
        dbra    d1,1b
        lea     4(sp),a0
        lea     gSC+4(a5),a1
        moveq   #3,d1
        andi.b  #0xef,ccr
2:      abcd    -(a0),-(a1)
        dbra    d1,2b
        addq.l  #4,sp
        jbsr    swapG
        jbsr    dsc
        jsr     0x2bbc.w
        jbsr    swapG
9:      jmp     0x2bbc.w
| mejoras del entrenamiento, para los dos
h_tr1:  move.w  #0x5a,0x10(a5)
        addq.b  #1,gB8(a5)
        rts
h_tr2:  addi.b  #0x10,0xb3(a5)
        addi.b  #0x10,gB3(a5)
        rts
h_tr3:  move.b  #0xc,0xb7(a5)
        move.b  #0xc,gB7(a5)
        rts

|---------------------------------------------------------------- marcador
h_hud0: tst.b   vis(a5)
        jbne    1f
        addq.l  #4,sp
        jmp     0x1cb6.w
1:      addq.l  #4,sp
h_hudv: move.w  #4,d0
        jsr     0xdc4.w
        jbsr    dsc
        jbsr    swapG
        jbsr    dsc
        jbsr    swapG
h_liv:  tst.b   mode(a5)
        jbeq    1f
        jbsr    1f
        tst.b   vis(a5)
        jbeq    3f
        jbsr    swapG
        jbsr    1f
        jbra    swapG
1:      movea.l #0xfec702,a0
        tst.b   mode(a5)
        jbeq    2f
        tst.b   0x8c(a5)
        jbeq    2f
        lea     0x34(a0),a0
2:      jmp     0xb6a.w
3:      rts
dsc:    lea     0xfec0c2,a0
        tst.b   0x8c(a5)
        jbeq    1f
        lea     0xfec0ee,a0
1:      lea     0x9e(a5),a2
        jmp     0x1dc8.w

o_1e5c: move.w  #0x17,d0
        jsr     0xdc4.w
        jmp     0x1e64.w
h_1e5c: lea     o_1e5c(pc),a3
        jbra    fila1
o_1ea2: moveq   #0,d0
        move.w  d0,d3
        move.w  #0x81,d2
        jmp     0x1eaa.w
h_1ea2: lea     o_1ea2(pc),a3
fila1:  tst.b   mode(a5)
        jbeq    1f
        tst.b   0x8c(a5)
        jbne    2f
1:      jmp     (a3)
2:      move.l  a2,-(sp)
        movea.l #0xfec104,a2
        jbsr    filac
        movea.l (sp)+,a2
        rts
o_1e88: move.w  #0x18,d0
        jsr     0xdc4.w
        jmp     0x1e90.w
h_1e88: lea     o_1e88(pc),a3
        jbra    fila2
o_1f2a: moveq   #0,d0
        move.w  d0,d3
        move.w  #0x281,d2
        jmp     0x1f32.w
h_1f2a: lea     o_1f2a(pc),a3
fila2:  tst.b   vis(a5)
        jbne    1f
        jmp     (a3)
1:      move.l  a2,-(sp)
        movea.l #0xfec144,a2
        jbsr    filac
        movea.l (sp)+,a2
        rts
filac:  move.l  d6,-(sp)                | pinta en su fila de siempre, la baja una y repone la de arriba
        moveq   #11,d6
        cmpa.l  #o_1e5c,a3
        jbeq    3f
        cmpa.l  #o_1e88,a3
        jbeq    3f
        lea     0x14(a2),a2             | solo la barra, sin el rotulo
        moveq   #6,d6
3:      movem.l d5/d7/a1,-(sp)
        move.w  d6,d5
        addq.w  #1,d5
        lsl.w   #2,d5
        suba.w  d5,sp
        movea.l sp,a1
        movea.l a2,a0
        move.w  d6,d7
1:      move.l  (a0)+,(a1)+
        dbra    d7,1b
        cmpi.w  #11,d6
        jbne    4f
        movea.l a2,a0                   | con rotulo: fila limpia antes de pintar
        moveq   #23,d7
2:      move.w  #0x20,(a0)+
        dbra    d7,2b
4:      jsr     (a3)
        move.w  d6,d7
1:      move.l  (a2),0x40(a2)
        move.l  (sp)+,(a2)+
        dbra    d7,1b
        movem.l (sp)+,d5/d7/a1
        move.l  (sp)+,d6
        rts
h_1f72: movea.l #0xfec148,a0
        tst.b   vis(a5)
        jbeq    1f
        lea     0x40(a0),a0
1:      jmp     0x1f62.w

h_blink:tst.b   st(a5)
        jbeq    1f
        tst.b   st+1(a5)
        jbeq    1f
        move.w  #0x3b,d0
        jsr     0xdc4.w
        move.w  #0x3c,d0
        jsr     0xdc4.w
        move.l  #0x34720,(sp)
        rts
1:      tst.b   0x8c(a5)
        jbeq    2f
        move.l  #0x3472a,(sp)
2:      rts

|---------------------------------------------------------------- dibujo
h_pl:   move.b  #0xff,pslot(a5)
        move.l  a0,-(sp)
        jsr     0x3200e
        movea.l (sp)+,a3                | a3 = primer sprite del cargado
        tst.b   mode(a5)
        jbeq    9f
        movea.l a0,a4                   | a4 = primero del otro
        jbsr    sto
        tst.b   inb(a5)
        jbne    3f
        move.b  (a1),d0                 | escenas: copia desplazada
        andi.b  #1,d0
        jbeq    6f
        moveq   #-20,d1
        tst.b   PL+0x27(a5)
        jbeq    1f
        neg.w   d1
1:      movea.l a3,a1
2:      cmpa.l  a4,a1
        jbcc    6f
        tst.w   d7
        jbeq    6f
        subq.w  #1,d7
        move.l  (a1)+,(a0)+
        move.w  (a1)+,(a0)+
        move.w  (a1)+,d0
        add.w   d1,d0
        andi.w  #0x1ff,d0
        move.w  d0,(a0)+
        jbra    2b
3:      lea     OS(a5),a1               | a dos: el otro de verdad
        tst.b   (a1)
        jbeq    6f
        move.b  0xde(a5),d0
        jbne    4f
        move.b  0x57(a1),d0
        jbeq    5f
4:      btst    #1,d0
        jbeq    6f
5:      move.b  0xb7(a5),-(sp)
        move.b  gB7(a5),0xb7(a5)
        movem.l a3-a4,-(sp)
        jsr     0x3238e
        lea     OS(a5),a1
        jsr     0x32202
        movem.l (sp)+,a3-a4
        move.b  (sp)+,0xb7(a5)
6:      movea.l a4,a1                   | lo de P2, con su paleta
        movea.l a0,a2
        tst.b   cur(a5)
        jbeq    7f
        movea.l a3,a1
        movea.l a4,a2
7:      move.l  a1,ps(a5)
        move.l  a2,pe(a5)
        cmpa.l  a2,a1
        jbcc    9f
        move.b  lslot(a5),pslot(a5)
        moveq   #4,d1
recol:  move.b  lslot(a5),d2            | color d1 -> lslot en ps..pe
        lsl.b   #2,d2
        movea.l ps(a5),a1
8:      cmpa.l  pe(a5),a1
        jbcc    9f
        move.w  2(a1),d0
        move.w  d0,d3
        andi.w  #0x3c,d0
        cmp.b   d1,d0
        jbne    1f
        andi.w  #3,d3
        or.b    d2,d3
        move.w  d3,2(a1)
1:      addq.l  #8,a1
        jbra    8b
9:      rts

h_wp:   jsr     0x32064
        tst.b   inb(a5)
        jbeq    9b
        lea     OS+0x60(a5),a1
        tst.b   (a1)
        jbeq    2f
        tst.b   0x28(a1)
        jbeq    1f
        jsr     0x32346
        jbra    2f
1:      jsr     0x32202
2:      lea     OS+0x90(a5),a1
        moveq   #2,d6
        jmp     0x32086

h_sh:   jsr     0x320a6
        tst.b   inb(a5)
        jbeq    9b
        lea     OS+0x120(a5),a1
        jmp     0x320aa

h_fin:  jsr     0x32126
        tst.b   mode(a5)
        jbeq    9f
        tst.b   pslot(a5)
        jbmi    9f
        lea     0xfe0808,a1             | paletas que usan los demas
        moveq   #0,d1
        movea.l ps(a5),a2
        movea.l pe(a5),a3
1:      cmpa.l  a0,a1
        jbcc    3f
        cmpa.l  a2,a1
        jbne    2f
        movea.l a3,a1
        suba.l  a2,a2
        jbra    1b
2:      move.w  2(a1),d0
        lsr.w   #2,d0
        andi.w  #0xf,d0
        bset    d0,d1
        addq.l  #8,a1
        jbra    1b
3:      move.b  lslot(a5),d0
        btst    d0,d1
        jbeq    9f
        lea     pref(pc),a1
4:      move.b  (a1)+,d0
        jbmi    9f
        btst    d0,d1
        jbne    4b
        move.b  lslot(a5),d1
        lsl.b   #2,d1
        move.b  d0,lslot(a5)
        move.b  d0,pslot(a5)
        jbra    recol
9:      rts
pref:   .byte   10,11,9,8,7,6,12,13,5,14,15,2,3,0xff
        .even

h_vbl:  move.w  d0,0xfe800e
        movem.l d0-d7/a0-a7,-(sp)
        jsr     0x51dc.w
        tst.b   mode(a5)
        jbeq    1f
        moveq   #0,d0
        move.b  pslot(a5),d0
        jbmi    1f
        lsl.w   #5,d0
        lea     0x8400.w,a0
        adda.w  d0,a0
        lea     p2pal(pc),a1
        moveq   #7,d0
2:      move.l  (a1)+,(a0)+
        dbra    d0,2b
1:      jmp     0x518a.w
p2pal:  .word   0x000,0xeca,0xc97,0x975,0xcb0,0xddd,0x999,0x777,0x052,0x2a4,0x7e8,0x60a,0x93d,0xc7f,0x863,0x111
fin_codigo:
