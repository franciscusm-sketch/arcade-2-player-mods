; Super Pang a 3 jugadores. Codigo nuevo en la ROM fija (visible desde cualquier banco).
; P1 = $E200, P2 = $E280 y P3 = $E300: el codigo original ya trabaja relativo a IX.
; (ix+$11) = numero de jugador 0,1,2. En arpones y globos el dueno va multiplicado por 2: 0,2,4.
P3     equ $e300
H3A    equ $ee00            ; dos puntas de arpon ($20)
H3B    equ $ee20
BL3    equ $ee40            ; 12 balas de vulcan ($18)
POOL3  equ $ef60
SHD3   equ $ef80            ; chispa del disparo ($10)
P3IN   equ $ef90            ; mando de P3: actual y anterior (mismo formato que FCC0)
PORT3  equ $ef92            ; 1 = el puerto del tercer mando existe
ST3    equ $ef93            ; 0 fuera, 1 juega, 2 continuar, 3 firma, 4 game over
TM3    equ $ef94            ; temporizador (2)
CNT3   equ $ef96            ; balas libres
PTR3   equ $ef97            ; pila de balas libres (2)
HN3    equ $ef99            ; puntas libres
MRK    equ $ef9a            ; inicio del tramo de sprites en curso (2)
PALB   equ $ef9c            ; paleta de cuerpo y de arpon (0 = ninguna)
PALS   equ $ef9d
NIDX   equ $ef9e            ; firma: letra elegida
NPOS   equ $ef9f
NTXT   equ $efa0            ; 3 letras en ASCII
NBUF   equ $efa4            ; letras como las lee el original: palabra + 2 de relleno
NREP   equ $efb0
RES3F  equ $efb2            ; resultado de la fase: 0 nada, 1 premio, 2 sin premio
NSEC   equ $efb3
SAVB   equ $f008            ; paletas originales guardadas
SAVS   equ $f028
RNG    equ $e6c0            ; tramos de sprites de P3: cuantos, y (inicio, fin, clase)
TABM   equ $7700            ; bit de cada paleta candidata (alineada a pagina)
POSTAB equ $7600
LASTB  equ $efb4            ; segundo color que escribimos: si cambia, el juego ha recargado la paleta
LASTS  equ $efb6

; ---------------------------------------------------------------- utilidades
; indice de tabla: P3 usa los dibujos de P1
IDX:    ld a,(ix+$11) | cp 2 | ret nz | xor a | ret
; para rutinas del marcador original: con P3 se vuelve sin hacer nada
XP3:    ld a,(ix+$11) | cp 2 | ret c | pop af | ret
; suma el dueno del arpon al indice (P3 como P1)
ADOWN:  push bc | ld b,a | ld a,(ix+$11) | cp 4 | jr nz,.n | xor a
.n:     add a,b | pop bc | ret
IDXS:   ld a,(ix+$11) | cp 4 | ret nz | xor a | ret
JPHL:   jp (hl)
; HL = vidas de alguien (NZ si queda alguna)
LIV3:   ld a,($e260) | ld hl,$e2e0 | or (hl) | ld hl,P3+$60 | or (hl) | ret
ALV3:   ld a,($e200) | ld hl,$e280 | or (hl) | ld hl,P3 | or (hl) | ret
; llama con P2 y con P3 a la rutina que va detras del call
DO23:   pop hl | ld e,(hl) | inc hl | ld d,(hl) | inc hl | push hl | push de
        ld ix,$e280 | ex de,hl | call JPHL
        pop hl | ld ix,P3 | jp (hl)
; marca de tramo de sprites: MRK0 al empezar, MRK1 al acabar con A = clase
MRK0:   push hl | ld hl,($e090) | ld (MRK),hl | pop hl | ret
MRK1:   push hl | push de | push bc | ld b,a
        ld hl,($e090) | ld de,(MRK) | or a | sbc hl,de | jr z,.f
        ld a,(RNG) | cp 10 | jr nc,.f
        ld c,a | add a,a | add a,a | add a,c | ld hl,RNG+1 | add a,l | ld l,a
        ld (hl),e | inc l | ld (hl),d | inc l
        ld de,($e090) | ld (hl),e | inc l | ld (hl),d | inc l | ld (hl),b
        ld hl,RNG | inc (hl)
.f:     pop bc | pop de | pop hl | ret

; ---------------------------------------------------------------- mandos y monedas
RDPAD:  call $0113
        ld hl,(P3IN) | ld h,l
        in a,($09) | bit 1,a | jr z,.no
        cpl | and $fd | ld l,a | ld (P3IN),hl
        ld a,1 | ld (PORT3),a | ret
.no:    xor a | ld l,a | ld h,a | ld (P3IN),hl | ld (PORT3),a | ret
RD0:    in a,($00) | cpl | ld (de),a
        in a,($09) | bit 1,a | ret z
        bit 0,a | ret nz
        ld a,(de) | or $80 | ld (de),a | ret
; NZ si P3 acaba de pulsar los botones de A
EDGE:   push bc | ld b,a | ld a,(P3IN+1) | cpl | ld c,a | ld a,(P3IN) | and c | and b | pop bc | ret
; cobra B creditos. NC = pagado
PAY:    ld a,($fce2) | sub b | jr c,.fp | ld ($fce2),a | or a | ret
.fp:    ld a,($fcec) | or a | scf | ret z | ccf | ret

; ---------------------------------------------------------------- entrar
CLR3:   ld ($e291),a
        push hl | push de | push bc
        ld hl,P3 | ld de,P3+1 | ld bc,$007f | ld (hl),0 | ldir
        ld a,2 | ld (P3+$11),a
        xor a | ld (ST3),a | ld (RNG),a | ld (RES3F),a | ld (PALB),a | ld (PALS),a
        pop bc | pop de | pop hl | ret
JOIN3:  ld ix,P3 | ld (ix+$11),2 | ld a,1 | ld (ST3),a
        ld (ix+$2f),0 | ld (ix+$5f),0
        call INIT3 | ld ix,P3
        call $140e                       ; vidas, inmunidad y puntos a 0, como el original
        xor a | ld (P3+$61),a | ld (P3+$62),a | ret
; START3 en el titulo: partida con P3
TIT3:   ld hl,$fcc5
        ld a,4 | call EDGE | ret z
        push hl | ld a,($fcef) | inc a | ld b,a | call PAY | pop hl | ret c
        pop hl
        ld hl,$e080 | ld (hl),2 | inc hl | ld (hl),6
        call $13d0 | call $1104 | jp JOIN3

; ---------------------------------------------------------------- disparos de P3: preparar
STG3:   call INIT3 | xor a | ld (RES3F),a | jp $835d
INIT3:  ld hl,H3A | ld de,H3A+1 | ld bc,$018f | ld (hl),0 | ldir
        ld a,1 | ld (H3B+1),a | ld (H3A+$10),a | ld (H3B+$10),a
        ld a,4 | ld (H3A+$11),a | ld (H3B+$11),a
        ld ix,BL3 | ld b,12 | ld c,0 | ld de,$0018
.l:     ld (ix+1),c | ld (ix+$10),2 | ld (ix+$11),4 | inc c | add ix,de | djnz .l
        ld hl,$918a | ld (SHD3+2),hl
REARM3: xor a | ld (H3A),a | ld (H3B),a
        ld hl,$8055 | ld (H3A+2),hl | ld (H3B+2),hl
        ld a,2 | ld (HN3),a | ld a,12 | ld (CNT3),a
        ld hl,POOL3 | ld (PTR3),hl
        ld de,BL3 | ld b,12
.p:     ld (hl),e | inc hl | ld (hl),d | inc hl
        push hl | ld h,d | ld l,e | ld (hl),0 | inc hl | inc hl | ld (hl),$35 | inc hl | ld (hl),$86
        ld hl,$0018 | add hl,de | ex de,hl | pop hl | djnz .p
        ret
XRE3:   ld a,(ix+$11) | cp 2 | ret c | pop af
        push ix | call REARM3 | pop ix | ret
; reservar punta (Z/A=0 si no hay) y bala (acarreo si hay)
AL3:    ld a,(HN3) | or a | ret z | dec a | ld (HN3),a
        ld iy,H3A | ld a,(H3A) | or a | ret z | ld iy,H3B | ret
AB3:    ld a,(CNT3) | or a | ret z | dec a | ld (CNT3),a
        ld hl,(PTR3) | ld e,(hl) | inc hl | ld d,(hl) | inc hl | ld (PTR3),hl
        push de | pop iy | scf | ret
; se puede disparar? (ix+$20 = $0A)
CF3S:   ld a,(HN3) | cp 2 | ret nz | ld (ix+$20),$0a | ret
CF3D:   ld a,(HN3) | or a | ret z | ld (ix+$20),$0a | ret
CF3V:   ld a,(CNT3) | or a | ret z | ld (ix+$20),$0a | ret
ACT3:   dw $ac7d,$ac93,$ac7d,$aca7,$ac88,$ac9d,$ac88,$acb1,CF3S,CF3D,CF3S,CF3V
FIRE:   ld a,(ix+$57) | rst $18
        dw $ad2b,$ad2b,$ad54,$ad78,$ad26,$ad26,$ad4f,$ada4,F3N,F3N,F3P,F3V
F3N:    call AL3 | jp $ad2e
F3P:    call AL3 | jp $ad57
F3V:    ld (ix+$55),4
        call AB3 | ret nc | ld a,0 | ld de,$fff8 | call $adce | ld a,0 | call $2baf
        call AB3 | ret nc | ld a,2 | ld de,$0000 | call $adce
        call AB3 | ret nc | ld a,4 | ld de,$0008 | jp $adce
; devolver punta / bala al terminar
HEND:   ld hl,$e677 | ld a,(ix+$11) | cp 4 | ret nz | ld hl,HN3 | ret
FREE23: push ix | pop de | ld a,(ix+$11) | cp 4 | jr z,.t | ld hl,$e675 | jp $870f
.t:     ld hl,CNT3 | inc (hl) | ld hl,(PTR3) | dec hl | ld (hl),d | dec hl | ld (hl),e | ld (PTR3),hl | ret
; seleccion de direcciones por dueno del arpon (rama "no es P1")
SEL1:   ld iy,$e8b0 | ld hl,$e2bc | ld a,(ix+$11) | cp 4 | ret nz | ld iy,SHD3 | ld hl,P3+$3c | ret
SELIN:  ld hl,$fcc3 | ld a,(ix+$11) | cp 4 | ret nz | ld hl,P3IN+1 | ret
SELB:   ld hl,$e2be | ld a,(ix+$11) | cp 4 | ret nz | ld hl,P3+$3e | ret
KIL3:   ld hl,$e2d8 | ld a,(ix+$18) | cp 4 | ret nz | ld hl,P3+$58 | ret
SELIX:  ld ix,$e280 | cp 4 | ret nz | ld ix,P3 | ret
TB90:   dw $e259,$e2d9,P3+$59
AL909:  ld iy,P3 | call $909a | ld iy,$e280 | ret
X952:   ld ix,P3 | call $a952 | ld ix,$e280 | ret
X96A:   ld hl,P3 | call $a96a | ld hl,$e280 | ret
SC23:   cp 4 | jp nz,$2cbd
SC3:    ld a,(P3) | or a | ret z
        ld hl,P3+$42 | call $2d0c | ld ix,P3 | call $2d28 | ld hl,P3+$40 | jp $2db1
; encolar puntos para el dueno (la base puede ser $0A, normales, o $0E, 50 puntos); P3 tiene sus propias tareas $18 y $1A
Q18:    ld a,(ix+$18) | jr Q4
Q01:    ld a,(ix+1)
Q4:     cp 4 | jp nz,$10e3
        ld a,d | cp $0e | ld d,$18 | jp z,$10e3 | ld d,$1a | jp $10e3
Q11:    ld a,(ix+$11) | cp 2 | jp nz,$10e3 | ld d,$18 | jp $10e3
SC3F:   ld a,(P3) | or a | ret z
        ld a,$50 | ld de,0 | ld hl,P3+$43 | call $2d04 | ld ix,P3 | call $2d28 | ld hl,P3+$40 | jp $2db1
SC3T:   ld a,($e144) | ld hl,$2e44 | rst $28 | jp SC3
; icono del arma: lo dibuja el marcador nuevo
WICON:  pop af | jp $b160

; ---------------------------------------------------------------- bucles del fotograma
UPD23:  ld a,($e280) | or a | jr z,.p3
        ld hl,($fcc2) | ld ($fccd),hl | ld ix,$e280 | call $a54b
.p3:    ld a,(P3) | or a | ret z
        call MRK0
        ld hl,(P3IN) | ld ($fccd),hl | ld ix,P3 | call $a54b
        xor a | jp MRK1
FRZ23:  ld a,($e280) | or a | jr z,.p3 | ld ix,$e280 | call .u
.p3:    ld a,(P3) | or a | ret z
        call MRK0 | ld ix,P3 | call .u | xor a | jp MRK1
.u:     ld a,(ix+0) | cp 5 | jp z,$a54b | jp $bd4d
COL23:  ld ix,$e280 | ld a,($e280) | or a | call nz,$b604
        ld ix,P3 | ld a,(P3) | or a | jp nz,$b604 | ret
OBJ3:   ld a,(ix+0) | or a | ret z | ld l,(ix+2) | ld h,(ix+3) | jp (hl)
SH3:    ld a,($e3e0) | or a | jr z,.a | ld ix,$e3e0 | ld hl,($e3e2) | call JPHL
.a:     call MRK0
        ld ix,H3A | call OBJ3 | ld ix,H3B | call OBJ3
        ld a,1 | jp MRK1
SH3F:   call MRK0
        ld ix,H3A | ld a,(H3A) | cp 1 | call z,$82d1
        ld ix,H3B | ld a,(H3B) | cp 1 | call z,$82d1
        ld a,1 | call MRK1 | ld ix,$e380 | ret
BUL3:   ld a,($e628) | or a | jr z,.a | ld ix,$e628 | ld hl,($e62a) | call JPHL
.a:     ld a,(CNT3) | cp 12 | ret z
        call MRK0
        ld ix,BL3 | ld b,12
.l:     push bc | push ix | call OBJ3 | pop ix | pop bc | ld de,$0018 | add ix,de | djnz .l
        ld a,1 | jp MRK1
BUL3F:  ld a,(CNT3) | cp 12 | jr z,.f
        call MRK0
        ld ix,BL3 | ld b,12
.l:     push bc | push ix | ld a,(ix+0) | cp 1 | call z,$20fb | pop ix | pop bc | ld de,$0018 | add ix,de | djnz .l
        ld a,1 | call MRK1
.f:     ld a,($e400) | ret
SHD23:  ld a,($e8b0) | or a | jr z,.a | ld ix,$e8b0 | ld hl,($e8b2) | call JPHL
.a:     ld a,(SHD3) | or a | ret z
        call MRK0 | ld ix,SHD3 | call OBJ3 | ld a,1 | jp MRK1
SHDF:   ld a,(SHD3) | cp 1 | jr nz,.f
        call MRK0 | ld ix,SHD3 | call $20fb | ld a,1 | call MRK1
.f:     ld ix,$e8b0 | ret

; ---------------------------------------------------------------- vida, muerte y fases
S5F:    ld ($e2df),a | ld (P3+$5f),a | ret
S4E:    ld ($e2ce),a | ld (P3+$4e),a | ret
S58:    ld ($e2d8),a | ld (P3+$58),a | ret
C361:   call $03ac | xor a | ld (P3+$61),a | ret
; dificultad que baja al morir: P3 solo cuenta si juega el solo
DIF3:   ld a,(ix+$11) | cp 2 | ret nz
        pop hl | ld a,($e08c) | or a | ret nz | jp $3155
; queda otro jugador con vidas o decidiendo si continua? (IY = el otro entre P1 y P2)
OTH3:   ld a,(iy+$60) | or a | ret nz | ld a,(iy+$61) | cp 6 | jr z,.si
P3ACT:  ld a,(P3+$60) | or a | ret nz | ld a,(P3+$61) | cp 6 | jr z,OTH3_si | xor a | ret
OTH3_si: or a | ret
; el jugador 1 o 2 se va del todo
OUT12:  and (hl) | ld (hl),a | jr nz,.sale
        ld a,(ST3) | or a | ret z | cp 5 | ret z
.sale:  pop hl | ret
; posicion de salida
POS3:   ld a,(ix+$11) | ld (ix+$21),a | ld hl,$b3da | or a | ret z
        ld hl,$b3dd | dec a | ret z
        ld (ix+$21),0 | ld hl,POSTAB | ret
POSP:   ld de,$00f0 | ld a,(ix+$11) | ld (ix+$21),a | or a | ret z
        ld de,$0110 | dec a | ret z
        ld (ix+$21),0 | ld de,$0100 | ret
; Panic: el caido vuelve si queda otro en pie; si no queda nadie, se repite
REV:    ld ix,$e200 | call .uno | ld ix,$e280 | call .uno | ld ix,P3
.uno:   ld a,(ix+$2f) | cp 4 | ret nz
        ld c,0
        ld iy,$e200 | call .mira | ld iy,$e280 | call .mira | ld iy,P3 | call .mira
        bit 0,c | jr nz,.vive
        bit 1,c | ret nz
        ld hl,$e080 | ld (hl),$1c | jp $2ba7
.vive:  ld a,(ix+$60) | or a | ret z
        ld (ix+0),4 | ld (ix+$24),$d2 | ld (ix+$23),0 | ld (ix+$2f),0 | ret
.mira:  ld a,(ix+$11) | cp (iy+$11) | ret z
        ld a,(iy+0) | or a | ret z
        ld a,(iy+$2f) | or a | jr nz,.mur | set 0,c | ret
.mur:   set 1,c | ret
; Panic: pedir globos con abajo
DN3:    call $9762
        ld a,(P3) | or a | ret z
        ld a,(P3IN) | and $f0 | cp $40 | ret nz
        ld hl,$e0cb | set 2,(hl) | ld a,$0a | ld ($e0db),a | ld a,$96 | ld ($e1b9),a | ret
DN3B:   call nz,$10e3 | ld a,($e0cb) | and 4 | ret z | ld de,$180a | jp $10e3
A3B7X:  call nz,$10e3 | ld a,(P3+$60) | or a | ret z | ld de,$185c | jp $10e3
; cuenta atras de continuar en grande
CONT9:  ld a,($e2e1) | cp 6 | ld a,($e2f0) | ret z
        ld a,(P3+$61) | cp 6 | ld a,(P3+$70) | ret z | ld a,($e2f0) | ret

; ---------------------------------------------------------------- pantallas sin accion
MAPIN:  ld a,($e08c) | ld b,a | ld c,0
        and 1 | jr z,.b | ld a,($fcc0) | or c | ld c,a
.b:     bit 1,b | jr z,.c | ld a,($fcc2) | or c | ld c,a
.c:     ld a,(ST3) | cp 1 | jr nz,.d | ld a,(P3IN) | or c | ld c,a
.d:     ld a,b | or a | jr nz,.e | ld a,(ST3) | or a | jr nz,.e | ld a,($fcc0) | ld c,a
.e:     ld a,c | or a | ret
M3:     ld a,(ST3) | cp 1 | jr nz,.f
        ld hl,(P3IN) | ld ($fccd),hl | call $a01e
.f:     ld a,($e08c) | ret
S3B:    ld a,(ST3) | cp 1 | jr nz,.n
        ld a,8 | call EDGE | jr z,.n | pop hl | jp $8cd4
.n:     ld hl,$fcc1 | ret
S3:     ld a,(ST3) | cp 1 | jr nz,.n
        ld a,8 | call EDGE | jr z,.n | pop hl | jp $8be0
.n:     ld hl,$fcc1 | ret
A7F8X:  ld a,(ix+$1f) | or a | jr nz,.y | pop hl | ret
.y:     ld a,(P3+$60) | or a | ret z
        ld b,(ix+$1f)
.l:     ld a,$10 | ld hl,P3+$42 | call $9a9b | djnz .l | ret

; resultado de la fase a tres: gana quien mas globos revienta
RES3:   ld a,(P3+$60) | or a | jr nz,.tres
.orig:  ld a,($e0c1) | rst $18
        dw $85f5,$85f5,$8661,$85be
.tres:  ld a,($e0c1) | or a | jr nz,.con
        ; P3 solo: el panel de la izquierda es suyo
        ld iy,$8a03 | ld hl,$d916 | ld de,$cc8b | call $898a | call $87ae
        ld a,$10 | ld ($e14f),a | ld (ix+$1f),0 | ld hl,$d924
        ld a,($e1c2) | call $8815 | ld a,($e1c1) | call $8815
        ld a,($e1c0) | and $f0 | ld ($e1c0),a | call $8806 | jr .premio
.con:   ld b,0 | bit 1,a | jr z,.x1 | ld hl,$e258 | ld b,(hl)
.x1:    bit 2,a | jr z,.x2 | ld a,($e2d8) | cp b | jr c,.x2 | ld b,a
.x2:    ld a,(P3+$58) | cp b | jr z,.igual | jr nc,.gana
        ld a,2 | ld (RES3F),a | jr .orig
.igual: call .orig | jr .premio
.gana:  ld (ix+$1d),6
        ld a,($e0c1) | bit 1,a | jr z,.g2
        ld iy,$89e1 | ld hl,$d82e | ld de,$cc17 | call $898a
        ld iy,$8a14 | ld hl,$d91c | ld de,$cc8e | call $898a
.g2:    ld a,($e0c1) | bit 2,a | jr z,.g3
        ld iy,$89e1 | ld hl,$d85c | ld de,$cc2e | call $898a
        ld iy,$8a14 | ld hl,$d94a | ld de,$cca5 | call $898a
.g3:    call $87ae
.premio: ld a,1 | ld (RES3F),a
        ld a,(P3) | or a | ret z
        ld a,($e1c0) | and $f0 | ld de,($e1c1)
        ld hl,P3+$43 | call $2d04 | push ix | ld ix,P3 | call $2d28 | pop ix
        ld hl,P3+$40 | jp $2db1

BOL1:   ld a,($e258) | ld b,a | call SOLO3 | ld a,b | ret z | ld a,(P3+$58) | ret
ROT1:   ld de,$0810 | call SOLO3 | jp z,$10e3 | ret
; NZ si P1 no juega y el panel izquierdo es de P3
SOLO3:  ld a,($e260) | ld hl,$e2e0 | or (hl) | jr nz,.no | ld a,(P3+$60) | or a | ret
.no:    xor a | ret
; ---- enemigos que buscan a alguien (banco 4)
ENE3:   ld a,(hl) | or a | ret nz | ld a,(P3) | or a | ret nz | pop hl | ret
; (ix+$22) = a quien persigue: 0, 2 o 4. Con P3 en juego, el mas cercano en horizontal
AIM:    ld a,(P3) | or a | jr nz,.t | ld a,($e200) | ret
.t:     pop hl | ld de,$7fff | ld c,0
        ld hl,$e200 | ld b,0 | call .m | ld hl,$e280 | ld b,2 | call .m | ld hl,P3 | ld b,4 | call .m
        ld (ix+$22),c | ret
.m:     ld a,(hl) | or a | ret z
        ld a,l | add a,$0a | ld l,a | ld a,(hl) | inc hl | ld h,(hl) | ld l,a
        push de | ld e,(ix+$0a) | ld d,(ix+$0b) | or a | sbc hl,de | jr nc,.p
        ex de,hl | ld hl,0 | or a | sbc hl,de
.p:     pop de | push hl | or a | sbc hl,de | pop hl | ret nc | ex de,hl | ld c,b | ret
; el que se lanza en picado: el original solo miraba a P1 si nadie habia elegido objetivo
AIMV:   ld a,(P3) | or a | call nz,.x | ld a,(ix+$22) | ret
.x:     call AIM | ret
TB9F:   dw $e20a,$e28a,P3+$0a
; mitad de la pantalla en que esta el objetivo: P3 solo si no queda otro
AIM2:   ld a,($e200) | ld hl,$e280 | or (hl) | jr nz,.o | ld a,(P3) | or a | jr z,.o
        pop hl | ld a,(P3+$0b) | ret
.o:     ld a,($e200) | ret
; premio para todos los que siguen vivos
PRE3:   ld a,(P3) | or a | jr z,.f
        ld hl,$b39a | ld (ix+$18),4 | push ix | call $b2c4 | pop ix
.f:     ld a,($e280) | ret
X914:   ld iy,P3 | call $b914 | ld iy,$e280 | ret
; ---- final del juego
FIN3:   ld ix,P3 | call $3a97 | ld ix,$e280 | ret
FINP:   ld a,(P3) | or a | jr z,.f | ld a,(P3+$40) | add a,1 | daa | ld (P3+$40),a
.f:     ld a,($e200) | ret
FINV:   ld a,(P3+$60) | or a | jr z,.f | ld b,a
.l:     ld a,$10 | ld hl,P3+$41 | call $9a9b | djnz .l
.f:     ld a,($e260) | ret
FINS:   ld a,(ST3) | cp 1 | jr nz,.f | ld hl,P3IN | ld a,(hl) | inc hl | and (hl) | jr z,.f | pop hl | ret
.f:     ld a,($e260) | ret
; con la partida terminada y P3 firmando, nadie puede entrar
JOK:    ld a,(ST3) | or a | jr z,.f | ld a,($e080) | sub $12 | jr nz,.f | inc a | ret
.f:     ld a,($e09d) | ret

; ---------------------------------------------------------------- continuar, firmar y salir (tarea 4, banco 0)
SM3:    call $929b
        call HUD3
        ld a,(PORT3) | or a | ret z
        ld a,($e08a) | or a | ret z
        ld ix,P3
        ld a,(ST3) | add a,a | rst $18
        dw .fuera,.juega,.cont,.firma,.over,.nadie
.fuera: ld a,(P3+$60) | or a | jr nz,.pasa1
        ld a,($e09d) | or a | ret nz | ld a,($e080) | cp $12 | ret z
        ld a,4 | call EDGE | ret z
        ld a,($fcef) | inc a | ld b,a | call PAY | ret c
        xor a | ld (P3+$51),a
        jp JOIN3
.pasa1: ld a,1 | ld (ST3),a | ret
.juega: ld a,(P3+$60) | or a | ret nz
        ld a,(P3) | or a | ret nz
        ld a,($e09a) | ld hl,$e09d | or (hl) | jp nz,.fin     ; en Panic no se continua, como el original
        ld a,2 | ld (ST3),a
        ld (ix+$61),6 | ld (ix+$62),0 | ld (ix+$70),$20 | ld a,50 | ld (TM3),a | ret
.cont:  ld a,4 | call EDGE | jr z,.nst
        ld b,1 | call PAY | jr c,.nst
        ld (ix+$51),2 | jp JOIN3
.nst:   ld a,8 | call EDGE | jr nz,.baja
        ld hl,TM3 | dec (hl) | ret nz
.baja:  ld a,50 | ld (TM3),a
        ld a,(ix+$70) | sub 1 | daa | jr c,.fin | ld (ix+$70),a | ret
.fin:   ld (ix+$61),8 | ld (ix+$62),0
        ld a,($e260) | ld hl,$e2e0 | or (hl) | jr nz,.rk
        ld a,($e261) | cp 6 | jr z,.rk | ld a,($e2e1) | cp 6 | jr z,.rk
        ld a,($e080) | cp $0e | jr z,.go | cp $1e | jr nz,.rk
.go:    ld hl,$e080 | ld (hl),$10 | inc hl | ld (hl),0
.rk:    call BEST
        call $96b7
        ld a,(ix+$62) | cp 2 | jr nz,.nada
        ld a,3 | ld (ST3),a
        ld hl,NTXT | ld (hl),'.' | inc hl | ld (hl),'.' | inc hl | ld (hl),'.'
        xor a | ld (NPOS),a | ld (NREP),a | ld a,2 | ld (NIDX),a | ld a,$30 | ld (NSEC),a | ld a,57 | ld (TM3),a | ret
.nada:  ld a,4 | ld (ST3),a | ld (ix+$61),$0a | ld hl,240 | ld (TM3),hl | ret
; ---- firma
.firma: ld hl,TM3 | dec (hl) | jr nz,.f1
        ld (hl),57 | ld a,(NSEC) | sub 1 | daa | jp c,.fok | ld (NSEC),a
.f1:    ld a,8 | call EDGE | jr nz,.pon
        ld a,(P3IN) | and $30 | jr nz,.mv | ld (NREP),a | ret
.mv:    ld b,a | ld a,(NREP) | or a | jr z,.mv1 | dec a | ld (NREP),a | ret
.mv1:   ld a,8 | ld (NREP),a
        ld a,(NIDX) | bit 4,b | jr z,.iz
        inc a | cp 33 | jr c,.mv2 | xor a | jr .mv2
.iz:    sub 1 | jr nc,.mv2 | ld a,32
.mv2:   ld (NIDX),a | ret
.pon:   ld a,(NIDX) | cp 1 | jr z,.fok | or a | jr z,.bor
        ld c,a | ld a,(NPOS) | ld b,a
        add a,a | add a,a | ld hl,NBUF | rst $08 | ex de,hl
        ld a,c | add a,a | ld hl,$9ee0 | rst $08 | ld a,(hl) | ld (de),a | inc hl | inc de | ld a,(hl) | ld (de),a
        ld a,c | ld hl,LETRAS | rst $08 | ld c,(hl) | ld a,b | ld hl,NTXT | rst $08 | ld (hl),c
        ld a,b | inc a | ld (NPOS),a | cp 3 | ret c | jr .fok
.bor:   ld a,(NPOS) | or a | ret z | dec a | ld (NPOS),a | ld hl,NTXT | rst $08 | ld (hl),'.' | ret
.fok:   ld a,(NPOS) | ld (ix+$6d),a
        call $993b | call $9a24
        jp .nada
; ---- game over y fuera
.over:  ld hl,TM3 | dec (hl) | ret nz
        ld hl,P3+$40 | ld b,8
.z:     ld (hl),0 | inc hl | djnz .z
        xor a | ld (ST3),a | ld (P3+$51),a | ld (P3+$61),a | ld (P3+$62),a | ld (P3+$2f),a
        ld a,($e09a) | or a | jr z,.ov2 | ld a,5 | ld (ST3),a
.ov2:   ld a,($e08c) | or a | ret nz
        ld a,($e260) | ld hl,$e2e0 | or (hl) | ret nz
        xor a | jp $9b3c
.nadie: ret
; el mejor marcador de la partida (+44) es el que firma
BEST:   ld b,4 | ld hl,P3+$40 | ld de,P3+$44
.l:     ld a,(de) | cp (hl) | jr c,.si | ret nz | inc hl | inc de | djnz .l | ret
.si:    jp $9be0
NAMSRC: ld de,NB2 | ld a,(ix+$11) | cp 2 | ret nz | ld de,NBUF | ret
LETRAS: db "<*ABCDEFGHIJKLMNOPQRSTUVWXYZ-?! ."

; ---------------------------------------------------------------- final de cada fotograma: color y marcador
EOF:    call COLOR3
        xor a | out ($07),a | ret
; candidatas: 5, 8, 11, 7, 9 (paletas que casi nunca se usan). Bits 1,2,4,8,16
        ; tabla alineada mas abajo
COLOR3: ld a,(RNG) | or a | jr nz,.hay
        ld a,(PALB) | ld hl,PALS | or (hl) | ret z | jp SUELTA
.hay:   ; que candidatas usa este fotograma
        ld hl,($e090) | ld a,h | sub $d0 | ld h,a
        add hl,hl | add hl,hl | add hl,hl | ld b,h            ; numero de sprites = distancia / 32
        ld c,0 | ld a,b | or a | jr z,.elige
        ld hl,$d001 | ld d,hi(TABM)
; nota: la paleta recien elegida se pinta en PINTA
.s:     ld a,(hl) | and $0f | ld e,a | ld a,(de) | or c | ld c,a
        ld a,l | add a,$20 | ld l,a | jr nc,.s1 | inc h
.s1:    djnz .s
.elige: ld a,(PALB) | call BITP | and c | jr nz,.nb | ld a,(PALB) | or a | jr nz,.okb
.nb:    ld a,(PALB) | or a | call nz,RESB
        ld a,(PALS) | call BITP | or c | call LIBRE | ld (PALB),a | or a | call nz,SAVEB
.okb:   ld a,(PALS) | call BITP | and c | jr nz,.ns | ld a,(PALS) | or a | jr nz,.oks
.ns:    ld a,(PALS) | or a | call nz,RESS
        ld a,(PALB) | call BITP | or c | call LIBRE | ld (PALS),a | or a | call nz,SAVES
.oks:   call PINTA
; cambia el color de los tramos
        ld hl,RNG | ld b,(hl) | inc hl
.r:     push bc | ld e,(hl) | inc hl | ld d,(hl) | inc hl | ld c,(hl) | inc hl | ld b,(hl) | inc hl | ld a,(hl) | inc hl
        push hl | or a | ld hl,$0200 | ld a,(PALB) | jr z,.k | ld h,3 | ld a,(PALS)
.k:     or a | jr z,.sig | ld l,a                              ; H = color de P1, L = color de P3
.e:     ld a,e | cp c | jr nz,.q | ld a,d | cp b | jr z,.sig
.q:     inc de | ld a,(de) | and $0f | cp h | jr nz,.n | ld a,(de) | and $f0 | or l | ld (de),a
.n:     ld a,e | add a,$1f | ld e,a | jr nc,.e | inc d | jr .e
.sig:   pop hl | pop bc | djnz .r
        xor a | ld (RNG),a | ret
; A = paleta -> A = su bit
BITP:   push hl | ld h,hi(TABM) | ld l,a | ld a,(hl) | pop hl | ret
; A = ocupadas -> A = paleta libre o 0
LIBRE:  ld e,a | ld hl,CAND | ld b,5
.l:     ld a,(hl) | call BITP | and e | ld a,(hl) | ret z | inc hl | djnz .l | xor a | ret
CAND:   db 5,8,11,7,9
SUELTA: ld a,(PALB) | or a | call nz,RESB | ld a,(PALS) | or a | call nz,RESS
        xor a | ld (PALB),a | ld (PALS),a | ret
; direccion de la paleta A en DE
DIRP:   ld d,$c0 | cp 8 | jr c,.a | inc d
.a:     rrca | rrca | rrca | and $e0 | ld e,a | ret
; Z si la paleta DE sigue como la dejamos (BC = direccion de LASTx)
IGUAL:  push hl | ld h,d | ld l,e | inc hl | inc hl | ld a,(bc) | cp (hl) | jr nz,.f | inc hl | inc bc | ld a,(bc) | cp (hl)
.f:     pop hl | ret
RESB:   ld hl,SAVB | push bc | ld bc,LASTB | jr RES
RESS:   ld hl,SAVS | push bc | ld bc,LASTS
RES:    call DIRP | call IGUAL | jr nz,.f | ld bc,$0020 | ldir
.f:     pop bc | ret
SAVEB:  ld hl,SAVB | jr SAV
SAVES:  ld hl,SAVS
SAV:    push bc | call DIRP | ex de,hl | ld bc,$0020 | ldir | pop bc | ret
; si el juego ha recargado la paleta, lo guardado se renueva; despues se escribe la de P3
PINTA:  ld a,(PALB) | or a | jr z,.s
        call DIRP | ld bc,LASTB | call IGUAL | ld a,(PALB) | call nz,SAVEB
        ld a,(PALB) | ld hl,$c040 | call .una | ld (LASTB),hl
.s:     ld a,(PALS) | or a | ret z
        call DIRP | ld bc,LASTS | call IGUAL | ld a,(PALS) | call nz,SAVES
        ld a,(PALS) | ld hl,$c060 | call .una | ld (LASTS),hl | ret
.una:   call DIRP | push de | ld b,16
.l:     ld a,(hl) | ld c,a | inc hl | and $0f | cp (hl) | ld a,c | jr z,.ig | jr c,.ig
        rrca | rrca | rrca | rrca                             ; azulado: se cambian verde y azul
.ig:    ld (de),a | inc de | ld a,(hl) | ld (de),a | inc hl | inc de | djnz .l
        pop hl | inc hl | inc hl | ld a,(hl) | inc hl | ld h,(hl) | ld l,a | ret

; ---------------------------------------------------------------- marcadores: P1, P2 y P3 a la izquierda (11 columnas cada uno), tiempo o nivel a la derecha
; Se compone un panel en RAM (4 filas x 11 fichas y sus colores) y se copia. Uno por fotograma, cada panel cada 4.
HB     equ $e940            ; 88 bytes de fichas
HC     equ $e998            ; 44 de color
NB1    equ $e9c4            ; letras que firman P1 y P2 (el original las guardaba en la pantalla)
NB2    equ $e9d0
HTAB:  dw $e200,$dd90,$cec8 | db '1',$5a,$02,$e4,$06,0
       dw $e280,$dda6,$ced3 | db '2',$57,$01,$24,$07,0
       dw P3,$ddbc,$cede    | db '3',$59,$3e,$e4,$06,0
HUD3:   ld a,($e088) | and 3 | cp 3 | ret z
        ld c,a
        ; solo si en pantalla estan el tiempo (WORLD) o la barra de nivel
        ld hl,$ded4 | ld a,(hl) | cp $c5 | jr z,.si
        ld l,$d6 | ld a,(hl) | cp 'W' | ret nz | ld l,$d8 | ld a,(hl) | cp 'O' | ret nz
.si:    ld a,c | add a,a | add a,c | add a,a | add a,a | ld hl,HTAB | rst $08
        ld e,(hl) | inc hl | ld d,(hl) | inc hl | push de | pop ix
        ld e,(hl) | inc hl | ld d,(hl) | inc hl | push de
        ld e,(hl) | inc hl | ld d,(hl) | inc hl | push de
        push hl | pop iy
        ld hl,HB | ld b,44
.c:     ld (hl),$20 | inc l | ld (hl),0 | inc l | djnz .c
        ld b,44
.d:     ld (hl),$10 | inc l | djnz .d
        call ESTA | cp 5 | jr z,.copia
        push af
        ld hl,HB | ld a,(iy+0) | ld (hl),a | inc l | inc l | ld (hl),'P'
        ld hl,HC | ld a,(iy+1) | ld (hl),a | inc l | ld (hl),a
        pop af | push af | or a | call nz,HPTS
        ld hl,.copia | pop af | push hl
        add a,a | rst $18
        dw HINV,HJUE,HCON,HNOM,HFIN
.copia: pop de | push de | ld hl,HC | ld b,4
.k1:    push bc | ld bc,11 | ldir | ld a,53 | add a,e | ld e,a | jr nc,.k2 | inc d
.k2:    pop bc | djnz .k1
        pop hl | pop de | ld hl,HB | ld b,4
.k3:    push bc | ld bc,22 | ldir | ld a,106 | add a,e | ld e,a | jr nc,.k4 | inc d
.k4:    pop bc | djnz .k3 | ret
; en que esta: 0 puede entrar, 1 juega, 2 continuar, 3 firma, 4 game over, 5 nada
ESTA:   ld a,(ix+$60) | or a | jr z,.e | ld a,1 | ret
.e:     ld a,(ix+$11) | cp 2 | jr z,.p3
        ld a,(ix+$61) | cp 6 | jr c,.inv | ld a,2 | ret z
        ld a,(ix+$61) | cp 8 | jr z,.nom
        cp $0a | ld a,4 | ret nz
        ld a,(ix+$62) | cp 5 | ld a,4 | ret c | inc a | ret
.nom:   ld a,(ix+$62) | cp 4 | ld a,3 | ret nc | ld a,5 | ret
.inv:   ld a,($e08a) | or a | jr z,.na | ld a,($e09d) | or a | jr nz,.na | xor a | ret
.na:    ld a,5 | ret
.p3:    ld a,(PORT3) | or a | jr z,.na
        ld a,(ST3) | or a | jr z,.inv | ret
; puntos: 7 cifras sin ceros a la izquierda y un 0 fijo
; paleta $3E (nadie la usa) = la de P1 con el verde y el azul cambiados: las caras de P3
HPAL:   ld hl,$c040 | ld de,$c7c0 | ld b,16
.l:     ld a,(hl) | ld c,a | inc hl | and $0f | cp (hl) | ld a,c | jr z,.ig | jr c,.ig
        rrca | rrca | rrca | rrca
.ig:    ld (de),a | inc e | ld a,(hl) | ld (de),a | inc hl | inc e | djnz .l | ret
HPTS:   push ix | pop hl | ld a,l | add a,$40 | ld e,a | ld d,h
        ld hl,HB+4 | ld c,1
        call .par | call .par | call .par | ld a,(de) | call .alta
        ld (hl),'0' | ret
.par:   ld a,(de) | call .alta | ld a,(de) | inc de | jr .cif
.alta:  rrca | rrca | rrca | rrca
.cif:   and $0f | jr nz,.c1 | bit 0,c | jr nz,.c2
.c1:    ld c,0 | add a,'0' | ld (hl),a
.c2:    inc l | inc l | ret
; texto: ficha, color, letras, 0
HTX:    ld b,(hl) | inc hl | ld c,(hl) | inc hl | ld d,hi(HB)
.l:     ld a,(hl) | or a | ret z | inc hl | push hl
        ld l,a | ld a,b | add a,a | add a,lo(HB) | ld e,a | ld a,l | ld (de),a
        ld a,b | add a,lo(HC) | ld e,a | ld a,c | ld (de),a
        inc b | pop hl | jr .l
; ficha grande de 2x2: BC = dibujo, A = ficha, D = color
HBIG:   push hl | push af | ld h,hi(HB)
        add a,a | add a,lo(HB) | ld l,a
        ld (hl),c | inc l | ld (hl),b | inc l | inc c | ld (hl),c | inc l | ld (hl),b
        ld a,l | add a,19 | ld l,a | ld a,c | add a,$0f | ld c,a
        ld (hl),c | inc l | ld (hl),b | inc l | inc c | ld (hl),c | inc l | ld (hl),b
        pop af | add a,lo(HC) | ld l,a | ld (hl),d | inc l | ld (hl),d
        ld a,l | add a,10 | ld l,a | ld (hl),d | inc l | ld (hl),d | pop hl | ret
; dos cifras grandes: A = BCD, E = ficha
HDOS:   ld d,$10 | push af | rrca | rrca | rrca | rrca | call .u | inc e | inc e | pop af
.u:     and $0f | add a,a | ld hl,$152e | rst $08 | ld c,(hl) | inc hl | ld b,(hl) | ld a,e | jr HBIG
; dos cifras pequenas: A = BCD en HL
HDP:    push af | rrca | rrca | rrca | rrca | and $0f | add a,'0' | ld (hl),a | inc l | inc l | pop af | and $0f | add a,'0' | ld (hl),a | ret
; Z si no hay credito para B
HCRE:   ld a,($fcec) | or a | ret nz | ld a,($fce2) | cp b | jr c,.no | or 1 | ret
.no:    xor a | ret
HINV:   ld a,($e088) | and $20 | ret z
        ld a,($fcef) | inc a | ld b,a | call HCRE | ld hl,TXPUS | jr nz,.t | ld hl,TXINS
.t:     call HTX | inc hl | jp HTX
HFIN:   ld hl,TXFIN | jp HTX
HCON:   ld hl,TXCON | call HTX
        ld a,(ix+$70) | ld e,22 | call HDOS
        ld a,($e088) | and $20 | ret z
        ld b,1 | call HCRE | ld hl,TXPU1 | jr nz,.t | ld hl,TXIN1
.t:     call HTX | inc hl | jp HTX
HNOM:   ld hl,TXNOM | call HTX
        ld a,(ix+$11) | cp 2 | jr z,.p3
        ld hl,NB1 | or a | jr z,.a | ld hl,NB2
.a:     ld b,(ix+$6c) | ld c,(ix+$6d) | ld a,(ix+$66) | jr .b
.p3:    ld a,(NIDX) | ld b,a | ld a,(NPOS) | ld c,a | ld hl,NBUF | ld a,(NSEC)
.b:     push hl | ld hl,HB+38 | call HDP | pop hl
        ld e,0                               ; letra 0..3
.l:     ld a,e | cp c | jr nc,.no
        push bc | ld c,(hl) | inc hl | ld b,(hl) | dec hl | call .pon | pop bc | jr .sig
.no:    jr nz,.gui
        ld a,($e088) | and 8 | jr z,.sig
        push bc | push hl | ld a,b | add a,a | ld hl,$9ee0 | rst $08 | ld c,(hl) | inc hl | ld b,(hl) | call .pon | pop hl | pop bc | jr .sig
.gui:   ld a,e | cp 3 | ret nc
        push bc | ld bc,$070e | call .pon | pop bc
.sig:   ld a,l | add a,4 | ld l,a | inc e | ld a,e | cp 4 | jr c,.l | ret
.pon:   ld a,e | add a,a | add a,22 | ld d,$5b | jp HBIG
HJUE:   ld a,(ix+$11) | cp 2 | jr nz,.n
        ld a,(RES3F) | or a | jr z,.n
        ld hl,TXWIN | dec a | jr z,.r | ld hl,TXLOS
.r:     call HTX | inc hl | call HTX | ld a,(P3+$58) | ld hl,HB+36 | jp HDP
.n:     ld a,(ix+0) | or a | jr nz,.v | call ALV3 | ld hl,TXWAI | call nz,HTX
.v:     ld a,(ix+$60) | sub 1 | daa | jr z,.w
        ld b,3 | cp 4 | jr nc,.mas | ld b,a | jr .ic
.mas:   push af | ld hl,HB+78 | push hl | call HDP | pop hl | ld a,(hl) | cp '0' | jr nz,.dd
        inc l | inc l | ld a,(hl) | ld (hl),' ' | dec l | dec l | ld (hl),a
.dd:    pop af
.ic:    ld e,22
.i:     push bc | ld c,(iy+3) | ld b,(iy+4) | ld d,(iy+2) | ld a,e | call HBIG | pop bc | inc e | inc e | djnz .i
.w:     ld a,(ix+$11) | cp 2 | call z,HPAL | ld a,(ix+$57) | and 6 | ret z | ld hl,TICO | rst $08 | ld c,(hl) | inc hl | ld b,(hl) | ld a,30 | ld d,$15 | jp HBIG
TICO:   dw $076a,$076c,$076e,$076a
TXPUS:  db 11,$59,"PUSH",0,22,$59,"START",0
TXINS:  db 11,$5a,"INSERT",0,22,$5a,"COIN",0
TXFIN:  db 22,$58,"GAME OVER",0
TXCON:  db 11,$10,"CONTINUE?",0
TXPU1:  db 26,$59,"PUSH",0,37,$59,"START",0
TXIN1:  db 26,$5a,"INSERT",0,37,$5a,"COIN",0
TXNOM:  db 11,$5b,"NAME",0
TXWIN:  db 11,$59,"BALLS",0,33,$59,"BONUS!",0
TXLOS:  db 11,$10,"BALLS",0,33,$10,"NO BONUS",0
TXWAI:  db 11,$10,"WAIT",0
; una letra elegida por P1 o P2 se guarda en RAM (antes, en la pantalla)
NLET:   ld l,(ix+$6a) | ld h,(ix+$6b) | ld (hl),c | inc l | ld (hl),b | ret
; los marcadores viejos no se dibujan
XALL:   pop af | ret

; ================================================================ parches: banco, direccion, bytes y original
@f:0066 3 "~dba1b78f"
 call RDPAD
@f:0109 4 "~44da9ed7"
 call RD0
@f:039a 3 "~945fce9c"
 call C361
@f:0436 11 "~404f4f4e"
 call COL23
@f:0533 11 "~d85e786c"
 call COL23
@f:05b4 11 "~d76d3af3"
 call COL23
@f:13f4 3 "~e0b411b4"
 call CLR3
@f:165f 3 "~c9ea78e8"
 call XALL
@f:1673 3 "~39308a36"
 call XALL
@f:146e 3 "~57e2730c"
 call XP3
@f:20f2 4 "~f8572598"
 jp EOF
@f:3626 7 "~5e356348"
 call DO23 | dw $3675 | nop | nop
@f:36c6 7 "~412802ef"
 call DO23 | dw $36f4 | nop | nop
@f:38e0 7 "~fafb38fe"
 call DO23 | dw $38ff | nop | nop
@f:3ada 7 "~3d5d6aab"
 call DO23 | dw $3675 | nop | nop
@f:3b4d 7 "~a036c018"
 call DO23 | dw $36f4 | nop | nop
@f:3c5a 7 "~593a1484"
 call DO23 | dw $38ff | nop | nop
@f:3142 3 "~27d4f2e5"
 call DIF3
@f:3671 3 "~f55403c9"
 call S4E
@f:3b05 3 "~32adc87d"
 call S4E
@f:36d1 3 "~6e9be04b"
 call S58
@f:37cb 3 "~3723b953"
 call S5F
@f:3989 3 "~ed67bc96"
 call S5F
@f:3bfb 3 "~aafa064f"
 call S5F
@f:37aa 7 "~5aa36ab4"
 call ALV3
@f:37da 7 "~1c18e01a"
 call LIV3
@f:3845 7 "~e93f58f9"
 call LIV3
@f:3876 7 "~87446f0c"
 call LIV3
@f:3bff 7 "~8a80fb45"
 call LIV3
@f:3b9d 4 "~c3254e48"
 jp REV
@f:4376 3 "~313f78b1"
 call TIT3
@f:4478 4 "*"
 dw SC3T,SC3F
@f:7700 16 "*"
 db 0,0,0,0,0,1,0,8,2,16,0,4,0,0,0,0
@0:9b39 3 "~74bab1a4"
 call OUT12
@0:9621 11 "~30f84955"
 call OTH3 | ret nz
@0:9ce2 3 "~766529c3"
 call XALL
@0:a517 4 "~7cf3387f"
 jp FRZ23
@0:a53c 3 "~eba71ea9"
 jp UPD23
@0:a625 3 "~534db015"
 call IDX
@0:a64b 3 "~ca6f2629"
 call IDX
@0:a74a 3 "~5133a73f"
 call IDX
@0:a774 3 "~41cf1d39"
 call IDX
@0:a796 3 "~c250f858"
 call IDX
@0:a7ef 3 "~e324f35e"
 call IDX
@0:a8bb 3 "~7416f4e4"
 call IDX
@0:a914 3 "~1196c7d8"
 call IDX
@0:a925 3 "~b47ecb12"
 call IDX
@0:a93d 3 "~326e9d40"
 call IDX
@0:aaae 3 "~436de3ab"
 call IDX
@0:aac7 3 "~49a09b51"
 call IDX
@0:adeb 3 "~6570b020"
 call IDX
@0:bd72 3 "~fa530886"
 call IDX
@0:bd92 3 "~7b0dcba2"
 call IDX
@0:a94e 4 "~bf3681d5"
 call X952
@0:ac5a 3 "~7564cb2e"
 ld hl,ACT3
@0:ad0f 3 "~4a7d090d"
 jp FIRE
@0:b385 3 "~f89c752e"
 call XALL
@0:b52b 12 "~14868a6d"
 call POS3 | jr $b537
@0:b54e 15 "~624c5c16"
 call POSP | jr $b55d
@0:b561 3 "~521c5cb8"
 call XRE3
@0:b8f2 2 "~2a9cf706"
 and $18
@1:9123 3 "~66c6752e"
 call KIL3
@1:a918 3 "~a0a45f48"
 jp SC23
@1:b26b 3 "~42442fcd"
 jp SC23
@1:a967 3 "~1dba253a"
 call X96A
@1:acf6 4 "~efac1399"
 call SELIX
@1:b2ca 4 "~73121677"
 call SELIX
@1:b155 3 "~eef05b65"
 call WICON
@2:8000 4 "~1dcdff76"
 call SH3F
@2:8048 3 "~3724e5f9"
 jp SH3
@2:8066 7 "~cbab9f95"
 call SEL1
@2:80a7 3 "~df3811da"
 call ADOWN
@2:8183 3 "~552bed14"
 call IDXS
@2:81c3 3 "~2621e138"
 call IDXS
@2:81a1 3 "~c372fd56"
 call SELIN
@2:8241 3 "~f824868f"
 call HEND
@2:8501 3 "~54c67de0"
 jp BUL3
@2:8513 3 "~232aaa23"
 call BUL3F
@2:8709 3 "~b6e7b918"
 jp FREE23
@2:8ff8 3 "~1e813f34"
 call SELB
@2:9040 3 "~45e9f704"
 ld hl,TB90
@2:9096 4 "~a09e4921"
 call AL909
@2:917d 3 "~577fa316"
 jp SHD23
@2:9160 4 "~1bcfcc81"
 call SHDF
@2:962c 3 "~1ba521e6"
 call DN3
@2:9734 3 "~1fc62284"
 call DN3B
@2:a3b7 3 "~24a14c62"
 jp A3B7X
@2:9fcf 8 "~df74debc"
 call CONT9
@3:85b2 4 "~e1137dcf"
 jp RES3
@3:8b9e 3 "~320fa00c"
 call S3
@3:8c33 3 "~23003f07"
 call S3B
@3:9ff2 3 "~50286fe3"
 call M3
@3:a894 3 "~660cea83"
 jp MAPIN
@3:a7f8 5 "~69c7db06"
 call A7F8X
@5:80f6 3 "~cb58fabc"
 jp STG3
@0:9981 3 "~51a8f793"
 call NAMSRC
@f:03a2 3 "~0d6bdeba"
 call SM3
@0:a5ac 3 "~28aa0210"
 call Q11
@1:9117 3 "~b17872dc"
 call Q18
@1:a83d 3 "~9d954e82"
 call Q18
@1:acc1 3 "~5c4c7433"
 call Q01
@1:b17d 3 "~bf3fd1ea"
 jp Q18
@1:b345 3 "~034e7d9c"
 jp Q18
@2:9279 3 "~89e1fbbd"
 call Q01
@f:3828 7 "~3e6fe6f3"
 call DO23 | dw $aaf0
@f:3833 3 "~6c641e1f"
 call S5F
@f:3a93 4 "~879cb479"
 call FIN3
@0:b910 4 "~1330202e"
 call X914
@0:9469 3 "~10b8b91a"
 call JOK
@3:96eb 3 "~d1c22eaa"
 call FINP
@3:9aa6 3 "~e58f7b34"
 call FINV
@3:99ef 3 "~574d6a7b"
 call FINS
@4:8168 3 "~fa79ee7e"
 call ENE3
@4:9b1a 3 "~ff8d3906"
 call AIM
@4:9f4a 3 "~ae867612"
 call AIMV
@4:9f4d 3 "~a433264e"
 ld hl,TB9F
@4:9f6e 3 "~614681bc"
 call AIM2
@4:b280 3 "~81f48b86"
 call PRE3
@4:b2d4 3 "~cc2052ee"
 jp Q18
@4:b2e1 4 "~ec0df4db"
 call SELIX
@4:a578 3 "~7d9d8c39"
 call Q18
@4:ab4f 3 "~c2c59bc4"
 jp Q18
@4:8bc4 4 "~d964de03"
 ld (ix+$18),6
@4:8c3a 2 "~d1050902"
 cp 5
@4:8c42 3 "~269e873f"
 jp Q18
@3:88c5 3 "~c7e5cb8f"
 call BOL1
@3:886d 6 "~3ceab429"
 call ROT1
@f:167c 3 "~8beb9624"
 ret | nop | nop
; ---- marcadores nuevos: tiempo y nivel 17 columnas a la derecha, y fuera los dibujos viejos de P1 y P2
@f:0d99 3 "~1320d918"
 ld hl,$dde4
@f:0d2e 3 "~3533b878"
 ld hl,$cef2
@f:0d31 3 "~1e734dee"
 ld de,$cef3
@f:0d3b 3 "~e4d1f7d0"
 ld hl,$cef2
@f:0d3e 3 "~3a75c827"
 ld de,$cf32
@f:0d46 3 "~545bf149"
 ld hl,$cef2
@f:0d49 3 "~1e5cbb9b"
 ld de,$cf72
@f:0d51 3 "~08c28661"
 ld hl,$cef2
@f:0d54 3 "~2a840f91"
 ld de,$cfb2
@f:0dfd 3 "~890f3cd0"
 ld hl,$ceea
@f:0e0e 3 "~fb0dc066"
 ld hl,$ceea
@f:0e11 3 "~713c00d0"
 ld de,$cf2a
@f:331e 3 "~c857bbde"
 ld hl,$dde2
@f:34a6 3 "~36c91466"
 ld hl,$ded4
@f:34b0 3 "~d056c637"
 ld hl,$df54
@f:34b8 3 "~f5ed36ae"
 ld hl,$cf6a
@f:34c8 3 "~3ca511b3"
 ld hl,$cf6a
@f:34cb 3 "~943bb358"
 ld de,$cfaa
@f:2dec 3 "~166aa1a1"
 ld hl,$df5e
@5:809d 3 "~ad1391af"
 ld hl,$ddd8
@5:80a8 3 "~2eb71358"
 ld hl,$de58
@5:80b2 3 "~54762570"
 ld de,$ceec
@5:80b5 3 "~8cce1869"
 ld hl,$cf2c
@3:9e7a 3 "~6965d379"
 ld hl,$dee6
@3:9e8f 3 "~ff0d1008"
 ld hl,$deea
@a:9648 2 "=~6f8b7c22"
 dw $ddd4
@a:8d99 2 "=~26903c08"
 dw $ded6
@a:8da2 2 "=~b577cdf4"
 dw $df56
@f:2c80 3 "~1a9db38e"
 nop | nop | nop
@f:2cce 3 "~7ab75e3e"
 nop | nop | nop
@f:2ca6 3 "~388ef28f"
 nop | nop | nop
@f:2cf4 3 "~0fa1fd9b"
 nop | nop | nop
@0:9347 3 "~1d2d7d86"
 ret | nop | nop
@0:935a 3 "~6a6d6ebb"
 ret | nop | nop
@0:937b 3 "~6305990e"
 ret | nop | nop
@0:9466 3 "~6195ce41"
 ret | nop | nop
@0:94e1 3 "~eafee73e"
 ret | nop | nop
@0:9c1c 3 "~a6ac3ffc"
 ret | nop | nop
@0:9c39 3 "~f4500597"
 ret | nop | nop
@0:9cc0 3 "~9d7d1bee"
 ret | nop | nop
@0:9cdf 3 "~dfd50d88"
 ret | nop | nop
@0:9608 3 "~16b7bfb1"
 ret | nop | nop
@0:9564 3 "~1e9dbf36"
 nop | nop | nop
@0:9568 3 "~b0df458a"
 nop | nop | nop
@0:97e3 3 "~5b9e0afb"
 nop | nop | nop
@0:97e7 3 "~af3e07ce"
 nop | nop | nop
@0:981c 3 "~a6790dd5"
 nop | nop | nop
@0:9aa1 3 "~2146955f"
 nop | nop | nop
@0:9ba4 3 "~c14dc7df"
 nop | nop | nop
@0:9ce8 3 "~9ab1a303"
 ret | nop | nop
@0:9d1f 3 "~3680d82b"
 ret | nop | nop
@0:9d56 3 "~a1386ee3"
 ret | nop | nop
@0:9dc0 2 "~a0d43c05"
 ret | nop
@0:9e54 3 "~323c531e"
 ret | nop | nop
@0:9e82 3 "~b18c6cd3"
 ret | nop | nop
@0:9eb0 3 "~4e4c9b34"
 ret | nop | nop
@0:9ec8 3 "~17267079"
 ret | nop | nop
@0:9843 3 "~bf03c2d4"
 ret | nop | nop
@0:958e 2 "~6b395cf5"
 nop | nop
@0:95dd 2 "~8e3a345b"
 nop | nop
@0:98d7 3 "~606c5d84"
 jp NLET
@0:97c2 3 "~94c632c2"
 ld de,NB1
@0:97d1 3 "~dbe609f6"
 ld de,NB2
@0:9978 3 "~0b9c45b0"
 ld de,NB1
@3:92dc 3 "~fdd43501"
 ret | nop | nop
@3:9328 3 "~0a0445e8"
 ret | nop | nop
; titulo: PUSH 1P OR 2P START -> 1P·2P·3P
@a:9a0f 16 "=~566e5024"
 dw $0100,$00ae,$0aaa,$0102,$00ae,$0aaa,$0104,$00ae
; posiciones de P3 al empezar cada fase (x, y): sitio libre, con camino hasta P1 o P2 y donde quieto no muere antes que ellos
@f:7600 240 "*"
 db $d8,$00,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$b8,$00,$00,$00
 db $00,$01,$58,$00,$00,$00
 db $c8,$00,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $a0,$00,$c0,$00,$00,$00
 db $68,$01,$c0,$00,$00,$00
 db $fc,$00,$58,$00,$00,$00
 db $e8,$00,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$68,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $f8,$00,$b8,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $a4,$00,$50,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$78,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$b0,$00,$00,$00
 db $c0,$00,$c0,$00,$00,$00
 db $00,$01,$88,$00,$00,$00
 db $88,$00,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $b8,$00,$c0,$00,$00,$00
 db $00,$01,$88,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $00,$01,$48,$00,$00,$00
 db $00,$01,$c0,$00,$00,$00
 db $10,$01,$20,$00,$00,$00
 db $f8,$00,$68,$00,$00,$00
