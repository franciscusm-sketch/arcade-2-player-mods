| Rastan (Taito 1987) - 2 jugadores simultaneos.  GNU as, 68000.
| A5 = $10C000. Todas las variables son desplazamientos sobre A5.
| ---- variables originales
 .equ INP,0x16
 .equ CRED,0x12
 .equ INVD,0x40
 .equ FRM,0x200
 .equ PX_,0x10be
 .equ PY_,0x10c0
 .equ PST,0x10e8
| ---- variables nuevas (190-1FF no las toca el original)
 .equ MODE,0x190      | 1 = partida con el J2 metido alguna vez
 .equ C2F,0x192       | contexto cargado: 0 J1, 1 J2
 .equ ST,0x194        | estado: 0 fuera, 1 vivo, 2 espera reaparecer
 .equ RSP,0x198       | cuenta para reaparecer
 .equ INV,0x19c       | inmunidad
 .equ TWO,0x1a0       | los dos vivos en este fotograma
 .equ NEW,0x1a2       | hay que darle puntos a 0 y vidas
 .equ HSQ,0x1a6       | faltan por firmar el record
 .equ PLAYED,0x1a8
 .equ LASTH,0x1aa     | ultimo que golpeo a un enemigo grande
 .equ LITE,0x1ac      | x,y,estado cargados son los del objetivo
 .equ BTGT,0x1ae
 .equ PX,0x1b0        | x,y,estado de cada uno (6 bytes)
 .equ OX,0x1bc        | x,y antes de moverse (4 bytes)
 .equ LAG,0x1c4
 .equ EDGE,0x1c8
 .equ LIV,0x1cc       | vidas que se pintan
 .equ FL2,0x1d0       | destello de golpe del J2
 .equ SCX,0x1d2       | lo que se pide a la camara
 .equ SCY,0x1d4
 .equ SVW,0x1d6       | guarda temporal (10 bytes)
 .equ LASTV,0x1e2     | ultimo tiron vertical: 1 abajo, 2 arriba
 .equ SB,0x1420       | sprites de cada jugador (152 bytes)
 .equ SBL,152
 .equ TAG,0x1550
 .equ KILL,0x1570
 .equ B1,0x3e00
 .equ B2,0x1a00
| ---- limites de pantalla a dos
 .equ XMIN,0x20
 .equ XMAX,0x130
 .equ CXR,0xa0
 .equ CXL,0x50
 .equ CYU,0x40
 .equ CYD,0x70
 .equ KEEPR,0x120
 .equ KEEPT,0x20
 .equ KEEPB,0xb8

 .text
 .globl _start
_start:
| ===================================================== versiones rapidas del original
| esconder sprites: d2 = cuantos, d0 = $180, a1 avanza 8 por sprite
hidex:
 cmpi.w #4,%d2
 blt.s 2f
1: move.w %d0,2(%a1)
 move.w %d0,10(%a1)
 move.w %d0,18(%a1)
 move.w %d0,26(%a1)
 lea 32(%a1),%a1
 subq.w #4,%d2
 cmpi.w #4,%d2
 bge.s 1b
2: tst.w %d2
 beq.s 4f
3: move.w %d0,2(%a1)
 addq.l #8,%a1
 subq.w #1,%d2
 bne.s 3b
4: rts
| siguiente objeto vivo en los tres barridos de golpes ($449B4)
nx1: moveq #0x1d,%d1
 bsr.s nxt
 beq.s 1f
 jmp 0x449e8
1: jmp 0x44a70
nx2: moveq #0x1d,%d1
 bsr.s nxt
 beq.s 1f
 jmp 0x44a94
1: jmp 0x44b2c
nx3: moveq #0x12,%d1
 bsr.s nxt
 beq.s 1f
 jmp 0x44b38
1: rts
nxt: move.w 0x214(%a5),%d0
1: lea 64(%a4),%a4
 addq.w #1,%d0
 cmp.w %d1,%d0
 beq.s 2f
 tst.b (%a4)
 beq.s 1b
 move.w %d0,0x214(%a5)
 moveq #1,%d0
 rts
2: move.w %d0,0x214(%a5)
 moveq #0,%d0
 rts
| montar los sprites de un objeto ($3C960 normal, $3C9A6 mirando al otro lado) sin subrutinas
| a0 datos, a1 sprites, a4 objeto, d2 cuantos
sprA:
 movem.l %d4-%d6/%a2-%a3,-(%sp)
 movea.w 0x16(%a4),%a2
 movea.w 0x1e(%a4),%a3
 move.w 0x1a(%a4),%d4
 btst #6,0x27(%a4)
 sne %d6
 clr.w %d0
1: move.b (%a0)+,%d0
 cmpi.b #0xff,%d0
 beq sprH
 move.b %d0,%d3
 andi.b #0xf0,%d3
 cmpi.b #0x80,%d3
 bne.s 2f
 ori.w #0x4000,%d0
2: tst.b %d6
 beq.s 3f
 move.b 0x27(%a4),%d0
3: move.w %d0,(%a1)+
 move.b (%a0)+,%d1
 ext.w %d1
 add.w %d4,%d1
 cmpi.b #0x70,%d3
 bne.s 4f
 add.w 0x18(%a4),%d1
4: move.w %d1,(%a1)+
 clr.w %d0
 move.b (%a0)+,%d0
 cmpi.b #0x40,%d3
 bne.s 5f
 neg.w %d0
5: add.w %a3,%d0
 move.w %d0,(%a1)+
 move.b (%a0)+,%d7
 ext.w %d7
 add.w %a2,%d7
 move.w %d7,(%a1)+
 clr.w %d0
 subq.w #1,%d2
 bne.s 1b
 movem.l (%sp)+,%d4-%d6/%a2-%a3
 rts
sprB:
 movem.l %d4-%d6/%a2-%a3,-(%sp)
 movea.w 0x16(%a4),%a2
 suba.w 0x10.w,%a2
 movea.w 0x1e(%a4),%a3
 move.w 0x1a(%a4),%d4
 btst #6,0x27(%a4)
 sne %d6
 clr.w %d0
1: move.b (%a0)+,%d0
 cmpi.b #0xff,%d0
 beq.s sprH
 move.b %d0,%d3
 andi.b #0xf0,%d3
 ori.w #0x4000,%d0
 tst.b %d6
 beq.s 3f
 move.b 0x27(%a4),%d0
3: move.w %d0,(%a1)+
 move.b (%a0)+,%d1
 ext.w %d1
 add.w %d4,%d1
 move.w %d1,(%a1)+
 clr.w %d0
 move.b (%a0)+,%d0
 cmpi.b #0x40,%d3
 bne.s 5f
 neg.w %d0
5: add.w %a3,%d0
 move.w %d0,(%a1)+
 move.b (%a0)+,%d7
 ext.w %d7
 neg.w %d7
 add.w %a2,%d7
 move.w %d7,(%a1)+
 clr.w %d0
 subq.w #1,%d2
 bne.s 1b
 movem.l (%sp)+,%d4-%d6/%a2-%a3
 rts
sprH:                | el resto, escondidos
 move.w #0x180,%d0
 bsr hidex
 movem.l (%sp)+,%d4-%d6/%a2-%a3
 rts
| ===================================================== contexto
| setctx: d0 = 0/1. Conserva todos los registros
setctx:
 cmp.w C2F(%a5),%d0
 bne.s 1f
 rts
1: movem.l %d0-%d7/%a0-%a4/%a6,-(%sp)
 bsr unlite
 lea B1(%a5),%a1
 tst.w C2F(%a5)
 beq.s 2f
 lea B2(%a5),%a1
2: bsr ctxsave
 movem.l (%sp),%d0
 move.w %d0,C2F(%a5)
 lea B1(%a5),%a1
 tst.w %d0
 beq.s 3f
 lea B2(%a5),%a1
3: bsr ctxload
 movem.l (%sp)+,%d0-%d7/%a0-%a4/%a6
 rts
 .include "ctx.inc"

unlite:
 tst.w LITE(%a5)
 beq.s 1f
 clr.w LITE(%a5)
 lea PX(%a5),%a0
 tst.w C2F(%a5)
 beq.s 2f
 addq.l #6,%a0
2: move.w (%a0)+,PX_(%a5)
 move.w (%a0)+,PY_(%a5)
 move.w (%a0),PST(%a5)
1: rts

| savepx: guarda x,y,estado del contexto cargado
savepx:
 lea PX(%a5),%a0
 tst.w C2F(%a5)
 beq.s 1f
 addq.l #6,%a0
1: move.w PX_(%a5),(%a0)+
 move.w PY_(%a5),(%a0)+
 move.w PST(%a5),(%a0)
 rts

| ===================================================== fotograma de juego
h_frame:
 tst.w 0x34(%a5)
 beq.s fr_orig
 tst.w MODE(%a5)
 bne.s fr_two
| un jugador: solo se mira si entra el J2
 tst.w CRED(%a5)
 beq.s fr_orig
 btst #4,0x390007
 bne.s fr_orig
 cmpi.w #8,PST(%a5)
 beq.s fr_orig
 move.w #1,MODE(%a5)
 clr.w C2F(%a5)
 clr.w TWO(%a5)
 clr.w LITE(%a5)
 clr.w HSQ(%a5)
 clr.l INV(%a5)
 clr.l LAG(%a5)
 clr.w EDGE(%a5)
 clr.w NEW(%a5)
 move.w #1,PLAYED(%a5)
 move.w #1,ST(%a5)
 clr.w ST+2(%a5)
 bsr savepx
 bra.s fr_two
fr_orig:
 jmp 0x5100a
fr_two:
 addq.l #4,%sp
 bsr mgr
 cmpi.w #1,0x13e2(%a5)
 beq fr_enem
 clr.w TWO(%a5)
 cmpi.w #1,ST(%a5)
 bne.s fr_only2
 cmpi.w #1,ST+2(%a5)
 bne.s fr_only1
| --- los dos
 move.w #1,TWO(%a5)
 move.l PX(%a5),OX(%a5)
 move.l PX+6(%a5),OX+4(%a5)
 bsr turno            | el orden cambia cada 8 vueltas: dos cambios de contexto por vuelta
 bsr setctx
 bsr pass
 bsr turno
 eori.w #1,%d0
 bsr setctx
 bsr pass
 bsr camera
 jsr 0x59de8
 jsr 0x5a29c
 jsr 0x596f4
 jsr 0x51156
 jsr 0x5122a
 bsr savepx
 bsr regroup
 bra.s fr_enem
fr_only1:
 moveq #0,%d0
 bra.s fr_one
fr_only2:
 moveq #1,%d0
fr_one:
 bsr setctx
 bsr pass
| --- enemigos, objetos y golpes
fr_enem:
 bsr bosstgt
 jsr 0x40b66
 jsr 0x420e6
 bsr unlite
 jsr 0x443e0
 bsr turno
 eori.w #1,%d0
 bsr colis
 bsr turno
 bsr colis
 tst.w TWO(%a5)
 beq.s 1f
 bsr gtgt
1: jsr 0x450d8
 jsr 0x49fa6
 bra unlite

turno:
 move.w FRM(%a5),%d0
 lsr.w #3,%d0
 andi.w #1,%d0
 rts

colis:
 move.w %d0,%d1
 add.w %d1,%d1
 lea ST(%a5),%a0
 cmpi.w #1,(%a0,%d1.w)
 bne.s 1f
 bsr setctx
 jmp 0x449b4
1: rts

| pasada completa del jugador cargado
pass:
 moveq #0,%d0
 move.b 0x390001,%d0
 move.w C2F(%a5),%d1
 beq.s 1f
 move.b 0x390003,%d0
1: move.w %d0,INP(%a5)
 move.w INVD(%a5),-(%sp)
 add.w %d1,%d1
 lea INV(%a5),%a0
 tst.w (%a0,%d1.w)
 beq.s 2f
 move.w #1,INVD(%a5)
2: jsr 0x5100a
 move.w (%sp)+,INVD(%a5)
 jsr 0x5988c
 bsr savepx
| copia de sus sprites
 lea 0x11b2(%a5),%a0
 lea SB(%a5),%a1
 move.w C2F(%a5),%d0
 beq.s 3f
 lea SBL(%a1),%a1
3: movem.l (%a0)+,%d1-%d7/%a2-%a4
 movem.l %d1-%d7/%a2-%a4,(%a1)
 movem.l (%a0)+,%d1-%d7/%a2-%a4
 movem.l %d1-%d7/%a2-%a4,40(%a1)
 movem.l (%a0)+,%d1-%d7/%a2-%a4
 movem.l %d1-%d7/%a2-%a4,80(%a1)
 lea 0x170(%a5),%a0
 movem.l (%a0)+,%d1-%d7/%a2
 movem.l %d1-%d7/%a2,120(%a1)
 add.w %d0,%d0
 lea LIV(%a5),%a0
 move.w 0x102(%a5),(%a0,%d0.w)
 rts

| fin de la parte propia del jugador (dentro de $5100A)
h_tail:
 tst.w TWO(%a5)
 bne.s 1f
 jmp 0x55650
1: addq.w #1,0x1308(%a5)
 addq.l #4,%sp
 rts

| ===================================================== movimiento a dos
| tras comprobar choques: a dos se mueve al jugador y la camara va despues
h_up:
 tst.w TWO(%a5)
 bne.s 1f
 move.w PY_(%a5),%d1
 cmpi.w #0x40,%d1
 rts
1: addq.l #4,%sp
 cmpi.w #-0x40,PY_(%a5)
 ble.s 2f
 sub.w %d6,PY_(%a5)
2: rts
h_dn:
 tst.w TWO(%a5)
 bne.s 1f
 move.w PY_(%a5),%d1
 cmpi.w #0x70,%d1
 rts
1: addq.l #4,%sp
 cmpi.w #0x138,PY_(%a5)
 bge.s 2f
 add.w %d6,PY_(%a5)
2: rts
h_rt:
 tst.w TWO(%a5)
 bne.s 1f
 move.w PX_(%a5),%d1
 cmpi.w #0xa0,%d1
 rts
1: addq.l #4,%sp      | el tope de pantalla se pone despues de mover la camara
 add.w %d6,PX_(%a5)
 rts
h_lf:
 tst.w TWO(%a5)
 bne.s 1f
 move.w PX_(%a5),%d1
 cmpi.w #0x50,%d1
 rts
1: addq.l #4,%sp
 sub.w %d6,PX_(%a5)
 rts

| ===================================================== camara a dos
| d0/d1 = x,y propio; d2/d3 = x,y del otro; d4/d5 = lo que se ha movido
camera:
 clr.l SCX(%a5)
 lea PX(%a5),%a0
 lea PX+6(%a5),%a1
 lea OX(%a5),%a2
 bsr camw
 lea PX+6(%a5),%a0
 lea PX(%a5),%a1
 lea OX+4(%a5),%a2
 bsr camw
 moveq #0,%d0
 moveq #0,%d1
 move.w SCX(%a5),%d2
 beq.s 3f
 bmi.s 1f
 bset #3,%d0
 bra.s 2f
1: bset #2,%d0
 neg.w %d2
2: cmpi.w #4,%d2
 ble.s 21f
 moveq #4,%d2
21: move.w %d2,0x10d8(%a5)
3: move.w SCY(%a5),%d2
 beq.s 6f
 bmi.s 4f
 bset #1,%d0
 bra.s 5f
4: bset #0,%d0
 neg.w %d2
5: cmpi.w #4,%d2
 ble.s 51f
 moveq #4,%d2
51: move.w %d2,0x10da(%a5)
6: move.w %d0,0x10d0(%a5)
 tst.w %d0
 bne.s 7f
 move.w #0xff,0x1330(%a5)
 moveq #0,%d2
 moveq #0,%d3
 bra 11f
7: jsr 0x55650
 jsr 0x55ad6
 move.w 0x10d0(%a5),%d0
 moveq #0,%d2
 moveq #0,%d3
 btst #3,%d0
 beq.s 8f
 btst #6,%d0
 bne.s 8f
 sub.w 0x10d8(%a5),%d2
8: btst #2,%d0
 beq.s 9f
 btst #7,%d0
 bne.s 9f
 add.w 0x10d8(%a5),%d2
9: btst #1,%d0
 beq.s 10f
 btst #4,%d0
 bne.s 10f
 sub.w 0x10da(%a5),%d3
10: btst #0,%d0
 beq.s 11f
 btst #5,%d0
 bne 11f
 add.w 0x10da(%a5),%d3
11: lea PX(%a5),%a0
 bsr.s cammv
 lea PX+6(%a5),%a0
 bsr.s cammv
| y a las copias: el cargado y el guardado
 lea PX(%a5),%a0
 lea PX+6(%a5),%a2
 lea B2(%a5),%a1
 tst.w C2F(%a5)
 beq.s 12f
 exg %a0,%a2
 lea B1(%a5),%a1
12: move.l (%a0),PX_(%a5)
 move.w (%a2)+,CO_PX(%a1)
 move.w (%a2),CO_PY(%a1)
 clr.w 0x10d0(%a5)
 rts

cammv: add.w %d3,2(%a0)
 move.w (%a0),%d0
 add.w %d2,%d0
 cmpi.w #XMAX,%d0
 ble.s 1f
 move.w #XMAX,%d0
1: cmpi.w #XMIN,%d0
 bge.s 2f
 move.w #XMIN,%d0
2: move.w %d0,(%a0)
 rts

| lo que pide un jugador: a0 el, a1 el otro, a2 posicion anterior
camw:
 cmpi.w #8,4(%a0)
 beq camr
 movem.w (%a0),%d0-%d1
 movem.w (%a1),%d2-%d3
 move.w %d0,%d4
 sub.w (%a2),%d4
 move.w %d1,%d5
 sub.w 2(%a2),%d5
 moveq #0,%d7
 cmpi.w #8,4(%a1)
 bne.s 1f
 moveq #1,%d7        | el otro se muere: no frena
1:
| horizontal
 tst.w %d4
 beq camv
 bmi.s cl
 move.w %d0,%d6
 subi.w #CXR,%d6
 ble camv
 cmpi.w #8,%d6
 ble.s 2f
 addq.w #1,%d4
 cmpi.w #0x30,%d6
 ble.s 2f
 addq.w #1,%d4
2: cmp.w %d6,%d4
 ble.s 3f
 move.w %d6,%d4
3: tst.w %d7
 bne.s 5f
 move.w %d2,%d6
 subi.w #XMIN,%d6
 bpl.s 4f
 moveq #0,%d6
4: cmp.w %d6,%d4
 ble.s 5f
 move.w %d6,%d4
5: tst.w SCX(%a5)
 bmi.s 7f
 cmp.w SCX(%a5),%d4
 ble camv
 move.w %d4,SCX(%a5)
 bra camv
7: tst.w %d4
 beq camv
 clr.w SCX(%a5)
 bra camv
cl: neg.w %d4
 moveq #CXL,%d6
 sub.w %d0,%d6
 ble camv
 cmpi.w #8,%d6
 ble.s 2f
 addq.w #1,%d4
2: cmp.w %d6,%d4
 ble.s 3f
 move.w %d6,%d4
3: tst.w %d7
 bne.s 5f
 move.w #KEEPR,%d6
 sub.w %d2,%d6
 bpl.s 4f
 moveq #0,%d6
4: cmp.w %d6,%d4
 ble.s 5f
 move.w %d6,%d4
5: neg.w %d4
 tst.w SCX(%a5)
 bgt.s 7f
 cmp.w SCX(%a5),%d4
 bge.s camv
 move.w %d4,SCX(%a5)
 bra.s camv
7: tst.w %d4
 beq.s camv
 clr.w SCX(%a5)
| vertical
camv:
 tst.w %d5
 beq camr
 bmi.s cu
 move.w %d1,%d6
 subi.w #CYD,%d6
 ble camr
 cmpi.w #8,%d6
 ble.s 2f
 addq.w #1,%d5
2: cmp.w %d6,%d5
 ble.s 3f
 move.w %d6,%d5
3: tst.w %d7
 bne.s 5f
 cmpi.w #0xc4,%d1    | se va por abajo: manda el que cae
 bge.s 5f
 move.w %d3,%d6
 subi.w #KEEPT,%d6
 bpl.s 4f
 moveq #0,%d6
4: cmp.w %d6,%d5
 ble.s 5f
 move.w %d6,%d5
5: tst.w SCY(%a5)
 bmi.s 7f
 cmp.w SCY(%a5),%d5
 ble.s camr
 move.w %d5,SCY(%a5)
 rts
7: tst.w %d5
 beq.s camr
 clr.w SCY(%a5)
camr: rts
cu: neg.w %d5
 moveq #CYU,%d6
 sub.w %d1,%d6
 ble.s camr
 cmpi.w #8,%d6
 ble.s 2f
 addq.w #1,%d5
2: cmp.w %d6,%d5
 ble.s 3f
 move.w %d6,%d5
3: tst.w %d7
 bne.s 5f
 cmpi.w #0x1c,%d1    | se va por arriba: manda el que sube
 ble.s 5f
 move.w #KEEPB,%d6
 sub.w %d3,%d6
 bpl.s 4f
 moveq #0,%d6
4: cmp.w %d6,%d5
 ble.s 5f
 move.w %d6,%d5
5: neg.w %d5
 tst.w SCY(%a5)
 bgt.s 7f
 cmp.w SCY(%a5),%d5
 bge.s camr
 move.w %d5,SCY(%a5)
 rts
7: tst.w %d5
 beq.s camr
 clr.w SCY(%a5)
 rts

| ===================================================== rezagados
grounded:            | a0 -> PX del que sirve de referencia. Z = pisa suelo
 move.w 4(%a0),%d1
 beq.s 1f
 cmpi.w #1,%d1
 beq.s 1f
 cmpi.w #4,%d1        | o trepa por una cuerda: el otro aparece trepando
 beq.s 1f
 cmpi.w #5,%d1
1: rts

regroup:
 lea PX(%a5),%a0
 lea PX+6(%a5),%a1
 cmpi.w #7,4(%a0)
 bcc rgr
 cmpi.w #7,4(%a1)
 bcc rgr
 moveq #0,%d7
 bsr.s rgone
 exg %a0,%a1
 moveq #1,%d7
 bsr.s rgone
| uno empuja contra el borde derecho y el otro no le deja
 lea PX(%a5),%a0
 lea PX+6(%a5),%a1
 move.b 0x390001,%d2
 moveq #1,%d7
 bsr.s rgedge
 beq.s 1f
 exg %a0,%a1
 move.b 0x390003,%d2
 moveq #0,%d7
 bsr.s rgedge
 beq.s 1f
 clr.w EDGE(%a5)
 rts
1: addq.w #1,EDGE(%a5)
 cmpi.w #40,EDGE(%a5)
 bcs rgr
 bsr grounded
 bne rgr
 clr.w EDGE(%a5)
 bra telep         | a0 = al que se va, d7 = el que viaja
rgedge:
 btst #3,%d2
 bne.s 2f
 cmpi.w #XMAX-6,(%a0)
 blt.s 2f
 cmpi.w #0x60,(%a1)
 bgt.s 2f
 tst.w 0x10a8(%a5)
 beq.s 1f
 cmpi.w #0xa0,0x10b8(%a5)
 bge.s 2f
1: moveq #0,%d0
 rts
2: moveq #1,%d0
rgr: rts
rgone:               | a0 = el examinado (d7), a1 = el otro
 move.w %d7,%d6
 add.w %d6,%d6
 lea LAG(%a5),%a2
 adda.w %d6,%a2
 cmpi.w #0,(%a0)
 ble.s 1f
 cmpi.w #0x138,(%a0)
 bgt.s 1f
 cmpi.w #0,2(%a0)
 ble.s 1f
 cmpi.w #0xf0,2(%a0)
 bgt.s 1f
 clr.w (%a2)
 rts
1: addq.w #1,(%a2)
 cmpi.w #45,(%a2)
 bcs.s rgr
 exg %a0,%a1
 bsr grounded
 beq.s 2f
 exg %a0,%a1
 rts
2: cmpi.w #0x10,2(%a0)
 blt.s 3f
 cmpi.w #0xe0,2(%a0)
 bgt.s 3f
 clr.w (%a2)
 movem.l %a0-%a1,-(%sp)
 bsr telep
 movem.l (%sp)+,%a0-%a1
3: exg %a0,%a1
 rts

| telep: el jugador d7 aparece donde a0 (PX del otro)
telep:
 move.w %d7,%d0
 move.w 4(%a0),-(%sp)
 move.l (%a0),-(%sp)
 bsr setctx
 bsr.s calm
 bsr.s place
 bsr savepx
 move.w %d7,%d0
 add.w %d0,%d0
 lea INV(%a5),%a0
 move.w #120,(%a0,%d0.w)
 rts
place:               | posicion y estado del companero (en la pila: x,y,estado)
 move.l (%sp)+,%a0
 move.l (%sp)+,PX_(%a5)
 cmpi.w #4,(%sp)+
 bne.s 1f
 move.w #4,PST(%a5)
 move.w #0x10,0x1112(%a5)
1: jmp (%a0)
calm:                | corta lo que estuviera haciendo; queda cayendo
 move.w #3,PST(%a5)
 clr.w 0x10ea(%a5)
 clr.w 0x10ce(%a5)
 clr.w 0x110e(%a5)
 clr.l 0x1262(%a5)
 clr.l 0x1266(%a5)
 clr.l 0x126a(%a5)
 clr.l 0x126e(%a5)
 clr.w 0x1278(%a5)
 clr.w 0x242(%a5)
 clr.w 0x1112(%a5)
 clr.w 0x12f4(%a5)
 clr.w 0x138c(%a5)
 move.w #0xff,%d0
 move.w %d0,0x12f0(%a5)
 move.w %d0,0x130e(%a5)
 move.w %d0,0x1108(%a5)
 move.w %d0,0x1120(%a5)
 move.w %d0,0x11b0(%a5)
 move.w %d0,0x13bc(%a5)
 move.w %d0,0x1312(%a5)
 move.w %d0,0x1320(%a5)
 move.w %d0,0x13b2(%a5)
 move.w %d0,0x13b4(%a5)
 move.w %d0,0x13c6(%a5)
 move.w %d0,0x1376(%a5)
 move.w #3,0x1110(%a5)
 move.l #0x5b5ec,0x1332(%a5)
 clr.w 0x1336(%a5)
 rts

| ===================================================== entrar y reaparecer
mgr:
 moveq #0,%d7
 bsr.s mgr1
 moveq #1,%d7
mgr1:
 move.w %d7,%d6
 add.w %d6,%d6
 lea INV(%a5),%a0
 tst.w (%a0,%d6.w)
 beq.s 1f
 subq.w #1,(%a0,%d6.w)
1: lea ST(%a5),%a0
 move.w (%a0,%d6.w),%d0
 beq.s mgjoin
 subq.w #1,%d0
 beq rgr
| espera
 lea RSP(%a5),%a1
 tst.w (%a1,%d6.w)
 beq.s 2f
 subq.w #1,(%a1,%d6.w)
 rts
2: move.w %d6,%d5
 eori.w #2,%d5
 cmpi.w #1,(%a0,%d5.w)
 bne rgr
 lea PX(%a5),%a0
 mulu #3,%d5
 adda.w %d5,%a0
 bsr grounded
 bne rgr
 cmpi.w #0x10,2(%a0)
 blt rgr
 cmpi.w #0xe0,2(%a0)
 bgt rgr
 bra spawn
mgjoin:
 tst.w CRED(%a5)
 beq rgr
 move.b 0x390007,%d0
 move.w %d7,%d1
 addq.w #3,%d1
 btst %d1,%d0
 bne rgr
 moveq #1,%d0
 move.w CRED(%a5),%d1
 move.w #0,%ccr
 sbcd %d0,%d1
 move.w %d1,CRED(%a5)
 cmpi.w #9,%d1
 bcc.s 3f
 jsr 0x3ae28
3: lea ST(%a5),%a0
 move.w #2,(%a0,%d6.w)
 lea RSP(%a5),%a0
 move.w #8,(%a0,%d6.w)
 lea NEW(%a5),%a0
 move.w #1,(%a0,%d6.w)
 move.w %d7,%d0
 addq.w #1,%d0
 or.w %d0,PLAYED(%a5)
 moveq #5,%d0
 jmp 0x3a0ec

| spawn: jugador d7 junto al otro (a0 = PX del otro)
spawn:
 move.w 4(%a0),-(%sp)
 move.l (%a0),-(%sp)
 move.w %d7,%d0
 bsr setctx
 bsr newblk
 bsr quiet
 jsr 0x5049a
 bsr calm
 bsr place
 move.w 0x100(%a5),%d0
 subq.w #1,%d0
 move.w %d0,0x102(%a5)
 bsr savepx
 move.w %d7,%d0
 add.w %d0,%d0
 lea INV(%a5),%a0
 move.w #180,(%a0,%d0.w)
 lea LAG(%a5),%a0
 clr.w (%a0,%d0.w)
 lea ST(%a5),%a0
 move.w #1,(%a0,%d0.w)
 rts

| quiet: estado inicial del jugador ($5053A) sin musica ni tocar lo comun
quiet:
 move.w 0x34(%a5),-(%sp)
 move.w 0x12ee(%a5),-(%sp)
 move.w 0x13ba(%a5),-(%sp)
 move.w 0x1414(%a5),-(%sp)
 move.l 0x12e8(%a5),-(%sp)
 move.w 0x10b4(%a5),-(%sp)
 move.w 0x10b6(%a5),-(%sp)
 move.w 0x10b2(%a5),-(%sp)
 move.w 0x10f2(%a5),-(%sp)
 clr.w 0x34(%a5)
 jsr 0x5053a
 move.w (%sp)+,0x10f2(%a5)
 move.w (%sp)+,0x10b2(%a5)
 move.w (%sp)+,0x10b6(%a5)
 move.w (%sp)+,0x10b4(%a5)
 move.l (%sp)+,0x12e8(%a5)
 move.w (%sp)+,0x1414(%a5)
 move.w (%sp)+,0x13ba(%a5)
 move.w (%sp)+,0x12ee(%a5)
 move.w (%sp)+,0x34(%a5)
 rts

| wipe: al repetir tramo el original borra la RAM; aqui, la del jugador cargado
wipe:
 tst.w 0x46(%a5)
 bne.s 3f
 lea t_wipe(%pc),%a0
1: move.w (%a0)+,%d0
 beq.s 3f
 lea (%a5,%d0.w),%a1
 move.w (%a0)+,%d0
2: clr.w (%a1)+
 subq.w #1,%d0
 bne.s 2b
 bra.s 1b
3: rts
t_wipe:
 .word 0x242,6,0x10ce,1,0x1108,21,0x11ac,7,0x1244,4,0x1254,2,0x1262,12,0x1296,41,0x12f0,30,0x1332,16,0x1364,10
 .word 0x1384,1,0x1388,5,0x13b2,3,0x13bc,8,0x13ce,1,0x13d2,2,0x140c,4,0x1418,2,0

| newblk: si es nuevo, vidas del DIP y puntos a 0
newblk:
 move.w C2F(%a5),%d0
 add.w %d0,%d0
 lea NEW(%a5),%a0
 tst.w (%a0,%d0.w)
 beq.s 1f
 clr.w (%a0,%d0.w)
 move.w 0x36(%a5),0x100(%a5)
 clr.w 0x10c(%a5)
 clr.w 0x11c(%a5)
 clr.b 0x11e(%a5)
 move.w 0x38(%a5),0x132(%a5)
 move.w #0x3000,0x13a(%a5)
 bsr scores
1: rts
scores:              | rotulo y puntos del cargado
 tst.w C2F(%a5)
 beq.s 1f
 moveq #0,%d1
 jsr 0x3b926
 moveq #1,%d0
 jmp 0x3b802
1: moveq #0,%d0
 jmp 0x3b802

| ===================================================== principio de cada tramo
h_init:
 tst.w MODE(%a5)
 bne.s 1f
 jmp 0x501e2
1: clr.w TWO(%a5)
 clr.w LITE(%a5)
 clr.l INV(%a5)
 clr.l LAG(%a5)
 clr.w EDGE(%a5)
 moveq #0,%d0
 tst.w ST(%a5)
 bne.s 2f
 moveq #1,%d0
2: move.w %d0,-(%sp)
 bsr setctx
 bsr newblk
 bsr wipe
 jsr 0x501e2
 bsr initfin
 move.w (%sp)+,%d0
 eori.w #1,%d0
 move.w %d0,%d1
 add.w %d1,%d1
 lea ST(%a5),%a0
 tst.w (%a0,%d1.w)
 beq.s 9f
 move.l PX_(%a5),-(%sp)
 bsr setctx
 bsr newblk
 bsr wipe
 bsr quiet
 move.l (%sp)+,PX_(%a5)
 addi.w #0x14,PX_(%a5)
 cmpi.w #2,0x46(%a5)
 bne.s 3f
 addi.w #0xc00,0x13a(%a5)
 bra.s 4f
3: cmpi.w #1,0x46(%a5)
 beq.s 4f
 jsr 0x5049a
4: bsr initfin
9: rts
initfin:
 tst.w 0x13a(%a5)
 bne.s 1f
 move.w #0x3000,0x13a(%a5)
1: move.w 0x100(%a5),%d0
 subq.w #1,%d0
 move.w %d0,0x102(%a5)
 bsr savepx
 bsr scores
 move.w C2F(%a5),%d0
 add.w %d0,%d0
 lea LIV(%a5),%a0
 move.w 0x102(%a5),(%a0,%d0.w)
 lea ST(%a5),%a0
 move.w #1,(%a0,%d0.w)
 lea SB(%a5),%a0
 moveq #SBL/2-1,%d0
2: clr.l (%a0)+
 dbra %d0,2b
 rts

| ===================================================== muerte, fin y continuar
h_dead:              | sustituye a move #4,2(a5) / clr 4(a5)
 tst.w MODE(%a5)
 bne.s 1f
 move.w #4,2(%a5)
 clr.w 4(%a5)
 rts
1: addq.l #4,%sp
 clr.w 0x12f4(%a5)
 clr.w 0x13a(%a5)
 move.w C2F(%a5),%d0
 add.w %d0,%d0
 lea RSP(%a5),%a0
 move.w #50,(%a0,%d0.w)
 lea ST(%a5),%a0
 moveq #2,%d1
 subq.w #1,0x100(%a5)
 bne.s 2f
 moveq #0,%d1
2: move.w %d1,(%a0,%d0.w)
 move.w 0x100(%a5),%d1
 subq.w #1,%d1
 bpl.s 3f
 moveq #0,%d1
3: move.w %d1,0x102(%a5)
 eori.w #2,%d0
 cmpi.w #1,(%a0,%d0.w)
 beq.s 4f
 move.w #4,2(%a5)
 clr.w 4(%a5)
 jmp 0x59f5e
4: rts

| musica de muerte: solo si no queda nadie en pie
h_dsnd:
 tst.w MODE(%a5)
 beq.s 1f
 movem.l %d1/%a0,-(%sp)
 move.w C2F(%a5),%d1
 eori.w #1,%d1
 add.w %d1,%d1
 lea ST(%a5),%a0
 cmpi.w #1,(%a0,%d1.w)
 bne.s 2f
 mulu #3,%d1
 lea PX(%a5),%a0
 cmpi.w #8,4(%a0,%d1.w)
 beq.s 2f
 movem.l (%sp)+,%d1/%a0
 rts
2: movem.l (%sp)+,%d1/%a0
1: jmp 0x3a116

h_life:              | subq #1,100(a5) / bne $3A23E
 tst.w MODE(%a5)
 bne.s 1f
 subq.w #1,0x100(%a5)
 bne.s 3f
 rts
1: cmpi.w #2,ST(%a5)
 beq.s 3f
 cmpi.w #2,ST+2(%a5)
 beq.s 3f
 move.w PLAYED(%a5),%d1
 moveq #0,%d0
 bclr #0,%d1
 bne.s 2f
 moveq #1,%d0
 bclr #1,%d1
2: move.w %d1,HSQ(%a5)
 bra setctx
3: move.l #0x3a23e,(%sp)
 rts

h_hsend:             | move #3,4(a5) al acabar de firmar
 tst.w MODE(%a5)
 beq.s 1f
 tst.w HSQ(%a5)
 beq.s 1f
 clr.w HSQ(%a5)
 moveq #1,%d0
 bsr setctx
 clr.w 0x42(%a5)
 rts
1: move.w #3,4(%a5)
 rts

h_name:              | moveq #$21,d0 / bsr $3BB48
 moveq #0x21,%d0
 jsr 0x3bb48
 tst.w MODE(%a5)
 beq.s 1f
 lea s_p1(%pc),%a0
 tst.w C2F(%a5)
 beq.s 2f
 lea s_p2(%pc),%a0
2: movea.l #0xc08650,%a1
puts:                | a0 texto, a1 sitio (cada letra: atributo y codigo)
 moveq #0,%d0
3: move.b (%a0)+,%d0
 beq.s 1f
 clr.w (%a1)+
 move.w %d0,(%a1)+
 bra.s 3b
1: rts
h_ctxt:              | moveq #$17,d0 / bsr $3BB48 : "PUSH ONLY 1 PLAYER BUTTON"
 moveq #0x17,%d0
 jsr 0x3bb48
 tst.w MODE(%a5)
 beq.s 1b
 lea 0x3bd80,%a0
 movea.l #0xc08a3c,%a1
 bra.s puts
s_p1: .asciz "PLAYER 1"
s_p2: .asciz "PLAYER 2"
 .even

h_in:                | move.b $390001,d0 (firma)
 tst.w MODE(%a5)
 beq.s 1f
 tst.w C2F(%a5)
 beq.s 1f
 move.b 0x390003,%d0
 rts
1: move.b 0x390001,%d0
 rts

h_cont:              | move 36(a5),100(a5) al continuar
 tst.w MODE(%a5)
 beq.s 1f
 move.l %d0,-(%sp)
 clr.l ST(%a5)
 moveq #0,%d0
 btst #3,0x390007
 beq.s 2f
 moveq #1,%d0
2: bsr setctx
 add.w %d0,%d0
 lea ST(%a5),%a0
 move.w #1,(%a0,%d0.w)
 lsr.w #1,%d0
 addq.w #1,%d0
 move.w %d0,PLAYED(%a5)
 move.l (%sp)+,%d0
1: move.w 0x36(%a5),0x100(%a5)
 rts

h_s1:                | clr 28(a5) / moveq #1,d0 : empieza uno
 clr.w 0x28(%a5)
 clr.w MODE(%a5)
 bsr zero
 moveq #1,%d0
 rts
zero:
 clr.w C2F(%a5)
 clr.w TWO(%a5)
 clr.w LITE(%a5)
 clr.w HSQ(%a5)
 clr.l NEW(%a5)
 clr.l ST(%a5)
 clr.l INV(%a5)
 rts
h_s2:                | move #1,28(a5) : empiezan los dos
 bsr zero
 clr.w 0x28(%a5)
 move.w #1,MODE(%a5)
 move.w #1,ST(%a5)
 move.w #1,ST+2(%a5)
 move.w #1,NEW+2(%a5)
 move.w #3,PLAYED(%a5)
 rts
h_end:               | clr 28(a5) / clr 2A(a5) : fin de la partida
 clr.w 0x28(%a5)
 clr.w 0x2a(%a5)
 tst.w MODE(%a5)
 beq.s 1f
 clr.w MODE(%a5)
 bsr hideall
 bra zero
1: rts

| salir del tramo: d0 = estado buscado. Z si alguno esta en el
h_ex7:
 moveq #7,%d0
 bra.s h_ex
h_ex10:
 moveq #0x10,%d0
h_ex:
 tst.w MODE(%a5)
 beq.s 1f
 cmpi.w #1,ST(%a5)
 bne.s 2f
 cmp.w PX+4(%a5),%d0
 beq.s 3f
2: cmpi.w #1,ST+2(%a5)
 bne.s 3f
 cmp.w PX+10(%a5),%d0
3: rts
1: cmp.w PST(%a5),%d0
 rts

| ===================================================== a quien ataca cada uno
h_obj:               | tst.b 0(a4) / beq rts
 tst.b (%a4)
 beq.s 1f
 tst.w TWO(%a5)
 bne.s tgt
 rts
1: addq.l #4,%sp
 rts
tgt:
 move.l %a4,%d0
 subi.l #0x10c2c8,%d0
 lsr.w #6,%d0
 lea TAG(%a5),%a0
 adda.w %d0,%a0
 cmpi.w #2,0x2a2(%a5)
 beq.s 1f
 add.w FRM(%a5),%d0
 andi.w #7,%d0
 bne.s 2f
 bsr.s nearest
 move.b %d0,(%a0)
 bra setl
2: moveq #0,%d0
 move.b (%a0),%d0
 bra setl
1: move.w BTGT(%a5),%d0
| carga x,y,estado del jugador d0
setl:
 lea PX(%a5),%a1
 tst.w %d0
 beq.s 1f
 addq.l #6,%a1
1: cmpi.w #8,4(%a1)
 bne.s 3f
 lea PX(%a5),%a1      | se esta muriendo: al otro
 tst.w %d0
 bne.s 3f
 addq.l #6,%a1
3: move.w #1,LITE(%a5)
 move.l (%a1)+,PX_(%a5)
 move.w (%a1),PST(%a5)
 rts
nearest:             | a4 = objeto. d0 = 0/1 el mas cercano
 lea PX(%a5),%a1
 bsr.s dist
 move.w %d1,%d2
 lea PX+6(%a5),%a1
 bsr.s dist
 moveq #0,%d0
 cmp.w %d2,%d1
 bcc.s 1f
 moveq #1,%d0
1: rts
dist:
 move.w (%a1),%d1
 sub.w 0x16(%a4),%d1
 andi.w #0x1ff,%d1
 cmpi.w #0x100,%d1
 bcs.s 1f
 neg.w %d1
 andi.w #0x1ff,%d1
1: move.w 2(%a1),%d3
 sub.w 0x1a(%a4),%d3
 andi.w #0x1ff,%d3
 cmpi.w #0x100,%d3
 bcs.s 2f
 neg.w %d3
 andi.w #0x1ff,%d3
2: add.w %d3,%d1
 rts
bosstgt:
 tst.w TWO(%a5)
 beq.s 1f
 move.w FRM(%a5),%d0
 andi.w #0x3f,%d0
 bne.s 1f
 cmpi.w #2,0x2a2(%a5)
 bne.s 2f
 lea 0x708(%a5),%a4
 bsr.s nearest
 move.w %d0,BTGT(%a5)
1: rts
2: eori.w #1,BTGT(%a5)
 rts
gtgt:
 move.w BTGT(%a5),%d0
 bra setl

| ===================================================== quien mata
h_hit:               | move.b #$10,3D(a4)
 move.b #0x10,0x3d(%a4)
 tst.w MODE(%a5)
 beq.s 1f
 movem.l %d0/%a0,-(%sp)
 move.l %a4,%d0
 subi.l #0x10c2c8,%d0
 lsr.w #6,%d0
 lea KILL(%a5),%a0
 adda.w %d0,%a0
 move.b C2F+1(%a5),(%a0)
 cmpi.w #9,%d0
 bcs.s 2f
 move.w C2F(%a5),LASTH(%a5)
2: movem.l (%sp)+,%d0/%a0
1: rts
h_chain:             | cmpi #1,1410(a5)
 tst.w MODE(%a5)
 beq.s 1f
 movem.l %d0/%a0,-(%sp)
 move.l %a4,%d0
 subi.l #0x10c2c8,%d0
 lsr.w #6,%d0
 lea KILL(%a5),%a0
 move.b (%a0,%d0.w),%d0
 andi.w #1,%d0
 bsr.s setliv
 movem.l (%sp)+,%d0/%a0
1: cmpi.w #1,0x1410(%a5)
 rts
h_bpts:              | puntos del jefe final
 tst.w MODE(%a5)
 beq.s 1f
 move.w %d0,-(%sp)
 move.w LASTH(%a5),%d0
 bsr.s setliv
 move.w (%sp)+,%d0
1: jmp 0x3b726
setliv:              | setctx(d0) solo si ese jugador esta vivo
 movem.l %d1/%a0,-(%sp)
 lea ST(%a5),%a0
 move.w %d0,%d1
 add.w %d1,%d1
 cmpi.w #1,(%a0,%d1.w)
 movem.l (%sp)+,%d1/%a0
 beq setctx
 rts

| ===================================================== dibujo
h_bar1:
 moveq #0x10,%d2
 move.w #0xe8,%d3
 movea.l #0xd00048,%a0
 tst.w C2F(%a5)
 beq.s 1f
 move.w #0xb0,%d2
 movea.l #0xd00778,%a0
1: rts
h_bar2:
 movea.l #0xd0005c,%a0
 tst.w C2F(%a5)
 beq.s 1f
 movea.l #0xd0078c,%a0
1: rts
h_star:
 movea.l #0xd00000,%a1
 tst.w C2F(%a5)
 beq.s 1f
 movea.l #0xd00438,%a1
1: rts

h_flash2:            | jsr $5988C del dibujo: a dos ya se ha hecho en la pasada
 tst.w MODE(%a5)
 bne.s 1f
2: jmp 0x5988c
1: tst.w 0x136a(%a5) | salvo al cargar el tramo
 beq.s 2b
 rts
h_flash:             | cmpi #0,136A(a5)
 tst.w C2F(%a5)
 bne.s 1f
 cmpi.w #0,0x136a(%a5)
 rts
1: addq.l #4,%sp
 clr.w FL2(%a5)
 tst.w 0x136a(%a5)
 beq.s 4f
 cmpi.w #1,0x1366(%a5)
 bne.s 3f
 cmpi.w #0x10,0x1368(%a5)
 bcc.s 2f
 move.w #1,FL2(%a5)
2: cmpi.w #0x50,0x1368(%a5)
 bne.s 4f
 clr.w 0x1368(%a5)
 move.w #0xff,0x1366(%a5)
3: rts
4: addq.w #1,0x1368(%a5)
 rts

h_clr:               | move #8,d1 / lea $D00000,a0
 tst.w MODE(%a5)
 beq.s 1f
 bsr.s hideall
1: move.w #8,%d1
 lea 0xd00000,%a0
 rts

hideall:             | esconde todo lo que pinta el hack
 lea t_slots(%pc),%a0
 moveq #30,%d0
1: move.w (%a0)+,%d1
 movea.l #0xd00000,%a1
 adda.w %d1,%a1
 move.w #0x180,2(%a1)
 dbra %d0,1b
 move.w #0x180,0xd00092
 rts
| primero los 15 del cuerpo de J2, luego sus 4 iconos, 4 estrellas y 8 de la barra
t_slots:
 .word 0x298,0x2a0,0x2a8,0x2b0,0x2b8,0x2c0,0x2c8,0x2d0
 .word 0x7b8,0x7c0,0x7c8,0x7d0,0x7d8,0x7e0,0x7e8
 .word 0x2d8,0x458,0x7f0,0x7f8
 .word 0x438,0x440,0x448,0x450
 .word 0x778,0x780,0x788,0x790,0x798,0x7a0,0x7a8,0x7b0

h_fig:               | figura de Rastan en el final (fichas, no sprites): otra para el J2
 tst.w MODE(%a5)
 beq.s 3f
 tst.w ST+2(%a5)
 beq.s 3f
 tst.w ST(%a5)
 beq.s 1f
 movem.l %d0-%d2/%a0-%a1,-(%sp)
 jsr 0x5a4de
 movem.l (%sp)+,%d0-%d2/%a0-%a1
 lea -40(%a1),%a1     | 10 columnas a la izquierda
1: moveq #7,%d2
 jsr 0x5a4de
| paleta 7 = la 6 con lo rojo en azul y la piel mas oscura
 lea 0x2000c0,%a0
 lea 0x2000e0,%a1
 moveq #15,%d0
2: move.w (%a0)+,%d1
 move.w %d1,%d3
 andi.w #0x7210,%d3
 cmpi.w #0x10,%d3
 bne.s 4f
 move.w %d1,%d3       | rojo puro: azul con algo de verde
 andi.w #0x1f,%d3
 lsl.w #5,%d3
 lsr.w #1,%d3
 andi.w #0x3e0,%d3
 andi.w #0x1f,%d1
 ror.w #6,%d1
 or.w %d3,%d1
 bra.s 5f
4: move.w %d1,%d3
 lsr.w #2,%d3
 andi.w #0x1ce7,%d3
 sub.w %d3,%d1
5: move.w %d1,(%a1)+
 dbra %d0,2b
 rts
3: jmp 0x5a4de

h_draw:              | lea 11B2(a5),a0 / moveq #$12,d0
 tst.w MODE(%a5)
 bne.s 1f
 lea 0x11b2(%a5),%a0
 moveq #0x12,%d0
 rts
1: addq.l #4,%sp
 cmpi.w #3,2(%a5)
 bne 11f
 tst.w 0x46(%a5)
 bne 11f
 bsr hud
 bsr palette
| J1
 lea SB(%a5),%a0
 movea.l #0xd003c0,%a1
 moveq #0,%d2
 bsr visible
 moveq #14,%d0
2: tst.w (%a0)
 beq.s 3f
 tst.w %d3
 beq.s 3f
 move.l (%a0)+,(%a1)+
 move.l (%a0)+,(%a1)+
 dbra %d0,2b
 bra.s 4f
3: addq.l #8,%a0
 move.w #0x180,2(%a1)
 addq.l #8,%a1
 dbra %d0,2b
4: movea.l #0xd002e0,%a1
 moveq #0x10,%d4
 moveq #3,%d0
5: bsr icon
 addq.l #8,%a1
 dbra %d0,5b
| J2
 lea SB+SBL(%a5),%a0
 lea t_slots(%pc),%a2
 moveq #2,%d2
 bsr visible
 bsr palnum
 moveq #14,%d0
6: movea.l #0xd00000,%a1
 adda.w (%a2)+,%a1
 move.w (%a0),%d1
 beq.s 8f
 tst.w %d3
 beq.s 8f
 move.w %d1,%d5
 andi.w #0xf,%d5
 cmpi.w #3,%d5
 bne.s 7f
 or.w %d7,%d1
7: move.w %d1,(%a1)+
 move.w 2(%a0),(%a1)+
 move.l 4(%a0),(%a1)
 bra.s 9f
8: move.w #0x180,2(%a1)
9: addq.l #8,%a0
 dbra %d0,6b
 move.w #0xb0,%d4
 moveq #3,%d0
10: movea.l #0xd00000,%a1
 adda.w (%a2)+,%a1
 bsr icon
 dbra %d0,10b
 rts
| fuera de la accion: ni jugadores ni marcador de abajo
11: move.w #0x180,%d0
 moveq #15,%d2
 lea 0xd003c0,%a1
 bsr hidex
 moveq #4,%d2
 lea 0xd002e0,%a1
 bsr hidex
 moveq #13,%d2
 lea 0xd00048,%a1
 bsr hidex
 bra hideall

| visible: d2 = 0/2 jugador. d3 = 0 si no se dibuja
visible:
 moveq #0,%d3
 lea ST(%a5),%a3
 cmpi.w #1,(%a3,%d2.w)
 bne.s 1f
 lea INV(%a5),%a3
 move.w (%a3,%d2.w),%d1
 btst #2,%d1
 bne.s 1f
 moveq #1,%d3
1: rts
| icono de objeto encima de la barra: a0 origen, a1 sprite, d4 x
icon:
 lea ST(%a5),%a3
 cmpi.w #1,(%a3,%d2.w)
 bne.s 1f
 tst.w 4(%a0)
 beq.s 1f
 move.w (%a0),(%a1)
 move.w #0xd6,2(%a1)
 move.w 4(%a0),4(%a1)
 move.w %d4,6(%a1)
 bra.s 2f
1: move.w #0x180,2(%a1)
2: addq.l #8,%a0
 addi.w #0x10,%d4
 rts

| vidas de cada uno, GAME OVER del que no esta
hud:
 lea 0xd00088,%a0
 clr.w (%a0)+
 move.w #0xe4,(%a0)+
 move.w LIV(%a5),%d0
 addi.w #0x2a,%d0
 move.w %d0,(%a0)+
 clr.w (%a0)+
 clr.w (%a0)+
 move.w #0xe4,(%a0)+
 move.w LIV+2(%a5),%d0
 addi.w #0x2a,%d0
 move.w %d0,(%a0)+
 move.w #0x130,(%a0)+
 move.w #0x180,%d0
 move.w %d0,2(%a0)
 move.w %d0,10(%a0)
 move.w %d0,18(%a0)
 tst.w ST(%a5)
 bne.s 1f
 move.w #0x180,0xd0008a
 lea 0xd00048,%a0
 moveq #0x10,%d1
 bsr.s gover
1: tst.w ST+2(%a5)
 bne.s 2f
 move.w #0x180,0xd00092
 lea 0xd00778,%a0
 move.w #0xa8,%d1
 bsr.s gover
2: rts
gover:
 lea t_go(%pc),%a1
 moveq #7,%d0
1: clr.w (%a0)+
 move.w #0xe8,(%a0)+
 move.w (%a1)+,(%a0)+
 move.w %d1,(%a0)+
 addi.w #0x10,%d1
 cmpi.w #4,%d0
 bne.s 2f
 addq.w #8,%d1
2: dbra %d0,1b
 rts
t_go: .word 0x37,0x38,0x3f,0x40,0x41,0x42,0x43,0x44

| paleta del J2: la $F del banco $30 y la $B del $40 (jefes). Son las que no usa nadie
palnum:
 moveq #0xf,%d7
 tst.b 0x15(%a5)
 bpl.s 1f
 moveq #0xb,%d7
1: rts
palette:
 lea 0x2007e0,%a1
 tst.b 0x15(%a5)
 bpl.s 2f
 lea 0x200960,%a1
2:
 lea t_pal(%pc),%a0
 movem.l (%a0),%d0-%d7
 movem.l %d0-%d7,(%a1)
 tst.w FL2(%a5)
 beq.s 1f
 move.w #0x3bff,6(%a1)
1: rts
t_pal:
 .word 0x0000,0x0842,0x739c,0x2996,0x14ce,0x0c88,0x5a00,0x3d00
 .word 0x03de,0x01de,0x4812,0x300c,0x4a52,0x318c,0x2d06,0x7ec0
