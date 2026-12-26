; Rygar (US set 1) a 2 jugadores simultaneos. Ver NOTAS_JUEGO.md
; ---------------------------------------------------------------- variables propias
OBJ   equ $C0CE          ; jugador cargado (+0 es del mundo y no se cambia)
SHO   equ $C1EF          ; base del jugador en la sombra: SHO+n = OBJ+n (n=1..27h)
SHB   equ $C1F0
SHW   equ $C217          ; sus armas (C07E-C095)
SHA   equ $C22F          ; su contador de invencibilidad (C458-C461)
DB1   equ $C240          ; lo que se dibuja de P1: cuerpo 6, armas 22, marca 1
DB2   equ $C260          ; lo que se dibuja de P2
TGT   equ $C340          ; objetivo de cada enemigo (0 principal, 1 sombra), 25 bytes
TWOP  equ $C490          ; 1 = partida a dos; 2 = a dos, P2 por crear
SHST  equ $C491          ; sombra: 0 fuera, 1 jugando, 2 cayendo muerto, 3 esperando volver
SHT   equ $C492          ; su contador
CTX   equ $C493          ; 1 = la sombra esta cargada
MAINB equ $C494          ; ficha del principal (C09E o C18E)
SHBK  equ $C496          ; ficha de la sombra
DU    equ $C498          ; 1 = dentro del bucle a dos
SCRF  equ $C499          ; hubo una escena del original
IN1   equ $C49A          ; mando de P1 (direccion, botones)
IN2   equ $C49C          ; mando de P2
PB2   equ $C49E
DX    equ $C49F          ; desplazamiento de la copia en escenas y cuerdas
DY    equ $C4A0
LAG   equ $C4A1
FRE   equ $C4A2          ; movimiento libre (camara propia)
CNT   equ $C4A3
UNI   equ $C4A4          ; los dos en la cuerda
HUDP  equ $C4A5
VY    equ $C35A          ; caida del muerto
VXS   equ $C35C
TSEL  equ $C35D
JNP   equ $C35E
CDIR  equ $C360          ; camara de esta vuelta
CSPD  equ $C361
OINV  equ $22            ; campos propios en la ficha del jugador: inmunidad
OLDX  equ $23            ; x al empezar la vuelta
OXF   equ $21            ; fraccion propia de x
OMV   equ $24            ; 1 empuja a la derecha, 2 a la izquierda
; ---------------------------------------------------------------- arranque
@patch 1099 | call 01059h
 call BOOT
@sec BOOT
 call $1059
 ld a,$60                 ; imagen del residente: banco 0Ch, en dos trozos
 ld ($F808),a
 ld hl,$F000
 ld de,RESORG
 ld bc,$0300
 ldir
 ld hl,$F464
 ld bc,$0100
 ldir
 ret
; ---------------------------------------------------------------- titulo: START2
@patch 5b47 | ld hl,0c029h / set 1,(hl)
 call TST2
@sec TST2
 ld a,2
 ld (TWOP),a
 ld hl,$C029
 ret
@patch 2f78 | ld hl,0c029h
 call FINP
@sec FINP
 ld a,1
 ld ($D3AA),a            ; quita las cifras de vidas
 ld ($D3A2),a
 ld ($D3A6),a
 ld hl,TWOP
 ld b,22
.z: ld (hl),0
 inc hl
 djnz .z
 ld hl,$C029
 ret
; el modo alterno desaparece: una sola lista de plataformas y un solo generador
@patch 3ac6 | jr z,03acbh
 jr $3ACB
@patch 48b4 | jr z,048b9h
 jr $48B9
@patch 6ea9 | jr z,06eb0h
 jr $6EB0
@patch 701c | and 002h
 and 0
@patch 8e1c | jr z,08e22h
 jr $8E22
@patch 0508 | jr z,0050dh
 jr $050D
; la interrupcion lee siempre la misma ficha
@patch 0050 | ld hl,(0c030h)
 ld hl,$C09E
@patch 0072 | ld hl,(0c030h)
 ld hl,$C09E
@patch 0094 | ld hl,(0c030h)
 ld hl,$C09E
@patch 0142 | ld hl,(0c030h)
 ld hl,$C09E
; el "2P puede empezar cuando quiera" original (turnos) no se usa
@patch 018a | ld a,(0f809h)
 jp $01D0
; ---------------------------------------------------------------- mandos (interrupcion)
@patch 0f9a | ld a,(0f807h)
 jp INH
@sec INH
 ld a,(TWOP)
 and a
 jr nz,.two
 ld a,($F807)
 jp $0F9D
.two: ld hl,$C038
 ld a,($F801)
 call .bt
 ld (IN1+1),a
 ld a,($F800)
 ld (IN1),a
 ld hl,PB2
 ld a,($F803)
 call .bt
 ld (IN2+1),a
 ld a,($F802)
 ld c,a
 and 12
 bit 0,c
 jr z,.a
 set 1,a
.a: bit 1,c
 jr z,.b
 set 0,a
.b: ld (IN2),a
 ld hl,($C030)
 bit 1,(hl)
 ld hl,(IN1)
 jr z,.c
 ld hl,(IN2)
.c: ld ($C055),hl
 ld hl,IN1
 call NRM
 inc hl
 call NRM
 inc hl
 call NRM
 inc hl
 call NRM
 jp $0FD9
.bt: ld c,(hl)            ; botones: solo la pulsacion nueva
 ld (hl),a
 ld b,a
 ld a,c
 cpl
 and b
 and 3
 ld c,a
 ld a,b
 and $FC
 or c
 ret
@sec NRM
 ld a,(hl)
 ld c,a
 and 10
 srl a
 ld b,a
 ld a,c
 and 5
 add a,a
 or b
 ld (hl),a
 ret
; ---------------------------------------------------------------- marcador (interrupcion)
@patch 05de | ld hl,0c02eh
 jp SCH
@sec SCH
 ld hl,$C02E
 ld a,(TWOP)
 and a
 jp z,$05E1
 bit 7,(hl)
 ret z
 ld hl,($C030)
 push hl
 ld hl,$C09E
 ld ($C030),hl
 call .one
 ld hl,$C02E
 set 7,(hl)
 ld hl,$C18E
 ld ($C030),hl
 call .one
 pop hl
 ld ($C030),hl
 ret
.one: ld hl,$C02E
 jp $05E1
; ---------------------------------------------------------------- sprites (interrupcion)
@patch 03dc | ld hl,(0c032h)
 jp IRQS
@sec IRQS
 ld a,(TWOP)
 and a
 jr nz,.two
 ld hl,($C032)
 jp $03DF
.two: ld hl,DB1
 ld de,$E1C0
 ld bc,6
 ldir
 ld a,($C25C)
 ld ix,$E0C0
 ld iy,$E190
 call TRAIL
 ld hl,DB1+6
 ld de,$E180
 ld bc,$0016
 ldir
 ld a,$20
 ld ($E191),a
 ld hl,DB2
 ld de,$E158
 ld bc,6
 ldir
 ld a,($C27C)
 ld ix,$E0D0
 ld iy,$E150
 call TRAIL
 ld hl,DB2+6
 ld de,$E140
 ld bc,$0016
 ldir
 ld a,$20
 ld ($E151),a
 ld hl,SHA+2
 ld de,$E1D0
 ld bc,6
 ldir
 jp $043C
@sec TRAIL               ; estela del escudo. A<>0: escudo grande
 ld c,a
 push ix
 pop hl
 ld d,h
 ld a,l
 add a,8
 ld e,a
 ld a,c
 and a
 jr nz,.big
 ld bc,6
 ldir
 ld (ix+9),$24
.t2: push ix
 pop de
 push iy
 pop hl
 ld bc,6
 ldir
 ld (ix+1),$28
 ret
.big: ld (ix+8),$54
 ld (ix+9),$50
 ld (ix+10),2
 ld a,(iy+3)
 ld (ix+11),a
 ld a,(iy+4)
 sub 8
 ld (ix+12),a
 ld a,(iy+5)
 sub 8
 ld (ix+13),a
 jr .t2
@patch 0497 | ld hl,(0c030h)
 jp IRQ2
@sec IRQ2
 ld a,(TWOP)
 and a
 jp nz,$04B1
 ld hl,($C030)
 jp $049A
; ---------------------------------------------------------------- espera del fotograma
@patch 0f67 | push hl / ld hl,0c027h
 jp WAITH
@res WAITH
 push hl
 ld hl,$C027
 push af
 ld a,(TWOP)
 and a
 jr nz,.two
 pop af
 jp $0F6B
.two: push bc
 push de
 push ix
 push iy
 call DBUPD
 pop iy
 pop ix
 pop de
 pop bc
 pop af
 ld hl,$C027
 jp $0F6B
; prepara lo que dibujara la interrupcion
@res DBUPD
 ld a,(DU)
 and a
 call z,SCRIPT
 ld hl,(MAINB)
 bit 1,(hl)
 ld de,DB1
 ld hl,DB2
 jr z,.id
 ex de,hl
.id: ld a,(CTX)
 and a
 jr z,.nx
 ex de,hl
.nx: push hl               ; destino del que no esta en OBJ
 ld ix,OBJ
 ld hl,$C07E
 call ONE
 pop de
 ld a,(SHST)
 and a
 jr z,.no
 cp 3
 jr z,.no
 ld ix,SHO
 ld hl,SHW
 call ONE
 jr .pal
.no: ld h,d
 ld l,e
 ld bc,$1D00
.z: ld (hl),c
 inc hl
 djnz .z
.pal: ld hl,DB2+3          ; P2 con su paleta
 call P2C
 ld hl,DB2+9
 call P2C
 ld hl,DB2+17
 call P2C
 ld hl,DB2+25
; sigue en P2C
P2C: ld a,(hl)
 and 15
 ret nz
 ld a,(PAL2)
 or (hl)
 ld (hl),a
 ret
PAL2: db 6
@res ONE                   ; ix ficha, hl armas, de destino
 push hl
 push ix
 pop hl
 inc hl
 inc hl
 inc hl
 ld a,(ix+OINV)
 and 4
 ld bc,6
 jr z,.v
 xor a                   ; parpadeo
 ld (de),a
 inc hl
 inc de
 dec c
.v: ldir
 pop hl
 ld bc,$0016
 ldir
 ld a,(ix+$20)            ; escudo grande si esta volando
 and 8
 jr z,.w
 push de
 pop hl
 ld de,$FFFA
 add hl,de
 ld a,(hl)
 ex de,hl
 ld hl,6
 add hl,de
 ex de,hl
 and 4
.w: ld (de),a
 ret
; escenas del original: la sombra copia al principal, a un lado
@sec SCRIPT
 ld a,1
 ld (SCRF),a
 call ROTULO
 ld a,(SHST)
 dec a
 ld hl,SHO+3
 jr nz,.off
 ld de,$E800              ; a 18h px por detras
 ld a,(OBJ+8)
 cp $24
 jr nc,.d
 ld d,$18
.d: ld e,0
 call GLIDE
 ld hl,OBJ+3
 ld de,SHO+3
 ld bc,6
 ldir
 ld a,(DY)
 ld b,a
 ld a,(OBJ+7)
 add a,b
 ld (SHO+7),a
 ld a,(DX)
 ld b,a
 ld a,(OBJ+8)
 add a,b
 ld (SHO+8),a
 ld hl,SHW
 ld b,24
 jr .c
.off: ld b,1
 ld a,(SHST)
 cp 2
 ret nz
.c: ld (hl),0
 inc hl
 djnz .c
 ret
@sec ROTULO                ; jugando los dos, LET'S FIGHT sin decir de quien
 ld a,(SHST)
 and a
 ret z
 ld hl,$D14C
 ld a,(hl)
 cp $50
 ret nz
 ld a,($D150)
 cp $45
 ret nz
 ld b,8
.b: ld (hl),0
 inc hl
 djnz .b
 ret
@sec GLIDE                 ; acerca DX,DY a D,E de 2 en 2
 ld hl,DX
 ld a,d
 call .g
 inc hl
 ld a,e
.g: sub (hl)
 ret z
 jp m,.n
 inc (hl)
 dec a
 ret z
 inc (hl)
 ret
.n: dec (hl)
 inc a
 ret z
 dec (hl)
 ret
; ---------------------------------------------------------------- cambio de jugador cargado
@res SWAP
 ld de,SHB
 ld hl,OBJ+1
 ld b,13
 call XCH3
 ld hl,$C07E
 ld b,8
 call XCH3
 ld hl,$C458
 ld b,2
 call XCH5
 ld a,(CTX)
 xor 1
 ld (CTX),a
 ld hl,(MAINB)
 jr z,.m
 ld hl,(SHBK)
.m: ld ($C030),hl
; mando del jugador de la ficha HL
LDIN: bit 1,(hl)
 ld hl,(IN1)
 jr z,.p
 ld hl,(IN2)
.p: ld ($C055),hl
 ret
XCH5: ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 call .3
 djnz XCH5
 ret
.3: ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 ret
XCH3: ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 djnz XCH3
 ret
; ---------------------------------------------------------------- cola de sonidos
; Fallo del original: si la interrupcion saca el ultimo sonido mientras el programa esta metiendo otro, 0284
; escribe encima de su propio puntero (C002) y el juego se queda sin sonido. A dos pasa mas: la logica llega
; mas veces al vblank. Se cortan las interrupciones mientras se mete. "ld a,i" se lee dos veces: en un Z80 NMOS
; da "cortadas" si la interrupcion entra justo ahi. A y HL salen como en el original
@patch 0284 | push hl / push de / push bc
 jp SNDQ
@sec SNDQ
 push hl
 ld l,a
 ld a,i
 jp pe,.on
 ld a,i
.on: di
 push af
 ld a,l
 call .q
 pop hl
 bit 2,l
 pop hl
 ret z
 ei
 ret
.q: push hl
 push de
 push bc
 jp $0287
; ---------------------------------------------------------------- bucle principal
@patch 2851 | call 02875h
 jp LOOPH
@sec LOOPH
 ld a,(TWOP)
 and a
 jr nz,.two
 call $2875
 ld a,($C057)             ; P2 entra en una partida de uno
 bit 1,a
 jp z,$2854
 ld a,($C03A)
 and a
 jp z,$2854
 ld a,2
 ld (TWOP),a
 ld hl,$C09E
 ld (MAINB),hl
 ld hl,$C18E
 ld (SHBK),hl
 ld hl,JOIN
 call FAR
 jp M2
.two: dec a
 jp z,M2
 ld hl,$C09E
 ld (MAINB),hl
 ld hl,$C18E
 ld (SHBK),hl
 jp M2
; al preparar la partida a dos se crea tambien a P2
@patch 288b | call 02ab6h
 call INI2
@sec INI2
 ld a,(TWOP)
 cp 2
 jr nz,.o
 call $2AB6
 call PALS
 ld hl,NEWP
 call FAR
 ld a,1
 ld (SHST),a
 ld (TWOP),a
 ld a,$E8
 ld (DX),a
 xor a
 ld (DY),a
 jp FHUDR
.o: jp $2AB6
; ficha nueva para la sombra: vidas, puntos a cero, limites de vida extra
@ban NEWP
 ld hl,(SHBK)
 push hl
 ld d,h
 ld e,l
 inc de
 ld bc,$002F
 ld (hl),0
 ldir
 pop ix
 ld a,(SHBK)
 cp $9E
 ld a,1
 jr z,.p1
 ld a,3
.p1: ld (ix+0),a
 ld hl,$2C00
 ld a,($C059)
 and 3
 ld e,a
 ld d,0
 add hl,de
 ld a,(hl)
 ld (ix+2),a
 ld (ix+3),$CE            ; siempre OBJ
 ld (ix+4),$C0
 ld (ix+5),$5E
 ld (ix+6),$C1
 ld hl,$2C04
 ld a,($C05A)
 and 3
 ld e,a
 add hl,de
 ld a,(hl)
 ld (ix+7),a
 ld c,a
 ld a,($2C08)
 add a,c
 ld (ix+$0F),a
 ld (ix+$0B),$3C
 ld (ix+$0C),$64
 ld (ix+$0D),$09
 ld (ix+$0E),$2C
 ld a,e
 add a,a
 add a,a
 add a,$0F
 ld (ix+8),a
 ld (ix+9),$2C
 ld hl,$C02E
 set 7,(hl)
 ret
; entra (o vuelve a entrar) la sombra: gasta un credito
@ban JOIN
 ld hl,$C03A
 dec (hl)
 ld a,1
 call $0284
 call NEWP
 ld a,(TWOP)
 dec a
 call nz,PALS
 ld a,1
 ld (TWOP),a
 ld a,3
 ld (SHST),a
 ld a,1
 ld (SHT),a
 ld hl,SHB
 ld b,73
.z: ld (hl),0
 inc hl
 djnz .z
 call NAMES
 jp HUDR
; rotulo de P2 (en partida de uno el original lo borra)
@ban NAMES
 ld a,(SHBK)
 cp $9E
 ret z
 ld hl,$62FB
 ld de,$D057
 ld bc,6
 ldir
 ld de,$D077
 ld bc,7
 ldir
 ld de,$D097
 ld bc,7
 ldir
 ld de,$D457
 ld bc,6
 ldir
 ret
; paletas de P2: la 6 de sprites (en la ronda 27 la usa el juego) y la 15 de textos
@sec PALS
 ld a,(OBJ+$36)
 cp $1A
 jr nz,.n
 ld a,$68
 ld ($F808),a
 ld hl,$F0C0
 ld de,$E8C0
 ld bc,32
 ldir
 ld a,($C97F)          ; por si se llama desde el banco 0Bh
 ld ($F808),a
 ld a,15
 jr .s
.n: ld hl,$E800
 ld de,$E8C0
 ld bc,32
 ldir
 ld hl,$E8C6
 ld b,3
 call .sw
 ld a,6
.s: ld (PAL2),a
 ld hl,$EA80
 ld de,$EBE0
 ld bc,32
 ldir
 ld hl,$EBE0
 ld b,16
.sw: ld a,(hl)            ; cambia rojo por azul
 inc hl
 ld c,(hl)
 rlca
 rlca
 rlca
 rlca
 ld d,a
 ld a,c
 and 15
 or d
 ld (hl),a
 dec hl
 ld a,c
 rrca
 rrca
 rrca
 rrca
 and 15
 ld (hl),a
 inc hl
 inc hl
 djnz .sw
 ret
; ---------------------------------------------------------------- la vuelta a dos
@sec M2
 xor a
 ld (DU),a
 ld (CTX),a
 ld hl,(MAINB)
 ld ($C030),hl
 bit 7,(hl)               ; ha muerto el principal?
 jr z,.vivo
 ld a,(SHST)
 dec a
 call z,RELEVO            ; con el otro en pie: pasa a ser la sombra
.vivo: ld a,(SHST)
 dec a
 call z,DIF
 call $2875
 ld a,($C029)
 bit 0,a
 ret z
 ld a,1
 ld (DU),a
 ld hl,JOINQ
 call FAR
 ld a,(SCRF)
 and a
 ld hl,JUNTA
 call nz,FAR
 ld hl,CNT
 inc (hl)
 ld a,(hl)
 and 63
 call z,FHUDR
 ld hl,SHUPD
 call FAR               ; la sombra: muerte, espera y vuelta
 ld ix,OBJ
 ld a,(ix+0)
 and $C0
 ld b,a
 ld a,($C028)
 and $48
 or b
 jp nz,UNIT
 ld a,(UNI)
 and a
 call nz,SUELTA
 ld a,(SHST)
 dec a
 jp z,DUAL
 bit 4,(ix+0)            ; solo: camino del original si esta centrado
 jr nz,.or
 ld a,(ix+8)
 sub $5F
 cp 3
 jr c,.or
 rla
 jp nc,DUAL
 ld a,(ix+0)
 and $0A
 jp z,DUAL
 set 3,(ix+0)
.or: call INVD
 ld hl,($C030)
 call ORIG
FIN2: xor a
 ld ($C2BF),a
 call $0F67
 ld a,($C029)
 bit 0,a
 jp nz,M2
 ret
@sec ORIG
 call $3A67
 call $06B1
 call $4150
 call $3671
 call $4A3E
 jp $6500
@sec INVD                  ; baja la inmunidad del jugador cargado
 ld hl,OBJ+OINV
 ld a,(hl)
 and a
 ret z
 dec (hl)
 ret
; --- cuerdas: suben juntos; cualquiera de los dos mandos vale
@res UNIT
 ld a,(SHST)
 dec a
 jr z,.dos
 call INVD
 call XC60
 call ORIG
 jp FIN2
.dos: ld a,(UNI)
 and a
 jr nz,.ya
 ld a,(SHO+8)             ; el que va delante lleva la cuerda
 ld b,a
 ld a,(OBJ+8)
 cp b
 ld hl,CAMBIA
 call c,FAR
 call DIF
 ld a,1
 ld (UNI),a
.ya: ld hl,(IN1)
 ld de,(IN2)
 ld a,l
 or e
 ld l,a
 ld a,h
 or d
 ld h,a
 ld a,l
 and 3
 cp 3
 jr nz,.h
 res 0,l
 res 1,l
.h: ld a,l
 and 12
 cp 12
 jr nz,.v
 res 2,l
 res 3,l
.v: ld ($C055),hl
 call INVD
 call XC60
 call ORIG
 ld de,$00D8
 call GLIDE
 ld a,(SHO+$20)           ; copia del principal con lo suyo propio
 push af
 ld a,(SHO+OINV)
 and a
 jr z,.i
 dec a
.i: push af
 ld hl,OBJ+1
 ld de,SHB
 ld bc,39
 ldir
 ld hl,$C07E
 ld bc,24
 ldir
 pop af
 ld (SHO+OINV),a
 pop af
 ld (SHO+$20),a
 ld a,(DX)
 ld b,a
 ld hl,SHO+8
 ld de,SHW+5
 call .ad
 ld a,(DY)
 ld b,a
 ld hl,SHO+7
 ld de,SHW+4
 call .ad
 ld a,($C2BF)
 push af
 call SWAP
 call $06B1
 call $4150
 call $4B2B
 call SWAP
 pop af
 ld ($C2BF),a
 jp FIN2
.ad: ld a,(hl)
 add a,b
 ld (hl),a
 ex de,hl
 ld de,8
 ld c,3
.l: ld a,(hl)
 add a,b
 ld (hl),a
 add hl,de
 dec c
 jr nz,.l
 ret
@sec FAR                  ; HL: rutina del banco 0Bh. La interrupcion repone el banco que diga C97F
 ld a,$58
 ld ($C97F),a
 ld ($F808),a
 call .j
 xor a
 ld ($C97F),a
 ret
.j: jp (hl)
@sec FHUDR
 ld hl,HUDR
 jp FAR
@sec DIF
 ld a,(OBJ+8)
 ld b,a
 ld a,(SHO+8)
 sub b
 ld (DX),a
 ld a,(OBJ+7)
 ld b,a
 ld a,(SHO+7)
 sub b
 ld (DY),a
 ret
@sec XC60                  ; las cuerdas estan pensadas para x=60h
 ld hl,OBJ+8
 ld a,(OBJ)
 and $1A
 ret nz
 ld a,($C2BE)             ; balanceandose no se toca
 and $1C
 ret nz
 ld a,(hl)
 sub $5F
 cp 3
 ret c
 ld a,$60
 sub (hl)
 jr c,.m
 inc (hl)
 dec a
 ret z
 inc (hl)
 ret
.m: dec (hl)
 inc a
 ret z
 dec (hl)
 ret
@sec SUELTA                ; al dejar la cuerda, la sombra cae a su lado
 xor a
 ld (UNI),a
 ld a,(SHST)
 dec a
 ret nz
 ld hl,SHW
 ld b,24
.z: ld (hl),0
 inc hl
 djnz .z
 ld ix,SHO
 ld hl,CAE
 jp FAR
@ban REUNE
; la sombra aparece encima del principal, inmune
 ld ix,SHO
 ld iy,OBJ
REUN2: ld a,(OBJ+1)
 and $80
 ld (ix+1),a
 call CAE
 ld a,(iy+7)
 sub $30
 jr c,.a
 cp $30
 jr nc,.b
.a: ld a,$30
.b: ld (ix+7),a
 ld a,(iy+8)
 sub $14
 jr c,.c
 cp $10
 jr nc,.e
.c: ld a,(iy+8)
 add a,$14
.e: ld (ix+8),a
 ld (ix+OINV),180
 ld (ix+OMV),0
 xor a
 ld (LAG),a
 ret
@ban CAE                   ; ix en el aire, cayendo
 ld a,(ix+1)
 and $80
 or 1
 ld (ix+1),a
 ld (ix+2),0
 ld (ix+9),0
 ld (ix+10),0
 ld (ix+15),0
 ld (ix+16),$FE
 ld (ix+17),$C8
 ld (ix+$19),0
 ld (ix+3),$14
 ld (ix+4),$50
 ret
; --- tras una escena del original la sombra sigue junto al principal
@ban JUNTA
 xor a
 ld (SCRF),a
 call PALS
 ld a,(OBJ)              ; principio de partida: la ficha del jugador aun no esta puesta
 rra
 jr c,.ini
 ld hl,$3FF4
 ld de,OBJ
 ld bc,$20
 ldir
 ld a,$E8
 ld (DX),a
.ini: xor a
 ld a,(SHST)
 dec a
 ret nz
 ld ix,(SHBK)             ; los rechazos cuentan por ronda
 ld (ix+10),0
 ld a,(SHO+$20)
 push af
 ld a,(SHO+OINV)
 push af
 ld hl,OBJ+1
 ld de,SHB
 ld bc,39
 ldir
 pop af
 ld (SHO+OINV),a
 pop af
 ld (SHO+$20),a
 ld a,(DX)
 ld b,a
 ld a,(OBJ+8)
 add a,b
 ld (SHO+8),a
 ld hl,SHW
 ld b,24
.z: ld (hl),0
 inc hl
 djnz .z
 ld hl,SHO+2
 ld a,(hl)
 and $FE
 ld (hl),a
 dec hl
 ld a,(hl)
 and $FD
 ld (hl),a
 ret
; --- relevo: el principal ha muerto y el otro ocupa su sitio
@ban CAMBIA                ; intercambio permanente
 call SWAP
 xor a
 ld (CTX),a
 ld hl,(MAINB)
 ld de,(SHBK)
 ld (MAINB),de
 ld (SHBK),hl
 ld ($C030),de
 inc hl                  ; lo que es del mundo pasa a la ficha nueva
 push hl
 push de
 ld bc,10
 add hl,bc
 ex de,hl
 add hl,bc
 inc hl
 ex de,hl
 ldi
 ldi
 pop de
 pop hl
 push hl
 push de
 ld bc,$1E
 add hl,bc
 ex de,hl
 add hl,bc
 inc hl
 ex de,hl
 ld bc,12
 ldir
 pop de
 pop hl
 dec hl
 ld a,(hl)
 and $70
 ld c,a
 ld a,(hl)
 and $8F
 ld (hl),a
 ld a,(de)
 and $8F
 or c
 ld (de),a
 ld hl,TGT
 ld b,25
.t: ld a,(hl)
 xor 1
 ld (hl),a
 inc hl
 djnz .t
 ld hl,(MAINB)
 jp LDIN
@sec RELEVO
 ld a,(UNI)
 and a
 jr z,.n
 ld hl,OBJ+1             ; en la cuerda, los dos estan en el mismo punto
 ld de,SHB
 ld bc,$1F
 ldir
.n: ld hl,CAMBIA
 jp FAR
; --- la sombra que no esta jugando
@ban SHUPD
 ld a,(SHST)
 and a
 ret z
 cp 2
 jr z,.cae
 cp 3
 jp z,.esp
 ld hl,(SHBK)
 bit 7,(hl)
 ret z
 res 7,(hl)              ; acaba de morir
 inc hl
 inc hl
 dec (hl)
 ld a,$11                 ; el efecto de muerte (8) corta la musica
 call $0284
 ld a,2
 ld (SHST),a
 ld a,100
 ld (SHT),a
 xor a
 ld (SHO+$20),a
 ld (SHO+OINV),a
 ld (SHA),a
 ld (SHA+2),a
 ld hl,SHW
 ld b,24
.z: ld (hl),0
 inc hl
 djnz .z
 ld hl,$0300
 ld (VY),hl
 ld a,(SHO+3)
 rrca
 ld c,$24
 ld a,2
 jr c,.d
 ld a,$FE
 inc c
.d: ld (VXS),a
 ld a,c
 ld (SHO+3),a
 ld a,$E0
 ld (SHO+4),a
 jp HUDR
.cae: ld hl,SHO+7
 ld a,(hl)
 cp $E8
 jr nc,.off
 ld h,a
 ld a,(SHO+10)
 ld l,a
 ld de,(VY)
 and a
 sbc hl,de
 ld a,l
 ld (SHO+10),a
 ld a,h
 ld (SHO+7),a
 ld hl,$FFD8
 add hl,de
 ld (VY),hl
 ld a,(VXS)
 ld hl,SHO+8
 add a,(hl)
 ld (hl),a
 cp $F4
 jr c,.t
.off: xor a
 ld (SHO+3),a
.t: ld hl,SHT
 dec (hl)
 ret nz
 ld hl,(SHBK)
 inc hl
 inc hl
 ld a,(hl)
 and a
 jr z,.fuera
 ld a,3
 ld (SHST),a
 ld a,20
 ld (SHT),a
 ret
.fuera: ld (SHST),a
 ld a,240                 ; GAME OVER en su lado un rato
 ld (JNP),a
 ld hl,TGO
 ld de,$D0C1
 ld a,(SHBK)
 cp $9E
 jr z,.g
 ld de,$D0D6
.g: ld bc,9
 ldir
 jp HUDR
.esp: ld hl,SHT
 ld a,(hl)
 and a
 jr z,.listo
 dec (hl)
 ret
.listo: ld a,(OBJ)
 bit 2,a
 ret nz
 and $C0
 jr nz,.cue
 ld a,($C028)
 and $48
 ret nz
 ld hl,$3FF4
 ld de,SHO
 ld bc,$20
 ldir
 xor a
 ld (SHO+$20),a
 ld (SHO+$25),a
 ld (SHO+$26),a
 ld (SHO+$27),a
 ld hl,SHW
 ld b,34
.y: ld (hl),0
 inc hl
 djnz .y
 ld a,1
 ld (SHST),a
 jp REUNE
.cue: ld a,1                 ; en la cuerda vuelve encima del companero
 ld (SHST),a
 ld (UNI),a
 xor a
 ld (DX),a
 ld (SHO+$20),a
 ld a,$D8
 ld (DY),a
 ld a,180
 ld (SHO+OINV),a
 ret
TGO: db "GAME OVER"
; --- entra quien falta, con su START y un credito
@ban JOINQ
 ld a,(JNP)
 and a
 jr z,.q
 dec a
 ld (JNP),a
 jr nz,.q
 ld hl,$D0C1
 call .b
 ld hl,$D0D6
 call .b
.q: ld a,(SHST)
 and a
 ret nz
 ld a,(SHBK)
 cp $9E
 ld b,1
 jr z,.p
 ld b,2
.p: ld a,($C057)
 and b
 ret z
 ld a,($C03A)
 and a
 ret z
 ld a,1
 ld (JNP),a
 jp JOIN
.b: ld b,9
.l: ld (hl),0
 inc hl
 djnz .l
 ret
; ---------------------------------------------------------------- los dos en marcha
@res DUAL
 ld a,1
 ld (FRE),a
 call STEP
 ld a,(SHST)
 dec a
 jr nz,.solo
 call SWAP
 call STEP
 call $4B2B
 ld hl,(MAINB)            ; tiempo, ronda y demas, los del principal
 ld ($C030),hl
 xor a
 ld (FRE),a
 call CAMARA
 call $3671
 call $6E9A
 ld a,1                   ; con la sombra cargada, los enemigos que van a por ella
 call PASE0
 call SWAP
 call $4A3E
 ld hl,OBJET
 call FAR
 ld a,0
 call PASE0
 call $6AB3
 jp FIN2
.solo: xor a
 ld (FRE),a
 call CAMARA
 call $3671
 call $4A3E
 call $6500
 jp FIN2
@res STEP                  ; la vuelta de un jugador
 ld ix,OBJ
 ld a,(ix+8)
 ld (ix+OLDX),a
 ld (ix+OMV),0
 ld a,(ix+OINV)
 and a
 jr z,.n
 dec (ix+OINV)
.n: call $3A67
 ld a,(OBJ+OINV)
 and a
 jr z,.k
 ld a,(OBJ+7)             ; inmune: los fosos no matan, se le devuelve
 cp $B4
 call nc,FOSO
.k: call $06B1
 jp $4150
@sec FOSO
 ld a,(SHST)
 dec a
 ret nz
 ld hl,($C030)
 res 7,(hl)
 ld a,(OBJ+OINV)
 push af
 ld ix,OBJ
 ld iy,SHO
 ld hl,REUN2
 call FAR
 pop af
 ld (OBJ+OINV),a
 ret
; movimiento horizontal sin camara
@patch 1250 | bit 6,(ix+0) / jp nz,015ffh
 jp MOVH
@res MOVH
 ld a,(FRE)
 and a
 jr nz,MOVE2
 bit 6,(ix+0)
 jp nz,$15FF
 jp $1257
MOVE2: ld a,($C055)
 rrca
 jr nc,.izq
 res 6,(ix+5)
 bit 7,(ix+5)
 ret nz
 bit 1,(ix+1)
 jr z,.d1
 bit 0,(ix+3)
 ret nz
.d1: res 0,(ix+3)
 res 7,(ix+2)
 ld (ix+OMV),1
 ld a,(ix+8)
 cp $D6
 ret nc
 ld hl,$0180
 jr .mv
.izq: rrca
 ret nc
 res 7,(ix+5)
 bit 1,(ix+1)
 jr z,.i1
 bit 0,(ix+3)
 ret z
.i1: bit 6,(ix+5)
 ret nz
 set 0,(ix+3)
 set 7,(ix+2)
 ld (ix+OMV),2
 ld a,(ix+8)
 cp 10
 ret c
 ld hl,$FE80
.mv: ld iy,$C07E
; sigue en MUEVE
MUEVE: ld e,(ix+OXF)       ; x += HL (8.8), con sus armas en iy
 ld d,(ix+8)
 ld c,d
 add hl,de
 ld (ix+OXF),l
 ld (ix+8),h
 ld a,h
 sub c
 ret z
 ld c,a
ARMAS: ld a,(iy+0)
 or (iy+8)
 or (iy+16)
 ret z
 ld a,(iy+5)
 add a,c
 ld (iy+5),a
 ld a,(iy+13)
 add a,c
 ld (iy+13),a
 ld a,(iy+21)
 add a,c
 ld (iy+21),a
 ret
; ---------------------------------------------------------------- camara a dos
@sec CAMARA
 xor a
 ld (CDIR),a
 ld hl,CAM1
 call FAR
 ld a,(CDIR)
 and a
 ret z
 ld ix,OBJ
 dec a
 push af
 call z,$12E4
 pop af
 call nz,$14A6
 ld hl,CAM2
 jp FAR
@ban CAM1
 ld ix,OBJ
 ld iy,SHO
 ld a,(SHST)
 dec a
 jr z,.dos
 ld iy,OBJ
.dos: xor a
 ld b,a                  ; b: bit0 quiere derecha, bit1 quiere izquierda
 call .q
 push ix
 push iy
 pop ix
 call .q
 pop ix
 ld a,(OBJ)
 bit 4,a
 jr nz,.no
 ld a,b
 cp 1
 jr z,.der
 cp 2
 jr z,.izq
.no: ld hl,LAG
 ld a,(hl)
 and a
 ret z
 dec (hl)
 ret
.q: ld a,(ix+OMV)
 dec a
 jr z,.r
 dec a
 ret nz
 ld a,(ix+OLDX)
 cp $61
 ret nc
 set 1,b
 ret
.r: ld a,(ix+OLDX)
 cp $60
 ret c
 set 0,b
 ret
.der: call .estr           ; estorba el otro?
 ld a,1
 jr c,.lag
 ld hl,OBJ
 ld a,(hl)
 and $F5
 ld (hl),a
 ld hl,$FE80
 ld a,1
 jr .fin
.izq: ld a,(OBJ)
 and $0A
 jr nz,.no
 call .esti
 ld a,2
 jr c,.lag
 ld hl,$0180
 ld a,2
.fin: ld (CDIR),a
 ld (CSPD),hl
 xor a
 ld (LAG),a
 ret
.estr: ld a,(ix+OMV)      ; acarreo si alguien que no empuja se quedaria fuera
 dec a
 jr z,.r3
 ld a,(ix+8)
 cp $0E
 ret c
.r3: ld a,(iy+OMV)
 dec a
 jr nz,.r4
 and a
 ret
.r4: ld a,(iy+8)
 cp $0E
 ret
.esti: ld a,(ix+OMV)
 cp 2
 jr z,.i3
 ld a,$D3
 cp (ix+8)
 ret c
.i3: ld a,(iy+OMV)
 cp 2
 ret z
 ld a,$D3
 cp (iy+8)
 ret
.lag: ld hl,LAG            ; el rezagado frena: a los 45 fotogramas se reune con el otro
 inc (hl)
 ld b,a
 ld a,(hl)
 cp 45
 ret c
 ld a,b
 cp (ix+OMV)
 jr z,.rs
 ld ix,OBJ
 ld iy,SHO
 call REUN2
 ld hl,$C07E
 jr .rz
.rs: call REUNE
 ld hl,SHW
.rz: ld b,24
.rl: ld (hl),0
 inc hl
 djnz .rl
 ret
@ban CAM2
ld ix,OBJ            ; arrastra a los dos con el mundo
 ld iy,$C07E
 call .aj
 ld a,(SHST)
 dec a
 ret nz
 ld ix,SHO
 ld iy,SHW
.aj: ld a,(CDIR)
 cp (ix+OMV)
 jr z,.emp
 ld a,($C2BF)             ; quieto o al contrario: los pixeles justos
 neg
 ret z
 ld c,a
 add a,(ix+8)
 ld (ix+8),a
 jp ARMAS
.emp: ld a,(ix+8)          ; empuja: vuelve a donde estaba
 cp (ix+OLDX)
 ld hl,0
 jr z,.nm
 ld hl,(CSPD)
.nm: ld a,(CDIR)
 dec a
 ld a,(ix+OLDX)
 jr nz,.ei
 ld c,$60
 call .thr
 jr c,.go
 jr z,.go
 ld de,$FFC0             ; y se recentra poco a poco
 add hl,de
 jr .go
.ei: ld c,$60
 call .thr2
 jr nc,.go
 ld de,$0040
 add hl,de
.go: ld a,h
 or l
 ret z
 jp MUEVE
.thr: push af
 ld a,(SHST)
 dec a
 jr nz,.t1
 ld c,$80
.t1: pop af
 cp c
 ret
.thr2: push af
 ld a,(SHST)
 dec a
 jr nz,.t2
 ld c,$38
.t2: pop af
 cp c
 ret
; ---------------------------------------------------------------- enemigos: cada uno mira a su jugador
@res PASE0
 ld (TSEL),a
 ld ix,$C6A6
 ld iy,($C034)
 ld hl,TGT
 ld b,15
 ld de,$0020
.l: ld a,(ix+0)
 and a
 jr z,.s
 ld a,(TSEL)
 cp (hl)
 jr nz,.s
 push hl
 push bc
 ld b,1
 call $655D
 pop bc
 pop hl
 ld de,$0020
 jr .n
.s: add ix,de
.n: inc hl
 djnz .l
 ld a,(TSEL)
 cp (hl)
 inc hl
 push hl
 call z,GRUPO
 pop hl
 ld ix,$C586
 ld de,$0030
 ld b,6
.g: ld a,(ix+0)
 and a
 jr z,.t
 ld a,(TSEL)
 cp (hl)
 jr nz,.t
 push hl
 push bc
 ld b,1
 call $655D
 pop bc
 pop hl
 ld de,$0030
 jr .u
.t: add ix,de
.u: inc hl
 djnz .g
 ret
@sec GRUPO                 ; los 4 ultimos huecos van juntos (como 6513)
 ld ix,$C886
 ld iy,($C034)
 ld a,(ix+2)
 cp 9
 jr z,.e
 cp 10
 jr z,.e
 cp $19
 jr nz,.x
.e: call $6A96
.x: ld b,4
.l: push bc
 ld a,(ix+2)
 cp $19
 jr z,.n
 ld hl,.n
 push hl
 ld a,(ix+0)
 bit 7,a
 jp nz,$6580
 bit 6,a
 jp nz,$69E4
 pop hl
.n: pop bc
 ld de,$20
 add ix,de
 djnz .l
 ret
; objetivo: el mas cercano, un enemigo por fotograma
@ban OBJET
 ld a,(CNT)
 and 31
 cp 22
 ret nc
 ld e,a
 ld d,0
 ld hl,TGT
 add hl,de
 cp 15
 jr c,.p
 jr z,.g
 sub 16
 ld b,a                  ; grandes
 add a,a
 add a,b
 add a,a
 add a,a
 add a,a
 add a,a                 ; x 48
 ld e,a
 ld ix,$C586
 jr .c
.g: ld ix,$C886
 jr .d
.p: add a,a
 add a,a
 add a,a
 add a,a
 ld e,a
 ld ix,$C6A6
 add ix,de
.c: add ix,de
.d: ld b,(ix+8)
 ld a,(OBJ+8)
 sub b
 jr nc,.a
 neg
.a: ld c,a
 ld a,(SHO+8)
 sub b
 jr nc,.b
 neg
.b: cp c
 ld a,(hl)
 jr c,.sh
 ld (hl),0
 ret
.sh: ld (hl),1
 ret
; ---------------------------------------------------------------- golpe recibido
@patch 45d8 | ld a,(0c055h) / bit 7,a
 jp HIT
@sec HIT
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,(OBJ+OINV)
 and a
 ret nz
.o: ld a,($C055)
 bit 7,a
 jp $45DD
; ---------------------------------------------------------------- vidas y fin de partida
@patch 2fae | ld a,(hl) / dec a / jr z,03021h
 jp HLAST
@sec HLAST
 ld a,(hl)
 dec a
 jp nz,$2FB2
 call QUEDA
 jp z,$3021
 jp $2FB2
@patch 303b | ld a,(hl) / dec a / jr nz,03045h
 jp HLAS2
@sec HLAS2
 ld a,(hl)
 dec a
 jp nz,$3045
 call QUEDA
 jp nz,$3045
 jp $303F
@sec QUEDA                 ; NZ si al otro le quedan vidas
 ld a,(TWOP)
 and a
 ret z
 ld a,(SHST)
 and a
 ret z
 push hl
 ld hl,(SHBK)
 inc hl
 inc hl
 ld a,(hl)
 and a
 pop hl
 ret
@patch 2d91 | set 2,(hl) / bit 1,a / jp z,02efah
 jp HOUT
@sec HOUT
 ld a,(OBJ)
 bit 2,a
 jr nz,.f
 call QUEDA
 jr nz,.r
.f: ld a,(TWOP)            ; se acabo para los dos (tambien tras el final del juego)
 and a
 jr z,.f1
 xor a
 ld (SHST),a
 ld ($C0A0),a
 ld ($C190),a
.f1: ld hl,($C030)
 set 2,(hl)
 jp $2EFA
.r: ld hl,CAMBIA
 call FAR             ; sigue el otro, que ocupa este sitio
 ld hl,SHB                ; con la ficha ya preparada por el original
 ld de,OBJ+1
 ld bc,$1F
 ldir
 xor a
 ld (OBJ+$20),a
 ld (SHST),a
 ld (OBJ+OINV),a
 call FHUDR
 jp $2E97
; continuar: vale el START de cualquiera, y sigue el que lo pulsa
@patch 25ac | ld hl,(0c030h)
 jp CONT
; al continuar puede haber cambiado el jugador: la ficha se vuelve a leer
@patch 2d87 | ld a,(0c029h)
 jp FICHA
@sec FICHA
 ld hl,($C030)
 ld a,($C029)
 jp $2D8A
@sec CONT
 ld hl,CONT2
 call FAR
 ld hl,($C030)
 jp $25AF
@ban CONT2
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,($F804)
 and 3
 jr z,.o
 ld hl,$C09E
 ld de,$C18E
 bit 1,a
 jr nz,.p1
 ex de,hl
 set 0,(hl)
 set 1,(hl)
.p1:  push hl
 ld bc,(MAINB)
 and a
 sbc hl,bc
 pop hl
 jr z,.o
 ld (SHBK),bc              ; cambia de jugador
 xor a
 ld (SHST),a
 ld a,(bc)
 and $70
 ld e,a
 ld a,(hl)
 and $8F
 or e
 ld (hl),a
 inc bc
 inc bc
 xor a
 ld (bc),a
 dec bc
 dec bc
 ld (MAINB),hl
 ld ($C030),hl
 push hl
 ld hl,3
 add hl,bc
 ex de,hl
 pop hl
 inc hl
 inc hl
 inc hl
 ex de,hl
 ld bc,4
 ldir
.o: ret
; ---------------------------------------------------------------- premios para los dos
@patch 5451 | call 00d0ch
 call PREM
@sec PREM
 call $0D0C
OTRO: ld a,(TWOP)
 and a
 ret z
 ld a,(SHST)
 and a
 ret z
 ld de,(SHBK)
 ld ($C030),de
 ld hl,$0011
 add hl,de
 xor a
 call $0D0C
 ld hl,(MAINB)
 ld ($C030),hl
 ret
@patch 2cab | call 04f8bh
 call FINAL
@sec FINAL
 call $4F8B
 ld a,(TWOP)
 and a
 ret z
 ld a,(SHST)
 and a
 ret z
 ld de,(SHBK)
 ld ($C030),de
 ld hl,$0011
 add hl,de
 ld a,$33
 call $0D0C
 ld hl,(MAINB)
 ld ($C030),hl
 ret
; ---------------------------------------------------------------- vidas y armas en pantalla
@patch 0672 | push hl / push de / push bc
 jp VIDAS
@sec VIDAS
 push hl
 push de
 push bc
 push af
 ld a,(TWOP)
 dec a
 jr z,.two
 pop af
 jp $0675
.two: pop af
 push ix
 push af
 call FHUDR
 pop af
 pop ix
 pop bc
 pop de
 pop hl
 ret
@ban HUDR
 ld a,(TWOP)
 and a
 ret z
 ld hl,$D380
 call .b11
 ld hl,$D3A0
 call .b11
 ld hl,$D380
 ld de,$C0A0
 ld c,$40
 call .pl
 ld hl,$D384
 ld de,$C190
 ld c,$F0
 call .pl
 ld a,($C0A0)
 ld hl,$D462
 call .nom
 ld a,($C190)
 ld hl,$D477
 call .nom
 ld hl,HUDP                ; armas: un rato las de cada uno
 inc (hl)
 bit 0,(hl)
 ld hl,$C09E
 ld bc,$6140
 jr z,.w
 ld hl,$C18E
 ld bc,$62F0
.w: ld de,(MAINB)
 and a
 sbc hl,de
 ld a,(OBJ+$20)
 jr z,.m
 ld a,(SHST)
 and a
 jr nz,.s
 ld bc,$6140               ; si falta el otro, siempre las del que juega
 ld a,(MAINB)
 cp $9E
 jr z,.o1
 ld bc,$62F0
.o1: ld a,(OBJ+$20)
 jr .m
.s: ld a,(SHO+$20)
.m: ld e,a
 ld a,b
 ld ($D3AA),a
 xor a
 ld ($D7AA),a
 ld hl,TARM
.t: ld a,(hl)
 and a
 ret z
 ld b,a
 inc hl
 ld c,(hl)
 inc hl
 push hl
 ld a,c
 sub $8B
 add a,a
 add a,a
 add a,$58
 ld d,a
 ld a,b
 and e
 ld a,d
 jr z,.pt
 add a,4
.pt: ld l,c
 ld h,$D3
 push de
 call $4C05
 pop de
 pop hl
 jr .t
.nom: and a                ; rotulo encendido si juega
 jr z,.nn
 ld a,$70
.nn: ld b,7
.nl: ld (hl),a
 inc hl
 djnz .nl
 ret
.b11: ld b,10
.b1: ld (hl),1
 inc hl
 djnz .b1
 ret
.pl: ld a,(de)            ; icono y cifra de vidas
 and a
 ret z
 dec a                    ; como el original: las que quedan sin contar esta
 cp 10
 jr c,.n
 ld a,9
.n: ld (hl),$C0
 inc hl
 ld (hl),$C1
 push hl
 set 2,h
 ld (hl),c
 dec hl
 ld (hl),c
 ld de,$20
 add hl,de
 ld (hl),c
 inc hl
 ld (hl),c
 inc hl
 ld (hl),$00
 pop hl
 add hl,de
 ld (hl),$C3
 dec hl
 ld (hl),$C2
 inc hl
 inc hl
 add a,$60
 ld (hl),a
 ret
TARM: db 1,$8B,8,$8D,2,$8F,4,$91,16,$93,0
