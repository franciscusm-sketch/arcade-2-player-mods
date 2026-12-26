; ============================================================================
; ARKANOID II (World, arknoid2) - 2 jugadores simultaneos. Fuente del parche.
; Un solo bucle de partida y un solo monton de bolas. Cada jugador tiene su
; "contexto de Vaus" (posicion, estado, animacion, disparos, sprites) que se
; cambia por el del otro. Cada bola tiene dueno: el ultimo Vaus que la toco.
; ============================================================================
CT1 equ $ea50          ; contexto guardado de J1 (92 bytes)
CT2 equ $eab0          ; contexto de J2
CTL equ 92
O2 equ 2               ; e702 borde (derecho en numero, izquierdo en pantalla)
O3 equ 3
O4 equ 4               ; centro
OCF equ 14             ; e5cf,e5d0
OEE equ 16             ; e5ee..e5f2
OF0 equ 18
OF2 equ 20
O31 equ 22             ; ea31 dial anterior
OLX equ 38             ; e6ec: disparos, horizontal (6) y altura (6)
OHC equ 50             ; c01d.. (14)
OHD equ 64             ; d01d.. (14)
OHK equ 78             ; d21d.. (14)
OWN equ $eb10          ; [32] dueno de cada bola
TWO equ $eb30          ; 1 = partida a dos
AL equ $eb31           ; [2] jugador dentro
LV2 equ $eb33          ; vidas de J2
LIV equ $eb34          ; contexto que esta cargado
WHO equ $eb35          ; a quien van los puntos (juego)
HW equ $eb36           ; a quien van los puntos (marcador, IRQ)
HITP equ $eb37         ; 1/2 = alcanzado por el jefe
LASTC equ $eb38        ; dueno de la ultima bola perdida
MIR equ $eb39          ; 1 = los sprites de J2 copian los de J1 (aparicion y explosion)
D1 equ $eb3a
D2 equ $eb3b
EFW equ $eb3c          ; quien tiene el efecto de bolas (mega / infinitas)
SPP equ $eb3d          ; quien provoco las bolas nuevas
SPC equ $eb3e          ; turno de color
BOSSW equ $eb3f
STP equ $eb40          ; START ya vistos
PRV equ $eb41          ; [2] boton anterior
LB equ $eb43           ; [2] boton con memoria (bit3: 0 = pulsado)
SSP equ $eb45
OLD equ $eb47          ; [3]
HS equ $eb4a           ; quien firma
HBUF equ $eb4b         ; [2] dial de J2 para la firma
TIC equ $eb4d
XC equ $eb4e
XP equ $eb4f           ; [2]
IDX equ $eb51
IPH equ $eb52
HB2 equ $eb53
SCN equ $eb54
BFN equ $eb55
BIX equ $eb57
SS0 equ $eb58
SV1 equ $eb5a          ; [5] bola 1 al multiplicarse: hay, velocidad, direccion, altura, sitio
SVD equ $eb5f          ; direccion de la 0
STK equ $eec0          ; pila propia de la partida a dos (120 bytes)
STK5 equ $ebd4         ; pila propia de la tarea de los jefes (la original se sale de sus 32 bytes)
S2 equ $180            ; sprites de J2: Vaus 180-18D, disparos 18E-193, vidas 194-198, rotulos 199-1AE
PV2 equ $08            ; paleta del Vaus de J2 (turquesa)
PB1 equ $88            ; bola de J1 (amarilla)
PB2 equ $90            ; bola de J2 (turquesa)
MB1 equ $30            ; las mismas cuando es la bola que rompe todo (otro dibujo)
MB2 equ $08
; ---------------------------------------------------------------- ganchos
@patch 0797 | call 007d8h
 call ESC1
@patch 0938 | call 009f7h
 call ESC2
@patch 2bd6 | ld hl,0e6ach
 call CLR2
@patch 2be3 | push af / push bc / push de
 jp ICO
@patch 34fd | ld a,(0e392h)
 call BBTN
@patch 351e | ld a,(0e5eeh)
 call BDEL
@patch 43cc | ld (0e732h),a
 call STB
@patch 4ae9 | call 06af2h
 call STG
@patch 4d57 | ld a,(0e007h)
 call BONUS
@patch 4e30 | ld a,(0e007h) / dec a / ld (0e007h),a / call z,04edah
 call LOSE
@patch 5135 | ld a,(0e392h)
 call CBTN
@patch 5156 | ld a,(0e392h)
 call CBTN
@patch 55cd | call 05732h
 call INTRO
@patch 5623 | ld a,001h / ld (0e5cbh),a / ld (0e5f5h),a
 call BALLS0
@patch 56aa | ld hl,0c159h
 call REC
@patch 565e | ld (0e3afh),a
 call SPD0
@patch 5681 | call 058ddh / call 05ed3h / call 041a0h / call 05a9fh / call 076ech
 jp LOOPX
@patch 591a | ld a,012h / call 02d06h
 jp EXITX
@patch 598c | ld a,(0e390h)
 call GDIAL
@patch 5aab | call 057fdh
 call BOOM
@patch 5af5 | ld hl,0e6ach
 call MVB
@patch 5b62 | xor a / ld (0e5f4h),a
 call SPL
@patch 5bc1 | ld (ix+11),000h
 call NEWB
@patch 5c11 | call 034c4h
 call PB
@patch 5c7d | ld a,(0e5e6h) / and a / jp nz,05e44h
 jp VTEST
@patch 5e90 | ld a,(0e5f5h)
 call LOST
@patch 699d | ld hl,0e700h / ld de,0f01dh / ld bc,0000eh / ldir
 call VIRQ
@patch 6b55 | ld a,(0e005h)
 call GE5
@patch 6b68 | ld a,(0e5f0h)
 call GF0
@patch 6bc4 | ld a,(0e005h)
 call GE0
@patch 6c49 | ld a,(0e005h)
 call GE0
@patch 6c8b | ld a,(0e005h) / bit 1,a
 call HDR
@patch 6d09 | ld a,(0e005h)
 call GEH
@patch 6d3a | ld a,(0e007h) / inc a / ld (0e007h),a / call 02be3h
 call ADDH
@patch 6d58 | ld a,(0e005h)
 call GEH
@patch 6e11 | ld a,(0e005h)
 call GE0
@patch 7608 | ld a,(0e5f0h)
 call GF0
@patch 7645 | ld a,(0e5f5h) / cp 001h
 call NBOL
@patch 7717 | ld hl,0e392h
 call GBT
@patch 7a0b | ld hl,0e702h
 jp CATCH
@patch 7b08 | ld a,(0e007h) / inc a / ld (0e007h),a / call 02be3h
 call ADDW
@patch 7da1 | call 07febh
 jp ST5
@patch 80c4 | ld a,(0f01fh)
 jp BHIT
@patch 8117 | ld a,(0f020h)
 call AIM
@patch 81b8 | ld a,(0e732h)
 call SBW
@patch 840b | inc hl / inc hl / ld a,(hl)
 jp W840
@patch 844f | xor a / ld (0e3afh),a
 jp FREEZ
@patch 8e3f | ld a,(0e3afh)
 jp W8E3
@patch 986e | ld hl,0e39fh / ld a,(0e005h) / bit 1,a
 call HSPT
@patch 98f2 | ld ix,09ad0h
 call HTXT
@patch 99be | ld hl,0e392h
 call HBTN
@patch 9a04 | ld hl,0e390h
 call HDIAL
; ---------------------------------------------------------------- copias
@sec LDI16             ; copia 16 bytes; se entra mas adelante para copiar menos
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
 ret
@sec SAVEV             ; variables vivas -> DE (50 bytes)
 ld hl,$e700
 call LDI16+4          ; 14
 ld hl,$e5cf
 ldi
 ldi
 ld hl,$e5ee
 call LDI16+22         ; 5
 ld a,($e5f8)
 ld (de),a
 inc de
 ld a,($ea31)
 ld (de),a
 inc de
 ld hl,$ea33
 ldi
 ldi
 ld hl,$ea38
 call LDI16+6          ; 13
 ld hl,$e6ec
 jp LDI16+8            ; 12
@sec LOADV             ; HL -> variables vivas
 ld de,$e700
 call LDI16+4
 ld de,$e5cf
 ldi
 ldi
 ld de,$e5ee
 call LDI16+22
 ld a,(hl)
 ld ($e5f8),a
 inc hl
 ld a,(hl)
 ld ($ea31),a
 inc hl
 ld de,$ea33
 ldi
 ldi
 ld de,$ea38
 call LDI16+6
 ld de,$e6ec
 jp LDI16+8
@sec SAVEH             ; sprites del Vaus -> DE (sigue a SAVEV)
 ld hl,$c01d
 call LDI16+4
 ld hl,$d01d
 call LDI16+4
 ld hl,$d21d
 jp LDI16+4
@sec LOADH
 ld de,$c01d
 call LDI16+4
 ld de,$d01d
 call LDI16+4
 ld de,$d21d
 jp LDI16+4
@sec CTX2              ; pone las variables de J2 (guarda las de J1)
 ld de,CT1
 call SAVEV
 ld hl,CT2
 call LOADV
 ld a,1
 ld (LIV),a
 ret
@sec CTX1              ; repone las de J1 (guarda las de J2)
 ld de,CT2
 call SAVEV
 ld hl,CT1
 call LOADV
 xor a
 ld (LIV),a
 ret
@sec FCT2              ; contexto completo de J2, con sus sprites
 ld de,CT1
 call SAVEV
 call SAVEH
 ld hl,CT2
 call LOADV
 call LOADH
 ld a,1
 ld (LIV),a
 ret
@sec FCT1
 ld de,CT2
 call SAVEV
 call SAVEH
 ld hl,CT1
 call LOADV
 call LOADH
 xor a
 ld (LIV),a
 ret
@sec ANI2
 call FCT2
 call $5ed3
 call FCT1
 jp OUT2
@sec OUT2              ; CT2 -> sprites de J2
 ld hl,CT2+OHC
 ld de,$c000+S2
 call LDI16+4
 ld de,$d000+S2
 call LDI16+4
 ld de,$d200+S2
 ld b,14
.c: ld a,(hl)
 cp $10
 jr nz,.n
 ld a,PV2
.n: ld (de),a
 inc hl
 inc de
 djnz .c
 ret
@sec HW2               ; colores fijos y disparos de J2
 ld hl,$d200+S2
 ld b,20
.a: ld (hl),PV2
 inc hl
 djnz .a
 ld hl,$c000+S2+14
 ld b,6
.b: ld (hl),$12
 set 4,h
 ld (hl),$02
 res 4,h
 inc hl
 djnz .b
 ret
@sec CLR2              ; borrar pantalla: tambien los sprites de J2
 push de
 push bc
 ld hl,CT2
 ld b,14
.a: ld (hl),a
 inc hl
 djnz .a
 ld hl,CT2+OLX
 ld b,12
.b: ld (hl),a
 inc hl
 djnz .b
 ld (SCN),a
 pop bc
 pop de
 ld hl,$e6ac
 ret
; ---------------------------------------------------------------- arranque
@sec STG               ; empieza una partida
 xor a
 ld (TWO),a
 ld a,($e005)
 bit 0,a
 jr z,.uno
 res 0,a
 ld ($e005),a
 call INIT2
 ld a,1
 ld (AL+1),a
 ld a,($e72b)
 ld (LV2),a
.uno: jp $6af2
@sec INIT2             ; pasa a modo de dos, con J1 dentro y J2 fuera
 ld hl,OWN
 ld b,$45
 xor a
.z: ld (hl),a
 inc hl
 djnz .z
 inc a
 ld (TWO),a
 ld (AL),a
 ld a,$ff
 ld (LASTC),a
 ld (STP),a
 ld a,8
 ld hl,PRV
 ld b,4
.y: ld (hl),a
 inc hl
 djnz .y
 ret
@sec GE5               ; e005 con el bit 1 = quien puntua
 ld a,(TWO)
 or a
 ld a,($e005)
 ret z
 push hl
 ld hl,WHO
 bit 0,(hl)
 pop hl
 res 1,a
 ret z
 set 1,a
 ret
@sec GEH
 ld a,(TWO)
 or a
 ld a,($e005)
 ret z
 push hl
 ld hl,HW
 bit 0,(hl)
 pop hl
 res 1,a
 ret z
 set 1,a
 ret
@sec GE0               ; e005 con el bit 0 = hay dos marcadores
 push hl
 ld hl,TWO
 ld a,($e005)
 or (hl)
 pop hl
 ret
@sec GF0               ; capsula activa del que puntua
 push hl
 ld a,(TWO)
 or a
 jr z,.v
 ld a,(LIV)
 ld hl,WHO
 cp (hl)
 jr z,.v
 ld a,(hl)
 or a
 ld a,(CT2+OF0)
 jr nz,.f
 ld a,(CT1+OF0)
.f: pop hl
 ret
.v: ld a,($e5f0)
 pop hl
 ret
@sec HDR               ; marcadores: con dos, los dos
 ld a,(TWO)
 or a
 jr nz,.dos
 ld a,($e005)
 bit 1,a
 ret
.dos: xor a
 ld (HW),a
 call $6cb7
 ld a,1
 ld (HW),a
 ld a,2
 bit 1,a
 ret
@sec ADDH              ; vida extra por puntos
 ld a,(HW)
 jr ADDX
ADDW: ld a,(WHO)       ; vida extra por capsula
ADDX: push hl          ; (el bucle de capsulas necesita BC)
 or a
 ld a,(TWO)
 ld hl,$e007
 jr z,.j1
 or a
 jr z,.uno
 ld hl,LV2
 ld a,(AL+1)
 jr .v
.j1: or a
 jr z,.uno
 ld a,(AL)
.v: or a
 jr z,.f
.uno: inc (hl)
 call $2be3
.f: pop hl
 ret
; ---------------------------------------------------------------- vidas y rotulos
@sec ICO
 push af
 push bc
 push de
 ld a,(TWO)
 or a
 jp z,$2be6
 push hl
 push ix
 push iy
 ld hl,$f179
 ld b,5
 xor a
 call ZER
 ld hl,$f194
 ld b,27
 call ZER
 ld a,(AL)
 or a
 jr z,.p1
 ld a,($e007)
 ld ix,$c179
 ld c,$10
 ld de,$f0d8
 call .ic
 jr .q1
.p1: ld ix,$c199
 ld c,$d8
 ld e,0
 call NOT_
.q1: ld a,(AL+1)
 or a
 jr z,.p2
 ld a,(LV2)
 ld ix,$c194
 ld c,PV2
 ld de,$1020
 call .ic
 jr .q2
.p2: ld ix,$c1a4
 ld c,$68
 ld e,1
 call NOT_
.q2: pop iy
 pop ix
 pop hl
 pop de
 pop bc
 pop af
 ret
.ic: dec a             ; A vidas, IX sprite, C color, E sitio, D paso
 ret z
 ret m
 cp 6
 jr c,.c
 ld a,5
.c: ld b,a
.l: ld a,e
 add a,d
 ld (IPH),a
 ld (ix+0),$5a
 push ix
 pop hl
 ld a,h
 add a,$10
 ld h,a
 ld (hl),7
 ld a,h
 add a,2
 ld h,a
 ld a,($e003)
 and a
 ld a,c
 jr nz,.f
 or 1
.f: ld (hl),a
 ld a,h
 sub $10
 ld h,a
 ld (hl),$f8
 ld a,h
 add a,$2e
 ld h,a
 ld (hl),e
 inc ix
 ld a,(IPH)
 ld e,a
 djnz .l
 ret
ZER: ld (hl),0
 inc hl
 djnz ZER
 ret
@sec NOT_              ; rotulo de un jugador que esta fuera (IX, C sitio, E cual)
 ld a,($e399)
 or a
 ld hl,TGO
 jr z,.o
 ld a,(TIC)
 bit 6,a
 jr z,.o
 ld hl,TPS
.o: ld b,11
.l: ld a,(hl)
 inc hl
 push hl
 ld (ix+0),a
 push ix
 pop hl
 ld a,h
 add a,$10
 ld h,a
 ld (hl),0
 add a,2
 ld h,a
 ld (hl),$01
 sub $10
 ld h,a
 ld (hl),$f8
 add a,$2e
 ld h,a
 ld (hl),c
 ld a,c
 sub 8
 ld c,a
 inc ix
 pop hl
 djnz .l
 ret
TGO: db " GAME OVER "
TPS: db "PUSH START "
; ---------------------------------------------------------------- sprites de J2 en la interrupcion
@sec VIRQ
 ld a,(TWO)
 or a
 jr nz,.dos
 ld hl,$e700
 ld de,$f01d
 ld bc,14
 ldir
 ret
.dos: ld a,(MIR)
 or a
 jr nz,.mir
 ld a,(LIV)
 or a
 ret nz
 ld bc,99
 ld hl,$e700
 ld de,$f01d
 call LDI16+4
 ld hl,CT2
 ld de,$f000+S2
 call LDI16+4
 ld hl,CT2+OLX
 ld de,$f000+S2+14
 call LDI16+20
 ld de,$c200+S2+14
 call LDI16+20
.alt: ld hl,$e70e
 ld de,$c200+S2
 jp LDI16+4
.mir: ld a,(AL)
 ld c,a
 ld a,(D1)
 ld de,$f01d
 call .uno
 ld a,(AL+1)
 ld c,a
 ld a,(D2)
 ld de,$f000+S2
 call .uno
 ld bc,99
 ld hl,$c01d
 ld de,$c000+S2
 call LDI16+4
 ld hl,$d01d
 ld de,$d000+S2
 call LDI16+4
 jr .alt
.uno: ld (IPH),a       ; copia e700 con desplazamiento, o ceros
 ld hl,$e700
 ld b,14
.k: ld a,(hl)
 or a
 jr z,.g
 ld a,c
 or a
 jr z,.g
 ld a,(IPH)
 add a,(hl)
.g: ld (de),a
 inc hl
 inc de
 djnz .k
 ret
; ---------------------------------------------------------------- aparicion
@sec INTRO
 ld a,(TWO)
 or a
 jp z,$5732
 xor a
 ld (LIV),a
 ld (HITP),a
 ld (EFW),a
 dec a
 ld (LASTC),a
 ld a,(AL)
 ld b,a
 ld a,(AL+1)
 and b
 ld bc,0
 jr z,.s
 ld bc,$d22e
.s: ld (D1),bc
 call HW2
 ld a,1
 ld (MIR),a
 call $5732
 ld a,3                ; las que el juego pone un poco mas tarde
 ld ($e5f2),a
 xor a
 ld ($e5f8),a
 ld b,12
 ld hl,$e6ec
 call ZER
 ld de,CT2
 call SAVEV
 call SAVEH
 ld hl,CT2
 ld a,(AL+1)
 ld c,a
 ld a,(D2)
 call DESP
 ld a,(AL)
 ld c,a
 ld a,(D1)
 ld hl,$e700
 call DESP
 call DIAL2
 ld (CT2+O31),a
 call OUT2
 xor a
 ld (MIR),a
 ret
DESP: ld e,a           ; mueve A los 14 sprites de HL (C=0: los quita)
 ld b,14
.l: ld a,(hl)
 or a
 jr z,.z
 ld a,c
 or a
 jr z,.z
 ld a,(hl)
 add a,e
.z: ld (hl),a
 inc hl
 djnz .l
 ret
@sec DIAL2             ; dial de J2, como el que da el otro procesador para J1
 push hl
 ld hl,($e72e)
 srl h
 rr l
 xor a
 sub l
 pop hl
 ret
@sec BALLS0            ; bolas del saque
 ld a,(TWO)
 or a
 ld a,1
 jr nz,.dos
 ld ($e5cb),a
 ld ($e5f5),a
 ret
.dos: xor a
 ld ($e5cb),a
 ld ($e5f5),a
 ld a,(AL)
 or a
 ld c,0
 call nz,ADDB
 ld a,(AL+1)
 or a
 ret z
 ld c,1
 jp ADDB
@sec ADDB              ; bola nueva pegada al Vaus de C
 ld hl,$e5cb
 ld b,0
.a: ld a,(hl)
 cpl
 or a
 jr nz,.b
 inc hl
 ld a,b
 add a,8
 ld b,a
 cp 32
 ret z
 jr .a
.b: ld a,(hl)
 ld d,1
.c: bit 0,a
 jr z,.d
 rrca
 rlc d
 inc b
 jr .c
.d: ld a,(hl)
 or d
 ld (hl),a
 ld hl,$e5f5
 inc (hl)
 ld a,b
 ld (IDX),a
 call BPTR
 push hl
 pop ix
 ld b,13
.z: ld (hl),0
 inc hl
 djnz .z
 ld (ix+3),2
 ld (ix+7),$10
 ld (ix+11),$b4
 ld a,($e720)
 ld (ix+2),a
 ld a,c
 or a
 ld a,($e704)
 jr z,.p
 ld a,(CT2+O4)
.p: ld (ix+8),a
 jp PINT
BPTR: ld l,a           ; HL = ficha de la bola A
 ld h,0
 ld d,h
 ld e,l
 add hl,hl
 add hl,de
 add hl,hl
 add hl,hl
 add hl,de
 ld de,$e3ad
 add hl,de
 ret
PINT: ld a,(IDX)       ; la bola IDX es de C
PINA: ld e,a
 ld d,0
 ld hl,OWN
 add hl,de
 ld (hl),c
 ld hl,BCOL            ; color segun dueno y tipo de bola
 ld b,0
 add hl,bc
 ld a,($e731)
 or a
 jr z,.n
 inc hl
 inc hl
.n: ld a,(hl)
 ld hl,$d359
 add hl,de
 ld (hl),a
 ret
BCOL: db PB1,PB2,MB1,MB2
@sec REC               ; cambia el tipo de bola: repintarlas
 push af
 ld a,(TWO)
 or a
 jr z,.f
 xor a
.l: push af
 ld (IDX),a
 ld e,a
 ld d,0
 ld hl,OWN
 add hl,de
 ld c,(hl)
 call PINT
 pop af
 inc a
 cp 32
 jr c,.l
.f: pop af
 ld hl,$c159
 ret
@sec SPD0
 ld ($e3af),a
 push af
 ld a,($e5cb)
 cp 3
 jr nz,.f
 pop af
 ld ($e3bc),a
 ret
.f: pop af
 ret
; ---------------------------------------------------------------- bucle de partida
@sec LOOPX
 ld a,(TWO)
 or a
 jr nz,LOOP2
 ld a,($e729)
 bit 1,a
 jr z,.j
.o: call $58dd
 call $5ed3
 call $41a0
 call $5a9f
 call $76ec
 jp $5690
.j: ld a,($e006)
 or a
 jr nz,.o
 ld a,($e399)
 or a
 jr z,.o
 call INIT2            ; START 2 en una partida de uno: entra J2
 call REC
 xor a
 ld (STP),a
LOOP2: ld (SSP),sp
 ld sp,STK
 call FSTART
 ld a,(AL)
 or a
 jr z,.n1
 xor a
 ld (WHO),a
 call $58dd
 call $5ed3
 call $76f7
.n1: ld a,(AL+1)
 or a
 jr z,.n2
 call FCT2
 ld (WHO),a
 ld a,(AL)             ; la cuenta de la puerta ya la bajo J1
 or a
 jr z,.d
 ld a,($e39d)
 or a
 jr z,.d
 ld a,($e393)
 or a
 jr nz,.d
 ld hl,$e7ee
 inc (hl)
.d: call $58dd
 call $5ed3
 call $76f7
 call FCT1
 call OUT2
.n2: call $41a0
 call $5a9f
 call $794c
 ld sp,(SSP)
 jp $5690
; ---------------------------------------------------------------- mandos
@sec FSTART
 ld a,($e7e7)
 ld b,a
 rrca                  ; bit4 -> bit3
 and 8
 ld c,a
 ld hl,PRV
 cp (hl)
 jr z,.a
 ld (hl),a
 ld (LB),a
.a: ld a,b
 rlca
 rlca
 rlca                  ; bit0 -> bit3
 and 8
 inc hl
 cp (hl)
 jr z,.b
 ld (hl),a
 ld (LB+1),a
.b: ld a,(AL)
 ld b,a
 ld a,(AL+1)
 and b
 jr nz,.c
 ld hl,TIC             ; alguien fuera: rotulo
 inc (hl)
 ld a,(hl)
 and 15
 call z,$2be3
.c: ld a,($e729)
 cpl
 and 3
 ld c,a
 ld a,(STP)
 cpl
 and c                 ; recien pulsados
 ld b,a
 ld a,c
 ld (STP),a
 ld a,b
 or a
 ret z
 ld a,(AL)
 or a
 jr nz,.d
 bit 0,b
 ld c,0
 jr nz,JOIN
.d: ld a,(AL+1)
 or a
 ret nz
 bit 1,b
 ret z
 ld c,1
JOIN: ld a,($e399)
 or a
 ret z
 ld ($e72a),a          ; gasta un credito
 ld a,c
 ld (XC),a
 or a
 jr nz,.j2
 call $6aff
 ld a,($e72b)
 ld ($e007),a
 ld a,(CT2+O4)
 jr .p
.j2: call $6b20
 ld a,($e72b)
 ld (LV2),a
 ld a,(AL)
 or a
 ld a,$78
 jr z,.p
 ld a,($e704)
.p: cp $78             ; sale en el lado contrario al companero
 ld c,$b4
 jr c,.l
 ld c,$3c
.l: ld a,(XC)
 or a
 ld hl,CT1
 jr z,.h
 ld hl,CT2
.h: push hl
 pop ix
 ld b,CTL
 call ZER
 ld a,c
 ld (ix+O4),a
 add a,$10
 ld (ix+O2),a
 sub $20
 ld (ix+O3),a
 ld (ix+OF2),3
 push ix
 pop hl
 ld de,OHK
 add hl,de
 ld b,14
.k: ld (hl),$10
 inc hl
 djnz .k
 ld a,(XC)
 or a
 jr nz,.q
 ld a,($e390)
 ld (ix+O31),a
 ld hl,CT1
 call LOADV
 call LOADH
 ld hl,AL
 jr .r
.q: call DIAL2
 ld (ix+O31),a
 call HW2
 ld hl,AL+1
.r: ld (hl),1
 ld a,($ebda)
 or 1
 ld ($ebda),a
 ld a,1
 ld ($e39c),a          ; rehacer la cabecera (sale 2UP)
 ld a,(XC)
 ld c,a
 call ADDB
 ld a,$18
 call $2d06
 jp $2be3
@sec GDIAL
 ld a,(TWO)
 or a
 jr z,.u
 ld a,(LIV)
 or a
 jp nz,DIAL2
.u: ld a,($e390)
 ret
@sec BBTN              ; boton del dueno de la bola
 ld a,(TWO)
 or a
 ld a,($e392)
 ret z
 push hl
 ld hl,WHO
 bit 0,(hl)
 ld hl,PRV
 jr z,.a
 inc hl
.a: ld a,(hl)
 pop hl
 ret
@sec BDEL              ; lo que se ha movido el Vaus del dueno
 ld a,(TWO)
 or a
 jr z,.u
 ld a,(WHO)
 or a
 ld a,(CT2+OEE)
 ret nz
.u: ld a,($e5ee)
 ret
@sec GBT               ; boton del laser
 ld hl,$e392
 ld a,(TWO)
 or a
 ret z
 ld hl,LB
 ld a,(LIV)
 or a
 ret z
 inc hl
 ret
; ---------------------------------------------------------------- bolas
@sec PB                ; antes de mover la bola A
 push af
 ld a,(TWO)
 or a
 jr nz,.dos
 pop af
 jp $34c4
.dos: pop af
 push hl
 push de
 ld hl,OWN
 ld e,a
 ld d,0
 add hl,de
 ld d,a
 ld a,(hl)
 ld (WHO),a
 ld a,d
 pop de
 pop hl
 jp $34c4
@sec VTEST             ; choque de la bola con un Vaus
 ld a,($e5e6)
 and a
 jp nz,$5e44
 ld a,(TWO)
 or a
 jp z,$5c84
 ld a,(WHO)            ; primero el de su dueno
 push af
 call .p
 pop bc
 bit 7,(ix+6)
 ret nz
 ld a,b
 xor 1
 push bc
 call .p
 pop bc
 bit 7,(ix+6)
 ret nz
 ld a,b
 ld (WHO),a
 ret
.p: ld (WHO),a
 or a
 jr nz,.j2
 ld a,(AL)
 or a
 ret z
 call $5c84
 jr .h
.j2: ld a,(AL+1)
 or a
 ret z
 ld a,(CT2+OCF)        ; lejos: ni mirarlo
 and $7f
 cp 7
 jr z,.s
 ld a,(CT2+O4)
 sub (ix+8)
 add a,$40
 cp $80
 ret nc
.s: call CTX2
 call $5c84
 call CTX1
.h: bit 7,(ix+6)
 ret z
 ld a,(WHO)            ; tocada: cambia de color
 ld c,a
 ld a,($ea0d)
 jp PINA
@sec LOST              ; se pierde la bola EA0D
 ld a,(TWO)
 or a
 jr z,.f
 ld a,(WHO)
 ld (LASTC),a
.f: ld a,($e5f5)
 ret
@sec MVB               ; la bola C pasa a ser la 0
 ld a,(TWO)
 or a
 jr z,.f
 push bc
 ld b,0
 ld hl,OWN
 add hl,bc
 ld c,(hl)
 xor a
 call PINA
 pop bc
.f: ld hl,$e6ac
 ret
@sec SPL               ; se acaban de multiplicar: colores alternos
 xor a
 ld ($e5f4),a
 ld a,(TWO)
 or a
 ret z
 ld a,(SV1)            ; las impares salen de la segunda bola
 or a
 jr z,ALTC
 ld ix,$e3ba
 ld a,($e5f5)
 srl a
 ld b,a
 ld de,26
.v: ld hl,(SV1+3)
 ld (ix+7),l
 ld (ix+8),h
 ld a,(SV1+1)
 ld (ix+2),a
 ld a,(SVD)
 ld c,a
 ld a,(ix+3)
 sub c
 ld c,a
 ld a,(SV1+2)
 add a,c
 and $1f
 ld (ix+3),a
 add ix,de
 djnz .v
ALTC: xor a
 ld (SV1),a
 ld (SPC),a
 ld a,($e5f5)
 ld b,a
 ld c,0
.l: push bc
 ld a,c
 ld (IDX),a
 call TURN
 call PINT
 pop bc
 inc c
 djnz .l
 ret
TURN: ld hl,SPC        ; C = de quien es la siguiente bola nueva
 ld a,(hl)
 inc (hl)
 and 1
 ld hl,SPP
 xor (hl)
 ld c,a
 ld hl,AL
 jr z,.a
 inc hl
.a: ld a,(hl)
 or a
 ret nz
 ld a,c
 xor 1
 ld c,a
 ret
@sec NBOL              ; D e infinitas solo salen con una bola en juego; a dos, con una por jugador
 push hl
 ld hl,(AL)
 ld a,(TWO)
 or a
 ld a,1
 jr z,.u
 ld a,h
 add a,l
.u: ld hl,$e5f5
 cp (hl)
 pop hl
 jr c,.no
 xor a
 ret
.no: or 1
 ret
@sec SAV1              ; va a haber multiplicacion: apunta la segunda bola
 xor a
 ld (SV1),a
 ld a,($e5cb)
 and 3
 cp 3
 ret nz
 ld a,(OWN)            ; que la 0 sea la del que lo provoca
 ld hl,SPP
 cp (hl)
 jr z,.a
 ld a,(OWN+1)
 cp (hl)
 jr nz,.a
 ld a,1
 ld (BIX),a
 call EXB
 ld hl,(OWN)
 ld a,l
 ld l,h
 ld h,a
 ld (OWN),hl
.a: ld a,1
 ld (SV1),a
 ld hl,($e3bc)
 ld (SV1+1),hl
 ld hl,($e3c1)
 ld (SV1+3),hl
 ld a,($e3b0)
 ld (SVD),a
 ret
@sec NEWB              ; bola nueva del modo de bolas infinitas (B = 32 - numero)
 ld (ix+11),0
 ld a,(TWO)
 or a
 ret z
 push hl
 push de
 push bc
 ld a,32
 sub b
 ld (IDX),a
 call TURN
 call PINT
 pop bc
 pop de
 pop hl
 ret
; ---------------------------------------------------------------- capsulas
@sec CATCH             ; A = sitio de la capsula
 ld e,a
 ld a,(TWO)
 or a
 ld a,e
 jr nz,.dos
 ld hl,$e702
 jp $7a0e
.dos: ld a,(AL)
 or a
 jr z,.n1
 ld a,e
 ld hl,$e702
 cp (hl)
 jr nc,.n1
 inc hl
 cp (hl)
 ld c,0
 jr nc,.si
.n1: ld a,(AL+1)
 or a
 jp z,$7cca
 ld a,e
 ld hl,CT2+O2
 cp (hl)
 jp nc,$7cca
 inc hl
 cp (hl)
 jp c,$7cca
 ld c,1
.si: ld a,c
 ld (WHO),a
 push bc               ; LDI cambia BC
 ld hl,$e5f4           ; efectos de bolas que habia
 ld de,OLD
 ldi
 inc hl
 inc hl
 ldi
 ld a,($e731)
 ld (de),a
 ld a,(WHO)
 or a
 call nz,CTX2
 ld hl,$0100
 call $6b55
 ld a,(ix+0)
 and $7f
 ld ($e5f0),a
 add a,a
 ld hl,$7a37
 call $2959
 ex de,hl
 ld de,.vuelta
 push de
 jp (hl)
.vuelta: ld a,(WHO)
 or a
 call nz,CTX1
 pop bc
 ld a,($e5f5)          ; la de las 32 bolas las saca al momento
 cp 32
 jr nz,.x
 ld a,(WHO)
 ld (SPP),a
 push bc
 push ix
 call ALTC
 pop ix
 pop bc
 jr .fin
.x: ld a,($e5f4)       ; efecto nuevo: es suyo
 ld hl,$e5f7
 or (hl)
 ld hl,$e731
 or (hl)
 jr z,.no
 ld a,(WHO)
 ld (EFW),a
 ld (SPP),a
 xor a
 ld (SPC),a
 push bc
 ld a,($e5f4)
 or a
 call nz,SAV1
 pop bc
 jr .fin
.no: ld a,(EFW)        ; una capsula del otro no quita el efecto del dueno
 ld hl,WHO
 cp (hl)
 jr z,.fin
 ld e,a
 ld d,0
 ld hl,AL
 add hl,de
 ld a,(hl)
 or a
 jr z,.fin
 ld hl,OLD
 ld a,(hl)
 ld ($e5f4),a
 inc hl
 ld a,(hl)
 ld ($e5f7),a
 inc hl
 ld a,(hl)
 ld ($e731),a
.fin: jp $7a33
; ---------------------------------------------------------------- explosion y vidas
@sec BOOM
 ld a,(TWO)
 or a
 jp z,$57fd
 ld a,(AL)
 or a
 jr nz,.a
 ld hl,CT2             ; solo J2: se usa el suyo de modelo
 ld de,$e700
 ld bc,14
 ldir
.a: xor a
 ld (D1),a
 ld a,(CT2+O2)
 ld hl,$e702
 sub (hl)
 ld (D2),a
 ld b,12
 ld hl,$e6ec
 call ZER
 ld b,12
 ld hl,CT2+OLX
 call ZER
 ld hl,$f18e
 ld b,6
 call ZER
 call HW2
 ld a,1
 ld (MIR),a
 call $57fd
 ld hl,CT2
 ld b,14
 call ZER
 xor a
 ld (MIR),a
 ret
@sec LOSE
 ld a,(TWO)
 or a
 jr nz,.dos
 ld a,($e007)
 dec a
 ld ($e007),a
 jp z,$4eda
 ret
.dos: ld a,($e008)
 srl a
 cp $22
 jr nc,.todos          ; se ha terminado el juego
 ld a,(AL)
 or a
 ld c,1
 jr z,.q
 ld a,(AL+1)
 or a
 ld c,0
 jr z,.q
 ld a,(HITP)           ; alcanzado por el jefe: el
 dec a
 ld c,a
 jp p,.q
 ld a,(LASTC)          ; se salva el del color de la ultima bola
 and 1
 xor 1
 ld c,a
.q: ld hl,$e007
 bit 0,c
 jr z,.r
 ld hl,LV2
.r: dec (hl)
 ret nz
 ld b,0
 ld hl,AL
 add hl,bc
 ld (hl),0
 ld a,(AL)
 ld b,a
 ld a,(AL+1)
 or b
 ret nz
.todos: ld hl,0
 ld (AL),hl
 xor a                 ; ninguno: firmas y continuacion
 ld ($e7eb),a
 ld (HS),a
 ld (SS0),sp           ; pila grande para las firmas (la de esta tarea va justa)
 ld sp,STK
 call $51db
 call $985f
 ld a,1
 ld (HS),a
 call $985f
 xor a
 ld (HS),a
 call $50bb
 ld sp,(SS0)
 jr c,.fin
 ld a,(XC)             ; continua el que pulso
 or a
 jr nz,.c2
 inc a
 ld (AL),a
 jp $6b20
.c2: ld (AL+1),a
 ld a,($e72b)
 ld (LV2),a
 xor a
 ld ($e007),a
 call $6b20
 ret
.fin: xor a
 ld (TWO),a
 jp $4f36
@sec CBTN              ; pantalla de continuar: START + su boton
 ld a,(TWO)
 or a
 ld a,($e392)
 ret z
 push bc
 ld a,($e7e7)
 ld b,a
 ld a,($e729)
 bit 0,a
 jr nz,.b
 xor a
 ld (XC),a
 bit 4,b
 jr z,.s
.b: ld a,($e729)
 bit 1,a
 jr nz,.n
 ld a,1
 ld (XC),a
 bit 0,b
 jr z,.s
.n: ld a,8
 pop bc
 ret
.s: xor a
 pop bc
 ret
@sec BONUS             ; final: puntos por las vidas que quedan
 ld a,(TWO)
 or a
 jr nz,.dos
 ld a,($e007)
 ret
.dos: pop hl
 ld a,$3c
 rst $18
 xor a
 ld (XC),a
.p: ld a,(XC)
 ld (WHO),a
 or a
 ld hl,$e007
 ld a,(AL)
 jr z,.v
 ld hl,LV2
 ld a,(AL+1)
.v: or a
 jr z,.sig
 ld a,(hl)
 cp 2
 jr c,.sig
 dec (hl)
 ld hl,$5000
 call $6b55
 ld hl,$5000
 call $6b55
 ld a,$15
 call $2d06
 call $2be3
 ld a,$1e
 rst $18
 jr .p
.sig: ld hl,XC
 inc (hl)
 ld a,(hl)
 cp 2
 jr c,.p
 jp $4d88
@sec EXITX             ; alguien sale por la puerta (C = sentido)
 ld a,(TWO)
 or a
 jr nz,.dos
 ld a,$12
 call $2d06
 jp $591f
.dos: ld a,c
 ld (XC),a
 dec a
 ld a,1
 jr z,.e
 xor a
.e: ld ($e39e),a
 ld a,(LIV)
 or a
 ld hl,$e700
 jr z,.u
 call FCT1
 ld hl,CT2
.u: ld (XP),hl
 ld a,$12
 call $2d06
 ld hl,$e6ac
 ld b,32
 call ZER
 ld hl,$e6f8
 ld b,8
 call ZER
 ld hl,$e6ec
 ld b,12
 call ZER
 ld hl,CT2+OLX
 ld b,12
 call ZER
.l: ld hl,(XP)
 ld a,(XC)
 ld c,a
 ld e,0
 ld b,12
.m: ld a,(hl)
 or a
 jr z,.n
 add a,c
 ld (hl),a
 inc e
.n: inc hl
 djnz .m
 push de
 rst $20
 ld a,(AL)
 or a
 call nz,$5ed3
 ld a,(AL+1)
 or a
 call nz,ANI2
 pop de
 ld a,e
 or a
 jr nz,.l
 ld a,($e39d)
 and $7f
 dec a
 jr nz,.f
 ld b,100              ; la prima, para los que esten dentro
.b: ld c,0
.b1: ld a,c
 ld (WHO),a
 ld hl,AL
 ld d,0
 ld e,a
 add hl,de
 ld a,(hl)
 or a
 jr z,.b2
 push bc
 ld hl,$0010
 call $6b55
 pop bc
.b2: inc c
 ld a,c
 cp 2
 jr c,.b1
 rst $20
 djnz .b
.f: jp $597c
; ---------------------------------------------------------------- jefes
@sec ST5
 ld sp,STK5
 ld hl,$7da4
 push hl
 jp $7feb
@sec STB
 ld ($e732),a
 push af
 ld a,(WHO)
 ld (BOSSW),a
 pop af
 ret
@sec SBW
 ld a,(BOSSW)
 ld (WHO),a
 ld a,($e732)
 ret
@sec AIM               ; a quien dispara
 ld a,(TWO)
 or a
 jr z,.u
 ld a,(AL)
 or a
 jr z,.d
 ld a,(AL+1)
 or a
 jr z,.u
 ld a,r
 rrca
 jr c,.u
.d: ld a,($f000+S2+3)
 ret
.u: ld a,($f020)
 ret
@sec BHIT              ; bola del jefe a la altura del Vaus (D = sitio)
 ld a,(TWO)
 or a
 jr nz,.dos
 ld a,($f01f)
 jp $80c7
.dos: ld a,($e39a)
 or a
 ret nz
 ld a,(AL)
 or a
 ld hl,$f01f
 ld b,1
 call nz,.m
 ld a,(AL+1)
 or a
 ret z
 ld hl,$f000+S2+2
 ld b,2
.m: ld a,(hl)
 add a,8
 cp d
 ret c
 inc hl
 ld a,(hl)
 add a,8
 cp d
 ret nc
 ld a,(HITP)
 or a
 ret nz
 ld a,b
 ld (HITP),a
 xor a
 ld hl,$e5cb
 ld b,4
.z: ld (hl),a
 inc hl
 djnz .z
 ld a,$10
 ld ($ec15),a
 ret
@sec W840              ; jefe contra bola: con dos, todas las bolas (hasta 4)
 ld a,(TWO)
 or a
 jr nz,.dos
 inc hl
 inc hl
 ld a,(hl)
 jp $840e
.dos: inc hl
 inc hl
 ld bc,.un
 jp BUCLE
.un: ld a,(hl)
 jp $840e
@sec W8E3
 ld a,(TWO)
 or a
 ld bc,.un
 jr nz,BUCLE
.un: ld a,($e3af)
 jp $8e42
BUCLE: ld (BFN),bc     ; llama a BC con cada bola puesta en el sitio de la 0
 push hl
 push de
 xor a
.o: ld (BIX),a
 ld b,a
 inc b
 ld a,($e5cb)
.r: rrca
 djnz .r
 jr nc,.sig
 ld a,(BIX)
 or a
 call nz,EXB
 ld a,(BIX)
 ld e,a
 ld d,0
 ld hl,OWN
 add hl,de
 ld a,(hl)
 ld (WHO),a
 pop de
 pop hl
 push hl
 push de
 call .ll
 ld a,(BIX)
 or a
 call nz,EXB
.sig: ld a,(BIX)
 inc a
 cp 4
 jr c,.o
 pop de
 pop hl
 ret
.ll: ld bc,(BFN)
 push bc
 ret
EXB: ld a,(BIX)        ; cambia la bola IDX por la 0
 call BPTR
 ld de,$e3ad
 ld b,13
.l: ld a,(de)
 ld c,(hl)
 ld (hl),a
 ld a,c
 ld (de),a
 inc hl
 inc de
 djnz .l
 ret
@sec FREEZ             ; jefe vencido: bolas paradas
 xor a
 ld ($e3af),a
 ld a,(TWO)
 or a
 jr nz,.dos
 ld a,$58
 ld ($d359),a
 ret
.dos: xor a
 ld ($e3bc),a
 ld ($e3c9),a
 ld ($e3d6),a
 ld hl,$d359
 ld b,4
.a: ld (hl),$58
 inc hl
 djnz .a
 ret
; ---------------------------------------------------------------- escenas: J2 acompana
@sec ESC1
 ld hl,$c12b           ; Vaus de la presentacion: 2 sprites
 ld bc,$0224
 call ESC
 jp $07d8
@sec ESC2
 ld hl,$c122           ; y el del final: 3
 ld bc,$0328
 call ESC
 jp $09f7
ESC: ld a,(TWO)        ; copia B sprites desde HL a 1B0.., C puntos a la izquierda
 or a
 ret z
 ld de,$c1b0
.l: push bc
 ld a,(hl)             ; dibujo
 ld (de),a
 set 4,h
 set 4,d
 ld a,(hl)
 ld (de),a
 set 1,h
 set 1,d
 ld a,(hl)             ; color
 cp $10
 jr nz,.c
 ld a,PV2
.c: ld (de),a
 res 4,h
 res 4,d
 ld a,(hl)             ; altura
 ld b,a
 or a
 jr z,.z
 ld a,b
 add a,10
.z: ld (de),a
 res 1,h
 res 1,d
 set 4,h
 set 5,h
 set 4,d
 set 5,d
 ld a,(hl)             ; sitio
 or a
 jr z,.y
 add a,c
 jr nc,.y
 xor a
.y: ld (de),a
 res 4,h
 res 5,h
 res 4,d
 res 5,d
 inc hl
 inc de
 pop bc
 djnz .l
 ret
; ---------------------------------------------------------------- firmas
@sec HSPT
 ld hl,$e39f
 ld a,(HS)
 or a
 ret
@sec HTXT
 ld ix,$9ad0
 ld a,(TWO)
 or a
 ret z
 ld ix,HT1
 ld a,(HS)
 or a
 ret z
 ld ix,HT2
 ret
@sec HDIAL
 ld hl,$e390
 ld a,(HS)
 or a
 ret z
 push de
 ld de,($e72e)
 srl d
 rr e
 ld hl,$0800
 or a
 sbc hl,de
 ld a,h
 and 7
 ld h,a
 ld (HBUF),hl
 ld hl,HBUF
 pop de
 ret
@sec HBTN
 ld hl,$e392
 ld a,(HS)
 or a
 ret z
 ld a,($e7e7)
 rlca
 rlca
 rlca
 ld hl,HB2
 ld (hl),a
 ret
@sec HTS                ; textos de la firma, con el numero de jugador (detras va el puesto)
HT1:
 db $13,$c0,$b0,$38,$20,$20,$50,$4c,$41,$59,$45,$52,$20,$31,$20,$49
 db $53,$20,$42,$45,$53,$54,$20,$18,$d0,$a0,$30,$50,$4c,$45,$41,$53
 db $45,$20,$49,$4e,$50,$55,$54,$20,$59,$4f,$55,$52,$20,$4e,$41,$4d
 db $45,$2e,$20,$10,$b0,$88,$88,$41,$20,$42,$20,$43,$20,$44,$20,$45
 db $20,$46,$20,$47,$20,$48,$20,$10,$b0,$70,$88,$49,$20,$4a,$20,$4b
 db $20,$4c,$20,$4d,$20,$4e,$20,$4f,$20,$50,$20,$10,$b0,$58,$88,$51
 db $20,$52,$20,$53,$20,$54,$20,$55,$20,$56,$20,$57,$20,$58,$20,$10
 db $b0,$40,$88,$59,$20,$5a,$20,$20,$20,$2e,$20,$21,$20,$3f,$20,$5b
 db $20,$5d,$20,$0f,$b0,$28,$00,$59,$4f,$55,$52,$20,$4e,$41,$4d,$45
 db $20,$20,$1c,$1c,$1c,$20
HT2:
 db $13,$c0,$b0,$38,$20,$20,$50,$4c,$41,$59,$45,$52,$20,$32,$20,$49
 db $53,$20,$42,$45,$53,$54,$20,$18,$d0,$a0,$30,$50,$4c,$45,$41,$53
 db $45,$20,$49,$4e,$50,$55,$54,$20,$59,$4f,$55,$52,$20,$4e,$41,$4d
 db $45,$2e,$20,$10,$b0,$88,$88,$41,$20,$42,$20,$43,$20,$44,$20,$45
 db $20,$46,$20,$47,$20,$48,$20,$10,$b0,$70,$88,$49,$20,$4a,$20,$4b
 db $20,$4c,$20,$4d,$20,$4e,$20,$4f,$20,$50,$20,$10,$b0,$58,$88,$51
 db $20,$52,$20,$53,$20,$54,$20,$55,$20,$56,$20,$57,$20,$58,$20,$10
 db $b0,$40,$88,$59,$20,$5a,$20,$20,$20,$2e,$20,$21,$20,$3f,$20,$5b
 db $20,$5d,$20,$0f,$b0,$28,$00,$59,$4f,$55,$52,$20,$4e,$41,$4d,$45
 db $20,$20,$1c,$1c,$1c,$20
