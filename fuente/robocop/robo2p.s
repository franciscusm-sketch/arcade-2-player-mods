| ROBOCOP 2 JUGADORES SIMULTANEOS  (68000, GNU as)
| Tecnica: intercambio de contexto. "A" vive en la RAM original, "B" en V+...
        .equ P,     0xffb236          | bloque jugador (0x50) + 10 disparos (0xa0)
        .equ BOX,   0xffb57a          | cajas de choque (24)
        .equ V,     0x243000          | RAM que el juego no usa
        .equ two,   V+0               | 1 = B en juego
        .equ pidA,  V+1
        .equ pidB,  V+2
        .equ inB,   V+3               | contexto B cargado
        .equ cam,   V+4
        .equ want2, V+5
        .equ used,  V+6               | B ha jugado (puntos validos)
        .equ mainrd,V+7
        .equ dieA,  V+8
        .equ dieB,  V+9
        .equ hud,   V+10
        .equ tmr,   V+11
        .equ dx,    V+12
        .equ dy,    V+14
        .equ gx,    V+16
        .equ gy,    V+18
        .equ endt,  V+20
        .equ t13,   V+22
        .equ lastca,V+23
        .equ tA,    V+24
        .equ tB,    V+25
        .equ offs,  V+26
        .equ rx,    V+28
        .equ ry,    V+30
        .equ BC1,   V+0x40            | 240
        .equ BC2,   V+0x130           | 24
        .equ BSC,   V+0x148           | puntos
        .equ BE2,   V+0x14c           | b219,b21a
        .equ BC6,   V+0x150           | b3c6-b3c9
        .equ BCA,   V+0x154
        .equ B54,   V+0x155
        .equ BA0,   V+0x156
        .equ BDD,   V+0x158           | dd0-dd3
        .equ BD4,   V+0x15c
        .equ BON,   V+0x160           | bonus: b4ee(0x14)+ff921e(0x44)
        .equ PLS,   V+0x1c0
        .equ ITS,   V+0x1d0
        .equ EN31,  V+0x1e0
        .equ EN36,  V+0x2f0
        .equ TGT,   V+0x400
        .equ LISTA, V+0x520
        .equ wantk, V+0x5f0           | paleta elegida para J2 (lista ya montada)
        .equ curk,  V+0x5f1           | paleta que tenemos ocupada (0 = ninguna)
        .equ SAV,   V+0x600           | su contenido original (64 bytes)
        .equ WR,    V+0x640           | lo que escribimos nosotros
        .equ ESTADO,0xff8000
        .equ CREDS, 0xff8dc4
        .equ SPRB,  0xffb080
        .equ SUBB,  0xb570            | copia en ROM del codigo del HuC6280
        .equ INMUNE,80                | 80 vueltas = 2,8 s

        .macro XL a,b
        move.l  \a,d0
        move.l  \b,\a
        move.l  d0,\b
        .endm
        .macro XW a,b
        move.w  \a,d0
        move.w  \b,\a
        move.w  d0,\b
        .endm
        .macro XB a,b
        move.b  \a,d0
        move.b  \b,\a
        move.b  d0,\b
        .endm

        .text
        .globl _start
_start:
|---------------------------------------------------------------- contexto
swapB:  movem.l d0-d7/a0-a2,-(sp)
        lea     P,a0
        lea     BC1,a1
        lea     P+240,a2
1:      movem.l (a0),d0-d3
        movem.l (a1),d4-d7
        movem.l d4-d7,(a0)
        movem.l d0-d3,(a1)
        lea     16(a0),a0
        lea     16(a1),a1
        cmpa.l  a2,a0
        jbcs   1b
        lea     BOX,a0
        lea     BC2,a1
        movem.l (a0),d0-d2
        movem.l (a1),d4-d6
        movem.l d4-d6,(a0)
        movem.l d0-d2,(a1)
        movem.l 12(a0),d0-d2
        movem.l 12(a1),d4-d6
        movem.l d4-d6,12(a0)
        movem.l d0-d2,12(a1)
        XL      0xffb214,BSC
        XB      0xffb219,BE2
        XB      0xffb21a,BE2+1
        XL      0xffb3c6,BC6
        XB      0xffb3ca,BCA
        XB      0xffb54f,B54
        XB      0xffbda0,BA0
        XL      0xff8dd0,BDD
        XB      0xff8dd4,BD4
        eori.b  #1,inB
        movem.l (sp)+,d0-d7/a0-a2
        rts

| intercambio ligero para la IA (posicion, estado, energia, banderas, puntos)
lswap:  movem.l d0-d7/a0-a1,-(sp)
        lea     P,a0
        lea     BC1,a1
        movem.l (a0),d0-d3
        movem.l (a1),d4-d7
        movem.l d4-d7,(a0)
        movem.l d0-d3,(a1)
        XL      0xffb246,BC1+16
        XL      0xffb3c6,BC6
        XL      0xffb214,BSC
        eori.b  #1,inB
        movem.l (sp)+,d0-d7/a0-a1
        rts

| solo posicion y plataforma
pswap:  move.l  d0,-(sp)
        XL      P,BC1
        XL      P+4,BC1+4
        XL      P+8,BC1+8
        XW      0xffb26a,BC1+0x34
        move.l  (sp)+,d0
        rts

swapdd: move.l  d0,-(sp)
        XL      0xff8dd0,BDD
        XB      0xff8dd4,BD4
        eori.b  #1,inB
        move.l  (sp)+,d0
        rts

curpid: | d1.w = numero de jugador (0/1) del contexto activo
        moveq   #0,d1
        tst.b   inB
        jbne   1f
        move.b  pidA,d1
        rts
1:      move.b  pidB,d1
        rts

|---------------------------------------------------------------- mandos
h_port: | sustituye la eleccion de puerto de $18b6; devuelve d0
        bsr     curpid
        move.l  a0,-(sp)
        lea     0x30c000,a0
        tst.w   d1
        jbne   1f
        move.b  1(a0),d0
        jbra   2f
1:      move.b  (a0),d0
2:      tst.b   mainrd
        jbne   4f
        | pantallas de texto: valen los botones de cualquiera
        tst.w   d1
        jbne   3f
        move.b  (a0),d1
        jbra   5f
3:      move.b  1(a0),d1
5:      ori.b   #0xcf,d1
        and.b   d1,d0
4:      movea.l (sp)+,a0
        jmp     0x18d8

h_rdmain:
        st      mainrd
        jsr     0x18a2
        btst    #1,ESTADO
        jbeq   9f
        tst.b   two
        jbeq   9f
        bsr     swapdd
        jsr     0x18a2
        bsr     swapdd
9:      sf      mainrd
        rts
h_rdbon: bsr    h_rdmain
        jmp     0x2056
h_rdname:
        st      mainrd
        jsr     0x18a2
        sf      mainrd
        rts

|---------------------------------------------------------------- jugador (tabla 26)
h_player:
        tst.b   two
        jbne   1f
        jmp     0x17b50
1:      clr.b   cam
        jsr     0x17b50
        lea     SPRB,a0               | lista de A a otro sitio, B usa la original
        lea     LISTA,a1
        move.w  (a0),d0
        cmpi.w  #24,d0
        jbls   2f
        moveq   #24,d0
2:      clr.w   (a0)+
        move.w  d0,(a1)+
        jbra   4f
3:      move.l  (a0)+,(a1)+
        move.l  (a0)+,(a1)+
4:      dbra    d0,3b
        | plataforma de B
        moveq   #0,d6
        btst    #4,BC1
        jbeq   5f
        move.w  BC1+0x34,d0
        bsr     plptr
        moveq   #1,d6
        move.b  (a5),d7
        andi.b  #0x10,d7              | bit de A
        bset    #4,(a5)
        move.w  4(a5),d1
        subq.w  #8,d1
        move.w  d1,BC1+6
5:      movem.l d6-d7/a5,-(sp)
        bsr     swapB
        jsr     0x17b50
        bsr     swapB
        movem.l (sp)+,d6-d7/a5
        tst.b   d6
        jbeq   7f
        move.w  BC1+0x34,d0
        lea     PLS,a1
        clr.b   (a1,d0.w)
        btst    #4,(a5)
        jbeq   6f
        move.b  #0x10,(a1,d0.w)
6:      bclr    #4,(a5)
        or.b    d7,(a5)
        tst.b   d7
        jbeq   7f
        move.w  4(a5),d1              | A va en la misma plataforma
        subq.w  #8,d1
        move.w  d1,P+6
7:      | relevos y muertes
        tst.b   dieA
        jbeq   8f
        clr.b   dieA
        bsr     swapB
        clr.b   inB
        XB      pidA,pidB
        bsr     swapsh
        move.b  #1,dieB
8:      tst.b   dieB
        jbeq   9f
        clr.b   dieB
        clr.b   two
        bsr     clrsh
        lea     BC1+0x50,a0
        moveq   #39,d0
1:      clr.l   (a0)+
        dbra    d0,1b
9:      rts

plptr:  move.w  d0,d1
        mulu    #14,d1
        addi.l  #0xffb5a0,d1
        movea.l d1,a5
        rts

swapsh: | los bits de plataforma y objeto de A pasan a B y al reves
        lea     0xffb5a0,a0
        lea     PLS,a1
        moveq   #8,d2
1:      move.b  (a0),d0
        move.b  (a1),d1
        move.b  d0,d3
        andi.b  #0x10,d3
        move.b  d3,(a1)+
        andi.b  #0xef,d0
        or.b    d1,d0
        move.b  d0,(a0)
        lea     14(a0),a0
        dbra    d2,1b
        rts
clrsh:  lea     PLS,a0
        moveq   #7,d0
1:      clr.l   (a0)+
        dbra    d0,1b
        lea     EN31,a0
        move.w  #203,d0
2:      clr.l   (a0)+
        dbra    d0,2b
        clr.b   t13
        rts

h_dead: | fin de la animacion de muerte ($191b6)
        tst.b   two
        jbeq   8f
        cmpi.b  #6,BC1+10             | el otro tambien muere?
        jbeq   8f
        tst.b   inB
        jbne   1f
        move.b  #1,dieA
        rts
1:      move.b  #1,dieB
        rts
8:      bset    #0,0xffb234
        rts

|---------------------------------------------------------------- camara
h_clamp:
        clr.w   d7
        move.b  0xff8fa9,d0
        tst.b   two
        jbeq   1f
        ori.b   #5,d0                 | a dos, nadie sale por los lados
1:      tst.b   d0
        rts

h_cam:  tst.b   two
        jbne   1f
        clr.w   0xff8f78
        jmp     0x18778
1:      tst.b   cam
        bne     5f
        st      cam
        movem.w d0-d1,-(sp)
        move.w  P+2,d0
        add.w   BC1+2,d0
        lsr.w   #1,d0
        move.w  P+6,d1
        add.w   BC1+6,d1
        lsr.w   #1,d1
        jsr     0x18740
        move.w  d0,rx
        move.w  d1,ry
        clr.w   0xff8f78
        jsr     0x18778
        | no empujar a nadie fuera
        move.w  0xff8f78,d2
        jbeq   3f
        move.w  0xff8f7c,d3
        add.w   d2,d3
        move.w  P+2,d0
        move.w  BC1+2,d1
        cmp.w   d0,d1
        jbcc   2f
        exg     d0,d1                 | d0 menor, d1 mayor
2:      sub.w   d3,d0
        sub.w   d3,d1
        tst.w   d2
        jbmi   21f
        cmpi.w  #0x10,d0
        jbge   3f
        jbra   22f
21:     cmpi.w  #0xf0,d1
        jble   3f
22:     clr.w   0xff8f78
        clr.w   0xffb266
        move.w  rx,0xffb25e
3:      move.w  0xff8f7a,d2
        jbeq   4f
        move.w  0xff8f7e,d3
        add.w   d2,d3
        move.w  P+6,d0
        move.w  BC1+6,d1
        cmp.w   d0,d1
        jbcc   31f
        exg     d0,d1
31:     sub.w   d3,d0
        sub.w   d3,d1
        tst.w   d2
        jbmi   32f
        cmpi.w  #0x38,d0
        jbge   4f
        jbra   33f
32:     cmpi.w  #0xe8,d1
        jble   4f
33:     clr.w   0xff8f7a
        clr.w   0xffb268
        move.w  ry,0xffb260
4:      move.w  0xffb25e,d0
        sub.w   rx,d0
        move.w  d0,dx
        move.w  0xffb260,d0
        sub.w   ry,d0
        move.w  d0,dy
        movem.w (sp)+,d0-d1
5:      add.w   dx,d0
        andi.w  #0x1ff,d0
        move.w  d0,0xffb25e
        add.w   dy,d1
        andi.w  #0x1ff,d1
        move.w  d1,0xffb260
        rts

|---------------------------------------------------------------- disparos y cajas (tabla 16)
h_box:  jsr     0x5a90
        tst.b   two
        jbeq   1f
        bsr     swapB
        jsr     0x11120
        jsr     0x59f8
        jsr     0x5a90
        bsr     swapB
1:      rts

|---------------------------------------------------------------- enemigos (tabla 25)
h_enem: tst.b   two
        jbne   1f
        jmp     0x473c
1:      btst    #0,0xffb3ca
        jbeq   2f
        cmpi.w  #1,0xff9d08
        jbeq   2f
        rts
2:      andi.b  #0xe0,BC6
        clr.w   BC6+2
        jsr     0x473c
        bsr     swapB
        lea     0xff8fc8,a0
        move.w  0xff8fc6,d0
3:      tst.w   d0
        beq     9f
        tst.b   (a0)
        beq     8f
        subq.w  #1,d0
        tst.b   0x16(a0)
        bne     8f
        movem.l d0/a0,-(sp)
        bsr     enidx                 | d1 = indice
        lea     EN31,a2
        lea     EN36,a3
        move.b  0x31(a0),tA
        bclr    #0,0x31(a0)
        move.b  (a2,d1.w),d2
        or.b    d2,0x31(a0)
        move.b  0x36(a0),tB
        move.b  (a3,d1.w),0x36(a0)
        jsr     0x5b2a
        movea.l 4(sp),a0
        jsr     0x4a40
        movea.l 4(sp),a0
        tst.b   (a0)
        jbeq   4f
        jsr     0x54f2
        movea.l 4(sp),a0
        jsr     0x560e
4:      movem.l (sp)+,d0/a0
        bsr     enidx
        lea     EN31,a2
        lea     EN36,a3
        move.b  0x31(a0),d2
        andi.b  #1,d2
        move.b  d2,(a2,d1.w)
        move.b  0x36(a0),(a3,d1.w)
        move.b  tB,0x36(a0)
        bclr    #0,0x31(a0)
        move.b  tA,d2
        andi.b  #1,d2
        or.b    d2,0x31(a0)
8:      lea     0x48(a0),a0
        cmpa.l  #0xff9838,a0
        bcs     3b
9:      bsr     swapB
        move.b  0xffb3c6,d0           | temblor: a los dos
        or.b    BC6,d0
        andi.b  #1,d0
        or.b    d0,0xffb3c6
        or.b    d0,BC6
        rts

enidx:  move.l  a0,d1
        subi.l  #0xff8fc8,d1
        lsr.w   #3,d1
        rts

h_ai:   | llamada a la rutina del enemigo ($47be), a1 = rutina, a0 = enemigo
        tst.b   two
        jbne   1f
        jsr     (a1)
        tst.b   (a0)
        rts
1:      movem.l d0-d4/a2,-(sp)
        bsr     pick
        tst.b   d4
        movem.l (sp)+,d0-d4/a2
        jbne   2f
        jsr     (a1)
        tst.b   (a0)
        rts
2:      bsr     lswap
        jsr     (a1)
        bsr     lswap
        tst.b   (a0)
        rts

pick:   | d4 = 0 apunta a A, 1 a B
        lea     TGT,a2
        bsr     enidx
        lea     (a2,d1.w),a2
        moveq   #0,d4
        cmpi.b  #6,BC1+10
        beq     8f
        moveq   #1,d4
        cmpi.b  #6,P+10
        beq     8f
        cmpi.b  #0x13,(a0)
        jbne   1f
        move.b  t13,d4
        cmpi.b  #1,1(a0)
        bne     9f
1:      move.b  0xffb3c6,d0
        or.b    BC6,d0
        btst    #1,d0
        jbeq   2f
        move.b  (a2),d4               | alguien agarrado: no cambiar
        jbra   9f
2:      move.w  P+2,d0
        move.w  P+6,d1
        bsr     dist
        move.w  d2,d3
        move.w  BC1+2,d0
        move.w  BC1+6,d1
        bsr     dist
        tst.b   (a2)
        jbeq   3f
        addi.w  #0x10,d3              | histeresis
        jbra   4f
3:      addi.w  #0x10,d2
4:      moveq   #0,d4
        cmp.w   d3,d2
        jbcc   8f
        moveq   #1,d4
8:      move.b  d4,(a2)
        cmpi.b  #0x13,(a0)
        jbne   9f
        move.b  d4,t13
9:      rts
dist:   sub.w   2(a0),d0
        jbpl   1f
        neg.w   d0
1:      sub.w   6(a0),d1
        jbpl   2f
        neg.w   d1
2:      move.w  d1,d2
        add.w   d2,d2
        add.w   d0,d2
        rts

|---------------------------------------------------------------- objetos (tabla 24)
h_items:
        jsr     0x19e3e
        tst.b   two
        jbne   1f
        rts
1:      bsr     swapB
        lea     0xffb3d6,a6
        lea     ITS,a5
        moveq   #9,d7
2:      tst.b   (a6)
        jbpl   7f
        btst    #0,0x14(a6)
        jbne   7f
        movem.l d7/a5-a6,-(sp)
        move.b  (a6),d0
        andi.b  #8,d0
        move.b  d0,tA
        bclr    #3,(a6)
        move.b  (a5),d0
        or.b    d0,(a6)
        jsr     0x1a59c
        movem.l (sp),d7/a5-a6
        move.b  (a6),d0
        andi.b  #8,d0
        move.b  d0,(a5)
        bclr    #3,(a6)
        move.b  tA,d0
        or.b    d0,(a6)
        btst    #5,(a6)
        jbne   6f
        jsr     0x1a450
6:      movem.l (sp)+,d7/a5-a6
7:      lea     0x16(a6),a6
        addq.l  #1,a5
        dbra    d7,2b
        bsr     swapB
        rts

|---------------------------------------------------------------- balas enemigas contra B (tabla 20)
        .macro LEW off,ar,dr          | palabra little-endian de la copia del 6280
        move.b  \off+1(\ar),\dr
        lsl.w   #8,\dr
        move.b  \off(\ar),\dr
        .endm
h_bul:  jsr     0x73a2
        tst.b   two
        jbne   1f
        rts
1:      cmpi.b  #6,BC1+10
        beq     9f
        moveq   #0,d0
        move.b  BA0,d0
        add.w   d0,d0
        lea     SUBB+0x248a,a2
        adda.w  d0,a2
        moveq   #0,d0
        LEW     0,a2,d0
        addi.l  #SUBB,d0
        movea.l d0,a3                 | cajas de B
        lea     0xff983c,a0
        move.w  0xff983a,d7
        moveq   #29,d6
2:      tst.b   (a0)
        beq     8f
        tst.w   d7
        beq     9f
        subq.w  #1,d7
        btst    #0,0x27(a0)
        bne     8f
        tst.b   0x1f(a0)
        bne     8f
        moveq   #0,d0
        move.b  (a0),d0
        add.w   d0,d0
        lea     SUBB+0x24da,a2
        adda.w  d0,a2
        moveq   #0,d0
        LEW     0,a2,d0
        addi.l  #SUBB,d0
        movea.l d0,a2
        moveq   #0,d0
        move.b  0x16(a0),d0
        add.w   d0,d0
        adda.w  d0,a2
        moveq   #0,d0
        LEW     0,a2,d0
        addi.l  #SUBB,d0
        movea.l d0,a2                 | cajas de la bala
        moveq   #0,d5
        move.b  (a2),d5
        addq.l  #2,a2
3:      movea.l a3,a4
        moveq   #0,d4
        move.b  (a4),d4
        addq.l  #2,a4
4:      LEW     0,a2,d0
        add.w   2(a0),d0
        LEW     0,a4,d1
        add.w   BC1+2,d1
        sub.w   d1,d0
        jbcc   41f
        neg.w   d0
41:     LEW     4,a2,d1
        LEW     4,a4,d2
        add.w   d2,d1
        cmp.w   d1,d0
        jbcc   5f
        LEW     2,a2,d0
        add.w   6(a0),d0
        LEW     2,a4,d1
        add.w   BC1+6,d1
        sub.w   d1,d0
        jbcc   42f
        neg.w   d0
42:     LEW     6,a2,d1
        LEW     6,a4,d2
        add.w   d2,d1
        cmp.w   d1,d0
        jbcs   6f
5:      addq.l  #8,a4
        dbra    d4,4b
        addq.l  #8,a2
        dbra    d5,3b
        jbra   8f
6:      | impacto
        cmpi.b  #6,(a0)
        jbne   61f
        bset    #0,0x27(a0)
        jbra   62f
61:     move.b  #4,0x1f(a0)
62:     btst    #0,0xff8fb9
        jbeq   8f
        tst.b   B54
        jbne   8f
        tst.w   0xffb53a
        jbne   8f
        moveq   #0,d0
        move.b  (a0),d0
        lea     SUBB+0x2335,a2
        move.b  (a2,d0.w),d1
        move.b  #8,BC1+0x26
        move.b  BC1+0xc,d0
        sub.b   d1,d0
        jbcc   63f
        moveq   #0,d0
63:     move.b  d0,BC1+0xc
8:      lea     0x28(a0),a0
        dbra    d6,2b
9:      rts

h_5b78: | proyectil tipo 4 contra el jugador
        tst.b   two
        jbeq   o5b78
        movem.w d5-d6,-(sp)
        bsr     o5b78
        btst    #0,d7
        jbne   1f
        movem.w (sp),d5-d6
        bsr     swapB
        bsr     o5b78
        bsr     swapB
1:      addq.l  #4,sp
        rts
o5b78:  move.l  a0,-(sp)
        move.b  0x12(a0),d0
        jmp     0x5b7e

|---------------------------------------------------------------- plataformas (tabla 27)
h_plat: tst.b   two
        jbne   1f
        jmp     0x19344
1:      clr.w   0xffb59e
        lea     0xffb5a0,a6
2:      tst.b   (a6)
        bpl     8f
        lea     PLS,a4
        adda.w  0xffb59e,a4
        move.b  (a6),d0
        andi.b  #0x10,d0
        move.b  d0,tA
        move.b  (a4),d1
        or.b    d1,(a6)               | union: hay alguien encima
        move.l  a4,-(sp)
        jsr     0x19388
        bsr     pswap
        jsr     0x19388
        bsr     pswap
        jsr     0x193fa
        bclr    #4,(a6)
        move.b  tA,d0
        or.b    d0,(a6)
        jsr     0x19472               | A
        move.b  (a6),d0
        andi.b  #0x10,d0
        move.b  d0,tA
        bclr    #4,(a6)
        movea.l (sp),a4
        move.b  (a4),d0
        or.b    d0,(a6)
        bsr     pswap
        jsr     0x19472               | B
        bsr     pswap
        movea.l (sp)+,a4
        move.b  (a6),d0
        andi.b  #0x10,d0
        move.b  d0,(a4)
        jbeq   3f
        move.w  4(a6),d1
        subq.w  #8,d1
        move.w  d1,BC1+6
        tst.b   tA
        jbeq   3f
        move.w  d1,P+6
3:      move.b  tA,d1
        or.b    d1,(a6)
        jsr     0x19446
        bclr    #4,(a6)
        move.b  tA,d0
        or.b    d0,(a6)
        jsr     0x1955a
8:      lea     14(a6),a6
        addq.w  #1,0xffb59e
        cmpi.w  #9,0xffb59e
        bcs     2b
        rts

|---------------------------------------------------------------- piloto automatico de fin de fase (tabla 9)
h_auto: jsr     0xc7e0
        tst.b   two
        jbeq   9f
        tst.b   0xffb235
        jbeq   9f
        clr.w   BDD
        move.b  0xffb218,d0
        cmpi.b  #4,d0
        jbeq   1f
        cmpi.b  #7,d0
        jbne   9f
1:      move.w  P+2,d0                | camina hacia el companero
        sub.w   BC1+2,d0
        cmpi.w  #6,d0
        jbgt   2f
        cmpi.w  #-6,d0
        jbge   3f
        move.w  #0x400,BDD
        rts
2:      move.w  #0x800,BDD
        rts
3:      btst    #6,0xffb3c6
        jbeq   9f
        ori.b   #0x40,BC6
9:      rts

|---------------------------------------------------------------- logica de fase (tabla 2)
h_level:
        jsr     0x93d6
        tst.b   two
        jbne   1f
        rts
1:      tst.b   B54
        jbeq   2f
        subq.b  #1,B54
        btst    #1,BC6
        jbeq   2f
        ori.b   #0x20,BC6
        bset    #6,BC1
        clr.b   BC1+0xb
2:      move.b  0xffb3ca,d0           | guardar/sacar el arma: los dos
        andi.b  #3,d0
        cmp.b   lastca,d0
        jbeq   3f
        move.b  d0,lastca
        or.b    d0,BCA
3:      rts

h_ca2:  | $9a22: esperar a que los dos enfunden
        btst    #1,0xffb3ca
        jbne   8f
        tst.b   two
        jbeq   9f
        cmpi.b  #6,BC1+10
        jbeq   9f
        btst    #1,BCA
        jbeq   9f
        addq.w  #1,endt
        cmpi.w  #90,endt
        jbcs   8f
9:      clr.w   endt
        moveq   #0,d0                 | Z
        rts
8:      moveq   #1,d0
        rts

|---------------------------------------------------------------- cada vuelta (tabla 19, hueco sin uso)
h_frame:
        btst    #1,ESTADO
        jbne   1f
        rts
1:      addq.b  #1,tmr
        move.b  two,d0                | cambio 1<->2: limpiar marcador
        cmp.b   hud,d0
        jbeq   2f
        move.b  d0,hud
        bsr     hudclr
2:      tst.b   P+10                  | ultimo suelo firme de A
        jbne   3f
        move.w  P+2,gx
        move.w  P+6,gy
3:      tst.b   two
        bne     fr2
        | --- uno solo: puede entrar el otro
        tst.b   0xffb235
        bne     9f
        tst.b   0xffb234
        bne     9f
        cmpi.b  #6,P+10
        beq     9f
        tst.w   0xff8fb6
        beq     9f
        move.b  0x30c003,d0
        not.b   d0
        moveq   #2,d1
        add.b   pidB,d1
        btst    d1,d0
        jbeq   prompt
        tst.w   CREDS
        jbeq   prompt
        jsr     0x15ce
        bsr     cleanP
        jsr     0x29ee                | energia segun DIP
        move.b  d1,BE2
        move.b  d1,BE2+1
        tst.b   used
        jbne   4f
        clr.l   BSC
        st      used
4:      bsr     initB
        move.b  0xffb3c6,d0
        andi.b  #0x80,d0
        move.b  d0,BC6
        move.b  0xffb3ca,d0
        andi.b  #3,d0
        move.b  d0,BCA
        move.b  d0,lastca
        move.w  gx,BC1+2
        move.w  gy,BC1+6
        move.b  #INMUNE,B54
        move.b  #1,two
        move.b  #0xd,0xff8dd5
        jsr     0x199a
        bsr     labels
9:      rts
prompt: tst.w   CREDS
        jbne   1f
        tst.b   used
        jbeq   9b
1:      lea     0x2440c2,a0
        tst.b   pidB
        jbeq   2f
        lea     0x2440ec,a0
2:      btst    #4,tmr
        bne     cleanP
        lea     s_push(pc),a1
        tst.w   CREDS
        jbne   3f
        lea     s_ins(pc),a1
3:      moveq   #9,d0
4:      moveq   #0,d1
        move.b  (a1)+,d1
        jbeq   5f
        ori.w   #0x2000,d1
5:      move.w  d1,(a0)+
        dbra    d0,4b
        rts
cleanP: lea     0x2440c2,a0
        tst.b   pidB
        jbeq   1f
        lea     0x2440ec,a0
1:      moveq   #9,d0
2:      clr.w   (a0)+
        dbra    d0,2b
        rts
s_push: .ascii  "PUSH"
        .byte   0
        .ascii  "START"
s_ins:  .ascii  "INSERT"
        .byte   0
        .ascii  "CO."
        .even

fr2:    | --- dos: etiquetas y rescate del que queda fuera de pantalla
        move.b  tmr,d0
        andi.b  #0x1f,d0
        jbne   1f
        bsr     labels
1:      tst.b   0xffb235
        jbne   8f
        cmpi.b  #6,P+10
        jbeq   8f
        cmpi.b  #6,BC1+10
        jbeq   8f
        move.w  P+6,d0
        bsr     fuera
        jbne   2f
        move.w  BC1+6,d0
        bsr     fuera
        jbeq   8f
        moveq   #1,d2                 | B fuera
        jbra   3f
2:      moveq   #0,d2
3:      addq.w  #1,offs
        cmpi.w  #45,offs
        jbcs   9f
        tst.b   d2
        jbne   5f
        btst    #4,P                  | A va en ascensor: viene B
        jbne   6f
4:      tst.b   BC1+10                | A se reune con B
        jbne   9f
        move.w  BC1+2,P+2
        move.w  BC1+6,P+6
        clr.w   P+8
        move.b  #INMUNE,0xffb54f
        jbra   8f
5:      btst    #4,BC1
        jbne   4b
6:      tst.b   P+10
        jbne   9f
        move.w  P+2,BC1+2
        move.w  P+6,BC1+6
        clr.w   BC1+8
        move.b  #INMUNE,B54
8:      clr.w   offs
9:      rts
fuera:  sub.w   0xff8f7e,d0
        cmpi.w  #0x20,d0
        jblt   1f
        cmpi.w  #0x118,d0
        jbgt   1f
        moveq   #0,d0
        rts
1:      moveq   #1,d0
        rts

labels: | puntos y rotulo del que no esta en el marcador normal
        bsr     swapB
        jsr     0x1f98
        bsr     curpid
        bsr     swapB
        lea     0x2440c2,a0
        move.w  #0x82,d0
        tst.w   d1
        jbeq   1f
        lea     0x2440ea,a0
        addq.w  #1,d0
1:      move.w  d0,(a0)+
        move.w  #0x80,(a0)
        rts

initB:  bsr     swapB
        jsr     0x3a74
        lea     0xffb272,a0
        moveq   #4,d0
1:      clr.l   (a0)+
        dbra    d0,1b
        lea     0xffb286,a0
        moveq   #39,d0
2:      clr.l   (a0)+
        dbra    d0,2b
        clr.b   0xffb54f
        clr.l   0xff8dd0
        clr.b   0xff8dd4
        bsr     swapB
        bra     clrsh

|---------------------------------------------------------------- inicio y fin de fase
h_stage:
        jsr     0x3a74
        clr.b   inB
        clr.b   dieA
        clr.b   dieB
        clr.b   lastca
        clr.w   endt
        clr.w   offs
        btst    #1,ESTADO
        jbeq   5f
        move.b  want2,d0
        jbeq   3f
        clr.b   want2
        clr.l   BSC
        clr.b   pidA
        move.b  #1,pidB
        andi.b  #1,d0
        move.b  d0,two
        move.b  d0,used
        move.b  0xffb219,BE2
        move.b  0xffb21a,BE2+1
3:      move.b  two,hud
        jbeq   4f
        bsr     initB
        bsr     labels
4:      rts
5:      clr.b   two                   | demostracion
        clr.b   used
        clr.b   pidA
        move.b  #1,pidB
        rts
h_pos:  move.w  P+2,d0
        subi.w  #0x28,d0
        move.w  d0,BC1+2
        move.w  P+6,BC1+6
        lea     0x372b8,a0
        rts
h_end:  move.b  0xffb242,0xffb219
        tst.b   two
        jbeq   1f
        move.b  BC1+0xc,BE2
        move.b  BC1+0xd,BE2+1
1:      rts

h_start2: move.b #1,want2
        rts
h_start1: move.b #0x80,want2
        bclr    #2,ESTADO
        rts

|---------------------------------------------------------------- records y continuar
h_name: jsr     0x3ca2
        clr.b   inB
        tst.b   used
        jbeq   1f
        tst.l   BSC
        jbeq   1f
        bsr     swapB
        jsr     0x3ca2
        bsr     swapB
1:      clr.b   two
        clr.b   used
        rts
h_cont: tst.w   CREDS
        jbeq   8f
        move.b  #0xe,d7
        jsr     0x1b98
        move.b  0x30c003,d7
        not.b   d7
        moveq   #0,d0
        btst    #2,d7
        jbne   1f
        moveq   #1,d0
        btst    #3,d7
        jbeq   8f
1:      move.b  d0,pidA
        eori.b  #1,d0
        move.b  d0,pidB
        clr.l   BSC
        clr.b   used
        jsr     0x15ce
        jmp     0x3e84
8:      jmp     0x3e80

|---------------------------------------------------------------- marcador
h_score: bsr    curpid
        jmp     0x1f9e
h_lab0: move.b  pidA,d0
        rts
h_lab2: move.b  pidA,d2
        rts
h_rdy:  jsr     0x1b98
        tst.b   two
        jbeq   2f
        lea     0x244398,a0
        moveq   #7,d0
1:      clr.w   (a0)+
        dbra    d0,1b
2:      move.w  #0x47,d0
        rts
h_pl:   tst.b   two
        jbeq   1f
        lea     s_pls(pc),a1
        rts
1:      lea     0x12c58,a1
        tst.b   pidA
        jbeq   2f
        lea     0x12c6e,a1
2:      rts
s_pls:  .long   0x244398
        .word   7,0x5050,0x504c,0x5041,0x5059,0x5045,0x5052,0x5053,0

hudclr: lea     0x244740,a0           | fila 29 y zona del arma izquierda
        moveq   #15,d0
1:      clr.l   (a0)+
        dbra    d0,1b
        lea     0x244142,a0
        moveq   #6,d0
2:      clr.w   0x40(a0)
        clr.w   (a0)+
        dbra    d0,2b
        rts

h_pow:  tst.b   two
        jbne   1f
        move.b  #0xa,d7
        jsr     0x1b98
        jmp     0x1ffa
1:      cmpi.b  #0xff,0xffb218        | en el bonus la fila es de TARGET
        bne     2f
        cmpi.w  #2,0xffb4c0
        beq     2f
        rts
2:      move.b  pidA,d0
        bsr     3f
        move.w  0xffb242,-(sp)
        move.w  BC1+0xc,0xffb242
        move.b  pidB,d0
        bsr     3f
        move.w  (sp)+,0xffb242
        rts
3:      lea     0x244742,a0
        moveq   #0x31,d1
        tst.b   d0
        jbeq   4f
        lea     0x244762,a0
        moveq   #0x32,d1
4:      move.w  d1,(a0)+
        move.w  #0x50,(a0)+
        addq.l  #2,a0
        jmp     0x2000

h_weap: tst.b   two
        jbne   1f
        jmp     0x1a398
1:      move.b  pidA,d3
        move.w  0xffb247-1,d0         | d0.b = arma
        move.b  0xffb248,d1
        bsr     dweap
        move.b  pidB,d3
        move.w  BC1+0x10,d0
        move.b  BC1+0x12,d1
dweap:  lea     0x244000,a2
        tst.b   d3
        jbne   1f
        lea     0x12(a2),a2           | J1 a la izquierda
1:      lea     0x130(a2),a0
        moveq   #6,d7
2:      clr.w   0x40(a0)
        clr.w   (a0)+
        dbra    d7,2b
        andi.w  #0xff,d0
        lsl.w   #2,d0
        lea     0x1b2a6,a1
        movea.l (a1,d0.w),a1
3:      moveq   #0,d0
        move.w  (a1)+,d0
        cmpi.w  #0xffff,d0
        jbeq   4f
        move.w  (a1)+,(a2,d0.l)
        jbra   3b
4:      move.w  #0x20aa,0x138(a2)
        move.w  #0x20ab,0x178(a2)
        tst.b   d1
        jbmi   5f
        lea     0x1b30e,a1
        moveq   #0,d0
        move.b  d1,d0
        lsr.w   #4,d0
        lsl.w   #2,d0
        move.w  (a1,d0.w),0x13a(a2)
        move.w  2(a1,d0.w),0x17a(a2)
        andi.w  #0xf,d1
        lsl.w   #2,d1
        move.w  (a1,d1.w),0x13c(a2)
        move.w  2(a1,d1.w),0x17c(a2)
        rts
5:      move.w  #0x20c2,0x13a(a2)
        move.w  #0x20c3,0x17a(a2)
        move.w  #0x20c0,0x13c(a2)
        move.w  #0x20c1,0x17c(a2)
        rts

|---------------------------------------------------------------- sprites y color
h_col:  | $191d8: color de cada pieza del jugador
        move.w  (a5)+,d5
        move.l  d1,-(sp)
        bsr     curpid
        tst.w   d1
        jbeq   1f
        move.w  d5,d1
        andi.w  #0xf000,d1
        jbne   1f                    | solo la paleta 0 (el cuerpo)
        ori.w   #0x3000,d5            | marca: h_spr pone la paleta definitiva
1:      move.l  (sp)+,d1
        move.b  0xffb3ca,d0
        rts

h_vbl:  jsr     0x1310
        moveq   #0,d4                 | paleta deseada
        tst.b   two
        jbne    1f
        tst.b   pidA
        jbeq    3f
1:      moveq   #2,d4                 | bonus: siempre la 2
        cmpi.b  #0xff,0xffb218
        jbeq    3f
        move.b  curk,d4
        tst.w   0xff8006              | solo cambia junto con los sprites
        jbeq    3f
        move.b  wantk,d4
3:      move.b  curk,d5
        jbeq    5f
        bsr     palptr                | seguimos teniendola?
        lea     WR,a2
        moveq   #7,d0
4:      cmpm.l  (a0)+,(a2)+
        jbne    45f                   | el juego la ha recargado: nada que devolver
        dbra    d0,4b
        cmp.b   d4,d5
        jbeq    7f
        bsr     palptr
        lea     SAV,a2
        moveq   #7,d0
41:     move.l  (a2)+,(a0)+
        dbra    d0,41b
        moveq   #7,d0
42:     move.l  (a2)+,(a1)+
        dbra    d0,42b
45:     clr.b   curk
5:      tst.b   d4
        jbeq    9f
        move.b  d4,d5                 | guardar la original
        move.b  d4,curk
        bsr     palptr
        lea     SAV,a2
        moveq   #7,d0
51:     move.l  (a0)+,(a2)+
        dbra    d0,51b
        moveq   #7,d0
52:     move.l  (a1)+,(a2)+
        dbra    d0,52b
7:      move.b  d4,d5
        bsr     palptr                | a0,a1 = destino
        lea     0x310200,a3
        lea     0x314200,a4
        lea     WR,a2
        cmpi.b  #0xff,0xffb218
        jbne    71f
        lea     32(a3),a3             | bonus: copia del arma (paleta 1)
        lea     32(a4),a4
71:     moveq   #15,d2
2:      move.w  (a3)+,d0              | GGRR
        move.w  d0,d1
        andi.w  #0xfc00,d1
        lsr.w   #2,d1
        sub.w   d1,d0                 | verde al 75%
        cmpi.w  #11,d2
        jbne    21f
        cmpi.b  #0xff,0xffb218
        jbne    21f
        move.w  #0xb0ff,d0            | linea de la mira
21:     move.w  d0,(a0)+
        move.w  d0,(a2)+
        move.w  (a4)+,d0
        lsr.w   #2,d0                 | azul al 25%: dorado
        move.w  d0,(a1)+
        dbra    d2,2b
9:      rts
palptr: moveq   #0,d0
        move.b  d5,d0
        lsl.w   #5,d0
        lea     0x310200,a0
        adda.w  d0,a0
        lea     0x314200,a1
        adda.w  d0,a1
        rts

h_spr:  tst.b   two
        jbne    1f
        tst.b   pidA
        jbne    1f
        tst.w   0xff8006
        jmp     0x181c
1:      tst.w   0xff8006
        jbne    9f
        moveq   #0,d7
        moveq   #0,d4                 | paletas en uso por los demas
        suba.l  a3,a3
        suba.l  a4,a4
        lea     0xffc000,a0
        lea     t_spr(pc),a1
2:      move.l  (a1)+,d0
        jbeq    5f
        movea.l d0,a2
        cmpa.l  #LISTA,a2             | principio y fin de los jugadores
        jbne    21f
        movea.l a0,a3
21:     cmpa.l  #0xffab52,a2
        jbne    22f
        movea.l a0,a4
22:     move.w  (a2),d0
        jbeq    2b
        clr.w   (a2)+
3:      cmpi.w  #0xfc,d7
        jbcc    5f
        move.l  (a2)+,(a0)+
        move.w  (a2),d1
        rol.w   #4,d1
        andi.w  #15,d1
        move.l  a3,d5
        jbeq    31f
        move.l  a4,d5
        jbne    31f
        cmpi.w  #3,d1
        jbeq    32f                   | pieza de J2: no cuenta
31:     bset    d1,d4
32:     move.l  (a2)+,(a0)+
        addq.w  #1,d7
        subq.w  #1,d0
        jbne    3b
        jbra    2b
5:      cmpi.b  #0xff,0xffb218
        jbeq    8f
        moveq   #0,d1
        move.b  wantk,d1              | seguir con la misma si nadie la usa
        jbeq    51f
        btst    d1,d4
        jbeq    6f
51:     lea     t_pal(pc),a1
52:     move.b  (a1)+,d1
        jbeq    55f
        btst    d1,d4
        jbne    52b
        jbra    6f
55:     moveq   #3,d1                 | todas ocupadas (no deberia pasar)
6:      move.b  d1,wantk
        ror.w   #4,d1
        move.l  a3,d5
        jbeq    8f
        move.l  a4,d5
        jbne    7f
        movea.l a0,a4
7:      cmpa.l  a4,a3
        jbcc    8f
        move.w  4(a3),d0
        move.w  d0,d5
        andi.w  #0xf000,d5
        cmpi.w  #0x3000,d5
        jbne    71f
        andi.w  #0xfff,d0
        or.w    d1,d0
        move.w  d0,4(a3)
71:     addq.l  #8,a3
        jbra    7b
8:      jmp     0x1850
9:      rts
t_pal:  .byte   3,1,2,6,5,7,9,13,11,8,14,10,12,0
        .even
t_spr:  .long   0xffaf16,0xff9d0c,0xffa30e,0xffa730,0xffb78c,0xffb61e
        .long   LISTA,0xffb080,0xffab52,0xffb14a,0xffac6c,0

|---------------------------------------------------------------- bonus de tiro
h_binit: clr.w  0xffb4c2
        lea     BON,a0
        lea     0xffb4ee,a1
        moveq   #4,d0
1:      move.l  (a1)+,(a0)+
        dbra    d0,1b
        lea     0xff921e,a1
        moveq   #16,d0
2:      move.l  (a1)+,(a0)+
        dbra    d0,2b
        subi.w  #0x30,BON+2
        rts
xbon:   lea     BON,a0
        lea     0xffb4ee,a1
        moveq   #4,d1
1:      move.l  (a1),d0
        move.l  (a0),(a1)+
        move.l  d0,(a0)+
        dbra    d1,1b
        lea     0xff921e,a1
        moveq   #16,d1
2:      move.l  (a1),d0
        move.l  (a0),(a1)+
        move.l  d0,(a0)+
        dbra    d1,2b
        rts
h_sight:
        jsr     0x1381c
        tst.b   two
        jbeq   9f
        move.w  0xffac6c,-(sp)
        bsr     xbon
        bsr     swapdd
        jsr     0x1381c
        bsr     swapdd
        bsr     xbon
        move.w  (sp)+,d0
        lea     0xffac6e,a0
        move.w  d0,d1
        lsl.w   #3,d1
        adda.w  d1,a0
1:      cmp.w   0xffac6c,d0
        jbcc   9f
        andi.w  #0xfff,4(a0)          | mira de J2 en dorado
        ori.w   #0x2000,4(a0)
        addq.l  #8,a0
        addq.w  #1,d0
        jbra   1b
9:      rts
h_gun:  jsr     0x1300c               | dianas y arma de A
        jsr     0x12d22
        tst.b   two
        jbeq    9f
        bsr     xbon
        lea     0xff921e,a1
        lea     0xff9246,a5
        lea     0xff9d0c,a6
        lea     2(a6),a2
        move.w  (a6),d0
        lsl.w   #3,d0
        adda.w  d0,a2
        move.l  a2,-(sp)
        jsr     0x13022
        movea.l (sp)+,a0
1:      cmpa.l  a2,a0
        jbcc    2f
        andi.w  #0xfff,4(a0)
        ori.w   #0x2000,4(a0)
        addq.l  #8,a0
        jbra    1b
2:      bsr     xbon
9:      rts
h_rew:  | premio de energia, tambien para B
        add.b   d4,0xffb243
        tst.b   two
        jbeq   1f
        add.b   d4,BC1+0xd
        moveq   #0,d0
        move.b  BC1+0xd,d0
        sub.b   BC1+0xc,d0
        jbcs   1f
        mulu    0xffb284,d0
        divu    #100,d0
        add.b   d0,BC1+0xc
1:      rts
h_rsc2: bsr     h_rsc
        addq.b  #1,0xffb21d
        rts
h_rsc:  jsr     0x1d40
        tst.b   two
        jbeq   1f
        move.l  d0,-(sp)
        XL      0xffb214,BSC
        eori.b  #1,inB
        jsr     0x1d40
        XL      0xffb214,BSC
        eori.b  #1,inB
        move.l  (sp)+,d0
1:      rts
_end:
