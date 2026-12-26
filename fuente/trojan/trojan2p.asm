; Trojan (US set 1) a 2 jugadores simultaneos. Ver NOTAS_JUEGO.md
; ---------------------------------------------------------------- variables propias
SH0   equ $DD00          ; contexto guardado de P1 (60 bytes)
SH1   equ $DD48          ; contexto guardado de P2
S_X   equ 3
S_Y   equ 6
S_BOX equ 40             ; C0BC-C0C4
S_D0  equ 49             ; C0D0-C0D1
S_IN  equ 51             ; C008-C00D
S_DMG equ 57             ; C078
S_FL  equ 58             ; C0FD
S_B0  equ 59             ; CDB0
PB    equ $DD90          ; sprites de P2: 10 del cuerpo + 6 del escudo que vuela
TWOP  equ $DDD0          ; 1 = partida a dos (motor propio)
CUR   equ $DDD1          ; jugador cargado en C500...
ACT0  equ $DDD2
ACT1  equ $DDD3
INV0  equ $DDD4
INV1  equ $DDD5
LIV2  equ $DDD6
BON2  equ $DDD7          ; 2 bytes, proxima vida extra de P2
WAIT0 equ $DDD9
WAIT1 equ $DDDA
SPB   equ $DDDC          ; sprites del cuerpo del jugador cargado
SPO   equ $DDDE          ; sprites de su escudo volando
BARP  equ $DDE0          ; donde se pinta la barra de energia
OSH   equ $DDE2          ; contexto del otro
OX    equ $DDE4          ; x del otro (FF = no hay)
OY    equ $DDE5
BLK   equ $DDE6          ; fotogramas con el avance frenado
OFFT  equ $DDE7          ; fotogramas con alguien fuera por arriba
SPSV  equ $DDF8
SALTA equ $DDF7          ; <>0: pasar a la fase siguiente (lo escribe el truco)
NOSH  equ $DDDB          ; este fotograma la camara no mueve al jugador
COL2  equ $DDE8          ; paleta de P2 (bits 1-3)
HC0   equ $DDE9          ; lo ultimo pintado en el marcador
HC1   equ $DDEA
HCE   equ $DDEB
HCM   equ $DDEC
HCO   equ $DDED
BN    equ $DDEE          ; sprites prestados
P2IN  equ $DDEF          ; P2 ha jugado esta partida
STP   equ $DDF0          ; START del fotograma anterior
SVD   equ $DDF1
SVS   equ $DDF2
HAS13 equ $DDF3          ; hay apoyos moviles (tipo 0D)
SPB1  equ $DDF4          ; donde se dibuja P2 este fotograma
CCOL  equ $DDF6          ; paleta del jugador cargado
; temporales de cada fotograma (D135-D7FF solo se usa en la demo)
OBP   equ $D77C          ; en que pasada van los objetos
PX0   equ $D780
PX1   equ $D781
XB    equ $D782          ; x de la pantalla en el mapa
REQ   equ $D784
HAS1  equ $D787
PL1   equ $D7C0
PL13  equ $D7D4
BSST  equ $D786          ; objetivo del jefe CCE0
BL    equ $D7A0          ; direcciones prestadas
; ---------------------------------------------------------------- arranque
; justo despues de borrar la RAM (el banco 0 esta puesto). Tiene que ser aqui: 00E4 ya usa 3F1B
; ojo: 7FDF y 7FEF (relleno FF) se leen como mapa; no poner nada ahi
@patch 00b0 | call 0017dh
 call BOOT
@sec BOOT
 ld hl,RESAS
 ld de,RESAD
 ld bc,RESAN
 ldir
 call DEFPTR
 jp $017D
DEFPTR: xor a
 ld (CCOL),a
 ld hl,PB
 ld (SPB1),hl
 ld hl,$DE24
 ld (SPB),hl
 ld hl,$DF68
 ld (SPO),hl
 ld hl,$E04F
 ld (BARP),hl
 ret
@patch 1fd8 | ld iy,0df68h
 ld iy,(SPO)
@patch 20a8 | ld iy,0de24h
 ld iy,(SPB)
@patch 2194 | ld iy,0de24h
 ld iy,(SPB)
@patch 7cc0 | ld iy,0de24h
 ld iy,(SPB)
@patch 0:8826 | ld hl,0e04fh
 ld hl,(BARP)
; ---------------------------------------------------------------- partida nueva
@patch 0bb1 | jp 00849h
 jp R_INITG
@res R_INITG
 ld a,($C03B)
 or 6                  ; banco 3: ahi esta la imagen del motor
 ld ($F80E),a
 ld hl,RS2AS
 ld de,RS2AD
 ld bc,RS2AN
 ldir
 ld hl,RS2BS
 ld de,RS2BD
 ld bc,RS2BN
 ldir
 ld hl,RS2CS
 ld de,RS2CD
 ld bc,RS2CN
 ldir
 ld hl,RS3AS
 ld de,RS3AD
 ld bc,RS3AN
 ldir
 call B0SEL
 jp INITG
@res U2185
 call $2185              ; deja puesto el banco 3
@res B0SEL
 ld a,($C03B)
 and $F9
 ld ($C03B),a
 ld ($F80E),a
 ret
@sec INITG
 xor a
 ld hl,TWOP
 ld b,12
.z: ld (hl),a
 inc hl
 djnz .z
 ld (P2IN),a
 ld (BN),a
 call DEFPTR
 ld hl,SH1
 ld (OSH),hl
 inc a
 ld (ACT0),a
 ld a,($C01A)
 and a
 jr z,.fin
 xor a
 ld ($C01A),a          ; sin turnos alternos
 inc a
 ld (TWOP),a
 ld (ACT1),a
 call NEW2
.fin: jp $0849
; P2 nuevo: vidas, vida extra, puntos a cero
NEW2: ld a,1
 ld (P2IN),a
 ld a,($C024)
 ld (LIV2),a
 ld de,BON2
 ld hl,$9990
 ld a,($C026)
 and a
 jr z,.n
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
.n: ld a,h
 ld (de),a
 inc de
 ld a,l
 ld (de),a
 ld hl,$CE94
 xor a
 ld (hl),a
 inc l
 ld (hl),a
 inc l
 ld (hl),a
 ld de,$0002           ; rotulo 2UP
 call $0048
 ld d,$0A              ; y su marcador
 jp $0048
; ---------------------------------------------------------------- mandos
@patch 02c0 | ld a,(0c019h)
 call R_INP
@res R_INP
 ld a,(TWOP)
 and a
 jr nz,.two
 ld a,($C019)
 ret
.two: pop af
 ld a,($C001)
 dec a
 jr nz,.t2
 ld hl,$C005           ; la zona de salida la eligen los dos
 ld a,(hl)
 dec l
 or (hl)
 ld (hl),a
 xor a
.t2: cp 4
 ld a,($C019)
 jr nc,.solo
 ld hl,(OSH)
 ld a,S_IN
 add a,l
 ld l,a
 ld a,(CUR)
 ld c,a
 xor 5
 ld e,a
 ld d,$C0
 ld a,(de)
 ld b,6
.sh: rrca
 rl (hl)
 inc l
 djnz .sh
 ld a,c
.solo: and 1
 add a,4
 ld e,a
 ld d,$C0
 ld hl,$C008
 jp $02D7
@patch 26a5 | ld hl,0c004h
 jp R_JOY
@res R_JOY
 ld hl,$C004
 ld a,(TWOP)
 and a
 jp z,$26A8
 ld a,(CUR)
 add a,l
 ld l,a
 ld a,(hl)
 ret
; ---------------------------------------------------------------- cambio de contexto
; guarda el jugador cargado y carga el otro. Con la pila (dentro de la NMI no hay interrupciones): 13 ciclos por byte.
; Va en el banco 0 porque cabe; deja puesto ese banco.
@res SWITCH
 call B0SEL
 jp CAMBIO
@sec CAMBIO
 ld (SPSV),sp
 ld a,(CUR)
 ld hl,SH0
 and a
 jr z,.s
 ld hl,SH1
.s: ld (OSH),hl
 ld de,60
 add hl,de
 ld sp,hl
 ld a,($C0FD)
 ld l,a
 ld a,($CDB0)
 ld h,a
 push hl
 ld a,($C00D)
 ld l,a
 ld a,($C078)
 ld h,a
 push hl
 ld hl,($C00B)
 push hl
 ld hl,($C009)
 push hl
 ld a,($C0D1)
 ld l,a
 ld a,($C008)
 ld h,a
 push hl
 ld a,($C0C4)
 ld l,a
 ld a,($C0D0)
 ld h,a
 push hl
 ld hl,($C0C2)
 push hl
 ld hl,($C0C0)
 push hl
 ld hl,($C0BE)
 push hl
 ld hl,($C0BC)
 push hl
 ld a,($C520)          ; el escudo en vuelo, solo si vuela
 and a
 jr nz,.v
 ld l,a
 ld h,a
 push hl
 push hl
 push hl
 push hl
 push hl
 push hl
 jr .w
.v: ld hl,($C52A)
 push hl
 ld hl,($C528)
 push hl
 ld hl,($C526)
 push hl
 ld hl,($C524)
 push hl
 ld hl,($C522)
 push hl
 ld hl,($C520)
 push hl
.w: ld hl,($C52D)
 push hl
 ld hl,($C518)
 push hl
 ld hl,($C516)
 push hl
 ld hl,($C514)
 push hl
 ld hl,($C512)
 push hl
 ld hl,($C510)
 push hl
 ld hl,($C50E)
 push hl
 ld hl,($C50C)
 push hl
 ld hl,($C50A)
 push hl
 ld hl,($C508)
 push hl
 ld hl,($C506)
 push hl
 ld hl,($C504)
 push hl
 ld hl,($C502)
 push hl
 ld hl,($C500)
 push hl
 ld a,(CUR)
 xor 1
 ld (CUR),a
 ld hl,SH0
 ld bc,$DE24
 ld de,$DF68
 jr z,.l
 ld hl,SH1
 ld bc,(SPB1)
 ld de,PB+40
.l: ld (SPB),bc
 ld (SPO),de
 and a
 jr z,.co
 ld a,(COL2)
.co: ld (CCOL),a
 ld sp,hl
 pop hl
 ld ($C500),hl
 pop hl
 ld ($C502),hl
 pop hl
 ld ($C504),hl
 pop hl
 ld ($C506),hl
 pop hl
 ld ($C508),hl
 pop hl
 ld ($C50A),hl
 pop hl
 ld ($C50C),hl
 pop hl
 ld ($C50E),hl
 pop hl
 ld ($C510),hl
 pop hl
 ld ($C512),hl
 pop hl
 ld ($C514),hl
 pop hl
 ld ($C516),hl
 pop hl
 ld ($C518),hl
 pop hl
 ld ($C52D),hl
 pop hl
 ld ($C520),hl
 ld a,l
 and a
 jr nz,.x
 pop hl
 pop hl
 pop hl
 pop hl
 pop hl
 jr .y
.x: pop hl
 ld ($C522),hl
 pop hl
 ld ($C524),hl
 pop hl
 ld ($C526),hl
 pop hl
 ld ($C528),hl
 pop hl
 ld ($C52A),hl
.y: pop hl
 ld ($C0BC),hl
 pop hl
 ld ($C0BE),hl
 pop hl
 ld ($C0C0),hl
 pop hl
 ld ($C0C2),hl
 pop hl
 ld a,l
 ld ($C0C4),a
 ld a,h
 ld ($C0D0),a
 pop hl
 ld a,l
 ld ($C0D1),a
 ld a,h
 ld ($C008),a
 pop hl
 ld ($C009),hl
 pop hl
 ld ($C00B),hl
 pop hl
 ld a,l
 ld ($C00D),a
 ld a,h
 ld ($C078),a
 pop hl
 ld a,l
 ld ($C0FD),a
 ld a,h
 ld ($CDB0),a
 ld sp,(SPSV)
 ret
; ---------------------------------------------------------------- bucle de juego
@patch 0da4 | ld a,(0c0e4h) / and a / jp nz,07cabh
 jp R_PLAY
@res R_PLAY
 ld a,($C003)          ; START nuevo?
 and 3
 ld hl,STP
 ld c,(hl)
 ld (hl),a
 cp c
 jr z,.nj
 and a
 jr z,.nj
 ld c,a
 call B0SEL
 call JOIN
.nj: ld a,(TWOP)
 and a
 jp nz,PLAY2
 ld a,($C0E4)
 and a
 jp nz,$7CAB
 jp $0DAB
@rs2 PLAY2
 ld a,($C0E4)
 and a
 jp nz,R_CLRF
 call UNSPR
 call $3F01
 call $6C57
 call AP13
 call PRES
 ; --- jugadores
 xor a
 ld (NOSH),a
 ld h,a
 ld l,a
 ld (REQ),hl
 call UPD
 ld a,(OX)
 inc a
 jr z,.uno
 ld hl,($C067)
 ld (REQ),hl
 call SWITCH
 call PRES
 call UPD
 ld hl,($C067)         ; avance: el que mas pida
 ld de,(REQ)
 and a
 sbc hl,de
 bit 7,h
 jr nz,.may
 ld de,($C067)
.may: ld ($C067),de
.uno: call $69B4
 ld a,(NOSH)
 and a
 jr nz,.quieta
 ld bc,($C070)         ; la camara mueve a los dos
 ld a,($C072)
 ld b,a
 or c
 jr z,.quieta
 ld hl,$C503
 ld de,$C0BD
 call MOVE
 ld hl,(OSH)
 ld de,S_BOX+1
 ex de,hl
 add hl,de
 ex de,hl
 inc l
 inc l
 inc l
 call MOVE
.quieta: call $26F6
 call $3ACE
 call TARGS
 ; --- pasadas de enemigos y colisiones
 call PASS
 ld a,(OX)
 inc a
 jr z,.una
 call SWITCH
 call PASS
.una: call $05C6
 call B0SEL
 call RARE
 ld a,($C001)
 cp 4
 ret nz
 call $04D7
 call COPY2
 ld a,($C10E)
 and a
 jp nz,$0E1C
 ld a,($C0E4)
 and a
 ret z
 call B0SEL
 call REVIVE
 jp $7C27
; listas de apoyos moviles (CB00 tipo 0D) y de ascensores (tipo 1); posicion del mapa
AP13: ld a,($C002)      ; las listas, uno de cada cuatro fotogramas
 and 3
 jr nz,.x
 ld hl,$CB14
 ld bc,$0A00
 ld de,PL13
 exx
 ld de,PL1
 ld b,0
 exx
.a: ld a,(hl)
 cp $0D
 jr z,.d
 dec a
 jr nz,.n
 push hl
 exx
 pop hl
 ld a,l
 sub $14
 ld (de),a
 inc e
 ld a,h
 ld (de),a
 inc e
 inc b
 exx
.n: ld a,l
 add a,$20
 ld l,a
 jr nc,.m
 inc h
.m: djnz .a
 ld a,c
 ld (HAS13),a
 exx
 ld a,b
 ld (HAS1),a
 exx
 jr .x
.d: ld a,l
 sub $14
 ld (de),a
 inc e
 ld a,h
 ld (de),a
 inc e
 inc c
 jr .n
.x: ld a,($C180)
 ld h,a
 ld a,($C181)
 ld l,a
 ld a,($C185)
 ld d,a
 ld a,($C186)
 ld e,a
 add hl,de
 ld (XB),hl
 ret
; hl -> x del contexto, de -> sus cajas; c = dx, b = dy
MOVE: call .m
 ex de,hl
 call .c
 inc l
 inc l
 call .c
 inc l
 inc l
.c: ld a,(hl)
 sub c
 ld (hl),a
 inc l
 ld a,(hl)
 sub b
 ld (hl),a
 ret
.m: ld a,(hl)
 sub c
 ld (hl),a
 inc l
 inc l
 inc l
 ld a,(hl)
 sub b
 ld (hl),a
 ret
; datos del otro para la camara
@rs2 PRES
 ld hl,(OSH)
 ld a,(CUR)
 ld de,ACT1
 and a
 jr z,.a
 dec e
.a: ld a,(de)
 and a
 jr z,.no
 ld a,(hl)
 and a
 jr z,.no
 inc l
 inc l
 inc l
 ld a,(hl)
 cp $FF
 jr nz,.b
 dec a
.b: ld (OX),a
 inc l
 inc l
 inc l
 ld a,(hl)
 ld (OY),a
 ret
.no: ld a,$FF
 ld (OX),a
 ld (OY),a
 ret
; hueco de enemigo libre para P2 (o el bufer)
@rs3 HUECO
 ld hl,$C6C0
 ld de,$DEC4
 ld b,4
 ld a,($CDAC)
 cp 3
 jr nz,.a
 dec b                 ; en la fase 4 ese hueco lleva letreros de puntos
 ld l,$80
 ld de,$DE9C
.a: ld a,(hl)
 and a
 jr z,.si
 ld a,l
 sub $40
 ld l,a
 ld a,e
 sub $28
 ld e,a
 jr nc,.b
 dec d
.b: djnz .a
 ld de,PB
.si: ld hl,(SPB1)
 ld a,l
 cp e
 ret z
 ld (SPB1),de
 ld (SPB),de
; borra el hueco hl si no se lo ha quedado un enemigo
SUELTA: ld a,h
 cp $DE
 jr nz,.fue
 ld a,l
 ld de,$C600
 cp $4C
 jr z,.m
 ld e,$40
 cp $74
 jr z,.m
 ld e,$80
 cp $9C
 jr z,.m
 ld e,$C0
.m: ld a,(de)
 and a
 ret nz
.fue: ld b,10
 jp HFILL
@rs2 UPD
 ld a,($C500)
 and a
 ret z
 ld a,(CUR)
 and a
 call nz,HUECO
 call $2185
 ld a,($C500)
 and a
 ret nz
; borra los sprites del jugador cargado
HIDE: ld hl,(SPB)
 ld b,10
 call HFILL
 ld hl,(SPO)
 ld b,6
HFILL: ld de,4
 inc l
 inc l
.i: ld (hl),$F8
 add hl,de
 djnz .i
 ret
; ---------------------------------------------------------------- camara
@patch 248b | ld a,(ix+3)
 jp R_CAM
@res R_CAM
 ld a,(TWOP)
 and a
 ld a,(ix+3)
 jp z,$248E
 ld a,(OX)             ; uno solo y centrado: exactamente como el original
 inc a
 jr nz,.dos
 ld a,(ix+3)
 cp $80
 jr nc,.dos
 ld a,1
 ld (NOSH),a
 ld a,(ix+3)
 jp $248E
.dos: bit 7,h
 jp nz,$24A7
 ld a,(ix+3)
 cp $70
 jp c,$24A7
 ld a,(OX)
 cp $18
 jr c,.no
 ld ($C067),hl
 ld a,(ix+3)
 cp $78
 jp c,$24A7
 push hl               ; muy adelantado: la camara va al doble y lo recentra
 add hl,hl
 ld ($C067),hl
 pop hl
 jp $24A7
.no: ld a,(ix+3)
 cp $C0
 jp c,$24A7
 ld a,(BLK)
 add a,2
 ld (BLK),a
 jp $24A7
; ascensor: baja la camara, no el que va encima
@patch 23ef | ld (0c067h),hl
 call R_ASC
@res R_ASC
 ld ($C067),hl
 ld a,(TWOP)
 and a
 ret z
 ld a,(OX)
 inc a
 jr z,.u
 inc (ix+6)
 ret
.u: inc a
 ld (NOSH),a
 ret
@patch 2552 | ld (0c067h),hl / jp 0249eh
 jp R_CAMV
@res R_CAMV
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,(OX)
 inc a
 jr nz,.two
 inc a
 ld (NOSH),a
.o: ld ($C067),hl
 jp $249E
.two: ld a,h
 or l
 jp z,$249E
 ld a,(OY)
 cp $30
 jr nc,.si
 ld a,(ix+6)
 cp $B0
 jp c,$2529
.si: ld ($C067),hl
 jp $2529
; ---------------------------------------------------------------- a quien mira cada enemigo
; d = lados validos (bit0 jugador a la derecha, bit1 a la izquierda), e = x del enemigo, a = x del jugador
@rs2 DIST
 sub e
 jr c,.l
 bit 0,d
 ret nz
 or $80
 ret
.l: neg
 bit 1,d
 ret nz
 or $80
 ret
@rs2 TARGS
 ; quien ve los objetos este fotograma: el que ataca; si no, 4 fotogramas cada uno
 ld a,(CUR)
 ld c,a
 ld a,(OX)
 inc a
 jr nz,.dos
 ld a,c
 ld (OBP),a
 ld (BSST),a
 ld ($C63F),a
 ld ($C67F),a
 ld ($C6BF),a
 ld ($C6FF),a
 ret                   ; uno solo: todo es suyo
.dos: ld hl,(OSH)
 ld de,S_BOX
 add hl,de
 ld a,(hl)
 inc l
 inc l
 inc l
 or (hl)
 ld d,a                ; ataque del otro
 ld hl,$C0BC
 ld a,(hl)
 ld l,$BF
 or (hl)
 jr z,.yono
 ld a,d
 and a
 ld a,c
 jr z,.pon
 jr .tur
.yono: ld a,d
 and a
 ld a,c
 jr z,.tur
 xor 1
 jr .pon
.tur: ld a,($C002)
 rrca
 rrca
 and 1
.pon: ld (OBP),a
 ld hl,(OSH)
 inc l
 inc l
 inc l
 ld b,(hl)
 ld a,($C503)
 bit 0,c
 jr z,.p1
 ld c,a
 ld a,b
 ld b,c
.p1: ld (PX0),a
 ld a,b
 ld (PX1),a
 ld a,($CCE0)          ; jefe: el mas cercano
 and a
 jr z,.en
 ld a,($CCE3)
 ld e,a
 ld d,3
 ld a,(PX0)
 call DIST
 ld h,a
 ld a,(PX1)
 call DIST
 cp h
 ld a,0
 rla
 ld (BSST),a
.en: ld a,($C002)      ; un enemigo por fotograma revisa a quien mira
 rrca
 rrca
 and $C0
 ld l,a
 ld h,$C6
 ld a,(hl)
 inc a
 ret nz
 push hl
 pop ix
 ld c,(ix+26)
 ld a,(ix+21)
 bit 1,c
 jr nz,.lib
 sub 2
 cp 2
 ret c                 ; a mitad de un golpe no cambia
.lib: ld a,(ix+24)
 inc a
 ld d,a                ; 0 va a la derecha -> 1, 1 -> 2
 ld a,(ix+2)
 rrca
 jr nc,.den
 ld a,(PX1)            ; fuera de pantalla: el primero que encuentre
 ld hl,PX0
 cp (hl)
 ld a,0
 rla                   ; 1 si P2 esta mas a la izquierda
 bit 1,d
 jr z,.set
 xor 1
 jr .set
.den: ld a,c
 cp 2
 jr c,.lad
 cp 4
 jr z,.lad
 ld d,3
.lad: ld e,(ix+3)
 ld a,(PX0)
 call DIST
 ld h,a
 ld a,(PX1)
 call DIST
 ld l,a
 bit 0,(ix+63)
 jr nz,.c1
 ld a,l
 add a,12
 ret c
 cp h
 ret nc
 ld a,1
 jr .set
.c1: ld a,h
 add a,12
 ret c
 cp l
 ret nc
 xor a
.set: ld (ix+63),a
 ret
; ---------------------------------------------------------------- pasada de un jugador
@patch 6d3d | ld a,(0cce0h)
 call R_BOSS
@res R_BOSS
 ld a,(TWOP)            ; a dos, el jefe lo lleva la pasada de su objetivo
 and a
 ld a,0
 ret nz
 ld a,($CCE0)
 ret
@rs2 PASS
 ld a,($C078)
 ld (SVD),a
 ld a,($C500)
 ld (SVS),a
 ; enemigos
 ld ix,$C600
 ld iy,$DE4C
 ld b,4
.e: push bc
 ld a,(ix+0)
 and a
 jr z,.en
 ld a,(CUR)
 xor (ix+63)
 and 1
 jr nz,.en
 ld a,(ix+0)
 inc a
 jr z,.vivo
 call $3254
 jr .en
.vivo: call $2B5A
.en: pop bc
 ld de,$40
 add ix,de
 ld de,$28
 add iy,de
 djnz .e
 ; objetos y lo que se hace una vez: en la pasada de uno, en el orden del original
 ld a,(OBP)
 ld hl,CUR
 cp (hl)
 jr nz,.co
 call $1DB2
 call PROY
 call COLIS
 call PH0
 call $6D18
 jr .qfin
.co: call COLIS
.qfin: ld a,($CCE0)
 and a
 jr z,.nob
 ld a,(BSST)
 ld hl,CUR
 cp (hl)
 jr nz,.otro
 call $6DE8
 jr .nob
.otro: ld a,($CCE0)    ; el que no es su objetivo tambien le pega y recibe
 inc a
 ld ix,$CCE0
 call z,$722B
.nob: ld hl,$C078       ; tope de golpes (el original lo pone al pintar la barra)
 ld a,8
 cp (hl)
 jr nc,.top
 ld (hl),a
.top: ; inmunidad
 ld a,(CUR)
 ld hl,INV0
 add a,l
 ld l,a
 ld a,(hl)
 and a
 ret z
 dec (hl)
 ld a,(SVS)
 inc a
 ret nz
 dec a
 ld ($C500),a
 ld a,(SVD)
 ld ($C078),a
 ld hl,$C0BC
 ld a,(hl)
 cp $3F
 jr c,.i1
 ld (hl),0
.i1: ld l,$BF
 ld a,(hl)
 cp $3F
 ret c
 ld (hl),0
 ret
@rs2 COLIS
 ld a,($C002)
 and 3
 jr z,.f0
 dec a
 jr z,.f1
 dec a
 jr z,.f2
 call $1696
 call $17E8
 jr .com
.f0: call $1569
 jr .com
.f1: call $12E4
 jr .com
.f2: call $15D4
 call $1B67
.com: ld a,(OX)
 inc a
 jr z,.sip
 ld a,($C002)
 rrca
 rrca
 rrca
 ld hl,$C002           ; cambia de jugador cada vuelta de 4 y cada fotograma
 xor (hl)
 ld hl,CUR
 xor (hl)
 rrca
 ret c
.sip: call $1BEA
 jp $1986
; lo que 12A4 hace una sola vez por fotograma
@rs2 PH0
 ld a,($C002)
 and 3
 jr z,.a
 dec a
 ret nz
 jp $1938
.a: call $1C54
 jp $1CBD
; banderas que viven en el enemigo: solo las borra la pasada de su jugador
@res R_T3
 ld a,(ix+26)
 cp 3
 ret nz
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,(CUR)
 xor (ix+63)
 rrca
 sbc a,a
 ret c
.o: ld a,3
 ret
@patch 1a9b | ld a,(ix+26)
 call R_T3
@patch 1bff | ld a,(ix+26)
 call R_T3
@patch 1aaa | ld (ix+32),000h
 call R_F32
@res R_F32
 bit 0,(ix+32)
 ret z
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,(CUR)
 xor (ix+63)
 rrca
 ret c
.o: ld (ix+32),0
 ret
@patch 152f | ld (ix+0),07fh
 call R_KILL
@res R_KILL
 ld (ix+0),$7F
 ld a,(TWOP)
 and a
 ret z
 ld a,(CUR)
 ld (ix+63),a
 ret
; ---------------------------------------------------------------- puntos: de quien son
@patch 0048 | ld hl,(0cd80h)
 jp R_48
@res R_48
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,d
 cp 5
 jr nz,.o
 ld a,($C0E4)
 and a
 jr nz,.dos
 ld a,(CUR)
 rrca
 or e
 ld e,a
 call .o
 res 7,e
 ret
.dos: ld a,(ACT1)      ; premios de fin de fase: para los dos
 and a
 jr z,.d1
 set 7,e
 call .o
 res 7,e
.d1: ld a,(ACT0)
 and a
 ret z
.o: ld hl,($CD80)
 jp $004B
@patch 0:a1f7 | ld a,(0c000h)
 jp SCORE
@sec SCORE
 ld a,($CD84)
 bit 7,a
 jr nz,.p2
 ld a,($C000)
 jp $A1FA
.p2: and $7F
 ld ($CD84),a
 ld hl,$CE94
 ld ($C0DF),hl
 call $A219
 call $A236
 ld hl,$CE94           ; vida extra de P2
 ld de,BON2
 ld a,(de)
 cp (hl)
 jr c,.vida
 jr nz,.fin
 inc hl
 inc de
 ld a,(de)
 cp (hl)
 jr z,.fin             ; mismo criterio que el original: hace falta pasarlo
 jr nc,.fin
.vida: ld hl,LIV2
 inc (hl)
 call $A073
 call DLIV
 ld a,(BON2)
 ld h,a
 ld a,(BON2+1)
 ld l,a
 ld a,($C028)
 ld e,a
 ld d,0
 ex de,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ex de,hl
 ld a,l
 add a,e
 daa
 ld l,a
 ld a,h
 adc a,d
 daa
 ld h,a
 and $F0
 jr z,.g
 ld hl,$9990
.g: ld a,h
 ld (BON2),a
 ld a,l
 ld (BON2+1),a
.fin: jp $A5A5
; vida extra que se da al acabar la fase 11
@patch 74b4 | ld hl,0cda0h / inc (hl)
 call R_LUP
@res R_LUP
 ld hl,ACT0
 ld a,(TWOP)
 and a
 jr z,.a
 ld a,(ACT1)
 and a
 jr z,.b
 ld hl,LIV2
 inc (hl)
.b: ld a,(ACT0)
 and a
 ret z
.a: ld hl,$CDA0
 inc (hl)
 ret
; ---------------------------------------------------------------- muerte y tiempo
@patch 266f | call 011e4h
 call R_DIE
@res R_DIE
 ld a,(TWOP)
 and a
 jp z,$11E4
 ld a,(OX)
 inc a
 jp z,$11E4
 ld hl,(OSH)
 ld a,S_DMG
 add a,l
 ld l,a
 ld a,(hl)
 cp 8
 jp nc,$11E4
 ld a,1                ; queda el otro: solo el grito, la musica sigue
 jp $1253
@patch 060c | ld a,(0c078h)
 jp R_TIME
@res R_TIME
 ld a,(TWOP)
 and a
 jr nz,.two
.o: ld a,($C078)
 jp $060F
.two: ld a,(OX)
 inc a
 jr z,.o
 ld hl,(OSH)
 ld a,(hl)
 inc a
 jr nz,.o            ; ya estaba cayendo
 ld (hl),$3F
 ld a,S_DMG
 add a,l
 ld l,a
 ld (hl),8
 jr .o
; ---------------------------------------------------------------- rutinas del original, mas rapidas
@patch 1f3d | ex de,hl / push bc / ldi / ld bc,00003h / ex de,hl / add hl,bc / ex de,hl / pop bc / djnz 01f3eh / ret
 ex de,hl
.a: ld a,(hl)
 ld (de),a
 inc hl
 inc de
 inc de
 inc de
 inc de
 djnz .a
 ret
@patch 3f46 | push iy / pop hl
 jp R_ENE
; poner a cero la ficha de un enemigo (se hacia hasta sin crear a nadie: 1.900 ciclos)
@patch 3f2f | push ix / pop hl
 jp R_CLR
@res PROY
 ld hl,$C280           ; proyectiles y chispas: si no hay, ni se recorren
 ld de,$20
 ld b,6
 xor a
.a: or (hl)
 add hl,de
 djnz .a
 call nz,$28CF
 ld a,($C430)
 ld hl,$C450
 or (hl)
 ld l,$70
 or (hl)
 ret z
 jp $63AA
; tabla b del banco 1 (se pide mas de diez veces por fotograma)
@patch 3f1b | ld a,(0c03bh)
 jp R_TAB1
@res R_TAB1
 ld a,($C03B)
 and $F9
 or 2
 ld ($F80E),a
 ld ($C03B),a
 ld h,$80
 ld a,b
 add a,a
 ld l,a
 ld e,(hl)
 inc l
 ld d,(hl)
 ex de,hl
 inc e
 ret
; enemigo con la y de 16 bits (caidas, fases verticales): si cabe en pantalla, por el camino corto
@patch 429c | push iy / pop hl
 jp R_ENV
@res R_ENV
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,(ix+5)
 and a
 jr nz,.o
 ld a,(ix+6)
 sub $10
 cp $C0
 jr nc,.o
 ex af,af'
 call ENE3
 ld a,(ix+35)
 sub 2
 jr z,.d
 ld a,$20
.d: add a,(ix+3)
 ld c,a
 ld a,(ix+2)
 adc a,0
 and 1
 or (ix+30)
 ld (hl),a
 inc l
 ex af,af'
 ld (hl),a
 inc l
 ld (hl),c
 jp $4076
.o: push iy
 pop hl
 jp $429F
@res R_CLR
 push ix
 pop hl
 ld a,(TWOP)
 and a
 jp nz,FCLR
 jp $3F32
@rs2 FCLR
 push de
 ld e,b
 ld d,0
 add hl,de
 ld (FCSP+1),sp
 ld sp,hl
 ld e,d
 srl b
 srl b
 srl b
 srl b
.a: push de
 push de
 push de
 push de
 push de
 push de
 push de
 push de
 djnz .a
FCSP: ld sp,0
 pop de
 ret
; enemigo de 10 sprites: todo en una pasada
@res R_ENE
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,(ix+35)
 cp 4
 jp c,ENE
.o: push iy
 pop hl
 jp $3F49
@rs2 ENE
 call ENE3
 push hl
 ld a,(ix+35)
 ld e,(ix+6)
 rrca
 jr c,.imp
 ld a,e
 sub $10
 jr .y
.imp: ld a,(ix+26)
 cp 4
 ld a,e
 jr nz,.y
 add a,$10
.y: ld e,a
 ld a,(ix+35)
 add a,a
 ld hl,$43AB
 rst $18
 ld a,(ix+3)
 add a,(hl)
 ld d,a
 inc hl
 ld a,(ix+2)
 adc a,(hl)
 and 1
 or (ix+30)
 pop hl
 ld (hl),a
 inc l
 ld (hl),e
 inc l
 ld (hl),d
 jp $4076
; los nueve primeros y el codigo del decimo
ENE3: ld a,(ix+6)
 ld (EY2+1),a
 add a,$10
 ld (EY1+1),a
 add a,$10
 ld (EY0+1),a
 push iy
 pop hl
 ld c,(ix+3)
 ld a,(ix+2)
 and 1
 or (ix+30)
 ld b,a
 call ECOL
 call EMAS
 call ECOL
 call EMAS
 call ECOL
 ld a,(de)
 ld (hl),a
 inc l
 ret
EMAS: ld a,c
 add a,$10
 ld c,a
 ret nc
 ld a,b
 xor 1
 ld b,a
 ret
ECOL: ld a,(de)
 ld (hl),a
 inc de
 inc l
 ld (hl),b
 inc l
EY0: ld (hl),0
 inc l
 ld (hl),c
 inc hl
 ld a,(de)
 ld (hl),a
 inc de
 inc l
 ld (hl),b
 inc l
EY1: ld (hl),0
 inc l
 ld (hl),c
 inc hl
 ld a,(de)
 ld (hl),a
 inc de
 inc l
 ld (hl),b
 inc l
EY2: ld (hl),0
 inc l
 ld (hl),c
 inc hl
 ret
; dibujo de los munecos por grupos de sprites
@patch 2729 | push iy / ld a,(hl)
 jp R_DRAW
@res R_DRAW
 ld a,(TWOP)
 and a
 jp nz,DRAW
 push iy
 ld a,(hl)
 jp $272C
@rs2 DRAW
 push ix
 push iy
 ld a,(hl)
 inc hl
 ld b,a
 and $F0
 add a,c
 ld (DAT+1),a
 ld de,$27F9
 ld c,$9F
 bit 4,a
 jr z,.n
 ld de,$284C
 ld c,$AF
.n: ld (DSH+1),de
 ld a,c
 ld (DAN+1),a
 ld a,b
 and 15
 ld b,a
 ld d,(ix+3)
 ld e,(ix+6)
 ld (DXY+1),de
 exx
 pop hl
DGR: exx
DG2: ld a,(hl)
 inc hl
 ld c,a
 and $F0
 rrca
 rrca
 rrca
DSH: ld de,0
 add a,e
 ld e,a
 jr nc,.a
 inc d
.a: push hl
 ex de,hl
 ld e,(hl)
 inc hl
 ld d,(hl)
 pop hl
 push de
 ld a,c
 and 15
DAN: add a,0
 ld e,a
 ld d,$28
 ld a,(de)
 exx
 pop bc
DXY: ld de,0
 ld ixl,a
 and $F0
 add a,d
 ld d,a
 ld a,ixl
 add a,a
 add a,a
 add a,a
 add a,a
 add a,e
 ld e,a
 ld a,(bc)
 inc bc
 ld ixh,a
 exx
 ld a,(hl)
 inc hl
 exx
DSP: ld ixl,a
 ld (hl),a
 inc l
DAT: ld (hl),0
 inc l
 ld (hl),e
 inc l
 ld (hl),d
 inc hl
 dec ixh
 jr z,.fin
 ld a,(bc)
 and $F0
 add a,d
 ld d,a
 ld a,(bc)
 inc bc
 add a,a
 add a,a
 add a,a
 add a,a
 add a,e
 ld e,a
 ld a,(bc)
 inc bc
 add a,ixl
 jr DSP
.fin: exx
 djnz DG2
 ld a,(hl)
 and a
 jr z,.z
 exx
 ld b,a
 ld a,$F8
.b: inc l
 inc l
 ld (hl),a
 inc l
 inc hl
 djnz .b
 exx
.z: pop ix
 ret
; obstaculos del mapa
@patch 28bf | ld a,(0c03bh)
 jp R_MAPA
@res R_MAPA
 ld a,(TWOP)
 and a
 jr z,.o
 ld a,($C001)          ; fuera del bucle de juego XB y las listas no valen
 cp 4
 jr z,.r
.o: ld a,($C03B)
 jp $28C2
.r: ld a,($C03B)
 or 6
 ld ($C03B),a
 ld ($F80E),a
 ld a,($C19C)
 rrca
 jp c,MVER
 ld a,(HAS13)
 and a
 call nz,MAPO
.m: ld a,d
 ld c,a
 rla
 sbc a,a
 ld b,a
 ld l,(ix+3)
 ld h,(ix+2)
 add hl,bc
 ld bc,(XB)
 add hl,bc
 ld d,l
 ld b,h
 ld a,(ix+6)
 add a,e
 ld e,a
MCOM: ld a,b
 ld l,0
 rra
 rr l
 rra
 rr l
 rra
 rr l
 rra
 rr l
 ld h,a
 ld a,e
 rlca
 rlca
 and 3
 rlca
 rlca
 ld c,a
 ld a,d
 rlca
 rlca
 and 3
 or c
 or l
 ld l,a
 ld bc,$B19F
 add hl,bc
 ld a,(hl)
 and a
 ret z
 cp 1
 ret z
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 ld a,e
 rrca
 rrca
 rrca
 and 7
 or l
 ld l,a
 ld bc,$B49F
 add hl,bc
 ld a,(hl)
 cp $FF
 ret z
 ld c,a
 ld a,d
 rrca
 rrca
 rrca
 and 7
 ld hl,$B059
 add a,l
 ld l,a
 ld a,(hl)
 and c
 ret
; fases verticales
MVER: ld a,($C0CD)
 and a
 jr z,.m
 ld b,a
 ld a,($CDAC)
 cp 8
 jr c,.asc
 ld a,b
 cp 2
 ld a,0
 jr z,.fin
 ld ($C0F8),a
.m: ld a,e
 ld c,a
 rla
 sbc a,a
 ld b,a
 ld l,(ix+6)
 ld h,(ix+5)
 add hl,bc
 ld bc,(XB)
 add hl,bc
 ld e,l
 ld b,h
 ld a,(ix+3)
 add a,d
 ld d,a
 jp MCOM
.fin: and a
 ret
.asc: call MASC
 jr .m
; se apoya en algo movil? si es que si, vuelve directamente con a=1
@rs2 MAPO
 push de
 ld b,a
 ld a,(ix+3)
 add a,d
 ld d,a
 ld a,(ix+6)
 add a,e
 ld e,a
 ld hl,PL13
.a: ld a,(hl)
 inc l
 push hl
 ld h,(hl)
 ld l,a
 ld a,(hl)
 inc a
 jr nz,.n
 inc l
 inc l
 ld a,(hl)
 inc l
 and a
 jr z,.o
 inc a
 jr nz,.n
 ld a,(hl)
 cp $F0
 jr c,.n
.o: ld c,(hl)
 ld a,l
 add a,18
 ld l,a
 ld a,(hl)
 cp 3
 jr z,.f
 ld a,c
 sub d
 add a,$2C
 cp $25
 jr nc,.n
 ld a,l
 sub 15
 ld l,a
 ld a,(hl)
 sub e
 add a,$18
 cp 9
 jr nc,.n
.si: pop hl
 pop de
 pop hl
 ld a,1
 and a
 ret
.n: pop hl
 inc l
 djnz .a
 pop de
 ret
.f: pop hl
 pop de
 ret
; ascensores de las fases 5 y 6
@rs3 MASC
 xor a
 ld ($C0F8),a
 ld a,(HAS1)
 and a
 ret z
 push de
 ld b,a
 ld a,(ix+3)
 add a,d
 ld d,a
 ld a,(ix+6)
 add a,e
 ld e,a
 ld hl,PL1
.a: ld a,(hl)
 inc l
 push hl
 ld h,(hl)
 ld l,a
 ld a,(hl)
 inc a
 jr nz,.n
 ld a,l
 add a,8
 ld l,a
 ld a,(hl)
 and a
 jr nz,.n
 inc l
 ld a,(hl)
 add a,$10
 sub e
 ld c,a
 add a,$0A
 cp $0E
 jr nc,.n
 ld a,l
 sub 6
 ld l,a
 ld a,(hl)
 sub d
 add a,$28
 cp $21
 jr nc,.n
 ld a,l
 add a,18
 ld l,a
 ld a,(hl)
 ld ($C0F8),a
 ld a,c
 add a,8
 cp 9
 jr nc,.n
 pop hl
 pop de
 pop hl
 ld a,1
 and a
 ret
.n: pop hl
 inc l
 djnz .a
 pop de
 ret
; ---------------------------------------------------------------- sprites de P2
@rs2 UNSPR
 ld hl,BN
 ld b,(hl)
 ld (hl),0
 inc b
 dec b
 ret z
 ld hl,BL
.a: ld e,(hl)
 inc l
 ld d,(hl)
 inc l
 ld a,$F8
 ld (de),a
 djnz .a
 ret
@rs2 COPY2
 call UNSPR
 ld a,($C002)
 ld c,a
 ld a,(INV0)
 and a
 jr z,.n1
 bit 2,c
 jr z,.n1
 ld hl,$DE24           ; parpadeo de P1
 ld b,10
 call HFILL
.n1: ld a,(ACT1)
 and a
 ret z
 ld a,(INV1)
 and a
 jr z,.n2
 bit 2,c
 jr z,.n2
 ld hl,(SPB1)
 ld b,10
 jp HFILL
.n2: ld hl,(SPB1)      ; dibujado en su hueco: solo falta el escudo, si vuela
 ld de,PB+2
 ld b,16
 ld a,h
 cp $DE
 jr nz,.va
 ld a,(CUR)
 and a
 ld a,($C520)
 jr nz,.es
 ld a,(SH1+28)
.es: and a
 ret z
 ld de,PB+42
 ld b,6
.va: push de
 ld de,$DEC6           ; primer candidato: el cuarto hueco de enemigo
 exx
 ld hl,BL
 ld c,0
 exx
 pop hl
.s: ld a,(hl)
 cp $F8
 jr z,.sig
 ld c,a
.f: ld a,(de)
 cp $F8
 jr z,.hay
 ld a,e
 add a,4
 ld e,a
 jr nc,.f
 inc d
 ld a,d
 cp $E0
 jr nz,.f
 jr .fin
.hay: ld a,c
 ld (de),a
 push de
 exx
 pop de
 ld (hl),e
 inc l
 ld (hl),d
 inc l
 inc c
 exx
 dec l
 dec e
 ld a,(COL2)           ; paleta propia
 ld c,a
 ld a,(hl)
 bit 1,a
 jr nz,.pal
 or c
.pal: ld (de),a
 dec l
 dec e
 ld a,(hl)
 ld (de),a
 inc l
 inc l
 inc l
 inc e
 inc e
 inc e
 ld a,(hl)
 ld (de),a
 inc e
 inc e
 inc e
 dec l
 ld a,e
 cp $80
 jr nz,.sig
 ld a,d
 cp $DF
 jr z,.fin
.sig: ld a,l
 add a,4
 ld l,a
 djnz .s
.fin: exx
 ld a,c
 ld (BN),a
 exx
 ret
@patch 269a | ld c,(ix+19)
 call R_COLC
@patch 261a | ld c,(ix+19)
 call R_COLC
@res R_COLC
 ld a,(CCOL)
 or (ix+19)
 ld c,a
 ret
; ---------------------------------------------------------------- lo que pasa pocas veces
@sec RARE
 ld hl,SALTA           ; para el truco de saltar de fase
 ld a,(hl)
 and a
 jr z,.s
 ld (hl),0
 ld a,1
 ld ($C0E4),a
.s: ld hl,$C0C8
 ld a,8
 cp (hl)
 jr nc,.t
 ld (hl),a
.t: ld a,($C002)
 and 3
 call z,HUD2
 ; alguien se ha quedado sin nada o esta esperando?
 ld a,($C500)
 and a
 jp z,DEADS
 ld hl,(OSH)
 ld a,(hl)
 and a
 jp z,DEADS
 ; rezagado
 ld a,(BLK)
 and a
 jr z,.nb
 dec a
 ld (BLK),a
 cp 40
 jr nc,.junta
.nb: ld hl,(OSH)
 ld de,6
 add hl,de
 ld a,(hl)
 call FUERA
 jr c,.f1
 ld a,($C506)
 call FUERA
 jr c,.f2
 xor a
 ld (OFFT),a
 ret
.f1: ld hl,OFFT
 inc (hl)
 ld a,(hl)
 cp 45
 ret c
 call SWITCH
 jr .warp
.f2: ld hl,OFFT
 inc (hl)
 ld a,(hl)
 cp 45
 ret c
 jr .warp
.junta: ld a,($C503)
 ld hl,(OSH)
 inc l
 inc l
 inc l
 cp (hl)
 call nc,SWITCH        ; el de la izquierda va con el otro
.warp: xor a
 ld (BLK),a
 ld (OFFT),a
 ld a,($C500)          ; solo si esta en condiciones
 inc a
 ret nz
 jp WARP
FUERA: sub $0C
 cp $E0
 ccf
 ret
; pone al jugador cargado donde esta el otro, con inmunidad
WARP: ld hl,(OSH)
 inc l
 inc l
 inc l
 ld a,(hl)
 ld ($C503),a
 inc l
 inc l
 inc l
 ld a,(hl)
 ld ($C506),a
 ld a,S_FL-6
 add a,l
 ld l,a
 ld a,(hl)
 ld ($C0FD),a
 xor a
 ld ($C504),a
 ld ($C507),a
 ld ($C50E),a
 ld ($C50D),a
 ld ($C50C),a
 ld hl,0
 ld ($C508),hl
 ld ($C50A),hl
 ld ($C0BC),a
 ld ($C0BF),a
 ld hl,INV0
 ld a,(CUR)
 add a,l
 ld l,a
 ld (hl),165
 ret
; jugador cargado, nuevo, junto al otro
PINIT: ld hl,$C500
 ld de,$C501
 ld bc,47
 ld (hl),0
 ldir
 ld hl,$C0BC
 ld de,$C0BD
 ld bc,8
 ld (hl),0
 ldir
 xor a
 ld ($C0D0),a
 ld ($C0D1),a
 ld ($C078),a
 ld a,$10
 ld ($C513),a
 ld a,$0D
 ld ($C518),a
 ld a,$FF
 ld ($CDB0),a
 ld ($C500),a
 jp WARP
SELCTX: ld hl,CUR
 cp (hl)
 ret z
 jp SWITCH
; a = jugador -> hl = su variable de la tabla hl
TAB: add a,l
 ld l,a
 ld a,(hl)
 and a
 ret
DEADS: xor a
 call UNOMUERE
 ld a,1
 call UNOMUERE
 ; queda alguien en pie?
 ld a,($C500)
 ld hl,(OSH)
 or (hl)
 jr z,.nadie
 xor a
 call VUELVE
 ld a,1
 call VUELVE
 ld a,($C500)          ; que quede cargado alguien vivo
 and a
 ret nz
 jp SWITCH
.nadie: ld hl,$003F
 ld ($C087),hl
 call $0342
 xor a
 ld (BN),a
 call HIDE
 ld a,(CUR)
 xor 1
 push af
 call SELCTX
 call HIDE
 pop af
 xor 1
 call SELCTX
 call $0E09
 call $0EB0
 ld a,(ACT0)
 ld hl,ACT1
 or (hl)
 jp z,$0E23            ; fin de partida
 call $0E82
 ld a,1
 ld ($C001),a
 ret
; objeto del jugador a: z si no esta
OBJ: ld hl,CUR
 cp (hl)
 ld hl,$C500
 jr z,.a
 ld hl,(OSH)
.a: ld a,(hl)
 and a
 ret
UNOMUERE: ld c,a
 ld hl,ACT0
 call TAB
 ret z
 ld a,c
 ld hl,WAIT0
 call TAB
 ret nz
 ld a,c
 call OBJ
 ret nz
 ld a,c
 ld hl,WAIT0
 add a,l
 ld l,a
 ld (hl),1
 ld hl,$CDA0
 ld a,c
 and a
 jr z,.v
 ld hl,LIV2
.v: dec (hl)
 jr nz,.q
 ld a,c
 ld hl,ACT0
 add a,l
 ld l,a
 ld (hl),0
 ld a,c
 ld hl,WAIT0
 add a,l
 ld l,a
 ld (hl),0
 ld a,$FF
 ld (HCO),a
.q: jp DLIV
VUELVE: ld c,a
 ld hl,WAIT0
 call TAB
 ret z
 ld a,c
 xor 1
 call OBJ              ; el otro, sano
 inc a
 ret nz
 ld a,c
 push bc
 call SELCTX
 call PINIT
 pop bc
 ld a,c
 ld hl,WAIT0
 add a,l
 ld l,a
 ld (hl),0
 ld a,$FF
 ld (HCO),a
 ret
; fin de fase: nadie se queda atras
REVIVE: ld b,2
.a: push bc
 ld a,(CUR)
 ld c,a
 ld hl,ACT0
 call TAB
 jr z,.sig
 ld a,c
 ld hl,WAIT0
 call TAB
 jr z,.viv
 ld (hl),0
 call PINIT
.viv: ld a,$FF
 ld ($C500),a
 ld a,($C078)
 cp 8
 jr c,.sig
 ld a,7
 ld ($C078),a
.sig: call SWITCH
 pop bc
 djnz .a
 ld a,(CUR)            ; cargado, uno que juegue
 ld hl,ACT0
 call TAB
 ret nz
 jp SWITCH
; ---------------------------------------------------------------- entrar o volver a mitad de partida. c = START pulsados
@sec JOIN
 ld a,($C001)
 cp 4
 ret nz
 ld a,($C0E4)
 and a
 ret nz
 ld a,($C030)
 and a
 ret z
 bit 1,c
 jr nz,.p2
 ld a,(ACT0)
 and a
 ret nz
 ld c,0
 jr .va
.p2: ld a,(ACT1)
 and a
 ret nz
 ld c,1
.va: ld a,(CUR)         ; el que esta, sano
 xor c
 ret z
 ld a,($C500)
 inc a
 ret nz
 ld a,($C030)
 sub 1
 daa
 ld ($C030),a
 push bc
 ld a,1
 ld (TWOP),a
 ld a,c
 and a
 jr nz,.n2
 ld a,($C024)
 ld ($CDA0),a
 ld de,$CDA7
 call $0F7F
 ld hl,$CE91
 xor a
 ld (hl),a
 inc l
 ld (hl),a
 inc l
 ld (hl),a
 ld d,9
 call $0048
 jr .ya
.n2: call NEW2
.ya: call HUDINI
 pop bc
 ld a,c
 ld hl,ACT0
 add a,l
 ld l,a
 ld (hl),1
 ld a,c
 ld hl,WAIT0
 add a,l
 ld l,a
 ld (hl),0
 ld a,c
 call SELCTX
 call HIDE
 call PINIT
 call SETPAL
 call DLIV
 ld a,$35
 jp $123C
; ---------------------------------------------------------------- empieza un tramo
@patch 0d5f | ld hl,0c0deh / ld (hl),078h / ret
 jp R_START
@res R_START
 ld hl,$C0DE
 ld (hl),$78
 ld a,(TWOP)
 and a
 ret z
 call B0SEL
 jp START2
@sec START2
 xor a
 ld (WAIT0),a
 ld (WAIT1),a
 ld (INV0),a
 ld (INV1),a
 ld (BLK),a
 ld (OFFT),a
 call HUDINI
 call SETPAL
 ld b,2
.a: push bc
 ld a,(CUR)
 ld hl,ACT0
 call TAB
 jr z,.no
 bit 0,b               ; al cargado ya lo ha creado el original
 call nz,$1F4B
 xor a
 ld ($C0D1),a
 ld a,(CUR)
 and a
 jr z,.x
 ld a,(ACT0)
 and a
 jr z,.x
 ld a,$58
 ld ($C503),a
.x: ld a,(CUR)
 and a
 call nz,HUECO
 pop bc
 push bc
 ld a,(CUR)
 ld hl,ACT0
 and (hl)              ; el cargado solo se vuelve a dibujar si se ha movido (P2 con P1)
 rrca
 or b
 and $81
 call nz,U2185
 jr .s
.no: xor a
 ld ($C500),a
 call HIDE
.s: call SWITCH
 call B0SEL
 pop bc
 djnz .a
 ld a,(CUR)
 ld hl,ACT0
 call TAB
 call z,SWITCH
 ld hl,0
 ld ($C067),hl
 call DLIV
 call HUD2
 call HUD2
 call HUD2
 jp COPY2
; ---------------------------------------------------------------- escena de fin de fase
@res R_CLRF
 ld a,($C0E5)
 rrca
 jp c,$7CAB            ; las de mapa no llevan muneco
 ld a,(OX)
 inc a
 jr z,.uno
 call SWITCH
 call B0SEL
 call ANDA
 call SWITCH
.uno: call $7CAB
 ld a,($C0E5)
 rrca
 ret c
 jp COPY2
@sec ANDA
 ld a,($C500)
 and a
 ret z
 ld ix,$C500
 ld iy,(SPB)
 ld a,($C0E5)
 and 3
 jr nz,.lado
 ld a,($C0E5)
 and a
 jr z,.lado
 ld a,(ix+6)           ; fases 5 y 9: suben
 cp $50
 jr z,.d
 jr c,.d
 dec (ix+6)
 jr .d
.lado: ld a,(ix+3)
 cp $58
 jr z,.d
 jr c,.der
 dec (ix+3)
 jr .d
.der: inc (ix+3)
.d: jp $2682
; ---------------------------------------------------------------- rotulos y continuar
@patch 0cf5 | ld a,(0c019h)
 call R_PLN
@res R_PLN
 ld a,(TWOP)
 and a
 jr z,.o
 pop hl
 ret
.o: ld a,($C019)
 ret
@patch 0e50 | ld a,(0c019h)
 call R_PLN2
@res R_PLN2
 ld a,(TWOP)
 and a
 jr z,.o
 pop hl
 ld d,0
 jp $0E5B
.o: ld a,($C019)
 ret
; pantalla de continuar a dos: el original pone siempre PUSH START y no borra INSERT COIN al meter la moneda
@patch 0e3f | ld de,00008h / call 00048h
 call R_PUS
@res R_PUS
 ld a,(TWOP)
 and a
 jr nz,.t
 ld de,8
 jp $0048
.t: pop hl
 jp $0E50
@patch 0ef8 | ld a,(0c10eh) / and a
 call R_CTN
@res R_CTN
 ld a,(TWOP)
 and a
 jr z,.o
 call B0SEL
 call CTX
.o: ld a,($C10E)
 and a
 ret
@sec CTX
 ld a,($C019)          ; 1 = es el paso previo a la firma de P2
 and a
 ret nz
 ld a,($C002)
 and 7
 ret nz
 ld b,2                ; b = letrero de los dos lados: 0 y 2 GAME OVER, 1 START
 ld a,($F80C)
 rlca
 jr nc,.l              ; sin continuar (DIP): solo GAME OVER
 ld de,TCOI
 ld a,($C030)
 and a
 jr z,.t
 ld de,TPUS
 ld a,($C002)
 rlca
 rlca
 and 1
 ld b,a
.t: push bc
 ld c,3
 ld hl,$E226
 call PRT
 ld hl,$E2AB
 ld de,TCRE
 call PRT
 ld a,($C030)
 rrca
 rrca
 rrca
 rrca
 call .n
 ld a,($C030)
 call .n
 pop bc
.l: ld hl,$E069
 ld de,TP1
 call PON
 ld hl,$E077
 ld de,TP2
 jp PON
.n: and $0F
 or $30
 ld (hl),a
 set 2,h
 ld (hl),c
 res 2,h
 inc hl
 ret
TCOI: db "    INSERT COIN    @"
TPUS: db "PUSH 1P OR 2P START@"
TCRE: db "CREDIT @"
@patch 0f46 | call 00f52h
 call R_CONT
@res R_CONT
 ld a,(TWOP)
 and a
 jp z,$0F52
 call B0SEL
 jp CONT2
@sec CONT2
 xor a
 ld ($C019),a
 ld a,($C003)
 rrca
 jr nc,.p2
 ld hl,$0001           ; ACT0=1, ACT1=0
 ld (ACT0),hl
 xor a
 call SELCTX
 jp $0F52
.p2: ld hl,$0100
 ld (ACT0),hl
 ld a,1
 call SELCTX
 xor a
 ld ($CDA0),a
 jp NEW2
@patch 0fc0 | ld e,01ah / call 00048h
 call R_NAM
@res R_NAM
 ld e,$1A
 call $0048
 ld a,(TWOP)
 and a
 ret z
 call B0SEL
 jp TURNO
@patch 0fec | ld a,(0c01ah)
 call R_GOE
@res R_GOE
 ld a,(TWOP)
 and a
 jr nz,.two
 ld a,($C01A)
 ret
.two: call B0SEL
 jp GOEND
@sec GOEND
 ld a,($C019)
 and a
 jr nz,.fin
 ld a,(P2IN)
 and a
 jr z,.fin
 pop hl                ; ahora firma P2 (dentro de 4 fotogramas, cuando se haya borrado la pantalla)
 ld a,1
 ld ($C019),a
 ld ($C042),a
 ld a,$3C
 ld ($C002),a
 ld a,5
 ld ($C001),a
 ret
.fin: xor a
 ld ($C019),a
 ld (TWOP),a
 ld (CUR),a
 call DEFPTR
 call PALORG
 xor a
 ret
; ---------------------------------------------------------------- marcador a dos
@patch 0:a0c8 | ld ix,0e05bh
 jp R_LIV
@res R_LIV
 ld a,(TWOP)
 and a
 jp nz,DLIV
 ld ix,$E05B
 jp $A0CC
@patch 06ce | ld a,09fh / ld (0e057h),a
 jp R_CAP0
@res R_CAP0
 ld a,(TWOP)
 and a
 jr nz,.t
 ld a,$9F
 ld ($E057),a
 jp $06D3
.t: xor a
 jp $06DE
@patch 06fd | ld a,09fh / ld (0e057h),a
 jp R_CAP1
@res R_CAP1
 ld a,(TWOP)
 and a
 jr nz,.t
 ld a,$9F
 ld ($E057),a
 jp $0702
.t: jp $070C
; hl = destino, de = texto acabado en @, c = color
@sec PRT
 ld a,(de)
 cp $40
 ret z
 ld (hl),a
 set 2,h
 ld (hl),c
 res 2,h
 inc de
 inc hl
 jr PRT
HUDINI: ld hl,$E048
 ld b,3
.f: push bc
 push hl
 ld b,24
.c: ld (hl),$20
 set 2,h
 ld (hl),0
 res 2,h
 inc hl
 djnz .c
 pop hl
 ld de,32
 add hl,de
 pop bc
 djnz .f
 ld hl,$E049
 ld (BARP),hl
 ld a,$FF
 ld (HC0),a
 ld (HC1),a
 ld (HCM),a
 ld (HCO),a
 ret
DLIV: ld a,($CDA0)
 ld hl,$E072
 ld de,ACT0
 call .u
 ld a,(LIV2)
 ld hl,$E075
 inc e
.u: ld b,a
 ld a,(de)
 and a
 ld a,b
 jr nz,.v
 ld (hl),$20            ; el que esta fuera no ensena vidas
 inc hl
 ld (hl),$20
 ret
.v: ld (hl),$29
 set 2,h
 ld (hl),3
 inc hl
 ld (hl),$0A
 res 2,h
 and a
 jr z,.p
 dec a
.p: cp 10
 jr c,.q
 ld a,9
.q: ld (hl),a
 ret
; energia del jugador a
@sec DMG
 ld hl,CUR
 cp (hl)
 ld hl,$C078
 jr z,.a
 ld hl,(OSH)
 ld a,S_DMG
 add a,l
 ld l,a
.a: ld a,(hl)
 cp 8
 ret c
 ld a,8
 ret
HUD2: ld a,(ACT0)
 and a
 jr z,.o0
 xor a
 call DMG
 ld c,a
 ld a,($C0C8)
 cp 8
 jr c,.l
 ld a,8
.l: ld b,a
 ld hl,HC0
 ld a,(hl)
 cp c
 jr nz,.d0
 ld a,(HCE)
 cp b
 jr nz,.d0
 ld a,($C0ED)
 ld hl,HCM
 cp (hl)
 jr z,.n0
.d0: ld a,c
 ld (HC0),a
 ld a,b
 ld (HCE),a
 ld a,($C0ED)
 ld (HCM),a
 ld hl,$E049
 ld a,c
 call BARRA
 ld a,$9F
 ld ($E051),a
 ld a,(HCM)
 and a
 ld de,TNO
 ld bc,$20BF
 jr z,.t
 ld de,TENE
 ld bc,$BFAF
.t: ld a,c
 ld ($E071),a
 ld a,b
 ld ($E091),a
 ld hl,$E082
 ld c,2
 jp PRT
.o0: ld a,($C0ED)       ; sin P1, la barra del enemigo sigue
 ld hl,HCM
 cp (hl)
 jr nz,.o1
 ld a,($C0C8)
 ld hl,HCE
 cp (hl)
 jr z,.n0
.o1: ld a,($C0C8)
 ld b,a
 ld c,8
 jr .d0
.n0: ld a,(ACT1)
 and a
 jr z,.fuera
 ld a,1
 call DMG
 ld hl,HC1
 cp (hl)
 jr z,.fuera
 ld (hl),a
 ld c,a
 ld hl,($C0C8)
 push hl
 ld hl,($C0ED)
 push hl
 xor a
 ld ($C0C8),a
 ld ($C0ED),a
 ld a,c
 ld hl,$E057
 call BARRA
 pop hl
 ld a,l
 ld ($C0ED),a
 pop hl
 ld a,l
 ld ($C0C8),a
 ld a,$9F
 ld ($E05F),a
 ld a,$BF
 ld ($E07F),a
 ret
; letreros del que esta fuera
.fuera: ld a,($C002)
 rlca
 rlca
 and 1
 ld c,a
 ld a,($C030)
 and a
 jr nz,.cr
 ld c,2
.cr: ld a,(HCO)
 cp c
 ret z
 ld a,c
 ld (HCO),a
 ld b,a
 ld a,(ACT0)
 and a
 jr nz,.f2
 ld hl,$E069
 ld de,TP1
 call PON
.f2: ld a,(ACT1)
 and a
 ret nz
 ld a,(TWOP)
 and a
 ret z
 ld hl,$E077
 ld de,TP2
PON: bit 0,b
 jr nz,.z
 ld de,TGO
.z: push hl
 ld a,l                ; fila de arriba vacia
 sub 32
 ld l,a
 push bc
 ld b,9
.y: ld (hl),$20
 inc l
 djnz .y
 pop bc
 pop hl
 push bc
 ld c,3
 call PRT
 pop bc
 ld a,$FF
 ld (HC0),a
 ld (HC1),a
 ret
; a = golpes recibidos, hl = sitio
BARRA: ld (BARP),hl
 ld hl,($C078)
 push hl
 ld ($C078),a
 call $8800
 pop hl
 ld a,l
 ld ($C078),a
 ld hl,$E049
 ld (BARP),hl
 ret
TURNO: ld de,$A3FD       ; de quien es el turno de firmar ("PLAYER 1" / "PLAYER 2" del original)
 ld a,($C019)
 rrca
 jr nc,.a
 ld de,$A409
.a: ld hl,$E2EC
 ld c,3
 jp PRT
TENE: db "ENEMY@"
TNO: db "     @"
TGO: db "GAME OVER@"
TP1: db "1P START @"
TP2: db "2P START @"
; ---------------------------------------------------------------- paletas (sprites: F280 / F680)
; P2 usa la 7 (ronda final) y, en las fases 11 y 12, la 3 (monstruos de las cuevas)
@sec SETPAL
 call PALORG
 ld a,($CDAC)
 cp 10
 ld hl,$F2F0
 ld a,$0E
 jr c,.p
 ld hl,$F2B0
 ld a,$06
.p: ld (COL2),a
 ld b,a
 ld a,(CUR)
 and a
 jr z,.q
 ld a,b
 ld (CCOL),a
.q: ld de,PAL2
 jr PALPON
PALORG: ld hl,$F2F0
 ld de,PAL7
 call PALPON
 ld hl,$F2B0
 ld de,PAL3
PALPON: ld b,16
.a: ld a,(de)
 inc de
 ld (hl),a
 set 2,h
 ld a,(de)
 inc de
 ld (hl),a
 res 2,h
 inc l
 djnz .a
 ret
PAL2: db $DF,$F0,$20,$00,$EC,$A0,$C9,$70,$74,$40,$A7,$50,$60,$00,$B6,$00,$A0,$10,$07,$A0,$73,$00,$D2,$20,$D8,$00,$FB,$20,$0A,$A0,$00,$00
PAL3: db $04,$40,$20,$00,$D9,$70,$85,$00,$A7,$50,$A0,$00,$60,$00,$77,$70,$55,$50,$44,$40,$99,$90,$09,$60,$07,$40,$05,$40,$BB,$B0,$00,$00
PAL7: db $DF,$F0,$20,$00,$EC,$A0,$C9,$70,$97,$50,$74,$40,$16,$40,$88,$80,$55,$50,$C0,$50,$90,$50,$BC,$A0,$89,$80,$77,$60,$65,$40,$00,$00
