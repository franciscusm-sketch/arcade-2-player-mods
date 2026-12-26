; ============================================================================
; ARKANOID (World, older) - 2 jugadores simultaneos. Fuente del parche.
; El bucle de partida original corre dos veces por fotograma, una por jugador,
; con su contexto (Vaus, 3 bolas, disparos, capsula activa, boton, dial, vidas).
; ============================================================================
CT1 equ $c150          ; contexto P1 (102 bytes)
CT2 equ $c1c0          ; contexto P2
CT0 equ $c230          ; plantilla: contexto recien nacido
CTL equ 102
; desplazamientos dentro del contexto
O43A equ 3             ; c43a,c43b posicion del Vaus
O444 equ 13            ; posicion de la bola 1
O461 equ 42
O47C equ 56
O47D equ 57            ; sombras (2)
O4A5 equ 65            ; bolas (3)
O4B1 equ 77            ; Vaus (3)
O4C0 equ 89
O659 equ 90
OTPL equ 96            ; hasta aqui se copia la plantilla
OED9 equ 96
O485 equ 97
OED7 equ 101           ; vidas
; variables
TWO equ $c2a0          ; 1 = partida a dos
CUR equ $c2a1          ; contexto cargado
DST equ $c2a2          ; [2] 0 vivo, 1 explota, 2 espera, FF fuera
DTM equ $c2a4          ; [2] contador del estado
INVT equ $c2a6         ; [2] inmunidad
DR1 equ $c2a8          ; dial leido por la IRQ
DR2 equ $c2a9
BOLD equ $c2aa         ; [2]
PEND equ $c2ac         ; [2]
AUT equ $c2ae          ; [3] quien mato a cada enemigo
CAPN equ $c2b1
CAPREQ equ $c2b2
MIXT equ $c2b3
FRC equ $c2b4
OLD2 equ $c2b5         ; [2]
STPREV equ $c2b7
CWHO equ $c2b8
INS equ $c2b9
ICOF equ $c2ba
ROT equ $c2bb
LATE equ $c3b8
HTG equ $c3b9
NA equ $c2bc
NB equ $c2bd
NC_ equ $c2be
MCOL equ $c2bf
CAPSP equ $c2c0        ; [4]
CAPSH equ $c2c4        ; [4]
SPB equ $c2c8          ; [64] lista de sprites que copia la IRQ
LA equ $c308           ; [16*4]
LB equ $c348           ; [10*4]
LC_ equ $c370          ; [8*4]
BGS equ $c390          ; [40] fondo bajo las vidas
X1 equ $58
X2 equ $a0
; ---------------------------------------------------------------- ganchos
@patch 0057 | call 000a9h
 call RUNT
@patch 063c | call 02270h
 call ICSAV
@patch 06cb | ld (0c43ah),a
 call SETP
@patch 0754 | call 0ca8h
 call INITP
@patch 0845 | call 0ee4h
 call BOOM
@patch 085c | ld hl,0c46ah
 call PASS
@patch 0885 | call 0512ch
 call LCAP
@patch 099d | call 0ca8h
 call ENDP
@patch 0ab8 | ld a,0ffh / ld (0ef62h),a
 jp DEAD
@patch 0d8e | call 0eabh
 call EXDRW
@patch 0da6 | call 02723h
 call BOTH
@patch 0e66 | call 0e81h
 call ANI
@patch 127f | call 01318h
 call PADL
@patch 15f8 | ld de,0c47ch
 call GETDE
@patch 1652 | ld a,(0ef66h)
 call IRQT
@patch 23bf | call 02785h
 call EXT2
@patch 23c5 | call 0259fh
 call HDR
@patch 27cf | call 02270h
 call ICIRQ
@patch 3c98 | call 02723h
 call EPTS
@patch 3977 | call 02723h
 call EPTS
@patch 3ec7 | ld a,(0c43bh)
 call PUERTA
@patch 545d | call 02270h
 call ICONS
@patch 598c | ld (0c658h),a
 call SETCAP
@patch 88dc | call 02270h
 call ICSAV
@patch 8936 | call 08d54h
 call DOHV
@patch 893c | call 08c0ah
 call DOHB
@patch 8a78 | call 08b58h
 call ENDM
@patch 8b34 | call 0a5a6h
 call ENDS
@patch 9264 | ld (0ef66h),a
 call DEMO
@patch 9351 | ld (0ed6fh),a
 call STARTG
@patch 9575 | call z,09774h
 call z,GOVER
@patch 9c55 | ld a,(0d010h) / bit 0,a
 call CONTB
@patch 9ca3 | call 09ce8h
 call CONT2
@patch 9f36 | ld hl,0a097h
 call HSTX
@patch a296 | ld a,(0bfffh)
 jp $a2a4
; ---------------------------------------------------------------- contexto
@sec SAVE              ; vivo -> DE
 ld hl,$c437
 ld bc,55
 call LDI16+18
 ld a,($c47a)
 ld (de),a
 inc de
 ld hl,$c47c
 ld bc,9
 call LDI16+14
 ld hl,$c4a5
 ld bc,24
 call LDI16+16
 ld a,($c4c0)
 ld (de),a
 inc de
 ld a,($c659)
 ld (de),a
 inc de
 ld hl,$c665
 ld c,4
 call LDI16+24
 ld a,($ef63)
 ld (de),a
 inc de
 ld a,($ed09)
 ld (de),a
 inc de
 ld hl,$c485
 ld c,4
 call LDI16+24
 ld a,($ed71)
 ld (de),a
 ret
@sec LOAD              ; HL -> vivo
 call LOADT
 ld a,(hl)
 inc hl
 ld ($ed09),a
 ld de,$c485
 ld bc,4
 call LDI16+24
 ld a,(hl)
 ld ($ed71),a
 ret
LOADT:
 ld de,$c437
 ld bc,55
 call LDI16+18
 ld a,(hl)
 inc hl
 ld ($c47a),a
 ld de,$c47c
 ld bc,9
 call LDI16+14
 ld de,$c4a5
 ld bc,24
 call LDI16+16
 ld a,(hl)
 inc hl
 ld ($c4c0),a
 ld a,(hl)
 inc hl
 ld ($c659),a
 ld de,$c665
 ld c,4
 call LDI16+24
 ld a,(hl)
 inc hl
 ld ($ef63),a
 ret
@sec LDI16            ; copia desenrollada; se entra a mitad
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 ldi
 jp pe,LDI16
 ret
@sec SETC              ; A = contexto que se quiere cargado
 ld hl,CUR
 cp (hl)
 ret z
 push af
 call SAVCUR
 pop af
 ld (CUR),a
 push af
 add a,a
 or 4
 ld ($ed6f),a
 pop af
 call CTP
 jp LOAD
@sec SAVCUR
 ld a,(CUR)
 call CTP
 ex de,hl
 jp SAVE
@sec CTP               ; A=n -> HL = contexto n (no toca BC, DE)
 and a
 ld hl,CT1
 ret z
 ld hl,CT2
 ret
@sec DSTP              ; A=n -> HL = &DST[n], A = DST[n]
 ld hl,DST
 add a,l
 ld l,a
 ld a,(hl)
 ret
@sec LIVP              ; A=n -> HL = &vidas[n]
 ld hl,CUR
 cp (hl)
 ld hl,$ed71
 ret z
 and a
 ld hl,CT1+OED7
 ret z
 ld hl,CT2+OED7
 ret
@sec LIVT              ; A = vidas iniciales segun DIP
 push hl
 ld a,($c4c1)
 and $20
 rlca
 rlca
 rlca
 ld hl,$9a28
 call $2050
 ld a,(hl)
 pop hl
 ret
; ---------------------------------------------------------------- interrupcion
@sec RUNT              ; a dos: si la vuelta se paso, la siguiente no espera otro fotograma
 call $00a9
 ld a,(TWO)
 and a
 ret z
 ld hl,LATE
 ld a,(hl)
 and a
 ret z
 ld (hl),0
 jp $00a9
@sec GETDE
 ld de,$c47c
 ld a,(TWO)
 and a
 ret z
 ld de,DR1
 ret
@sec IRQT
 ld a,(TWO)
 and a
 jr nz,.two
 ld a,($ef66)
 ret
.two:
 pop hl
 ld a,(MIXT)
 and a
 jr z,.fuera
 ld c,a
 ld a,($c47b)       ; en la muerte de Doh se queda la ultima lista
 bit 6,a
 jr z,.dec
 ld a,($ecfd)
 and a
 jr z,.cop
.dec:
 dec c
 ld a,c
 ld (MIXT),a
.cop:
 ld hl,SPB
 ld de,$e800
 ld bc,64
 ldir
 jr .dial
.fuera:                ; menus: el dial del que manda
 ld a,(INS)
 and a
 ld a,(DR1)
 jr z,.p1
 ld a,(DR2)
.p1:
 ld ($c47c),a
 ; escenas: detras del Vaus que huye (huecos 6-9) va el de P2 (10-13)
 ld a,($e81a)
 and $f8
 cp $60
 jr nz,.dial
 ld a,($e830)
 and a
 jr nz,.dial
 ld hl,$e818
 ld de,$e828
 ld b,4
.vs:
 ld a,(hl)
 and a
 jr z,.v0
 add a,6
.v0:
 ld (de),a
 inc hl
 inc de
 ld a,(hl)
 add a,20
 ld (de),a
 inc hl
 inc de
 ld a,(hl)
 and 7
 or $f0
 ld (de),a
 inc hl
 inc de
 ld a,(hl)
 ld (de),a
 inc hl
 inc de
 djnz .vs
.dial:
 ld a,($c4c4)
 and a
 jr z,.bot
 ld a,($c47b)
 or 4
 ld ($d008),a
 ld hl,$d00c
.w1:
 bit 6,(hl)
 jr z,.w1
 ld a,($c4c7)
 inc a
 ld ($c4c7),a
 push hl
 ld hl,$7e98
 call $2050
 ld a,$16
 add a,(hl)
 pop hl
 ld ($d018),a
.w2:
 bit 6,(hl)
 jr z,.w2
 xor a
 ld ($d018),a
.w3:
 bit 6,(hl)
 jr z,.w3
.w4:
 bit 7,(hl)
 jr nz,.w4
 ld a,($d018)
 ld b,a
.w5:
 bit 7,(hl)
 jr nz,.w5
 ld a,($d018)
 add a,b
 ld (DR2),a
.bot:
 ld a,($d010)
 ld c,a
 and 1
 ld hl,BOLD
 call .bt
 ld a,c
 rrca
 rrca
 and 1
 ld hl,BOLD+1
 call .bt
 ld a,($c47b)      ; (el original compara aqui su propio codigo: se ahorra)
 ld ($d008),a
 ld a,($c3e0)
 and a
 ret nz
 ld a,1
 ld (LATE),a        ; la vuelta anterior no ha terminado
 ret
.bt:
 cp (hl)
 ret z
 ld (hl),a
 inc hl
 inc hl
 or $80
 ld (hl),a
 ret
; ---------------------------------------------------------------- inicio de partida
@sec STARTG            ; A = ed6f que pondria el original (4 = uno, 5 = dos)
 bit 0,a
 jr nz,.dos
 ld ($ed6f),a
 xor a
 ld (TWO),a
 ret
.dos:
 call NEW2
 xor a
 ld (DST),a
 ld (DST+1),a
 call LIVT
 ld (CT2+OED7),a
 inc a
 call ZSC
 ld a,4
 ld ($ed6f),a
 ret
@sec NEW2              ; pone en marcha el modo a dos
 ld hl,CUR
 ld de,CUR+1
 ld bc,30
 ld (hl),0
 ldir
 ld hl,CT2
 ld de,CT2+1
 ld c,CTL-1
 ld (hl),b
 ldir
 ld a,($c47c)
 ld (DR1),a
 ld (DR2),a
 ld a,1
 ld (BOLD),a
 ld (BOLD+1),a
 ld (TWO),a
 ld hl,CAPSP
 ld b,8
.z:
 ld (hl),0
 inc hl
 djnz .z
 ld hl,$ffff
 ld (AUT),hl
 ld a,l
 ld (AUT+2),a
 ret
@sec DEMO
 ld ($ef66),a
 xor a
 ld (TWO),a
 inc a
 ret
@sec SETP              ; posicion inicial de P1
 push af
 ld a,(TWO)
 and a
 ld a,X1
 jr nz,.p
 pop af
 push af
.p:
 ld ($c43a),a
 pop af
 ret
@sec ANI               ; aparicion del Vaus al empezar ronda
 call $0e81
 ld a,(TWO)
 and a
 ret z
 push bc
 call SAVCUR
 ld hl,CT1
 ld de,CT2
 ld bc,OED7
 ldir
 ld hl,CT2
 ld a,X2-X1
 call SHIFT
 call MIX
 pop bc
 ret
@sec SHIFT             ; HL = contexto, A = desplazamiento
 push ix
 push hl
 pop ix
 ld c,a
 ld a,(ix+3)
 add a,c
 ld (ix+3),a
 ld a,(ix+4)
 add a,c
 ld (ix+4),a
 ld a,(ix+58)
 add a,c
 ld (ix+58),a
 ld a,(ix+62)
 add a,c
 ld (ix+62),a
 ld a,(ix+66)
 add a,c
 ld (ix+66),a
 ld a,(ix+78)
 add a,c
 ld (ix+78),a
 ld a,(ix+82)
 add a,c
 ld (ix+82),a
 pop ix
 ret
@sec INITP             ; fin de la preparacion de la ronda
 call $0ca8
 push ix
 ld de,CT0
 call SAVE
 xor a
 ld (CUR),a
 ld (CAPREQ),a
 ld (INVT),a
 ld (INVT+1),a
 ld hl,CAPSP
 ld b,8
.z:
 ld (hl),a
 inc hl
 djnz .z
 ld a,(TWO)
 and a
 jr z,.fin
 ld hl,CT0
 ld de,CT2
 ld bc,OED7
 ldir
 ld hl,CT2
 ld a,X2-X1
 call SHIFT
 ld a,(DR1)
 ld ($c47c),a
 ld ($c461),a
 ld a,(DR2)
 ld (CT2+O47C),a
 ld (CT2+O461),a
 ld a,$ff
 ld ($c4c0),a
 ld (CT2+O4C0),a
 ld hl,$ffff
 ld (AUT),hl
 ld (AUT+1),hl
 ld a,($ed71)
 ld hl,DST
 call .st
 ld a,(CT2+OED7)
 ld hl,DST+1
 call .st
 call MIXS
.fin:
 pop ix
 ret
.st:                   ; quien estaba a medio morir empieza vivo si le quedan vidas
 inc (hl)
 jr z,.no
 and a
 jr z,.no
 ld (hl),0
 ret
.no:
 ld (hl),$ff
 ret
@sec BOOM
 ld a,(TWO)
 and a
 jp z,$0ee4
 xor a              ; las explosiones ya se han visto
 ld (MIXT),a
 ld a,3
 rst $08
 jp $21d0
; ---------------------------------------------------------------- bucle de partida
@sec PASS
 ld a,(TWO)
 and a
 jr nz,.t
 call JOIN1
.vivo:
 ld hl,$c46a
 ret
.t:
 ld a,(CUR)
 and a
 call z,FSTART
 ld a,(CUR)
 call DSTP
 and a
 jr z,.vivo
 pop de
 call DSTEP
 ld hl,$09a0
 push hl
 jp ENDP2
@sec ENDP
 call $0ca8
ENDP2:
 ld a,(TWO)
 and a
 ret z
 call AUTH
 ld a,(CUR)
 and a
 jr nz,.fin
 inc a
 call SETC
 pop de
 jp $085c
.fin:
 xor a
 call SETC
 ld a,($ef62)
 and a
 jp z,MIX
 ld a,1
 ld ($ed71),a       ; nadie en pie: el original termina la partida
 ret
@sec AUTH              ; apunta quien ha tocado a cada enemigo
 ld a,(CUR)
 ld c,a
 ld hl,$c4fe
 ld de,AUT
 ld b,3
.l:
 bit 4,(hl)
 jr nz,.m
 ld a,$ff
 jr .p
.m:
 ld a,(de)
 inc a
 jr nz,.n
 ld a,c
.p:
 ld (de),a
.n:
 inc hl
 inc hl
 inc hl
 inc de
 djnz .l
 ret
@sec EPTS              ; puntos de un enemigo (DE) para quien lo mato
 ld a,(TWO)
 and a
 jp z,$2723
 push hl
 ld a,($c4fb)
 ld hl,AUT
 cp $fe
 jr z,.k
 inc hl
 cp 1
 jr z,.k
 inc hl
.k:
 ld a,(hl)
 pop hl
 dec a
 jp nz,$2723
 ld a,6
 ld ($ed6f),a
 call $2723
 ld a,4
 ld ($ed6f),a
 ret
@sec PUERTA            ; por que puerta sale un enemigo: mira a uno de los que juegan
 ld a,(TWO)
 and a
 jr z,.p1
 ld a,(DST+1)
 inc a
 jr z,.p1
 ld a,(DST)
 inc a
 jr z,.p2
 ld a,(FRC)
 and $20
 jr z,.p1
.p2:
 ld a,(CT2+O43A+1)
 ret
.p1:
 ld a,($c43b)
 ret
@sec BOTH              ; premio de salida: para los dos
 call $2723
 ld a,(TWO)
 and a
 ret z
 ld a,(CUR)
 xor 1
 push hl
 call DSTP
 pop hl
 inc a
 ret z
 ld a,($ed6f)
 xor 2
 ld ($ed6f),a
 call $2723
 xor 2
 ld ($ed6f),a
 ret
@sec EXDRW
 call $0eab
 ld a,(TWO)
 and a
 ret z
 push ix
 call MIXS
 pop ix
 ret
@sec DEAD
 ld a,(TWO)
 and a
 jr nz,.t
 ld a,$ff
 ld ($ef62),a
 ret
.t:
 ld a,(CUR)
KILL:                  ; A = jugador
 call DSTP
 and a
 ret nz
 inc (hl)
 inc hl
 inc hl
 ld (hl),0
 ret
@sec FSTART            ; una vez por fotograma, con P1 cargado
 ld a,(DR1)
 ld ($c47c),a
 ld a,(DR2)
 ld (CT2+O47C),a
 ld hl,PEND
 ld de,$c4c0
 call .pe
 inc hl
 ld de,CT2+O4C0
 call .pe
 ld hl,FRC
 inc (hl)
 ld hl,INVT
 call .iv
 inc hl
 call .iv
 ; quien puede coger la capsula
 ld a,(DST)
 and a
 ld a,1
 jr nz,.cn
 ld a,(DST+1)
 and a
 ld a,0
 jr nz,.cn
 ld hl,($c65b)
 inc hl
 ld c,(hl)
 ld hl,(CT2+O43A)
 call OVC
 ld a,0
 jr nc,.cn
 ld hl,($c43a)
 call OVC
 ld a,1
 jr nc,.cn
 ld a,(FRC)
 and 1
.cn:
 ld (CAPN),a
 ; START de quien esta fuera
 ld a,($d00c)
 cpl
 and 3
 ld b,a
 ld hl,STPREV
 ld a,(hl)
 cpl
 and b
 ld (hl),b
 ld b,a
 bit 0,b
 ld a,0
 call nz,.jo
 bit 1,b
 ld a,1
 call nz,.jo
 ld a,(FRC)
 and $3f
 ret nz
 ld a,(DST)
 inc a
 ld a,0
 call z,OUTT
 ld a,(DST+1)
 inc a
 ld a,1
 call z,OUTT
 ret
.jo:
 ld c,a
 call DSTP
 inc a
 ret nz
 ld hl,$c432
 ld a,(hl)
 and a
 ret z
 dec (hl)
 ld a,c
 push bc
 call JOINN
 pop bc
 ret
.pe:
 ld a,(hl)
 bit 7,a
 ret z
 ld (hl),0
 and 1
 or $fe
 ld (de),a
 ret
.iv:
 ld a,(hl)
 and a
 ret z
 dec (hl)
 ret
@sec OVC               ; L,H = c43a,c43b; C = y de la capsula -> CY si se tocan
 ld a,l
 add a,4
 cp c
 jr c,.no
 ld a,h
 sub 4
 cp c
 ret
.no:
 and a
 ret
@sec DSTEP             ; jugador cargado que no esta vivo
 ld a,(CUR)
 call DSTP
 inc a
 ret z
 cp 3
 jr z,.esp
 inc hl
 inc hl
 ld a,(hl)
 inc (hl)
 and a
 jr nz,.e1
 push hl
 call CLRP
 ld a,$1a
 call $67ae
 pop hl
 xor a
.e1:
 ld hl,$0f20
 cp 10
 ld bc,$5000
 jr c,.v
 ld hl,$1060
 cp 15
 ld bc,$4800
 jr c,.v
 ld hl,$1080
 cp 25
 ld bc,$6000
 jr c,.v
 cp 35
 ld de,$0faf
 ld c,0
 jr c,.g
 cp 45
 ld de,$0fbc
 ld c,6
 jr c,.g
 call CLRP
 ld a,(CUR)
 call DSTP
 inc (hl)
 inc hl
 inc hl
 ld (hl),0
 ld hl,$ed71
 dec (hl)
 jp ICONS
.v:
 ld a,b
 jp $0e81
.g:
 push de
 ld hl,$10a0
 push bc
 call $20ba
 pop bc
 ld a,l
 add a,c
 ld c,a
 ld a,h
 ld ($c46e),a
 ld hl,$c4a5
 ld b,6
 pop de
 jp $0f83
.esp:
 push hl
 inc hl
 inc hl
 inc (hl)
 ld a,(hl)
 pop hl
 cp 40
 ret c
 ld a,($ed71)
 and a
 jr z,.fuera
 ; renace junto al companero, con la ronda como esta
 ld (hl),0
 ld bc,INVT-DST
 add hl,bc
 ld (hl),120
 ld hl,CT0
 call LOADT
 ld a,($ed72)
 cp $20
 jr z,.doh
 ld hl,0
 ld ($c485),hl
 ld ($c487),hl
.doh:
 ld a,(CUR)
 and a
 ld a,(DR1)
 ld b,X1
 jr z,.p1
 ld a,(DR2)
 ld b,X2
.p1:
 ld ($c47c),a
 ld ($c461),a
 ld a,$ff
 ld ($c4c0),a
 ld a,(CT0+O43A)
 ld c,a
 ld a,b
 sub c
 push af
 call SAVCUR
 ld a,(CUR)
 call CTP
 pop af
 push hl
 call SHIFT
 pop hl
 jp LOADT
.fuera:
 ld (hl),$ff
 ld a,(CUR)
 xor 1
 call DSTP
 inc a
 jr nz,.uno
 dec a
 ld ($ef62),a
 ret
.uno:
 ld a,(CUR)
 jp OUTT
@sec CLRP              ; borra bolas, disparos y sprites del cargado
 ld hl,$c46b
 ld b,3
 call .z
 ld hl,$c47d
 ld b,8
 call .z
 ld hl,$c4a5
 ld b,24
 call .z
 ld hl,$c665
 ld b,4
 call .z
 ld a,($ed72)
 cp $20
 ret z
 ld hl,$c485
 ld b,4
.z:
 ld (hl),0
 inc hl
 djnz .z
 ret
; ---------------------------------------------------------------- entrar a mitad
@sec JOIN1             ; partida de uno: START2 con credito mete a P2
 ld a,($d00c)
 bit 1,a
 ret nz
 ld a,($ef66)
 and a
 ret nz
 ld hl,$c432
 ld a,(hl)
 and a
 ret z
 dec (hl)
 call NEW2
 ld a,2
 ld (STPREV),a
 ld a,($c658)       ; capsula en el aire: pasa a sus sprites propios
 bit 7,a
 jr z,.nc
 ld hl,($c65b)
 ld de,CAPSP
 ld bc,4
 ldir
 ld hl,($c65d)
 ld c,4
 ldir
 ld hl,($c65b)
 call .z4
 ld hl,($c65d)
 call .z4
 ld hl,CAPSP
 ld ($c65b),hl
 ld hl,CAPSH
 ld ($c65d),hl
.nc:
 ld a,1
 jr JOINN
.z4:
 ld b,4
.z:
 ld (hl),0
 inc hl
 djnz .z
 ret
JOINN:                 ; A = jugador que entra; P1 cargado
 ld c,a
 call DSTP
 ld (hl),2
 inc hl
 inc hl
 ld (hl),0
 ld a,c
 call LIVP
 call LIVT
 ld (hl),a
 ld a,c
 call ZSC
 ld a,1
 ld ($c4d5),a
 ld a,$10
 call $67ae
 jp ICONS
@sec ZSC               ; puntos y vidas extra a cero para el jugador A
 and a
 jr nz,.p2
 ld hl,0
 ld ($c4d7),hl
 ld ($c4d8),hl
 xor a
 ld ($ef68),a
 ld ($ef6a),a
 ld hl,$2000
 ld ($ef6c),hl
 ret
.p2:
 ld hl,0
 ld ($c4db),hl
 ld ($c4dc),hl
 xor a
 ld ($ef69),a
 ld ($ef6b),a
 ld hl,$2000
 ld ($ef6e),hl
 ret
; ---------------------------------------------------------------- marcador y vidas
@sec ICSAV             ; tras pintar el fondo: guarda lo que hay debajo
 xor a
 ld (MIXT),a
 ld de,BGS
 ld hl,$e73e
 call .s
 ld hl,$e33e
 call .s
 jp ICONS
.s:
 ld b,10
.l:
 ld a,(hl)
 ld (de),a
 inc de
 inc hl
 ld a,(hl)
 ld (de),a
 inc de
 call $2103
 djnz .l
 ret
@sec ICIRQ
 ld a,(TWO)
 and a
 jp z,$2270
 ld (ICOF),a
 ret
@sec ICONS
 ld a,(TWO)
 and a
 jp z,$2270
 ld hl,$ed71
 ld a,(hl)
 push af
 ld (hl),1
 call $2270         ; con 1 vida no dibuja y deja en DE el icono
 pop af
 ld ($ed71),a
 push de
 ld de,BGS
 ld hl,$e73e
 call .r
 ld hl,$e33e
 call .r
 pop de
 xor a
 call .n
 jr z,.d2
 ld hl,$e73e
.l1:
 call .ic
 djnz .l1
.d2:
 ld a,1
 call .n
 ret z
 ld hl,$e13e
.l2:
 push hl
 call .ic
 pop hl
 push de
 ld de,$0080
 add hl,de
 pop de
 djnz .l2
 ret
.ic:
 push de
 call $22bb
 dec de
 call $22bb
 pop de
 ret
.n:                    ; A=n -> B iconos, Z si ninguno
 ld c,a
 call DSTP
 inc a
 ret z
 ld a,c
 call LIVP
 ld a,(hl)
 and a
 ret z
 dec a
 ret z
 cp 6
 jr c,.k
 ld a,5
.k:
 ld b,a
 and a
 ret
.r:
 ld b,10
.q:
 ld a,(de)
 ld (hl),a
 inc de
 inc hl
 ld a,(de)
 ld (hl),a
 inc de
 call $2103
 djnz .q
 ret
@sec OUTT              ; aviso del que esta fuera: GAME OVER / PUSH
 ld hl,$e73e
 ld de,TP1
 and a
 jr z,.a
 ld hl,$e33e
 ld de,TP2
.a:
 ld a,($c432)
 and a
 jr z,.g
 ld a,(FRC)
 bit 6,a
 jr nz,.w
.g:
 ld de,TGO
.w:
 xor a
 jp $21f1
TGO:
 db 9,"GAME OVER"
TP1:
 db 9,"PUSH 1UP "
TP2:
 db 9,"PUSH 2UP "
@sec EXT2              ; vidas extra por puntos, cada uno las suyas
 ld a,(TWO)
 and a
 jp z,$2785
 ld a,($ed6f)
 push af
 xor a
 call .e
 ld a,1
 call .e
 pop af
 ld ($ed6f),a
 ld hl,ICOF
 ld a,(hl)
 and a
 ret z
 ld (hl),0
 jp ICONS
.e:
 ld c,a
 add a,a
 or 4
 ld ($ed6f),a
 ld a,c
 call LIVP
 push hl
 call .sw
 call $2785
 pop hl
.sw:
 ld a,($ed71)
 ld b,(hl)
 ld (hl),a
 ld a,b
 ld ($ed71),a
 ret
@sec HDR               ; marcador de los dos
 ld a,(TWO)
 and a
 jp z,$259f
 ld hl,HTG
 inc (hl)
 bit 0,(hl)
 ret nz
 ld a,($ed6f)
 push af
 and 4
 jr z,.no           ; fin de partida
 ld a,6
 ld ($ed6f),a
 ld a,($ef66)
 and a
 call z,$274a
 ld a,5
 ld ($ed6f),a
.no:
 call $259f
 ld a,($c4d5)
 bit 0,a
 jr z,.f
 ld a,($c4d6)
 ld hl,$e1c0
 ld de,$26f6
 cp $19
 jr z,.bo
 and a
 jr nz,.f
 inc a
 call $21f1
 jr .f
.bo:
 call $221c
.f:
 pop af
 ld ($ed6f),a
 ret
; ---------------------------------------------------------------- capsulas y bolas
@sec LCAP
 ld a,(TWO)
 and a
 jp z,$512c
 call $5140
 ld hl,CAPN
 ld a,(CUR)
 cp (hl)
 ret nz
 ld a,($c658)
 bit 7,a
 jp nz,$5329
 ld hl,CAPREQ
 ld a,(hl)
 and a
 ret z
 ld (hl),0
 ld hl,CAPSH
 ld ($c65d),hl
 ld hl,CAPSP
 ld ($c65b),hl
 jp $52a4
@sec SETCAP
 push hl
 ld hl,$c658
 push af
 ld a,(TWO)
 and a
 jr z,.n
 pop af
 push af
 cp (hl)
 jr z,.n
 ld a,1
 ld (CAPREQ),a
.n:
 pop af
 ld (hl),a
 pop hl
 ret
@sec PADL              ; la bola bota tambien en el Vaus del companero
 ld a,(TWO)
 and a
 jr z,.nor
 bit 7,(ix+6)
 jr nz,.nor
 ld a,(hl)
 cp $e4
 jr c,.nor
 cp $ec
 jr nc,.nor
 push hl
 inc hl
 ld c,(hl)
 ld hl,($c43a)
 call .ov
 jr c,.no2
 ld a,(CUR)
 xor 1
 ld b,a
 call DSTP
 and a
 jr nz,.no2
 ld a,b
 call CTP
 push hl
 pop iy
 ld l,(iy+3)
 ld h,(iy+4)
 call .ov
 jr nc,.no2
 ex (sp),hl         ; HL = bola, pila = pareja del companero
 ex de,hl
 pop hl
 ld bc,($c43a)
 push bc
 ld ($c43a),hl
 ld a,($c461)
 ld b,a
 ld a,($c47c)
 ld c,a
 push bc
 ld a,($c659)
 push af
 ld a,(iy+42)
 ld ($c461),a
 ld a,(iy+56)
 ld ($c47c),a
 xor a
 ld ($c659),a
 ex de,hl
 call $1318
 pop af
 ld ($c659),a
 pop bc
 ld a,b
 ld ($c461),a
 ld a,c
 ld ($c47c),a
 pop bc
 ld ($c43a),bc
 ret
.no2:
 pop hl
.nor:
 jp $1318
.ov:
 ld a,l
 add a,$0c
 cp c
 jr c,.f
 ld a,h
 sub 4
 cp c
 ret
.f:
 and a
 ret
; ---------------------------------------------------------------- Doh
@sec DOHV              ; disparos de Doh contra los dos Vaus
 ld a,(TWO)
 and a
 jp z,$8d54
 ld a,($ef62)
 and a
 ret nz
 xor a
 call .n
 ld a,($c43a)
 push af
 ld a,(CT2+O43A)
 ld ($c43a),a
 ld a,1
 call .n
 pop af
 ld ($c43a),a
 ret
.n:
 ld c,a
 call DSTP
 inc hl
 inc hl
 inc hl
 inc hl
 or (hl)
 ret nz
 push bc
 call $8d54
 pop bc
 ld hl,$ef62
 ld a,(hl)
 and a
 ret z
 ld (hl),0
 ld a,c
 jp KILL
@sec DOHB              ; bolas de los dos contra Doh
 ld a,(TWO)
 and a
 jp z,$8c0a
 ld a,(DST)
 and a
 call z,$8c0a
 ld a,(DST+1)
 and a
 jr nz,.f
 ld hl,(OLD2)
 ld ($ed69),hl
 ld a,1
 call SETC
 call $8c0a
 xor a
 call SETC
.f:
 ld hl,(CT2+O444)
 ld (OLD2),hl
 ret
@sec ENDM              ; Doh cae: fuera disparos y bolas
 call $8b58
 ld a,(TWO)
 and a
 ret z
 ld hl,CT1+O4A5
 call .z
 ld hl,CT2+O4A5
 call .z
 ld hl,0
 ld (CT1+O485),hl
 ld (CT2+O485),hl
 ld hl,$c489
 ld b,24
 call .zz
 jp MIX
.z:
 ld b,12
.zz:
 ld (hl),0
 inc hl
 djnz .zz
 ret
@sec ENDS
 xor a
 ld (MIXT),a
 jp $a5a6
; ---------------------------------------------------------------- fin de partida
@sec GOVER
 ld a,(TWO)
 and a
 jp z,$9774
 xor a
 ld (MIXT),a
 ld (CUR),a
 ld a,($ed72)
 cp $20
 jr nz,.a
 call $2117
 ld a,1
 ld ($c4d5),a
 ld a,($c47b)
 res 6,a
 ld ($c47b),a
.a:
 ld a,($efef)
 push af
 ld a,5
 ld b,0
 call .h
 pop af
 ld ($efef),a
 ld a,7
 ld b,1
 call .h
 ld a,4
 ld ($ed6f),a
 xor a
 ld (INS),a
 jp $9869
.h:
 ld ($ed6f),a
 ld a,b
 ld (INS),a
 ld a,$ff
 ld ($c4c4),a
 rst $20
 rst $20
 xor a
 ld ($c4c4),a
 jp $a0d4
@sec HSTX
 ld hl,$a097
 ld a,($ed6f)
 bit 1,a
 ret z
 ld hl,$a0ad
 ret
@sec CONTB             ; continuar: FUEGO + START de cualquiera
 ld a,(TWO)
 and a
 jr z,.u
 ld a,($d00c)
 bit 0,a
 jr z,.u
 ld a,1
 ld (CWHO),a
 ld a,($d010)
 bit 2,a
 ret
.u:
 xor a
 ld (CWHO),a
 ld a,($d010)
 bit 0,a
 ret
@sec CONT2
 ld a,(TWO)
 and a
 jp z,$9ce8
 ld hl,$ff00
 ld a,(CWHO)
 and a
 jr z,.p1
 ld hl,$00ff
 call LIVT
 ld (CT2+OED7),a
.p1:
 ld (DST),hl
 ld a,(CWHO)
 jp ZSC
; ---------------------------------------------------------------- mezclador de sprites (16 huecos)
@sec MIXS
 call SAVCUR
MIX:
 ld a,8
 ld (MIXT),a
 ld hl,0
 ld (NA),hl
 xor a
 ld (NC_),a
 ld (MCOL),a
 ld ix,CT1
 ld hl,DST
 call MPL
 ld a,($c47b)
 bit 6,a
 ld a,$d8
 jr z,.c
 ld a,$f0
.c:
 ld (MCOL),a
 ld ix,CT2
 ld hl,DST+1
 call MPL
 xor a
 ld (MCOL),a
 ld hl,CAPSP
 call ADDA
 ld hl,CAPSH
 call ADDC
 ld hl,$c489
 ld b,6
.en:
 push bc
 push hl
 call ADDB
 pop hl
 ld de,4
 add hl,de
 pop bc
 djnz .en
 ; volcado: de atras adelante
 ld de,SPB+63
 ld c,16            ; huecos que quedan
 ld a,(NA)
 ld hl,LA
 call EMIT
 ld a,(NB)
 and a
 jr z,.nob
 cp c
 jr c,.todo
 jr z,.todo
 ; no caben: por turnos
 push de
 ld b,a
 ld a,(ROT)
.md:
 cp b
 jr c,.ok
 sub b
 jr .md
.ok:
 ld d,a
 add a,c
 ld (ROT),a
 ld a,d
 pop de
.lt:
 push af
 push bc
 add a,a
 add a,a
 add a,LB & 255
 ld l,a
 ld h,LB >> 8
 ld a,1
 call EMIT
 ld a,c
 pop bc
 ld c,a
 pop af
 inc a
 cp b
 jr c,.nw
 xor a
.nw:
 inc c
 dec c
 jr nz,.lt
 jr .rest
.todo:
 ld hl,LB
 call EMIT
.nob:
 ld a,(NC_)
 ld hl,LC_
 call EMIT
.rest:
 ld a,c
 and a
 ret z
 ld l,e
 ld h,d
 add a,a
 add a,a
 ld b,a
 xor a
.zz:
 ld (hl),a
 dec hl
 djnz .zz
 ret
@sec EMIT              ; A entradas desde HL hacia DE (fin, bajando); C = huecos
 and a
 ret z
 ld b,a
.l:
 ld a,c
 and a
 ret z
 dec c
 push bc
 inc hl
 inc hl
 inc hl
 ld bc,4
 lddr
 ld bc,5
 add hl,bc
 pop bc
 djnz .l
 ret
@sec MPL               ; sprites de un jugador: IX contexto, HL = &DST
 ld a,(hl)
 inc a
 ret z
 ld de,INVT-DST
 add hl,de
 bit 2,(hl)
 push ix
 pop hl
 push hl
 jr nz,.par
 ld de,O4B1
 add hl,de
 call ADDA
 call ADDA
 call ADDA
 pop hl
 push hl
 ld de,O47D
 add hl,de
 call ADDC
 call ADDC
.par:
 pop hl
 push hl
 ld de,O4A5
 add hl,de
 call ADDA
 call ADDA
 call ADDA
 pop hl
 ld de,O485
 add hl,de
 inc hl
 inc hl
 ld a,(hl)
 dec hl
 dec hl
 and $f8
 cp $40
 jp z,ADDC
 jp ADDB
@sec ADDA              ; anade la entrada HL (si x<>0) y avanza HL 4
 ld de,LA
 ld bc,NA
ADDX:
 ld a,(hl)
 and a
 jr nz,.si
 inc hl
 inc hl
 inc hl
 inc hl
 ret
.si:
 ld a,(bc)
 push af
 inc a
 ld (bc),a
 pop af
 add a,a
 add a,a
 add a,e
 ld e,a
 jr nc,.nc
 inc d
.nc:
 ldi
 ldi
 ld a,(MCOL)
 and a
 jr z,.nr
 ld b,a
 ld a,(hl)
 and $f8
 cp $48
 jr c,.nr
 cp $61
 jr nc,.nr
 ld a,(hl)
 and 7
 or b
 jr .pn
.nr:
 ld a,(hl)
.pn:
 ld (de),a
 inc hl
 inc de
 ldi
 ret
ADDB:
 ld de,LB
 ld bc,NB
 jr ADDX
ADDC:
 ld de,LC_
 ld bc,NC_
 jr ADDX
