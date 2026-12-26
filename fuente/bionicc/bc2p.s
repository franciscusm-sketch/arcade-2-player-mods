| BIONIC COMMANDO, 2 JUGADORES SIMULTANEOS  (68000, GNU as)
| El programa original conserva casi todo un modo simultaneo que Capcom no llego a usar: jugador 2 en $690,
| su brazo en $D60, sus graficos (chaqueta roja) y una camara para dos. Aqui se llama a esas rutinas y se rellena lo que falta.
| A5 = $FFC000. El jugador 1 es siempre $640 y el 2 siempre $690: no hay cambio de contexto.
        .equ P1,    0x640
        .equ P2,    0x690
        .equ A1x,   0x960
        .equ A2x,   0xd60
        .equ V,     0x3b00
        .equ mode,  V+0            | 1 = P2 esta en la partida (con vidas)
        .equ st0,   V+1            | P1: 0 fuera, 1 dentro
        .equ st1,   V+2            | P2: 0 fuera, 1 jugando, 2 en paracaidas
        .equ vis,   V+3            | P2 ha participado: se pinta su marcador
        .equ scn,   V+4            | escena de fin/principio de fase en curso
        .equ sprev, V+5            | START del fotograma anterior
        .equ L2,    V+6            | vidas de P2 (par: se cambia junto con ix2)
        .equ ix2,   V+7            | indice de vida extra de P2
        .equ NB2,   V+8            | .w siguiente vida extra
        .equ S2,    V+12           | .l puntos de P2
        .equ nest,  V+16
        .equ camsw, V+17
        .equ camx,  V+18           | .l
        .equ camy,  V+22           | .l
        .equ apx,   V+26           | cuanto llevan separados en horizontal
        .equ apy,   V+27
        .equ who,   V+28
        .equ pick,  V+29
        .equ ssc,   V+30           | .l puntos de P1 guardados en el continue
        .equ kw,    V+34           | .b x2 arma que se devuelve al volver de una reunion
        .equ ka,    V+36           | .b x2
        .equ Vend,  V+40
        .equ p2req, V+40           | fuera de la zona que se borra al empezar
        .equ TB,    V+0x30         | 164 bytes: quien ha matado cada objeto (n+1)
        .equ TGT,   V+0xd4         | 164 bytes: a quien mira cada objeto
        .equ TB2,   V+0x178        | 164 palabras: marcas de contacto de P2
        .equ MODEW, 0xfffffb00

        .text
        .globl _start
_start:
|---------------------------------------------------------------- empezar
h_start:clr.b   0x567(a5)               | el alterno desaparece
        move.b  d0,p2req(a5)
        rts

h_init: jsr     0x89e8
        movem.l d0/a0,-(sp)
        lea     mode(a5),a0
        moveq   #(Vend-V)/4-1,d0
1:      clr.l   (a0)+
        dbra    d0,1b
        lea     TB(a5),a0
        move.w  #163,d0
1:      clr.l   (a0)+
        dbra    d0,1b
        lea     P2(a5),a0
        moveq   #19,d0
1:      clr.l   (a0)+
        dbra    d0,1b
        tst.b   0x56a(a5)
        jbeq    2f
        move.b  #1,st0(a5)
        tst.b   p2req(a5)
        jbeq    2f
        jbsr    alta2
2:      clr.b   p2req(a5)
        movem.l (sp)+,d0/a0
        rts

alta2:  move.b  #1,mode(a5)             | P2 entra: vidas, puntos a 0, paracaidas
        move.b  #1,vis(a5)
        move.b  #2,st1(a5)
        move.b  0x56d(a5),L2(a5)
        clr.b   ix2(a5)
        clr.l   S2(a5)
        clr.w   kw(a5)
        clr.w   ka(a5)
        movea.l 0x580(a5),a0
        move.w  (a0),NB2(a5)
        jbra    kill2

h_in:   tst.b   mode(a5)                | mandos: P1 en $562/$65E, P2 en $6AE
        jbne    1f
        tst.b   0x56a(a5)
        rts
1:      addq.l  #4,sp
        move.w  0x55a(a5),0x562(a5)
        move.w  0x55a(a5),0x65e(a5)
        move.w  0x55c(a5),0x6ae(a5)
        tst.b   st0(a5)
        jbne    2f
        move.w  0x55c(a5),0x562(a5)
2:      rts

|---------------------------------------------------------------- los dos jugadores, una vez por vuelta
h_play: tst.b   mode(a5)
        jbne    1f
        jsr     0x126c0
        jbra    joins
1:      tst.b   scn(a5)
        jbeq    2f
        tst.b   P1(a5)
        jbeq    2f
        jbsr    regroup
2:      jsr     0x126c0
        jbsr    joins
        tst.b   mode(a5)
        jbeq    9f
        lea     P1(a5),a0
        moveq   #0,d0
        jbsr    arma
        cmpi.b  #1,st1(a5)
        jbeq    3f
        cmpi.b  #2,st1(a5)
        jbne    9f
        jbsr    chute
        jbra    9f
3:      move.b  #1,0x568(a5)
        lea     P2(a5),a0
        lea     A2x(a5),a3
        jsr     0x126d4
        clr.b   0x568(a5)
        lea     P2(a5),a0
        moveq   #1,d0
        jbsr    arma
        jbsr    apart
9:      rts

arma:   lea     kw(a5),a1               | devuelve el arma tras una reunion
        adda.w  d0,a1
        tst.b   (a1)
        jbeq    9f
        tst.b   (a0)
        jbeq    9f
        cmpi.b  #2,2(a0)
        jbne    9f
        move.b  (a1),0x35(a0)
        clr.b   (a1)
        lea     0x999(a5),a2
        tst.b   d0
        jbeq    1f
        lea     0xd99(a5),a2
1:      move.b  2(a1),(a2)
        jbra    hudq
9:      rts

|---------------------------------------------------------------- entrar con la partida empezada
joins:  move.b  0x558(a5),d0
        move.b  sprev(a5),d1
        move.b  d0,sprev(a5)
        not.b   d1
        and.b   d1,d0
        tst.b   0x56a(a5)
        jbeq    9f
        cmpi.w  #4,0x532(a5)
        jbne    9f
        tst.w   0x550(a5)
        jbeq    9f
        btst    #0,d0
        jbeq    1f
        tst.b   st1(a5)
        jbne    1f
        tst.b   0x57e(a5)               | P1 acaba de quedarse sin vidas: manda el continue
        jbeq    9f
        subq.w  #1,0x550(a5)
        jbsr    alta2
        jbra    hudq
1:      btst    #1,d0
        jbeq    9f
        tst.b   st0(a5)
        jbne    9f
        tst.b   mode(a5)
        jbeq    9f
        subq.w  #1,0x550(a5)
        move.b  #1,st0(a5)
        move.b  0x56d(a5),0x57e(a5)
        clr.b   0x57f(a5)
        clr.l   0x58c(a5)
        movea.l 0x580(a5),a0
        move.w  (a0),0x584(a5)
        clr.b   P1+0x35(a5)
        clr.b   0x999(a5)
        move.b  #1,0x5be(a5)            | la tarea original lo baja en paracaidas
        jbsr    pts1
hudq:   move.w  #0x800,d0
        jsr     0x20ba.w
        move.w  #0x900,d0
        jmp     0x20ba.w
pts1:   lea     0x58c(a5),a1
        movea.l #0xfec0c0,a2
        jsr     0x5818.w
9:      rts

|---------------------------------------------------------------- paracaidas de P2 (el de P1 lo lleva la tarea $8678)
chute:  move.b  #1,0x568(a5)
        lea     P2(a5),a0
        tst.b   2(a0)
        jbne    1f
        jsr     0x879c
        addi.w  #0x20,8(a0)
        jbra    9f
1:      cmpi.b  #4,2(a0)
        jbeq    2f
        move.w  0x562(a5),-(sp)
        move.w  0x55c(a5),0x562(a5)
        jsr     0x8844
        jsr     0x886e
        tst.b   0x11(a0)
        jbeq    3f
        jsr     0x8888
        jbra    4f
3:      move.w  0xc(a0),d0              | ultima pasada: baja solo. Sin llamar a $8888, que ahi acaba dibujando
        sub.w   0x8ec(a5),d0            | en $FE0800, los huecos del paracaidas de P1, y nadie lo borra
        subi.w  #0x80,d0
        cmpi.w  #0x20,d0
        jbcc    4f
        move.b  #4,2(a0)
4:      jsr     0x87f2
        move.w  (sp)+,0x562(a5)
        move.b  0x56f(a5),-(sp)
        move.b  #0x10,0x56f(a5)
        movea.l #0xfe0880,a4
        jsr     0x28b6.w
        move.b  (sp)+,0x56f(a5)
        jbra    9f
2:      jbsr    clspr
        clr.l   2(a0)
        subq.w  #8,8(a0)
        subi.w  #0x10,0xc(a0)
        move.b  #1,0x17(a0)
        move.b  #1,(a0)
        move.b  #0xb4,0x3b(a0)
        move.b  #1,st1(a5)
9:      clr.b   0x568(a5)
        rts
clspr:  movea.l #0xfe0880,a4
        move.w  #0x180,d0
        moveq   #15,d7
1:      move.w  d0,6(a4)
        move.w  d0,4(a4)
        addq.l  #8,a4
        dbra    d7,1b
        rts

clarm:  moveq   #15,d7                  | a1 = brazo: sus 16 eslabones
1:      clr.b   (a1)
        clr.b   0x16(a1)
        clr.b   0x32(a1)
        clr.b   0x35(a1)
        clr.l   2(a1)
        lea     0x40(a1),a1
        dbra    d7,1b
        rts

kill2:  movem.l d7/a0-a1,-(sp)
        lea     P2(a5),a0
        clr.b   (a0)
        clr.l   2(a0)
        clr.b   0x30(a0)
        clr.b   0x35(a0)
        clr.b   0x3b(a0)
        move.b  #1,0x17(a0)
        clr.b   0xd99(a5)
        lea     A2x(a5),a1
        jbsr    clarm
        movem.l (sp)+,d7/a0-a1
        rts

| a0 sale del juego sin perder vida y baja en paracaidas junto al otro
reune:  cmpa.w  #0xc640,a0
        jbne    1f
        move.b  0x35(a0),kw(a5)
        move.b  0x999(a5),ka(a5)
        lea     A1x(a5),a1
        jbsr    clarm
        jsr     0x12e58                 | deja a P1 en manos de la tarea del paracaidas
        rts
1:      move.b  0x35(a0),kw+1(a5)
        move.b  0xd99(a5),ka+1(a5)
        move.b  #2,st1(a5)
        jbra    kill2

|---------------------------------------------------------------- fuera de pantalla
h_off:  tst.b   mode(a5)
        jbeq    8f
        lea     P2(a5),a1
        cmpa.l  a1,a0
        jbne    1f
        lea     P1(a5),a1
1:      tst.b   (a1)
        jbeq    8f
        cmpi.b  #2,2(a1)
        jbne    8f
        move.w  0xc(a0),d0
        sub.w   0x8ec(a5),d0
        cmpi.w  #0x18,d0
        jbge    2f
        move.w  0x8ec(a5),d0            | por abajo y la camara ya no baja mas: es un foso
        cmp.w   0x578(a5),d0
        jble    8f
2:      jbra    reune
8:      move.b  #6,2(a0)
        rts

| demasiado separados: si uno empuja y el otro no le deja, el otro se reune con el
apart:  lea     P1(a5),a0
        lea     P2(a5),a1
        tst.b   (a0)
        jbeq    8f
        tst.b   (a1)
        jbeq    8f
        cmpi.b  #2,2(a0)
        jbne    8f
        cmpi.b  #2,2(a1)
        jbne    8f
        move.w  8(a0),d0
        cmp.w   8(a1),d0
        jbge    1f
        exg     a0,a1
1:      move.w  8(a0),d0                | a0 el de la derecha
        sub.w   8(a1),d0
        cmpi.w  #0xbe,d0
        jbcs    4f
        move.w  0x1e(a0),d0             | derecha = bit 10, izquierda = bit 11
        move.w  0x1e(a1),d1
        btst    #10,d0
        jbeq    2f
        btst    #11,d1
        jbne    4f
        movea.l a1,a0                   | empuja el de la derecha: se mueve el otro
        jbra    3f
2:      btst    #11,d1
        jbeq    4f
3:      addq.b  #1,apx(a5)
        cmpi.b  #45,apx(a5)
        jbcs    5f
        clr.w   apx(a5)
        jbra    reune
4:      clr.b   apx(a5)
5:      lea     P1(a5),a0
        lea     P2(a5),a1
        move.w  0xc(a0),d0
        cmp.w   0xc(a1),d0
        jble    6f
        exg     a0,a1
6:      move.w  0xc(a1),d0              | a0 el de abajo
        sub.w   0xc(a0),d0
        cmpi.w  #0x7c,d0
        jbcs    7f
        addq.b  #1,apy(a5)
        cmpi.b  #75,apy(a5)
        jbcs    9f
        clr.w   apx(a5)
        jbra    reune
7:      clr.b   apy(a5)
9:      rts
8:      clr.w   apx(a5)
        rts

|---------------------------------------------------------------- morir
h_dead: tst.b   mode(a5)
        jbne    1f
        move.b  0x17(a0),d0
        lea     0x57e(a5),a1
        rts
1:      addq.l  #4,sp
        clr.b   0x568(a5)
        tst.b   0x17(a0)
        jbne    2f
        subq.b  #1,0x57e(a5)
        clr.b   kw(a5)
        jbra    3f
2:      subq.b  #1,L2(a5)
        clr.b   kw+1(a5)
3:      tst.b   0x3a77(a5)              | tiempo agotado o bomba: se repite la fase para los dos
        jbne    dreset
        cmpi.b  #8,0x5a3(a5)
        jbeq    dreset
        tst.b   0x17(a0)
        jbne    4f
        jsr     0x12e58
        tst.b   0x57e(a5)
        jbne    8f
        clr.b   0x5be(a5)
        clr.b   st0(a5)
        jbra    8f
4:      jbsr    kill2
        tst.b   L2(a5)
        jbeq    5f
        move.b  #2,st1(a5)
        jbra    8f
5:      clr.b   st1(a5)
        clr.b   mode(a5)
        tst.b   st0(a5)
        jbne    8f
        clr.b   0x57e(a5)
        move.b  #1,0x5be(a5)            | no queda nadie: continue
8:      jbra    hudq

dreset: tst.b   0x17(a0)
        jbne    1f
        cmpi.b  #1,st1(a5)              | el otro tambien pierde la suya
        jbne    2f
        subq.b  #1,L2(a5)
        jbra    2f
1:      tst.b   st0(a5)
        jbeq    2f
        tst.b   P1(a5)
        jbeq    2f
        subq.b  #1,0x57e(a5)
2:      lea     P1(a5),a0
        jsr     0x12dbc
        clr.b   0x5be(a5)
        jbsr    kill2
        jbsr    clspr
        clr.b   scn(a5)
        clr.w   kw(a5)
        tst.b   st0(a5)
        jbeq    3f
        move.b  #1,0x5be(a5)
        tst.b   0x57e(a5)
        jbne    3f
        clr.b   st0(a5)
        clr.b   0x5be(a5)
3:      tst.b   L2(a5)
        jbeq    4f
        move.b  #2,st1(a5)
        jbra    8b
4:      clr.b   st1(a5)
        clr.b   mode(a5)
        tst.b   st0(a5)
        jbne    8b
        clr.b   0x57e(a5)
        move.b  #1,0x5be(a5)
        jbra    8b

h_tim1: move.l  #0x4000000,P1+2(a5)     | se acaba el tiempo: caen los dos
        tst.b   P2(a5)
        jbeq    1f
        move.l  #0x4000000,P2+2(a5)
        move.b  #1,P2+0x30(a5)
1:      rts
h_any:  tst.b   P1(a5)                  | queda alguien en pie?
        jbne    1f
        tst.b   P2(a5)
1:      rts

|---------------------------------------------------------------- continue
h_ct1:  subq.w  #1,0x550(a5)
        move.b  d0,who(a5)
        move.l  0x58c(a5),ssc(a5)
        rts
h_ct2:  jsr     0x2600.w
        move.b  who(a5),d0
        clr.b   who(a5)
        cmpi.b  #2,d0
        jbeq    1f
        move.b  #1,st0(a5)
        clr.b   st1(a5)
        clr.b   mode(a5)
        tst.b   vis(a5)
        jbne    hudq
        rts
1:      clr.b   st0(a5)
        clr.b   0x57e(a5)
        clr.b   0x5be(a5)
        move.l  ssc(a5),0x58c(a5)
        jbsr    pts1
        jbsr    alta2
        jbra    hudq

|---------------------------------------------------------------- fin de fase y escenas
h_exit: tst.b   mode(a5)
        jbeq    9f
        tst.b   P1(a5)
        jbne    3f
        tst.b   st0(a5)
        jbeq    2f
        cmpi.b  #2,P1+2(a5)             | P1 aun en el paracaidas: que aterrice ya
        jbne    1f
        move.b  #4,P1+2(a5)
        st      who(a5)
1:      addq.l  #4,sp
        rts
2:      move.b  #1,0x568(a5)            | solo queda P2: hace de protagonista
        lea     P2(a5),a0
        lea     P1(a5),a1
        moveq   #19,d0
4:      move.l  (a0)+,(a1)+
        dbra    d0,4b
        clr.b   P1+0x17(a5)
        clr.b   P1+0x3b(a5)
        move.b  #1,P1(a5)
3:      cmpi.b  #1,st1(a5)              | P1 cayendo, muriendo o recien aterrizado: sale desde donde este P2
        jbne    6f
        tst.b   P2(a5)
        jbeq    6f
        cmpi.b  #2,P2+2(a5)
        jbne    6f
        tst.b   who(a5)
        jbne    7f
        cmpi.b  #2,P1+2(a5)
        jbls    6f
7:      move.l  P2+8(a5),P1+8(a5)
        move.l  P2+0xc(a5),P1+0xc(a5)
        move.l  #0x2000000,P1+2(a5)
        clr.b   P1+0x30(a5)
6:      tst.b   who(a5)                 | forzado a aterrizar: nunca por encima de la pantalla
        jbeq    8f
        clr.b   who(a5)
        move.w  0x8ec(a5),d0
        addi.w  #0xb0,d0
        cmp.w   P1+0xc(a5),d0
        jbge    8f
        move.w  d0,P1+0xc(a5)
8:      move.b  P2+0x35(a5),d0
        jbne    5f
        moveq   #1,d0
5:      move.b  d0,kw+1(a5)
        move.b  0xd99(a5),ka+1(a5)
        jbsr    kill2
        jbsr    clspr
        move.b  #1,st1(a5)
        move.b  #1,scn(a5)
9:      movea.l #0x5afa,a0
        move.w  #0x40,d0
        rts

regroup:tst.w   P1+2(a5)                | espera a que P1 este de pie
        jbeq    9f
        cmpi.b  #2,P1+2(a5)
        jbhi    9f
        clr.b   scn(a5)
        lea     P1(a5),a0
        lea     P2(a5),a1
        moveq   #19,d0
1:      move.l  (a0)+,(a1)+
        dbra    d0,1b
        move.b  #1,P2+0x17(a5)
        move.b  #1,P2(a5)
        lea     A2x(a5),a1
        jbsr    clarm
        tst.b   st0(a5)
        jbne    2f
        clr.b   P1(a5)
        clr.l   P1+2(a5)
        clr.b   P1+0x35(a5)
2:      lea     P2(a5),a0
        lea     A2x(a5),a3
        clr.b   0x39(a3)
        move.b  #60,0x3b(a0)
        move.b  #1,0x568(a5)
        jsr     0x12caa
        clr.b   0x568(a5)
9:      rts

h_scdr: tst.b   scn(a5)                 | dibuja a P1 y, en las escenas, una copia detras con la paleta de P2
        jbeq    8f
        tst.b   st0(a5)
        jbeq    8f
        tst.b   st1(a5)
        jbeq    8f
        move.l  a4,-(sp)
        jsr     0x27e2.w
        movea.l (sp)+,a1
        movea.l a4,a2
1:      cmpa.l  a2,a1
        jbcc    9f
        tst.b   0x56f(a5)
        jbeq    9f
        subq.b  #1,0x56f(a5)
        move.w  (a1)+,(a4)+
        move.w  (a1)+,d0
        move.w  d0,d1
        andi.w  #0x3c,d1
        jbne    2f
        ori.w   #0x1c,d0
2:      move.w  d0,(a4)+
        move.w  (a1)+,(a4)+
        move.w  (a1)+,d0
        subi.w  #0x18,d0
        andi.w  #0x1ff,d0
        move.w  d0,(a4)+
        jbra    1b
8:      jmp     0x27e2.w
9:      rts

|---------------------------------------------------------------- camara
h_act:  tst.b   mode(a5)                | hay alguien: la camara funciona
        jbeq    1f
        move.b  P1(a5),d0
        or.b    P2(a5),d0
1:      move.b  d0,0x8e0(a5)
        rts
| las zonas donde la camara se bloquea miran a P1: a dos, al que va mas alto
h_cam:  lea     0x8e0(a5),a0
        tst.b   mode(a5)
        jbeq    9f
        tst.b   P2(a5)
        jbeq    9f
        tst.b   P1(a5)
        jbeq    1f
        move.w  P2+0xc(a5),d0
        cmp.w   P1+0xc(a5),d0
        jble    9f
1:      move.l  P1+8(a5),camx(a5)
        move.l  P1+0xc(a5),camy(a5)
        move.l  P2+8(a5),P1+8(a5)
        move.l  P2+0xc(a5),P1+0xc(a5)
        move.b  #1,camsw(a5)
9:      tst.b   (a0)
        rts
camback:tst.b   camsw(a5)
        jbeq    1f
        clr.b   camsw(a5)
        move.l  camx(a5),P1+8(a5)
        move.l  camy(a5),P1+0xc(a5)
1:      rts
h_cam2: jbsr    camback
        tst.b   mode(a5)
        rts
h_cam3: jbsr    camback
        move.w  8(a0),0x548(a5)
        rts

|---------------------------------------------------------------- choques, autor de cada baja y puntos
h_col:  jsr     0xa626
        tst.b   mode(a5)
        jbeq    9f
        lea     0x7e0(a5),a0            | las 4 balas de P2
        moveq   #3,d0
1:      move.w  d0,-(sp)
        move.l  a0,-(sp)
        tst.b   (a0)
        jbeq    2f
        jsr     0xb00a
        movea.l (sp),a0
        jsr     0xb1a8
        movea.l (sp),a0
        jsr     0xb51a
        movea.l (sp),a0
        jsr     0xb6fe
2:      movea.l (sp)+,a0
        lea     0x40(a0),a0
        move.w  (sp)+,d0
        dbra    d0,1b
9:      rts

h_fire: lea     0x6e0(a5),a1
        tst.b   0x17(a0)
        jbeq    1f
        lea     0x7e0(a5),a1
1:      rts

| sustituye a los dos movem del final de cada bucle de choques. A5 no vale aqui.
h_own:  movea.l (sp)+,a2
        movem.l (sp)+,d5
        movem.l (sp)+,d4
        tst.b   MODEW.w
        jbeq    9f
        move.w  a3,d0
        subi.w  #0xd160,d0
        jbcs    9f
        lsr.w   #6,d0
        cmpi.w  #164,d0
        jbcc    9f
        lea     (MODEW+0x30).w,a1
        adda.w  d0,a1
        cmpi.b  #2,2(a3)
        jbhi    1f
        clr.b   (a1)
        jmp     (a2)
1:      tst.b   (a1)
        jbne    9f
        jbsr    dueno
        addq.b  #1,d0
        move.b  d0,(a1)
9:      jmp     (a2)
| d0 = 0/1 segun de quien sea a0 (jugador, brazo o bala)
dueno:  move.w  a0,d0
        cmpi.w  #0xc690,d0
        jbeq    1f
        cmpi.w  #0xc7e0,d0
        jbcs    2f
        cmpi.w  #0xc8e0,d0
        jbcs    1f
        cmpi.w  #0xcd60,d0
        jbcs    2f
        cmpi.w  #0xd160,d0
        jbcc    2f
1:      moveq   #1,d0
        rts
2:      moveq   #0,d0
        rts
| d0 = autor (0 nadie, 1, 2) del objeto a0
autor:  move.w  a0,d0
        subi.w  #0xd160,d0
        jbcs    1f
        lsr.w   #6,d0
        cmpi.w  #164,d0
        jbcc    2f
        move.l  a1,-(sp)
        lea     TB(a5),a1
        move.b  (a1,d0.w),d0
        movea.l (sp)+,a1
        jbra    3f
1:      jbsr    dueno
        addq.b  #1,d0
        rts
2:      moveq   #0,d0
3:      tst.b   d0
        jbne    4f
        tst.b   st0(a5)
        jbne    4f
        moveq   #2,d0
4:      rts

h_catch:move.b  #1,0x35(a1)
        tst.b   mode(a5)
        jbeq    9f
        move.w  a0,d0
        subi.w  #0xd160,d0
        lsr.w   #6,d0
        cmpi.w  #164,d0
        jbcc    9f
        move.l  a2,-(sp)
        lea     TB(a5),a2
        adda.w  d0,a2
        move.b  #1,(a2)
        cmpa.w  #0xcd60,a1
        jbne    1f
        move.b  #2,(a2)
1:      movea.l (sp)+,a2
9:      rts

h_q:    tst.b   mode(a5)
        jbeq    1f
        move.w  d0,d7
        clr.b   d7
        cmpi.w  #0x600,d7
        jbne    1f
        tst.b   d0
        jbmi    1f
        move.w  d0,-(sp)
        jbsr    autor
        cmpi.b  #2,d0
        jbne    2f
        ori.b   #0x80,1(sp)
2:      move.w  (sp)+,d0
1:      lea     0x5c0(a5),a4
        move.w  0x540(a5),d7
        rts

sw2:    move.w  0x57e(a5),d1            | vidas/indice, siguiente vida extra y puntos: P1 <-> P2
        move.w  L2(a5),0x57e(a5)
        move.w  d1,L2(a5)
        move.w  0x584(a5),d1
        move.w  NB2(a5),0x584(a5)
        move.w  d1,NB2(a5)
        move.l  0x58c(a5),d1
        move.l  S2(a5),0x58c(a5)
        move.l  d1,S2(a5)
        rts
h_add:  btst    #7,d0
        jbne    1f
        jsr     0x57b8.w
        jmp     0x5864.w
1:      andi.w  #0x7f,d0
        jbsr    sw2
        add.w   d0,d0
        lea     0x5800.w,a0
        move.w  (a0,d0.w),d1
        adda.w  d1,a0
        lea     0x590(a5),a1
        moveq   #3,d5
        move    #0,ccr
2:      abcd    -(a0),-(a1)
        dbra    d5,2b
        move.l  (a1),d1
        cmp.l   0x57a(a5),d1
        jbls    3f
        move.l  d1,0x57a(a5)
        movea.l #0xfec0d8,a2
        jsr     0x5818.w
3:      movea.l #0xfec170,a2
        jsr     0x5818.w
        move.b  0x57e(a5),-(sp)
        jsr     0x5864.w
        move.b  (sp)+,d0
        cmp.b   0x57e(a5),d0
        jbeq    4f
        move.w  #0x801,d0
        jsr     0x20ba.w
4:      jbra    sw2

h_fin:  move.l  a0,-(sp)                | premio del final: para todos los que lleguen
        tst.b   mode(a5)
        jbeq    1f
        move.w  #0x68b,d0
        jsr     0x20ba.w
        move.b  #1,kw+1(a5)
        clr.b   ka+1(a5)
        tst.b   st0(a5)
        jbeq    2f
1:      move.w  #0x60b,d0
        lea     P1(a5),a0
        jsr     0x20ba.w
2:      movea.l (sp)+,a0
        rts
h_bon:  move.w  d0,-(sp)                | premio de tiempo: para los dos
        jsr     0x57ac.w
        move.w  (sp)+,d0
        tst.b   mode(a5)
        jbeq    1f
        tst.b   st0(a5)
        jbeq    1f
        bset    #7,d0
        jmp     0x57ac.w
1:      rts

|---------------------------------------------------------------- marcador
h_liv:  ext.w   d0
        jbne    1f
        rts
1:      addq.l  #4,sp                   | vidas de P2, pegadas a la derecha
        movea.l #0xfec6e4,a1
        moveq   #13,d7
2:      move.w  #0x20,0x40(a1)
        move.w  #0x20,(a1)+
        dbra    d7,2b
        moveq   #0,d0
        move.b  L2(a5),d0
        jbeq    9f
        subq.b  #1,d0
        jbeq    9f
        cmpi.b  #7,d0
        jbls    3f
        moveq   #7,d0
3:      subq.w  #1,d0
4:      subq.l  #4,a1
        move.w  #0x8e,(a1)
        move.w  #0x8f,2(a1)
        move.w  #0x9e,0x40(a1)
        move.w  #0x9f,0x42(a1)
        move.w  #7,0x800(a1)
        move.w  #7,0x802(a1)
        move.w  #7,0x840(a1)
        move.w  #7,0x842(a1)
        dbra    d0,4b
9:      rts
h_ic9:  jsr     0x59d0.w
        tst.b   vis(a5)
        jbeq    9f
        lea     tp2(pc),a0
        movea.l #0xfec130,a1
        moveq   #0,d1
        jbsr    txt
        lea     S2(a5),a1
        movea.l #0xfec170,a2
        jsr     0x5818.w
        lea     P2(a5),a0
        movea.l #0xfec1b8,a1
        jsr     0x59e8.w
        jsr     0x5a10.w
        jsr     0x5a1c.w
        lea     A2x(a5),a0
        movea.l #0xfec1b4,a1
        jsr     0x5a46.w
        jsr     0x5a10.w
        jsr     0x5a1c.w
        moveq   #1,d0
        jsr     0x5948.w
        lea     tgo(pc),a0
        moveq   #3,d1
        tst.b   st1(a5)
        jbne    1f
        movea.l #0xfec6ec,a1
        jbsr    txt
1:      lea     tgo(pc),a0
        moveq   #3,d1
        tst.b   st0(a5)
        jbne    9f
        movea.l #0xfec6c2,a1
txt:    moveq   #0,d0
        move.b  (a0)+,d0
        jbeq    9f
        move.w  d1,0x800(a1)
        move.w  d0,(a1)+
        jbra    txt
9:      rts
tp2:    .asciz  "PLAYER 2"
tgo:    .asciz  "GAME OVER"
        .even

|---------------------------------------------------------------- records: firman los dos, cada uno con su mando
h_rec:  move.l  #0x29646,(sp)
        tst.b   vis(a5)
        jbeq    1f
        move.l  S2(a5),d0               | primero el de mas puntos
        cmp.l   0x58c(a5),d0
        jbls    2f
        lea     rec2(pc),a0
        jsr     0x2965a
1:      movea.l #0x29986,a0
        jmp     0x2965a
2:      movea.l #0x29986,a0
        jsr     0x2965a
        lea     rec2(pc),a0
        jmp     0x2965a
rec2:   .long   0xffc000+S2,0xfffa92,0xfffa9a,0xfffaa2,0xffc55c,0xfffaa8
        .byte   2,0

|---------------------------------------------------------------- objetos que solo miraban a P1
| a quien mira a0: NE = P2. Conserva los registros.
near:   movem.l d0-d4/a1,-(sp)
        move.w  a0,d0
        subi.w  #0xd160,d0
        lsr.w   #6,d0
        lea     TGT(a5),a1
        adda.w  d0,a1
        moveq   #0,d4
        tst.b   P2(a5)
        jbeq    8f
        moveq   #1,d4
        tst.b   P1(a5)
        jbeq    8f
        move.w  8(a0),d0
        move.w  d0,d1
        sub.w   P1+8(a5),d0
        jbpl    1f
        neg.w   d0
1:      sub.w   P2+8(a5),d1
        jbpl    1f
        neg.w   d1
1:      move.w  0xc(a0),d2
        move.w  d2,d3
        sub.w   P1+0xc(a5),d2
        jbpl    1f
        neg.w   d2
1:      add.w   d2,d0                   | a P1
        sub.w   P2+0xc(a5),d3
        jbpl    1f
        neg.w   d3
1:      add.w   d3,d1                   | a P2
        tst.b   (a1)
        jbeq    2f
        addi.w  #32,d0
        cmp.w   d1,d0
        jbcc    8f
        moveq   #0,d4
        jbra    8f
2:      addi.w  #32,d1
        cmp.w   d0,d1
        jbcs    8f
        moveq   #0,d4
8:      move.b  d4,(a1)
        tst.b   d4
        movem.l (sp)+,d0-d4/a1
        rts

swF:    movem.l d0-d2/a1-a2,-(sp)       | P1 <-> P2 entero
        lea     P1(a5),a1
        lea     P2(a5),a2
        moveq   #19,d2
swx:    move.l  (a1),d0
        move.l  (a2),(a1)+
        move.l  d0,(a2)+
        dbra    d2,swx
        movem.l (sp)+,d0-d2/a1-a2
        rts
swA:    movem.l d0-d2/a1-a2,-(sp)       | cabeza del brazo
        lea     A1x(a5),a1
        lea     A2x(a5),a2
        moveq   #15,d2
        jbra    swx
swL:    movem.l d0,-(sp)                | solo si esta y donde
        move.w  P1(a5),d0
        move.w  P2(a5),P1(a5)
        move.w  d0,P2(a5)
        move.l  P1+8(a5),d0
        move.l  P2+8(a5),P1+8(a5)
        move.l  d0,P2+8(a5)
        move.l  P1+0xc(a5),d0
        move.l  P2+0xc(a5),P1+0xc(a5)
        move.l  d0,P2+0xc(a5)
        movem.l (sp)+,d0
        rts

        .macro  NEAR nom,orig,sw
\nom:   tst.b   mode(a5)
        jbeq    101f
        jbsr    near
        jbeq    101f
        jbsr    \sw
        jsr     \orig
        jbra    \sw
101:    jmp     \orig
        .endm
        NEAR n_19cee,0x19cee,swF        | luces de la fase
        NEAR n_1b1ac,0x1b1ac,swF
        NEAR n_26560,0x26560,swF
        NEAR n_28236,0x28236,swF
        NEAR n_1f990,0x1f990,swL        | torreta (usa las marcas de los focos en $677)
        NEAR n_2782a,0x2782a,swL        | focos

b_1752a:tst.b   mode(a5)                | trampas y vacios: con los dos
        jbeq    1f
        tst.b   P2(a5)
        jbeq    1f
        jsr     0x1752a
        jbsr    swF
        jsr     0x1752a
        jbra    swF
1:      jmp     0x1752a

h_25d04:tst.b   mode(a5)                | puertas y aplastadores
        jbeq    1f
        tst.b   nest(a5)
        jbne    1f
        tst.b   P2(a5)
        jbeq    1f
        addq.l  #4,sp
        move.b  #1,nest(a5)
        jsr     0x25d04
        jbsr    swF
        jbsr    swA
        jsr     0x25d04
        jbsr    swA
        jbsr    swF
        clr.b   nest(a5)
        moveq   #0,d0
        moveq   #0,d1
        move.b  7(a0),d0
        jbeq    3f
        subq.b  #1,d0
        lea     0x25ce4,a1
        move.b  (a1,d0.w),d1
        lea     0x7e0(a5),a1
        moveq   #3,d6
        jmp     0x25df0
1:      tst.b   P1(a5)
        jbne    3f
        move.l  #0x25d2a,(sp)
3:      rts

h_20886:lea     P1(a5),a1               | plataforma que sube en diagonal
        tst.b   mode(a5)
        jbeq    1f
        tst.b   nest(a5)
        jbne    1f
        tst.b   P2(a5)
        jbeq    1f
        move.b  #1,nest(a5)
        jbsr    swF
        jsr     0x20886
        scs     pick(a5)
        jbcc    2f
        cmpi.l  #0x207d0,4(sp)          | solo los dos sitios donde se esta moviendo
        jbeq    4f
        cmpi.l  #0x20848,4(sp)
        jbne    2f
        tst.b   0xd92(a5)
        jbeq    4f
        addi.l  #0x2000,0xd68(a5)
        addi.l  #0x2000,0xd6c(a5)
4:      addi.l  #0x2000,P1+8(a5)
2:      jbsr    swF
        clr.b   nest(a5)
        tst.b   3(a0)
        jbne    3f
        tst.b   pick(a5)
        jbeq    3f
        addq.l  #4,sp                   | esperando pasajero: vale cualquiera
        lea     P2(a5),a1
        move    #1,ccr
        rts
3:      lea     P1(a5),a1
1:      tst.b   (a1)
        rts

h_plat: tst.b   mode(a5)                | plataforma que va y viene: P2 y su brazo aparte
        jbeq    1f
        tst.b   P2(a5)
        jbeq    1f
        move.l  a2,-(sp)
        jbsr    swF
        jbsr    swA
        jbsr    swfl
        jsr     0x20eb0
        jsr     0x20f12
        jbsr    swfl
        jbsr    swA
        jbsr    swF
        movea.l (sp)+,a2
1:      jsr     0x20eb0
        rts
swfl:   move.w  a0,d0
        subi.w  #0xd160,d0
        lsr.w   #6,d0
        add.w   d0,d0
        lea     TB2(a5),a2
        adda.w  d0,a2
        move.w  0x20(a0),d0
        move.w  (a2),0x20(a0)
        move.w  d0,(a2)
        rts

h_22b32:tst.b   mode(a5)                | puerta que se abre al acercarse
        jbeq    1f
        tst.b   P2(a5)
        jbeq    1f
        move.w  P2+8(a5),d0
        sub.w   8(a0),d0
        addi.w  #0x40,d0
        cmpi.w  #0x80,d0
        jbhi    1f
        move.w  P2+8(a5),d0
        rts
1:      move.w  P1+8(a5),d0
        tst.b   P1(a5)
        jbne    2f
        addq.l  #4,sp
2:      rts

h_999:  jbsr    autor
        cmpi.b  #2,d0
        jbne    1f
        tst.b   mode(a5)
        jbeq    1f
        move.b  #1,0xd99(a5)
        move.w  #0x900,d0
        jmp     0x20ba.w
1:      move.b  #1,0x999(a5)
        rts
h_675:  jbsr    autor
        cmpi.b  #2,d0
        jbne    1f
        tst.b   mode(a5)
        jbeq    1f
        move.b  6(a0),P2+0x35(a5)
        rts
1:      move.b  6(a0),P1+0x35(a5)
        rts

n3:     lea     P1(a5),a3               | a3 = el jugador que le toca
        tst.b   mode(a5)
        jbeq    1f
        jbsr    near
        jbeq    1f
        lea     P2(a5),a3
1:      rts
h_17952:jbsr    n3
        move.w  a3,0x20(a0)
        rts
h_1e0e6:tst.b   mode(a5)                | enemigo fijo: elegia jugador una sola vez al nacer
        jbeq    1f
        clr.b   0x2c(a0)
        jbsr    near
        jbeq    1f
        move.b  #1,0x2c(a0)
1:      lea     P1(a5),a3
        tst.b   0x2c(a0)
        rts
h_1ef5e:jbsr    n3
        moveq   #0,d0
        rts
h_19fb8:clr.b   0x2c(a0)
        lea     P1(a5),a3
        tst.b   mode(a5)
        jbeq    1f
        addq.l  #4,sp
        jbsr    near
        jbeq    1f
        lea     P2(a5),a3
        move.b  #1,0x2c(a0)
1:      rts

h_27c4a:lea     0x6e0(a5),a1            | objetos que se rompen a tiros o con el brazo
        moveq   #3,d1
        tst.b   mode(a5)
        jbeq    1f
        jsr     0x27c52
        cmpi.b  #4,2(a0)
        jbcc    2f
        jbsr    swA
        lea     0x7e0(a5),a1
        moveq   #3,d1
        jsr     0x27c52
        jbsr    swA
2:      addq.l  #4,sp
1:      rts

h_1f25a:lea     P1(a5),a1               | bicho que electrocuta por el brazo
        lea     A1x(a5),a2
        tst.b   P2(a5)
        jbeq    1f
        jsr     0x1f262
        lea     P2(a5),a1
        lea     A2x(a5),a2
1:      rts

h_16cae:clr.b   pick(a5)
        move.w  P1+8(a5),d0
        tst.b   mode(a5)
        jbeq    1f
        jbsr    near
        jbeq    1f
        move.b  #1,pick(a5)
        move.w  P2+8(a5),d0
1:      sub.w   8(a0),d0
        rts
h_16cc0:move.w  P1+0xc(a5),d0
        tst.b   pick(a5)
        jbeq    1f
        move.w  P2+0xc(a5),d0
1:      sub.w   0xc(a0),d0
        rts
fin_codigo:

|---------------------------------------------------------------- trampolines (jsr abs.w cabe en 4 bytes)
        .section .lo,"ax"
        .macro  T n
t_\n:   jmp     \n
        .endm
        T h_start
        T h_init
        T h_in
        T h_ct1
        T h_ct2
        T h_scdr
        T h_act
        T h_cam2
        T h_bon
        T h_fire
        T h_any
