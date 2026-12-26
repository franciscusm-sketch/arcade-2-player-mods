| Flying Shark - 2 jugadores simultaneos. GNU as (68000)
| Cada rutina va en su seccion .text.NOMBRE; build.py la coloca en un hueco libre.
        .equ OBJ,   0x30496      | avion cargado (64 bytes)
        .equ SHD,   0x307d6      | su sombra (32)
        .equ TSK,   0x30032      | copia de trabajo de la tarea (8)
        .equ JOY,   0x3047c      | mando
        .equ LIVES, 0x30428
        .equ BUL1,  0x304d6
        .equ BMB1,  0x30ef6
        .equ ENE,   0x30bf6
        .equ SCRFL, 0x3043c      | .w: 1 en vuelo; 2,4,8 aterrizaje; 80 (alto) objeto
| ---- RAM del hack (31600-31a5f, libre en todas las fases)
        .equ P2OBJ, 0x31600
        .equ P2SH,  0x31640
        .equ P2TSK, 0x31660
        .equ P2JOY, 0x31668
        .equ OT,    0x3166c      | privado del jugador NO cargado
        .equ ME,    0x31680      | privado del cargado
        .equ IN,    0
        .equ INV,   2
        .equ WING,  4
        .equ BULP,  8
        .equ BMBP,  12
        .equ CTX,   0x31690
        .equ M2,    0x31692
        .equ LEAD,  0x31694
        .equ KILL,  0x31696
        .equ HUDRQ, 0x31698
        .equ CAMP,  0x3169a
        .equ JOYSEL,0x3169c
        .equ NEP,   0x3169e
        .equ IWHO,  0x316a0
        .equ BMBSH, 0x316a2
        .equ PWRSH, 0x316a4
        .equ IOBJ,  0x316a6
        .equ IBUL,  0x316aa
        .equ IBMB,  0x316ae
        .equ OBJP,  0x316b2
        .equ WAITF, 0x316b6      | el bucle principal esta esperando el VBLANK
        .equ MISS,  0x316b8      | paso un VBLANK sin que hubiera terminado
        .equ OWN,   0x316c0      | 64 bytes: quien dio el ultimo golpe
        .equ P2BUL, 0x31700
        .equ P2BMB, 0x31a00
        .equ P2END, 0x31a60
        .equ SPR2,  0xb90        | sprites de P2: avion b90, sombra be0, disparos c00, bombas cc0
        .equ PAL2,  0x28
        .equ OFFX,  0xa00

| ---------------------------------------------------------------- arranque
| sustituye a la prueba de RAM/ROM (a02e-a35a)
        .section .text.BOOT,"ax"
BOOT:   lea     0x30000,%a0
        move.w  #0xfff,%d6
1:      clr.l   (%a0)+
        dbra    %d6,1b
        jsr     0x354
        moveq   #0xa,%d6
        move.w  %d6,0x303b2
        move.w  %d6,0x303b4
        move.w  #0xe,0x7800c
        move.w  #0xaa,0x7a002
        moveq   #3,%d0
        move.w  #0xf0,%d1
        jsr     0xa3d6
        jsr     0x386
        lea     0x50060,%a0             | paleta 3 (P1) -> PAL2 con rojo y azul cambiados
        lea     0x50000+PAL2*32,%a1
        moveq   #15,%d2
2:      move.w  (%a0)+,%d0
        move.w  %d0,%d1
        and.w   #0x3e0,%d1
        move.w  %d0,%d3
        and.w   #0x1f,%d3
        ror.w   #6,%d3
        or.w    %d3,%d1
        rol.w   #6,%d0
        and.w   #0x1f,%d0
        or.w    %d0,%d1
        move.w  %d1,(%a1)+
        dbra    %d2,2b
        moveq   #7,%d0
        move.w  #0xf4,%d1
        jsr     0xa3d6
        jsr     0x1ac0
        jsr     0x228a
        jsr     0xefc
        jsr     0x24f2
        moveq   #1,%d0
        jsr     0x2330
        jsr     0x2654
        jsr     0x2d6
        jsr     0x33c
        move.l  #BUL1,ME+BULP
        move.l  #BMB1,ME+BMBP
        move.l  #P2BUL,OT+BULP
        move.l  #P2BMB,OT+BMBP
        jmp     0xa35a
LATCH:  .word   0,2,3,6,8,10            | valores iniciales de los biestables (estaban en a2de)

| ---------------------------------------------------------------- cambio de contexto
        .section .text.SWAP,"ax"
SWAP:   movem.l %d0-%d2/%a0-%a1,-(%sp)
        move.w  %sr,-(%sp)
        ori.w   #0x700,%sr
        lea     P2OBJ,%a1
        lea     OBJ,%a0
        moveq   #15,%d2
        bsr.s   xch
        lea     SHD,%a0
        moveq   #7,%d2
        bsr.s   xch
        lea     TSK,%a0
        moveq   #1,%d2
        bsr.s   xch
        lea     JOY,%a0
        moveq   #0,%d2
        bsr.s   xch
        lea     ME,%a0
        moveq   #3,%d2
        bsr.s   xch
        move.w  LIVES,%d0
        move.w  0x3045a,LIVES
        move.w  %d0,0x3045a
        eori.w  #1,CTX
        move.w  (%sp)+,%sr
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts
xch:    move.l  (%a0),%d0
        move.l  (%a1),(%a0)+
        move.l  %d0,(%a1)+
        dbra    %d2,xch
        rts

| ---------------------------------------------------------------- consultas
        .section .text.SCRQ,"ax"
| escena con guion (despegue o aterrizaje): Z=0
SCRQ:   btst    #0,SCRFL+1
        beq.s   1f
        btst    #0,0x30481
        bne.s   2f
        move.w  %d0,-(%sp)
        move.w  SCRFL,%d0
        andi.w  #0xe,%d0
        movem.w (%sp)+,%d0              | no toca las banderas
2:      rts
1:      andi.b  #0xfb,%ccr
        rts

        .section .text.OTAL,"ax"
| el otro jugador esta vivo: Z=0
OTAL:   tst.w   M2
        beq.s   1f
        tst.w   OT+IN
        beq.s   1f
        btst    #5,P2OBJ+8
        eori.b  #4,%ccr
1:      rts

| ---------------------------------------------------------------- tarea 3: los jugadores
        .section .text.T3,"ax"
T3:     tst.w   M2
        bne.s   1f
        jmp     0x46b2
1:      btst    #0,0x30035
        bne.s   0f
        jsr     INITP2
        clr.l   ME+INV
        clr.w   CAMP
        clr.w   LEAD
        tst.w   ME+IN
        bne.s   3f
        bset    #0,0x30035
        addq.w  #1,LEAD
        bra.s   3f
0:      jsr     CAMRUN                  | como el original: antes de mover
3:      jsr     SCRQ
        bne.s   4f
        clr.w   LEAD                    | en juego normal manda P1 si esta vivo
        tst.w   ME+IN
        beq.s   5f
        btst    #5,OBJ+8
        beq.s   6f
5:      addq.w  #1,LEAD
        bra.s   6f
4:      | en escena solo cambia si el que manda ya no esta
        lea     ME,%a0
        lea     OBJ,%a1
        tst.w   LEAD
        beq.s   7f
        lea     OT,%a0
        lea     P2OBJ,%a1
7:      tst.w   (%a0)
        beq.s   8f
        btst    #5,8(%a1)
        beq.s   6f
8:      eori.w  #1,LEAD
6:      tst.w   LEAD
        beq.s   9f
        jsr     SWAP
        jsr     PRUN
        jsr     SWAP
        jsr     PRUN
        bra.s   10f
9:      jsr     PRUN
        jsr     SWAP
        jsr     PRUN
        jsr     SWAP
10:     tst.w   KILL
        beq.s   11f
        moveq   #3,%d0
        jmp     0x2310
11:     rts

        .section .text.PRUN,"ax"
PRUN:   tst.w   ME+IN
        beq     9f
        btst    #0,0x30035
        bne.s   1f
        jsr     0x46b2                  | primera vez: avion en la pista o en el aire
        tst.w   OT+IN
        beq     9f
        move.w  #0x3c00-OFFX,OBJ+4
        tst.w   CTX
        beq     9f
        addi.w  #2*OFFX,OBJ+4
        rts
1:      tst.w   ME+INV
        beq.s   2f
        subq.w  #1,ME+INV
        bclr    #6,OBJ+8
2:      jsr     SCRQ
        beq.s   3f
        move.w  LEAD,%d0
        cmp.w   CTX,%d0
        beq.s   4f
        btst    #5,OBJ+8
        bne.s   4f
        jmp     WINGR
3:      tst.w   ME+WING                 | acaba la escena: toma el mando donde esta
        beq.s   4f
        clr.w   ME+WING
        lea     OBJ,%a0
        move.w  #0x8000,8(%a0)
        clr.w   0xa(%a0)
        move.w  #6,0xe(%a0)
        move.w  #0x64,(%a0)
        move.w  #0x803,2(%a0)
        clr.w   0x24(%a0)
        clr.w   0x1e(%a0)
        move.w  #0x80a,SHD+2
        move.w  #0xf,0x30036
        ori.b   #3,0x30035
4:      jsr     0x46b2
        btst    #2,ME+INV+1             | parpadeo
        beq.s   9f
        btst    #5,OBJ+8
        bne.s   9f
        jsr     HIDE
9:      rts

        .section .text.HIDE,"ax"
HIDE:   move.w  OBJ+0x18,%d0
        jsr     0x203e
        move.w  OBJ+0x18,%d0
        add.w   #0x20,%d0
        jmp     0x203e

| el que no manda en la escena vuela en pareja
        .section .text.WINGR,"ax"
WINGR:  lea     OBJ,%a6
        lea     P2OBJ,%a5
        tst.w   ME+WING
        bne.s   1f
        addq.w  #1,ME+WING
        clr.w   8(%a6)
        clr.w   0x1e(%a6)
1:      move.w  4(%a5),%d2              | P1 a la izquierda del que manda, P2 a la derecha
        subi.w  #2*OFFX,%d2
        tst.w   CTX
        beq.s   2f
        addi.w  #4*OFFX,%d2
2:      move.w  6(%a5),%d3
        btst    #0,SCRFL+1
        beq.s   5f
        move.w  SCRFL,%d0
        andi.w  #0xa,%d0
        bne.s   5f
        move.w  4(%a6),%d0              | acercarse
        move.w  %d2,%d1
        bsr.s   near
        move.w  %d0,4(%a6)
        move.w  6(%a6),%d0
        move.w  %d3,%d1
        bsr.s   near
        move.w  %d0,6(%a6)
        clr.w   JOY
        jmp     0x473e
5:      move.w  %d2,4(%a6)
        move.w  %d3,6(%a6)
        move.w  2(%a5),%d0
        andi.w  #0xffc0,%d0
        ori.w   #3,%d0
        move.w  %d0,2(%a6)
        move.w  P2SH+2,SHD+2
        move.w  0xa(%a5),%d0
        cmpi.w  #0x80,%d0
        bcc.s   6f
        move.w  #0x80,%d0
6:      move.w  %d0,0xa(%a6)
        jmp     0x448c
near:   sub.w   %d0,%d1                 | d0 hacia d1, como mucho c0
        cmpi.w  #0xc0,%d1
        ble.s   7f
        move.w  #0xc0,%d1
7:      cmpi.w  #-0xc0,%d1
        bge.s   8f
        move.w  #-0xc0,%d1
8:      add.w   %d1,%d0
        rts

| ---------------------------------------------------------------- camara lateral
        .section .text.CAM,"ax"
CAM:    tst.w   M2
        bne.s   1f
        jmp     0x4844
1:      rts

        .section .text.CAMRUN,"ax"
CAMRUN: moveq   #0,%d0
        moveq   #0,%d1
        lea     ME,%a0
        lea     OBJ,%a1
        bsr.s   camadd
        lea     OT,%a0
        lea     P2OBJ,%a1
        bsr.s   camadd
        tst.w   %d1
        beq.s   9f
        subq.w  #1,%d1
        lsr.l   %d1,%d0
        subi.l  #0x3c00,%d0
        divs.w  #0x140,%d0
        moveq   #0x28,%d2
        cmp.w   %d2,%d0
        ble.s   1f
        move.w  %d2,%d0
1:      neg.w   %d2
        cmp.w   %d2,%d0
        bge.s   2f
        move.w  %d2,%d0
2:      sub.w   CAMP,%d0
        moveq   #3,%d2
        cmp.w   %d2,%d0
        ble.s   3f
        move.w  %d2,%d0
3:      neg.w   %d2
        cmp.w   %d2,%d0
        bge.s   4f
        move.w  %d2,%d0
4:      add.w   %d0,CAMP
        moveq   #1,%d1
        jsr     0x297c
        moveq   #3,%d1
        jmp     0x297c
camadd: tst.w   (%a0)
        beq.s   9f
        moveq   #0x60,%d2               | ni muriendo ni recien tocado
        and.b   8(%a1),%d2
        bne.s   9f
        move.w  4(%a1),%d2
        add.l   %d2,%d0
        addq.w  #1,%d1
9:      rts

| ---------------------------------------------------------------- muerte
        .section .text.DEATH1,"ax"
| 4e58: "nadie dispara mientras cae el jugador", solo si no queda otro
DEATH1: jsr     OTAL
        bne.s   1f
        bset    #6,0x30481
1:      rts
        .section .text.DEATH2,"ax"
| 4e6c: sin cortar la musica si el otro sigue
DEATH2: jsr     OTAL
        bne.s   1f
        jsr     0x29f8
        moveq   #0xc,%d0
        jmp     0x299a
1:      moveq   #5,%d0
        jmp     0x299a

        .section .text.DIE,"ax"
| 4eb8: acabo la explosion (a6 = avion)
DIE:    tst.w   KILL
        bne     9f
        tst.w   M2
        beq.s   5f
        jsr     OTAL
        beq.s   3f
        addq.l  #4,%sp                  | vuelve a PRUN, no al resto de 46b2
        tst.w   LIVES
        beq.s   2f
        jmp     RESPAWN
2:      clr.w   ME+IN                   | sin vidas: fuera, puede volver con su START
        clr.w   8(%a6)
        clr.w   0xa(%a6)
        clr.w   0x3c(%a6)
        move.w  #1,HUDRQ
        jmp     HIDE
3:      tst.w   OT+IN
        beq.s   4f
        cmpi.w  #0xc0,P2OBJ+0xa         | el otro tambien esta cayendo: esperarle
        bcs.s   9f
4:      addq.w  #1,KILL                 | caen los dos: el original repite el tramo
        tst.w   LIVES
        bne.s   7f
        clr.w   ME+IN
7:      tst.w   0x3045a
        bne.s   5f
        clr.w   OT+IN
5:      bset    #6,0x3040f
        jsr     LIVQ
        beq.s   6f
        jmp     0x4ec8
6:      jmp     0x4ece
9:      rts

        .section .text.LIVQ,"ax"
LIVQ:   move.w  LIVES,%d0
        or.w    0x3045a,%d0
        rts

        .section .text.RESP,"ax"
RESPAWN:lea     OBJ,%a6
        move.w  0x30480,-(%sp)
        jsr     0x4370                  | vida menos y plantilla del juego, sin musica
        move.w  (%sp)+,0x30480
        lea     OBJ,%a6
        move.w  P2OBJ+6,6(%a6)
        move.w  P2OBJ+4,%d0
        move.w  #0x1000,%d1
        cmpi.w  #0x3c00,%d0
        bcs.s   1f
        neg.w   %d1
1:      add.w   %d1,%d0
        move.w  %d0,4(%a6)
        move.w  #180,ME+INV
        clr.w   ME+WING
        move.w  #1,HUDRQ
        jmp     HIDE

| ---------------------------------------------------------------- disparos y bombas
        .section .text.FIRE,"ax"
FIRE:   move.l  %a6,OBJP
        jsr     0x4a04
        tst.w   M2
        beq.s   1f
        bsr.s   2f                      | sin cambio de contexto: solo los punteros
        lea     P2OBJ,%a6
        move.l  %a6,OBJP
        jsr     0x4a04
2:      movem.l ME+BULP,%d0-%d1
        move.l  OT+BULP,ME+BULP
        move.l  OT+BMBP,ME+BMBP
        movem.l %d0-%d1,OT+BULP
1:      rts
        .section .text.B8TST,"ax"
B8TST:  move.l  ME+BMBP,%a0
        tst.w   8(%a0)
        rts
        .section .text.B18,"ax"
B18:    move.l  ME+BMBP,%a0
        move.w  0x18(%a0),%d0
        rts
        .section .text.PLDRAW,"ax"
PLDRAW: tst.w   CTX
        beq.s   1f
        andi.w  #0xffc0,2(%a6)
        ori.w   #PAL2,2(%a6)
1:      jmp     0x1848

        .section .text.VEC,"ax"
| balas: a dos, el avance se calcula una vez y se guarda en 1a/1c (dos multiplicaciones menos por bala)
VEC:    tst.w   M2
        beq.s   1f
        tst.w   0xa(%a6)
        beq.s   2f
        tst.l   0x1a(%a6)               | bala que ya volaba cuando entro el segundo jugador
        beq.s   2f
        move.w  0x1a(%a6),%d0
        add.w   %d0,4(%a6)
        move.w  0x1c(%a6),%d0
        add.w   %d0,6(%a6)
        rts
1:      jmp     0x1da4
2:      move.l  4(%a6),-(%sp)
        jsr     0x1da4
        move.w  4(%a6),%d0
        sub.w   (%sp)+,%d0
        move.w  %d0,0x1a(%a6)
        move.w  6(%a6),%d0
        sub.w   (%sp)+,%d0
        move.w  %d0,0x1c(%a6)
        rts

| ---------------------------------------------------------------- P2: zona y sprites
        .section .text.INITP2,"ax"
INITP2: movem.l %d0-%d2/%a0-%a1,-(%sp)
        lea     P2OBJ,%a0
        moveq   #(OT-P2OBJ)/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        clr.l   OT+INV
        clr.w   KILL                    | puede venir puesta de la partida anterior
        lea     P2BUL,%a0
        move.w  #(P2END-P2BUL)/4-1,%d0
2:      clr.l   (%a0)+
        dbra    %d0,2b
        move.w  #0x8003,P2TSK
        move.w  #SPR2,%d1
        move.w  %d1,P2OBJ+0x18
        move.w  #SPR2+0x50,P2SH+0x18
        move.w  #0xc00,%d1
        lea     P2BUL,%a0
        moveq   #23,%d0
3:      move.w  #0x80a,2(%a0)
        move.w  #0x18,0xe(%a0)
        move.l  #0x3000300,0x10(%a0)
        move.l  #0x4000600,0x14(%a0)
        move.w  %d1,0x18(%a0)
        addq.w  #8,%d1
        lea     0x20(%a0),%a0
        dbra    %d0,3b
        moveq   #2,%d0
4:      move.w  %d1,0x18(%a0)
        add.w   #0x80,%d1
        lea     0x20(%a0),%a0
        dbra    %d0,4b
        lea     0x40004+SPR2,%a0
        moveq   #(0xe40-SPR2)/8-1,%d0
        move.l  #0xd0008000,%d1
5:      btst    #7,0x78009
        bne.s   5b
6:      move.l  %d1,(%a0)
        addq.w  #8,%a0
        dbra    %d0,6b
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

| ---------------------------------------------------------------- objetivo de los enemigos
        .section .text.TARGET,"ax"
| a5 = jugador mas cercano a a6. No toca nada mas.
TARGET: lea     OBJ,%a5
        tst.w   M2
        beq.s   9f
        movem.l %d0-%d2,-(%sp)
        tst.w   OT+IN
        beq.s   8f
        tst.w   ME+IN
        beq.s   7f
        btst    #5,P2OBJ+8
        bne.s   8f                      | P2 esta cayendo: P1
        btst    #5,OBJ+8
        bne.s   7f
        bsr.s   dist
        move.w  %d0,%d2
        lea     P2OBJ,%a5
        bsr.s   dist
        cmp.w   %d2,%d0
        bcs.s   8f
        lea     OBJ,%a5
        bra.s   8f
7:      lea     P2OBJ,%a5
8:      movem.l (%sp)+,%d0-%d2
9:      rts
dist:   move.w  4(%a5),%d0
        sub.w   4(%a6),%d0
        bcc.s   1f
        neg.w   %d0
1:      move.w  6(%a5),%d1
        sub.w   6(%a6),%d1
        bcc.s   2f
        neg.w   %d1
2:      lsr.w   #1,%d0
        lsr.w   #1,%d1
        add.w   %d1,%d0
        rts
        .section .text.TX,"ax"
TXD0:   bsr.s   txa
        move.w  4(%a5),%d0
        move.l  (%sp)+,%a5
        rts
TXD1:   bsr.s   txa
        move.w  4(%a5),%d1
        move.l  (%sp)+,%a5
        rts
TXD3:   bsr.s   txa
        move.w  4(%a5),%d3
        move.l  (%sp)+,%a5
        rts
TXD5:   bsr.s   txa
        move.w  4(%a5),%d5
        move.l  (%sp)+,%a5
        rts
TYD0:   bsr.s   txa
        move.w  6(%a5),%d0
        move.l  (%sp)+,%a5
        rts
txa:    move.l  (%sp),-(%sp)            | guarda a5 debajo de la vuelta
        move.l  %a5,4(%sp)
        jmp     TARGET

| ---------------------------------------------------------------- choques (interrupcion)
        .section .text.IRQ2P,"ax"
IRQ2P:  lea     OBJ,%a0
        lea     P2OBJ,%a1
        tst.w   CTX
        beq.s   1f
        exg     %a0,%a1
1:      move.l  %a0,IOBJ
        move.l  #BUL1,IBUL
        move.l  #BMB1,IBMB
        clr.w   IWHO
        tst.w   M2
        beq.s   2f
        move.l  %a1,-(%sp)
        jsr     0x2a16
        move.l  (%sp)+,IOBJ
        move.l  #P2BUL,IBUL
        move.l  #P2BMB,IBMB
        addq.w  #1,IWHO
2:      jmp     0x2a16

        .section .text.IRQH,"ax"
| 100: a dos, si la vuelta anterior no ha acabado solo se apunta; no se pierde el fotograma entero
IRQH:   move.w  #4,0x7800c
        tst.w   M2
        beq.s   1f
        tst.w   WAITF
        beq.s   2f
        clr.w   WAITF
1:      rts
2:      addq.w  #1,MISS
        move.w  #5,0x7800c
        addq.l  #4,%sp
        rte
        .section .text.IRQE,"ax"
| 1a0: final de la interrupcion completa
IRQE:   btst    #7,0x78009
        bne.s   IRQE
        tst.w   M2
        beq.s   1f
        move.w  #5,0x7800c
1:      rts
        .section .text.WAITH,"ax"
| 2332: espera del fotograma
WAITH:  tst.w   M2
        beq.s   1f
        addq.w  #1,WAITF
        tst.w   MISS
        beq.s   1f
        clr.w   MISS
        pea     2f(%pc)                 | llega tarde: hace ahora el trabajo de la interrupcion
        move.w  %sr,-(%sp)
        jmp     0x100
1:      move.w  #5,0x7800c
2:      rts

        .section .text.OWNSET,"ax"
| marca el golpe en el objeto a6 (o a1) y apunta de quien es
OWNSET: movem.l %d0/%a1,-(%sp)
        move.l  %a6,%a1
        bsr.s   OWNA1
        movem.l (%sp)+,%d0/%a1
        rts
OWNST1: move.l  %d0,-(%sp)
        bsr.s   OWNA1
        move.l  (%sp)+,%d0
        rts
OWNA1:  bset    #6,8(%a1)
        bne.s   9f
        move.l  %a1,%d0
        subi.l  #ENE,%d0
        bcs.s   9f
        cmpi.l  #0x800,%d0
        bcc.s   9f
        lsr.w   #5,%d0
        move.l  %a1,-(%sp)
        lea     OWN,%a1
        move.b  IWHO+1,(%a1,%d0.w)
        move.l  (%sp)+,%a1
9:      rts

        .section .text.CHAIN,"ax"
| 53d6: explosion en cadena (a6 -> a5): hereda el autor
CHAIN:  movem.l %d0-%d1/%a0,-(%sp)
        bset    #6,8(%a5)
        bne.s   9f
        lea     OWN,%a0
        move.l  %a6,%d0
        subi.l  #ENE,%d0
        lsr.w   #5,%d0
        move.l  %a5,%d1
        subi.l  #ENE,%d1
        lsr.w   #5,%d1
        move.b  (%a0,%d0.w),(%a0,%d1.w)
9:      movem.l (%sp)+,%d0-%d1/%a0
        rts

        .section .text.BIGH,"ax"
| 5aea: los enemigos grandes comprueban ellos los disparos. a1 = media lista de P1
BIGH:   move.w  8(%a6),-(%sp)           | bit 6 = byte alto: ya venia golpeado?
        move.l  %a1,-(%sp)
        move.l  %a6,%a0
        moveq   #0x20,%d6
        moveq   #0xb,%d0
        jsr     0x1cde
        moveq   #0,%d2
        btst    #6,4(%sp)
        bne.s   0f
        bsr.s   bigown
0:      move.l  (%sp)+,%a1
        addq.l  #2,%sp
        tst.w   M2
        beq.s   9f
        btst    #6,8(%a6)
        bne.s   9f
        adda.w  #P2BUL-BUL1,%a1
        move.l  %a6,%a0
        moveq   #0x20,%d6
        moveq   #0xb,%d0
        jsr     0x1cde
        btst    #0,0x3048f
        bne.s   3f
        lea     P2BMB,%a5
        moveq   #2,%d2
1:      btst    #7,8(%a5)
        beq.s   2f
        jsr     0x2b96                  | gasta d0,d1
        beq.s   2f
        bset    #6,8(%a6)
2:      lea     0x20(%a5),%a5
        dbra    %d2,1b
3:      moveq   #1,%d2
bigown: btst    #6,8(%a6)
        beq.s   9f
        move.l  %a6,%d0
        subi.l  #ENE,%d0
        lsr.w   #5,%d0
        lea     OWN,%a0
        move.b  %d2,(%a0,%d0.w)
9:      rts
| 5ad4: bomba de P1 en enemigo grande
OWNP1:  bset    #6,8(%a6)
        bne.s   9b
        movem.l %d0/%a0,-(%sp)
        moveq   #0,%d2
        bsr.s   bigown
        movem.l (%sp)+,%d0/%a0
        rts

| ---------------------------------------------------------------- puntos
        .section .text.SCWHO,"ax"
| 27e6: elige en a0 el final del acumulado de quien puntua (a6 = objeto)
SCWHO:  move.l  %d0,-(%sp)
        lea     0x30446,%a0
        tst.w   CTX
        bne.s   2f
        move.l  %a6,%d0
        subi.l  #ENE,%d0
        bcs.s   9f
        cmpi.l  #0x800,%d0
        bcc.s   9f
        lsr.w   #5,%d0
        lea     OWN,%a0
        tst.b   (%a0,%d0.w)
        lea     0x30446,%a0
        beq.s   9f
2:      lea     0x30478,%a0
9:      move.l  (%sp)+,%d0
        rts

        .section .text.SCORE2,"ax"
| al empezar la tarea 0: suma los puntos de P2 con la rutina del juego y el bloque cambiado
SCORE2: tst.w   M2
        beq.s   9f
        tst.l   0x30474
        beq.s   9f
        tst.b   0x3040f
        bmi.s   9f
        btst    #0,0x30413
        bne.s   9f
        jsr     0x2406
        bset    #6,0x30413
        jsr     0x5c6
        bclr    #6,0x30413
        jmp     0x2406
9:      rts

        .section .text.TALLY,"ax"
| 4630: fin del recuento de bombas del que manda; el otro cobra las suyas
TALLY:  move.w  #3,0x3c(%a6)
        jsr     OTAL
        beq.s   9f
        move.w  P2OBJ+0x3c,%d7
        beq.s   2f
        subq.w  #1,%d7
        eori.w  #1,CTX                  | solo para el destino de los puntos
1:      move.l  #0x300,%d0
        jsr     TALADD
        dbra    %d7,1b
        eori.w  #1,CTX
2:      move.w  #3,P2OBJ+0x3c
9:      rts
TALADD: jmp     0x27e6

| ---------------------------------------------------------------- objetos
        .section .text.ITMH,"ax"
| 9aae: a0 = bombas de quien coge el objeto
ITMH:   lea     OBJ+0x3c,%a0
        bsr.s   itown
        beq.s   1f
        lea     P2OBJ+0x3c,%a0
1:      rts
itown:  movem.l %d0/%a0,-(%sp)
        move.l  %a6,%d0
        subi.l  #ENE,%d0
        lsr.w   #5,%d0
        lea     OWN,%a0
        tst.b   (%a0,%d0.w)
        movem.l (%sp)+,%d0/%a0
        rts
ITLIFE: bsr.s   itown
        beq.s   1f
        addq.w  #1,0x3045a
        rts
1:      addq.w  #1,LIVES
        rts

| ---------------------------------------------------------------- mando
        .section .text.JOYH,"ax"
| 2436: a1 = mando de quien esta cargado
JOYH:   lea     0x78004,%a1
        tst.w   M2
        beq.s   9f
        move.w  JOYSEL,%d0
        or.w    CTX,%d0
        beq.s   1f
        addq.w  #2,%a1
1:      move.w  (%a1),(%a0)
        addq.l  #4,%sp
9:      rts

| ---------------------------------------------------------------- marcador
        .section .text.HUDQ,"ax"
HUDQ:   tst.w   M2
        beq.s   1f
        move.w  #1,HUDRQ
        addq.l  #4,%sp
        rts
1:      btst    #7,0x3040f
        rts
BOMBQ:  tst.w   M2
        beq.s   1f
        move.w  #1,HUDRQ
        addq.l  #4,%sp
        lea     0x7e000,%a1             | el recuento de bombas cuenta con a0 y a1 asi
1:      lea     0x70004,%a0
        rts

        .section .text.HUD,"ax"
| fila 0: vidas (P1 izquierda, P2 derecha). fila 1: bombas. fila 25: GAME OVER
HUD:    clr.w   HUDRQ
        lea     0x70004,%a0
        lea     0x7e000,%a1
        moveq   #0x2d,%d0
        moveq   #0,%d1
        moveq   #1,%d2
        moveq   #0x1d,%d3
        jsr     0x24b2
        move.w  #5,0x7800c
        lea     0x70004,%a0
        moveq   #0,%d1
        moveq   #0x40,%d3
        move.w  #0x202f,%d2
        move.w  LIVES,%d0
        moveq   #10,%d4
        bsr.s   hrow
        move.w  #0x1d*0x40,%d1
        neg.w   %d3
        move.w  0x3045a,%d0
        bsr.s   hrow
        moveq   #1,%d1
        neg.w   %d3
        move.w  OBJ+0x3c,%d0
        move.l  #0x8bb08bb1,%d2
        bsr.s   hbmb
        move.w  #0x1c*0x40+1,%d1
        neg.w   %d3
        move.w  P2OBJ+0x3c,%d0
        bsr.s   hbmb
        moveq   #0x25,%d1
        move.w  ME+IN,%d0
        bsr.s   hover
        move.w  #0x525,%d1
        move.w  OT+IN,%d0
hover:  lea     TGO,%a2
        moveq   #8,%d5
1:      move.w  #0x2d,%d2
        tst.w   %d0
        bne.s   2f
        move.w  #0x1000,%d2
        move.b  (%a2)+,%d2
2:      move.w  %d1,(%a0)
        move.w  %d2,(%a1)
        add.w   #0x40,%d1
        dbra    %d5,1b
        rts
hrow:   cmp.w   %d4,%d0                 | d0 iconos d2 desde d1 paso d3
        bls.s   1f
        move.w  %d4,%d0
1:      subq.w  #1,%d0
        bcs.s   9f
        move.w  %d1,(%a0)
        move.w  %d2,(%a1)
        add.w   %d3,%d1
        bra.s   1b
9:      rts
hbmb:   cmp.w   #7,%d0
        bls.s   1f
        moveq   #7,%d0
1:      subq.w  #1,%d0
        bcs.s   9b
        swap    %d2
        move.w  %d1,(%a0)
        move.w  %d2,(%a1)
        add.w   #0x40,%d1
        swap    %d2
        move.w  %d1,(%a0)
        move.w  %d2,(%a1)
        sub.w   #0x40,%d1
        add.w   %d3,%d1
        add.w   %d3,%d1
        bra.s   1b
TGO:    .byte   16,10,22,14,0x2d,24,31,14,27,0

| ---------------------------------------------------------------- una vez por vuelta
        .section .text.FRAME,"ax"
FRAME:  jsr     0x99bc
        move.w  OBJ+0x3c,%d0            | bombas y arma que miran los enemigos
        move.w  OBJ+0x3e,%d1
        tst.w   M2
        beq.s   3f
        tst.w   OT+IN
        beq.s   3f
        tst.w   ME+IN
        beq.s   1f
        cmp.w   P2OBJ+0x3c,%d0
        bls.s   2f
1:      move.w  P2OBJ+0x3c,%d0
2:      tst.w   ME+IN
        beq.s   4f
        cmp.w   P2OBJ+0x3e,%d1
        bls.s   3f
4:      move.w  P2OBJ+0x3e,%d1
3:      move.w  %d0,BMBSH
        move.w  %d1,PWRSH
        cmpi.w  #5,0x30410
        bne.s   9f
        move.b  0x3040f,%d0
        andi.b  #0xc1,%d0
        bne.s   9f
        btst    #0,0x30413
        bne.s   9f
        tst.w   HUDRQ
        beq.s   5f
        tst.w   M2
        beq.s   5f
        jsr     HUD
5:      tst.w   0x302f8
        beq.s   9f
        jsr     SCRQ
        bne.s   9f
        moveq   #0,%d7
        tst.w   ME+IN
        bne.s   6f
        btst    #5,0x78009
        bne.s   7f
6:      tst.w   OT+IN
        bne.s   9f
        btst    #6,0x78009
        beq.s   9f
        moveq   #1,%d7
7:      jmp     JOIN
9:      rts

        .section .text.JOIN,"ax"
| entra el jugador d7 (0/1) con un credito
JOIN:   move.w  %d7,-(%sp)
        tst.w   M2
        bne.s   1f
        tst.w   ME+IN
        beq     9f
        btst    #5,OBJ+8
        bne     9f
        jsr     INITP2
        move.w  #1,M2
        move.w  OBJ+0x22,CAMP
        bra.s   2f
1:      tst.w   %d7                     | el que sigue tiene que estar vivo
        beq.s   3f
        btst    #5,OBJ+8
        bra.s   4f
3:      btst    #5,P2OBJ+8
4:      bne     9f
2:      tst.w   %d7
        beq.s   5f
        jsr     SWAP
5:      move.w  #1,ME+IN
        ori.b   #3,0x30035
        move.w  0x3042a,LIVES
        jsr     RESPAWN
        move.w  (%sp),%d7
        beq.s   6f
        jsr     SWAP
        bra.s   7f
6:      ori.b   #3,0x30055              | tarea 3 guardada de P1
        move.w  #0xf,0x30056
7:      move.w  %d7,%d0
        jsr     NEWSC
        lea     0x302f8,%a0
        subq.w  #1,(%a0)
        move.w  (%a0),%d0
        andi.w  #0xf,%d0
        cmpi.w  #9,%d0
        bls.s   8f
        subq.w  #6,(%a0)
8:      moveq   #1,%d0
        jsr     0x299a
9:      move.w  (%sp)+,%d7
        rts

        .section .text.NEWSC,"ax"
| puntos a 0, rotulo y marcador del jugador d0
NEWSC:  tst.w   %d0
        beq.s   1f
        jsr     0x2406
        moveq   #1,%d0
        bsr.s   1f
        jsr     0x2406
        moveq   #5,%d0
        jsr     0x26f2
        moveq   #0xa,%d0
        jmp     0x26f2
1:      move.w  %d0,-(%sp)
        moveq   #0,%d1
        lea     0x30420,%a0
        move.l  %d1,(%a0)
        move.l  %d1,4(%a0)
        move.l  %d1,0x30442
        move.l  0x3041c,0x30418
        moveq   #0x26,%d0
        tst.w   (%sp)+
        beq.s   2f
        move.w  #0x526,%d0
2:      jsr     0x291e
        jmp     0xb42

| ---------------------------------------------------------------- empezar, continuar, record
        .section .text.T0H,"ax"
| 1240: el juego borra el estado (portada y pantalla de START)
T0H:    clr.w   M2
        clr.w   JOYSEL
        clr.w   NEP
        move.w  #1,ME+IN
        clr.w   OT+IN
        clr.l   ME+INV
        lea     0x30412,%a0
        rts

        .section .text.STARTH,"ax"
| 13fe: d1 = 10 (uno) u 80 (dos)
STARTH: clr.w   0x3045a
        cmpi.w  #0x80,%d1
        bne.s   1f
        move.w  0x3045c,0x3045a
        move.w  #1,M2
        move.w  #1,OT+IN
        moveq   #0x10,%d1
1:      move.w  %d1,0x30412
        rts

        .section .text.CONTQ,"ax"
| 9ef6: START1 o START2 en la cuenta de continuar. Z=1 si ninguno
CONTQ:  moveq   #1,%d1
        move.w  %d1,ME+IN
        clr.w   OT+IN
        btst    #5,0x78009
        bne.s   1f
        btst    #6,0x78009
        beq.s   1f
        clr.w   ME+IN
        move.w  %d1,OT+IN
        move.w  %d1,M2
1:      rts
        .section .text.CONTL,"ax"
| 9f52: vidas al continuar
CONTL:  clr.w   0x3045a
        move.w  0x3042a,LIVES
        tst.w   M2
        beq.s   1f
        moveq   #1,%d0
        jsr     NEWSC
        tst.w   ME+IN
        bne.s   1f
        clr.w   LIVES
        move.w  0x3042a,0x3045a
1:      rts

        .section .text.NEH,"ax"
| 9b0: acaba la firma del record; si jugaban dos, la repite P2
NEH:    clr.l   0x30034
        tst.w   M2
        beq.s   9f
        eori.w  #1,NEP
        move.w  NEP,JOYSEL
        move.l  0x30420,%d0
        move.l  0x30452,0x30420
        move.l  %d0,0x30452
        tst.w   NEP
        bne.s   8f
9:      bset    #0,0x3040f
8:      rts
        .section .text.NETXT,"ax"
| 6a4: rotulo de la firma, y de quien es el turno si jugaban dos
NETXT:  jsr     0x26f2
        tst.w   M2
        beq.s   9f
        lea     TPL,%a0
        jsr     0x2702
        move.w  #0x4a2,0x70004
        moveq   #1,%d0
        add.w   NEP,%d0
        ori.w   #0x1800,%d0
        move.w  %d0,0x7e000
9:      rts
TPL:    .word   0x1800,0x2e2
        .long   0x3786
