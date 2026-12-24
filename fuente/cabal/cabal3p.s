| ======================================================================
|  CABAL a 3 jugadores simultaneos  -  codigo nuevo (68000, GNU as)
|  Montar con build.py (clona las rutinas de P2, ensambla esto y engancha)
|
|  P3 vive en RAM que el juego original no usa ($44100-$442FF):
|  cuerpo, punto de mira, 3 disparos y 3 granadas, con el mismo formato
|  de objeto ($34 bytes) que P1 y P2.
| ======================================================================
        .include "defs.inc"

        .text
| ---------------------------------------------------------------- arranque
        .globl BOOT
BOOT:   lea     P3RAM,%a0
        move.w  #(P3END-P3RAM)/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        jsr     0x908
        rts

| ------------------------------------------------- cada fotograma (en la IRQ)
| Lee el mando de P3 y, fuera de la partida, deja su RAM a cero.
        .globl FRAME
FRAME:  btst    #7,GAMEF
        bne     1f
        lea     P3BLK,%a0
        move.w  #(P3BLKE-P3BLK)/4-1,%d0
2:      clr.l   (%a0)+
        dbra    %d0,2b
1:      move.w  P3PORT,%d7
        move.w  %d7,%d0
        andi.w  #0xfe00,%d0             | sin puerto (MAME normal): P3 no existe
        bne     3f
        moveq   #-1,%d7
3:      not.w   %d7
        move.w  %d7,%d0
        andi.w  #0xf,%d0
        move.w  %d0,P3JOY
        btst    #5,0x4000d              | DIP "Invert Buttons"
        beq     4f
        move.w  %d7,%d0
        move.w  %d7,%d1
        andi.w  #0xffcf,%d7
        lsr.w   #1,%d0
        andi.w  #0x10,%d0
        lsl.w   #1,%d1
        andi.w  #0x20,%d1
        or.w    %d0,%d7
        or.w    %d1,%d7
4:      lea     P3B1,%a0
        lea     P3E1,%a1
        lsr.w   #4,%d7
        moveq   #4,%d2                  | B1 B2 B3 START COIN
5:      lsr.w   #1,%d7
        scs     %d0
        move.b  (%a0),%d1
        not.b   %d1
        and.b   %d0,%d1
        move.b  %d0,(%a0)
        move.b  %d1,(%a1)
        addq.l  #1,%a1
        addq.l  #1,%a0
        dbra    %d2,5b
        tst.b   P3ECN                   | COIN3 = como COIN1
        beq     6f
        btst    #4,0x4000d              | modo de monedas 1 / 2
        bne     7f
        jsr     0x652
        bra     8f
7:      jsr     0x6a0
8:
6:      tst.b   PASS                    | P3 firmando el record: usa el lado de P1
        beq     9f
        move.w  P3JOY,0x4001e
        move.b  P3E1,0x40016
        move.b  P3E2,0x40017
        lea     TXT_NAME3,%a0
        jsr     PRINT
9:      btst    #7,GAMEF                | START3 tambien vale durante el mapa
        beq     10f
        cmpi.l  #0x1f74,0x4003a
        bne     10f
        tst.b   P3ACT
        bne     10f
        tst.b   P3EST
        beq     10f
        tst.b   0x40028
        beq     10f
        jsr     PAY
        jsr     SPAWN
10:     movea.l 0x4003a,%a0
        rts

| ------------------------------------------------------------- empezar partida
        .globl MYSTART
MYSTART:
        tst.b   0x4001c
        bne     1f
        tst.b   0x4001d
        bne     1f
        tst.b   P3EST
        beq     1f
        jsr     PAY
        move.b  #0x80,GAMEF
        jsr     SPAWN
        move.l  #0x1108,0x4003a
        rts
1:      jmp     0x4646

PAY:    moveq   #1,%d0                  | gasta un credito (BCD)
        move.b  0x40028,%d1
        sub.w   %d7,%d7
        sbcd    %d0,%d1
        move.b  %d1,0x40028
        rts

SPAWN:  lea     P3BLK,%a0
        moveq   #(P3INP-P3BLK)/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        lea     P3OBJ,%a0
        move.w  #0xa000,(%a0)
        move.l  #0x8000,2(%a0)
        move.l  #0x1800,6(%a0)
        move.w  #P3COL,0x1a(%a0)
        lea     P3CUR,%a0
        move.w  #0x8000,(%a0)
        move.l  #0x8000,2(%a0)
        move.l  #0x8000,6(%a0)
        move.w  #0x6000,0x1a(%a0)
        move.b  0x4005c,P3LIVES
        move.b  #0x10,P3NADES
        move.b  #1,P3INV
        move.b  #1,P3ACT
        lea     0x1f64,%a1
        move.b  0x4000c,%d0
        andi.w  #0xc,%d0
        move.l  (%a1,%d0.w),P3NEXT
        rts

| -------------------------------------- entrar a mitad de partida / continuar
        .globl MYJOIN
MYJOIN: btst    #7,GAMEF
        beq     ORGJ                    | demo: como el original
        tst.b   P3ACT
        bne     JACT
        tst.b   0x40028
        beq     1f
        tst.b   P3EST
        beq     1f
        jsr     PAY
        jsr     SPAWN
        jsr     CLRHUD
        tst.w   0x4004c                 | estaba la cuenta atras de CONTINUE
        beq     JACT
        clr.w   0x4004c
        moveq   #0x2b,%d0
        jsr     0x966
        bra     JACT
1:      move.b  GAMEF,%d0               | "mas dificil" solo si quedan 2 en juego
        andi.b  #3,%d0
        cmpi.b  #3,%d0
        beq     2f
        bclr    #2,GAMEF
2:      lea     TXT_PUSH,%a0
        tst.b   0x40028
        bne     3f
        lea     TXT_COIN,%a0
3:      btst    #4,0x40039
        bne     4f
        lea     TXT_BLANK,%a0
4:      jsr     PRINT
ORGJ:   jmp     0x1c28
JACT:   move.b  GAMEF,%d0
        btst    #0,%d0
        bne     1f
        jsr     0x1d64                  | P1 puede entrar
1:      move.b  GAMEF,%d0
        btst    #1,%d0
        bne     2f
        jsr     0x1dcc                  | P2 puede entrar
2:      bclr    #2,GAMEF
        move.b  GAMEF,%d0
        andi.b  #3,%d0
        beq     3f
        bset    #2,GAMEF
3:      rts

| ------------------------------------------------------------------ marcador
CLRHUD: lea     TXT_BLANK,%a0
        jsr     PRINT
        rts

| a0 = destino.l, color.w, texto terminado en 0 (caracteres de 1 byte)
PRINT:  movea.l (%a0)+,%a1
        move.w  (%a0)+,%d1
1:      moveq   #0,%d0
        move.b  (%a0)+,%d0
        beq     2f
        or.w    %d1,%d0
        move.w  %d0,(%a1)+
        bra     1b
2:      rts

        .globl HUD3
HUD3:   tst.b   P3ACT
        beq     9f
        lea     0x600d6,%a0             | fila 3, columna 11: 3P + puntos
        moveq   #0,%d1
        moveq   #0,%d2
        btst    #4,0x40039
        beq     1f
        move.w  #HUDCOL+'3',%d1
        move.w  #HUDCOL+'P',%d2
1:      move.w  %d1,(%a0)+
        move.w  %d2,(%a0)+
        clr.w   (%a0)+
        lea     P3SCORE,%a1
        moveq   #3,%d2
        bra     3f
2:      move.b  (%a1),%d0
        lsr.b   #4,%d0
        bsr     DIGIT
3:      move.b  (%a1)+,%d0
        bsr     DIGIT
        dbra    %d2,2b
        lea     0x60116,%a0             | vidas: corazones, filas 4 y 5
        moveq   #0,%d2
        move.b  P3LIVES,%d2
        moveq   #8,%d3
4:      moveq   #0,%d0
        tst.w   %d2
        beq     5f
        subq.w  #1,%d2
        move.w  #0x472,%d0
5:      cmpi.w  #3,%d3
        bne     6f
        lea     0x60156,%a0
6:      move.w  %d0,(%a0)+
        dbra    %d3,4b
        move.w  #0x1474,0x60122         | granadas
        move.w  #0x1475,0x60124
        move.w  #0x1476,0x60162
        move.w  #0x1477,0x60164
        lea     0x60166,%a0
        move.w  #0x1800,%d1
        move.b  P3NADES,%d0
        lsr.b   #4,%d0
        bsr     DIGIT
        ori.w   #0x1800,-2(%a0)
        move.b  P3NADES,%d0
        bsr     DIGIT
        ori.w   #0x1800,-2(%a0)
9:      btst    #0,GAMEF                | instruccion original de 32E4
        jmp     0x32ec
DIGIT:  andi.w  #0xf,%d0
        addi.w  #0x30,%d0
        move.w  %d0,(%a0)+
        rts

| --------------------------------------------------- logica del jugador
        .globl P2P3
P2P3:   jsr     0x5da8
        tst.b   P3ACT
        beq     1f
        jsr     CL_PLAYER               | copia de la rutina de P2 para P3
1:      rts

| Colisiones: P1 en los fotogramas pares y P2 en los impares. P3 va en
| el que quede libre, o con P2 si estan los tres.
        .globl MYCOL
MYCOL:  jsr     0x6a3a
        tst.b   P3ACT
        beq     9f
        moveq   #1,%d1
        move.b  GAMEF,%d0
        andi.b  #3,%d0
        cmpi.b  #2,%d0
        bne     1f
        moveq   #0,%d1
1:      move.b  0x40039,%d0
        andi.b  #1,%d0
        cmp.b   %d1,%d0
        bne     9f
        jsr     CL_COLL
9:      rts

| marca de autor del golpe: 1=P1 2=P2 3=P3. El primero que toca se lo lleva.
        .globl TAG3
TAG3:   btst    #6,(%a1)
        bne     1f
        ori.b   #0x43,(%a1)
1:      rts

        .globl SCTAB
        .align 2
SCTAB:  .long   0,0x40058,0x4005c,P3SCORE+4

| ----------------------------------------------------------- objetos/premios
        .globl ITEMSEL
ITEMSEL:
        lea     0xdb2a,%a1
        move.b  (%a0),%d0
        andi.b  #3,%d0
        cmpi.b  #3,%d0
        bne     1f
        lea     ITEM3T,%a1
1:      rts
        .align 2
ITEM3T: .rept 11
        .long   IT_SC
        .endr
        .long   IT_NAD,IT_W1,IT_W2,IT_LIFE
IT_SC:  lea     0xdb92,%a1
        lea     4(%a1,%d0.w),%a1
        lea     P3SCORE+4,%a2
        sub.w   %d7,%d7
        abcd    -(%a1),-(%a2)
        abcd    -(%a1),-(%a2)
        abcd    -(%a1),-(%a2)
        abcd    -(%a1),-(%a2)
        rts
IT_NAD: moveq   #1,%d0
        move.b  P3NADES,%d1
        sub.w   %d7,%d7
        abcd    %d0,%d1
        bcc     1f
        move.b  #0x99,%d1
1:      move.b  %d1,P3NADES
        rts
IT_W1:  moveq   #1,%d1
        bra     1f
IT_W2:  moveq   #2,%d1
1:      move.w  #0x300,P3OBJ+0x28
        move.w  %d1,P3CUR+0x22
        rts
IT_LIFE:
        addq.b  #1,P3LIVES
        rts

| ------------------------------------------------- a quien apunta el enemigo
        .globl TARGET
TARGET: lea     0x814e,%a2
        tst.b   P3ACT
        beq     1f
        lea     TGT3,%a2
1:      jmp     0x812e
        .align 2
TGT3:   .long   T0,T1,T2,T3
T0:     .long   P3OBJ,0x4160e,0x4160e,0x4160e
T1:     .long   0x40086,P3OBJ,0x4160e,0x4160e
T2:     .long   0x400ba,P3OBJ,0x4160e,0x4160e
T3:     .long   0x40086,0x400ba,P3OBJ,0x4160e

        .globl PHANT
PHANT:  move.w  0x40020,%d0             | blanco "fantasma" que sigue al mando
        tst.b   P3ACT
        beq     1f
        btst    #1,GAMEF
        bne     1f
        move.w  P3JOY,%d0
1:      rts

| ----------------------------------------------------------------- vida extra
        .globl BONUS3
BONUS3: jsr     0x11a8
        tst.b   P3ACT
        beq     9f
        move.l  P3NEXT,%d0
        cmp.l   P3SCORE,%d0
        bhi     9f
        lea     0x125a,%a1
        move.b  0x4000c,%d0
        andi.w  #0xc,%d0
        lea     4(%a1,%d0.w),%a1
        lea     P3NEXT+4,%a2
        sub.w   %d7,%d7
        abcd    -(%a1),-(%a2)
        abcd    -(%a1),-(%a2)
        abcd    -(%a1),-(%a2)
        abcd    -(%a1),-(%a2)
        addq.b  #1,P3LIVES
        moveq   #0x18,%d0
        moveq   #1,%d1
        jsr     0x588
9:      rts

| ------------------------------------------------------------------- dibujo
        .globl DRAW3
DRAW3:  lea     0x43808,%a3
        tst.b   P3ACT
        beq     9f
        lea     P3OBJ,%a0
        moveq   #7,%d3
1:      tst.w   (%a0)
        bpl     2f
        jsr     0xc2ec
2:      lea     0x34(%a0),%a0
        dbra    %d3,1b
9:      rts

| ------------------------------------------------------- fases y transiciones
        .globl STAGE3
STAGE3: tst.b   P3ACT
        beq     9f
        lea     P3OBJ,%a0
        lea     P3CUR,%a1
        clr.w   0x20(%a0)
        clr.w   0x28(%a0)
        clr.w   0x22(%a1)
        move.l  #0x8000,2(%a0)
        move.l  #0x1800,6(%a0)
        move.l  #0x8000,2(%a1)
        move.l  #0x8000,6(%a1)
        tst.b   P3DEAD
        bne     9f
        move.w  #0x8000,(%a0)
        move.w  #0x8000,(%a1)
9:      move.l  #0x1122,0x4003a
        rts

        .globl RUN3
RUN3:   tst.b   P3ACT                   | fase superada: P3 tambien baila y corre
        beq     9f
        lea     P3OBJ,%a0
        lea     0x3816,%a1
        move.w  0x40040,%d0
        lsl.w   #2,%d0
        move.l  (%a1,%d0.w),0x28(%a0)
        move.w  #0x80,0x24(%a0)
        move.w  #0x3c,0x1c(%a0)
        move.w  #1,0x22(%a0)
        move.l  #0x100,0x12(%a0)
        move.l  #0x8000,%d0
        sub.l   2(%a0),%d0
        bpl     1f
        neg.l   %d0
        neg.l   0x12(%a0)
1:      lsr.w   #8,%d0
        move.w  %d0,0x2c(%a0)
        clr.l   0x16(%a0)
        clr.w   0x20(%a0)
        clr.w   P3CUR
9:      move.l  #0x36dc,0x4003a
        rts

        .globl RUNF3
RUNF3:  tst.b   P3ACT
        beq     1f
        lea     P3OBJ,%a0
        jsr     0x372a
1:      jmp     0x93ac

        .globl RUNEND
RUNEND: lea     P3OBJ,%a0
        moveq   #7,%d0
1:      clr.w   (%a0)
        lea     0x34(%a0),%a0
        dbra    %d0,1b
        lea     0x40086,%a0
        rts

        .globl CLRSH
CLRSH:  lea     P3BUL,%a0
        moveq   #5,%d0
1:      clr.w   (%a0)
        lea     0x34(%a0),%a0
        dbra    %d0,1b
        lea     0x40156,%a0
        rts

        .globl ORDEAD
ORDEAD: or.b    0x41657,%d0
        or.b    P3DEAD,%d0
        rts
        .globl ORBODY
ORBODY: or.w    0x400ba,%d0
        or.w    P3OBJ,%d0
        rts

| ------------------------------------------------------------- final del juego
        .globl FIN3
FIN3:   tst.b   P3ACT
        beq     1f
        lea     P3OBJ,%a0
        move.w  #0x780,0x24(%a0)
        move.w  #0x3c,0x1c(%a0)
        clr.w   P3CUR
        move.w  #0x14,P3STG
1:      lea     0x40086,%a0
        rts
        .globl FINSPR
FINSPR: move.w  2(%a1,%d0.w),0x1c(%a3)
        move.w  2(%a1,%d0.w),P3OBJ+0x1c
        rts
        .globl FINCLR
FINCLR: clr.w   0x40086
        clr.w   P3OBJ
        rts

| -------------------------------------------------------------------- records
| Al acabar la partida se guardan los puntos de P3; cuando P1/P2 terminan de
| firmar se repite la pantalla para P3 con su mando.
        .globl SAVE3
SAVE3:  move.l  P3SCORE,SAVSC
        move.w  P3STG,SAVST
        bclr    #7,GAMEF
        rts
        .globl PASS2A
PASS2A: bsr     PASS2
        clr.l   0x40054
        rts
        .globl PASS2B
PASS2B: bsr     PASS2
        clr.w   0x40038
        rts
PASS2:  tst.l   SAVSC
        bne     1f
        tst.b   PASS
        beq     5f
        clr.b   PASS
        lea     TXT_NONAME,%a0
        jsr     PRINT
5:      rts
1:      lea     0x42166,%a1             | fija los nombres ya firmados
        moveq   #9,%d3
2:      tst.b   (%a1)
        beq     4f
        btst    #0,(%a1)
        beq     3f
        move.l  0x421ca,(%a1)
        bra     4f
3:      move.l  0x421ce,(%a1)
4:      lea     0xa(%a1),%a1
        dbra    %d3,2b
        move.l  SAVSC,0x40054
        clr.l   0x40058
        move.w  SAVST,0x421d2
        clr.l   SAVSC
        move.b  #1,PASS
        move.l  #0x497a,0x4003a
        addq.l  #8,%sp                  | no volver al flujo original
        rts

| --------------------------------------------------------------------- textos
        .align 2
TXT_PUSH:  .long 0x600d6
        .word 0x1000
        .byte 0x80,0x81,0x82,0x83,0x84,0x85,0x86,0x87,0x88,0x89,0x8a,0
        .align 2
TXT_COIN:  .long 0x600d6
        .word 0x1000
        .byte 0x20,0x20,0x90,0x91,0x92,0x93,0x94,0x95,0x20,0x20,0x20,0
        .align 2
TXT_BLANK: .long 0x600d6
        .word 0x1000
        .ascii "           \0"
        .align 2
TXT_NAME3: .long 0x600d8
        .word 0x1800
        .ascii "PLAYER 3\0"
        .align 2
TXT_NONAME: .long 0x600d8
        .word 0x1800
        .ascii "        \0"
        .align 2
