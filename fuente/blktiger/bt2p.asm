; Black Tiger 2 jugadores simultaneos - parche sobre el set "blktiger" (US)
; Contexto simetrico: CUR dice que jugador esta cargado en las variables originales; el otro esta guardado en C0/C1.
; Camaras virtuales: cada jugador conserva SU scroll (VC) y el codigo original del jugador corre sin saber que hay otro.
; La camara real (RC, en E030) se calcula aparte; SP es la posicion en la pantalla real, la que ven los enemigos.

; ---------- RAM del hack: F0A0-F39F, el almacen del turno de P2 del modo alterno (ya no se usa) ----------
C0      equ $f0a0       ; contexto guardado de P1 (148 bytes)
C1      equ $f134       ; contexto guardado de P2
O4      equ -4          ; F4xx -> C+xx+O4 (xx>=5); F400 -> C+0
O3A0    equ 111
O3AD    equ 123
O3B6    equ 129
O905    equ 134
O908    equ 137
O919    equ 144
O028    equ 145
VS0     equ $f1c8       ; sprites virtuales de P1: escudo (4) + latigo y cuerpo (40)
VS1     equ $f1f4
TWOP    equ $f220       ; 1 = partida a dos
CUR     equ $f221       ; jugador cargado
PST     equ $f222       ; estado: 0 nada, 1 jugando, 2 espera reaparecer, 3 fuera (puede volver con START)
LIV     equ $f224       ; vidas
TMR     equ $f226       ; espera para reaparecer
SWF     equ $f228       ; 1 = E030 no es la camara real; la IRQ usa RCS
RCS     equ $f229       ; copia de la camara real
VC      equ $f22d       ; camaras virtuales (4+4, formato de E030)
VY      equ $f235       ; F403/F404 virtuales (2+2)
SP      equ $f239       ; F401-F404 en la pantalla real (4+4)
SPK     equ $f241       ; chispa del golpe (4+4)
OVC     equ $f249       ; camara virtual antes de mover
SSP     equ $f24d
PH0     equ $f24f
BLKF    equ $f250
STK     equ $f251
BP      equ $f252       ; el que empuja contra el limite
NOCOL   equ $f253       ; 1 = mover objetos sin mirar choques
KBP     equ $f254       ; tabla de cuchillos
KB1     equ $f256
KSP     equ $f258
SCN     equ $f25a       ; 1 = la IRQ copia los sprites de P1 en P2 (escena)
DXS     equ $f25b
DYS     equ $f25c
TOUCH   equ $f25d       ; quien ha liberado al hombre de piedra
SDONE   equ $f25e
STH     equ $f25f       ; START pulsados
HC      equ $f260
FLOW    equ $f261       ; 1 = repetir tramo, 0 = fin de partida
WHO     equ $f262
FIRST   equ $f263
SNAP    equ $f264
TGX     equ $f265
WTN     equ $f267
RDX     equ $f268
RDY     equ $f269
SCRT    equ $f26a       ; 10 bytes de descarte (paleta)
AUP     equ $f275       ; autor del objeto en curso (puntero)
ACP     equ $f277       ; fin de la lista de objetos vivos
FASTP   equ $f279       ; 1 = el jugador no tiene ni latigo ni cuchillos en el aire
OVR     equ $f27a       ; vueltas seguidas sin que el bucle principal espere
KNUM    equ $f27b       ; cuchillos que hay que mirar (3, 6 o 9)
DLX     equ $f27c       ; lo que se ha movido la camara (2+2)
ACT     equ $e600       ; lista de objetos vivos: direccion, tipo, autor (hasta 48 x 4; hueco entre pilas)
AUT     equ $ea70       ; quien ha dado el ultimo golpe a cada objeto (48; barajado de P2, sin uso)
K2B     equ $f260       ; cuchillos de P2: 9 x 32 desde F280
K2S     equ $fe88       ; sus sprites (los objetos pequenos se quedan con 24 huecos)
PSAV    equ $e6c0       ; paleta original que P2 tiene prestada (16+16)
P2SP    equ $e6e0       ; donde van latigo y cuerpo de P2: FF9C, o FF5C / FF1C con jefe grande (modos 2 y 3 de E90D)
PCUR    equ $e6e2       ; paleta de sprites de P2: 7, o 5 con jefe grande (que usa la 7). 0 = ninguna prestada
PBUF    equ $e700       ; paleta de P2 calculada (16+16)
P2H     equ $ffc8       ; escudo o cabeza de P2
P2K     equ $ffcc       ; chispa de P2
MAXX    equ $c8
MAXY    equ $a0
INVT    equ 180

; ================= PARCHES: ROM FIJA =================
@bank f
@patch 0062 | ld a,(0e031h) / out (008h),a / ld a,(0e030h) / out (009h),a / ld a,(0e033h) / out (00ah),a / ld a,(0e032h) / out (00bh),a
        call HIRQ
        jr $0076
@patch 03d0 | ld hl,(0e140h)
        jp HQ
@patch 0412 | ld ix,0f500h / ld de,00020h
        jp H412
@patch 12b8 | ld a,002h / ld (0e011h),a
        call HST2
@patch 14fc | ld a,(0e900h)
        call HWHO
@patch 194b | ld de,0da00h
        call HPA1
@patch 1953 | ld de,0de00h
        call HPA2
@patch 195f | ld de,0da06h
        call HPA3
@patch 1967 | ld de,0de06h
        call HPA4
@patch 1e22 | call 08000h
        call HPLAY
@patch 1ee3 | ld a,006h / call 0034bh
        call HCLR
@patch 209d | ld hl,0f3a0h / dec (hl) / jp nz,021e2h
        jp H209D
@patch 210b | in a,(000h) / cpl / and 003h
        call HCST
@patch 2118 | ld a,(0e025h) / ld (0f3a0h),a
        call HCONT
@patch 21c8 | call 050d2h
        call HNAM
@patch 21e2 | call 003fdh
        call H21E2
@patch 237c | ld d,000h / ld e,016h
        jp HREADY
@patch 25d8 | ld hl,0d0b8h
        jp HU1
@patch 25f3 | ld a,006h / call 0034bh
        call HUD6
@patch 260c | ld a,(0f3adh)
        call HUDA
@patch 2ba8 | ld a,040h / ld (0f400h),a
        call HTIME
@patch 2ede | ld ix,0f500h / ld b,021h
        jp H2OBJ
@patch 30ae | ld a,(0f400h) / cp 080h
        call GATE
@patch 30e1 | ld iy,0fc80h / ld b,009h
        call KNS
@patch 3406 | ld a,(0f400h) / cp 080h
        call GATE
@patch 3439 | ld iy,0fc80h / ld b,009h
        call KNS
@patch 3962 | ld a,(0f400h) / cp 080h
        call GATE
@patch 3995 | ld iy,0fc80h / ld b,009h
        call KNS
@patch 42fe | ld a,(0f400h) / cp 080h
        call GATE
@patch 4331 | ld iy,0fc80h / ld b,009h
        call KNS
@patch 5017 | ld hl,0d0deh
        jp HU2
@patch 502c | ld hl,0d3a8h
        jp HU3
@patch 5043 | ld hl,0d3b4h
        jp HU4
@patch 5352 | in a,(004h) / cpl
        jp HPADN
@patch 5a8a | ld ix,0f400h
        jp H5A8A
@patch 5c6e | ld a,002h / call 00109h
        call HSCE
@patch 5f02 | ld a,(ix+11) / cp 028h
        call HTCH
@patch 5f72 | ld a,001h / call 00109h
        call HSHOP
@patch 64ab | call 00310h
        call HSHH
@patch 64f7 | xor a / ld (0e905h),a
        call HSHX
@patch 6931 | in a,(004h) / cpl
        jp HPADS
@patch 6fd7 | ld a,001h / call 00109h
        call HWIN
@patch 7097 | ld a,080h / call 00386h
        call HWARP
@patch 080a | push iy / ld iy,0e030h
        jp H080A
@bank 0
@patch b4c9 | ld (iy+30),l / ld (iy+31),h
        call HCHD
@bank 2
@patch 8081 | ld (0e908h),a
        call HREL
@patch 8090 | ld a,(0e908h)
        call HCAP
@bank 6
@patch bb34 | in a,(004h) / cpl
        jp HBB
@bank 7
@patch 8012 | in a,(004h) / cpl / and 080h
        jp HPAD
@patch 85b9 | jp 02013h
        jp HDEAD
@patch 85bc | call 09085h / jp 0a0b9h
        jp HPEND
@patch a0cb | ld ix,0fca0h
        ld ix,(KB1)
@patch a0f5 | ld hl,0fe00h
        ld hl,(KSP)
@patch a15d | ld (ix+1),000h / ld (ix+2),078h / ld (ix+33),000h / ld (ix+34),078h / ld (ix+65),000h / ld (ix+66),078h
        ld a,($f402)
        add a,$08
        ld (ix+2),a
        ld (ix+34),a
        ld (ix+66),a
        xor a
        ld (ix+1),a
        ld (ix+33),a
        jr $a175
@patch a19f | ld ix,0fc80h
        ld ix,(KBP)
@patch a1b5 | jp 02eceh
        jp HKEND

; ================= ROM FIJA: codigo nuevo =================
@bank f
@sec HIRQ
        ld hl,$e030
        ld a,(SWF)
        and a
        jr z,.a
        ld hl,RCS
.a:     ld a,(hl)
        out ($09),a
        inc hl
        ld a,(hl)
        out ($08),a
        inc hl
        ld a,(hl)
        out ($0b),a
        inc hl
        ld a,(hl)
        out ($0a),a
        ld a,(SCN)
        and a
        ret z
        ld hl,$ffd4             ; escena: P2 repite los sprites de P1
        ld de,(P2SP)
        ld b,$0a
.l:     ld a,(hl)
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        and $07
        ld a,(hl)
        jr nz,.c
        ld a,(PCUR)
        or (hl)
.c:     ld (de),a
        inc l
        inc e
        ld a,(hl)
        cp $10
        jr c,.h
        cp $f0
        jr nc,.h
        ld c,a
        ld a,(DYS)
        add a,c
        jr .y
.h:     xor a
.y:     ld (de),a
        inc l
        inc e
        ld a,(DXS)
        add a,(hl)
        ld (de),a
        inc l
        inc e
        djnz .l
        ret
@sec HQ
        ld a,d
        cp $05
        jr nz,.a
        ld a,(TWOP)
        and a
        jr z,.a
        ld a,(NOCOL)
        and a
        ld a,(CUR)
        jr z,.b
        ld hl,(AUP)             ; puntos que da el propio objeto: para quien lo rompio
        ld a,(hl)
.b:     rrca
        or e
        ld e,a
.a:     ld hl,($e140)
        jp $03d3
@sec HWHO
        ld a,(TWOP)
        and a
        ld a,($e900)
        ret z
        ld a,($e144)
        rlca
        ret nc
        ld a,($e144)
        and $7f
        ld ($e144),a
        ld a,$01
        ret
@sec H412
        ld ix,$f500
        ld de,$0020
        ld b,$21
        ld a,(TWOP)
        and a
        jp z,$041b
.l:     add ix,de
        ld a,(ix+0)
        and a
        jp z,$0426
        dec b
        ld a,b
        cp $09
        jr nz,.l
        ret
@sec HST2
        ld a,$01
        ld ($e011),a
        ld (TWOP),a
        ld (FIRST),a
        ld a,$03
        ld (STH),a
        ret
@sec HPA1
        ld de,$da00
        jr HPAX
HPA2:   ld de,$de00
        jr HPAX
HPA3:   ld de,$da06
        jr HPAX
HPA4:   ld de,$de06
HPAX:   ld a,(TWOP)
        and a
        ret z
        ld a,(CUR)
        and a
        ret z
        ld de,SCRT              ; la paleta de P2 la hace RENDER
        ret
; rutinas del marcador original: a dos no pintan (lo hace DRAWHUD)
@sec HUDR
HU1:    call .t
        ld hl,$d0b8
        jp $25db
HU2:    call .t
        ld hl,$d0de
        jp $501a
HU3:    call .t
        ld hl,$d3a8
        jp $502f
HU4:    call .t
        ld hl,$d3b4
        jp $5046
.t:     ld a,(TWOP)
        and a
        ret z
        pop af
        ret
@sec HUD6
        ld a,(TWOP)
        and a
        jr nz,.n
        ld a,$06
        jp $034b
.n:     pop af
        ret
@sec HUDA
        ld a,(TWOP)
        and a
        ld a,($f3ad)
        ret z
        pop af
        ret
@sec H2OBJ
        ld ix,$f500
        ld b,$21
        ld a,(TWOP)
        and a
        jp z,$2ee4
        jp OBJ2
; llama a HL (que cambia de banco) desde el banco 7
@sec THKB
        ld a,(ix+19)            ; con el banco del objeto, como en el original
        call $034b
THK:
        call .j
        ld a,$07
        jp $034b
.j:     jp (hl)
@sec SLP
        call $0300              ; en ROM fija: otra tarea puede cambiar el banco
        jp $2f33
; fallo del original: al romper un objeto cambia el guion de su companero aunque ese hueco ya sea de otro.
; A dos pasa mas: solo si sigue siendo del mismo banco (si no, ejecutaria datos)
@sec HCHD
        ld a,(TWOP)
        and a
        jr z,.a
        ld a,(iy+19)
        cp (ix+19)
        ret nz
.a:     ld (iy+30),l
        ld (iy+31),h
        ret
@sec KNS
        ld iy,(KBP)
        ld a,(KNUM)
        ld b,a
        ret
; objeto que sigue al fondo: a dos, con el desplazamiento ya calculado
@sec H080A
        ld a,(TWOP)
        and a
        jr nz,.a
        push iy
        ld iy,$e030
        jp $0810
.a:     ld hl,(DLX)
        ld a,h
        or l
        jr z,.b
        ld d,(ix+1)
        ld e,(ix+2)
        add hl,de
        ld (ix+1),h
        ld (ix+2),l
.b:     ld hl,(DLX+2)
        ld a,h
        or l
        ret z
        ld d,(ix+3)
        ld e,(ix+4)
        add hl,de
        ld (ix+3),h
        ld (ix+4),l
        ret
@sec GATE
        ld a,(NOCOL)
        and a
        ret nz
        ld a,($f400)
        cp $80
        ret
@sec FAR7
        ld a,($e0e3)
        push af
        ld a,$07
        call $034b
        call .j
        pop bc
        push af
        ld a,b
        call $034b
        pop af
        ret
.j:     jp (hl)
; --- contextos
@sec HREL
        ld ($e908),a
        ld (C0+O908),a
        ld (C1+O908),a
        ret
@sec HCAP
        push hl
        ld a,(TWOP)
        and a
        ld a,($e908)
        jr z,.a
        ld hl,CUR
        bit 0,(hl)
        ld hl,C1+O908
        jr z,.b
        ld hl,C0+O908
.b:     or (hl)
.a:     pop hl
        ret
; --- mandos
@sec HBB
        ld a,(TWOP)
        and a
        jr nz,.a
        in a,($04)
        cpl
        jp $bb37
.a:     push bc
        in a,($01)
        ld b,a
        in a,($02)
        and b
        pop bc
        cpl
        and $30
        ret
@sec HPADS
        ld a,(TWOP)
        and a
        jr nz,.a
        in a,($04)
        cpl
        jp $6934
.a:     ld a,(CUR)
.b:     and a
        jp z,$693e
        jp $6942
HPADN:  ld a,(TWOP)
        and a
        ld a,($e900)
        jr nz,.b
        in a,($04)
        cpl
        jp $5355
; --- flujo de la partida
@sec HREADY
        ld a,(TWOP)
        and a
        jr nz,.a
        ld d,$00
        ld e,$16
        jp $2380
.a:     ld hl,NEWRND
        call FAR7
        ld d,$00
        ld e,$16
        call $03d0
        call $0304
        ld hl,RDYT
        call FAR7
        call $0324
        ld d,$01
        ld e,$16
        call $03d0
        inc e
        call $03d0
        ld e,$12
        call $03d0
        call $0304
        jp $23c8
@sec HCLR
        ld a,(TWOP)
        and a
        ld hl,CLR2
        call nz,FAR7
        ld a,$06
        jp $034b
@sec H209D
        ld a,(TWOP)
        and a
        jr nz,.a
        ld hl,$f3a0
        dec (hl)
        jp nz,$21e2
        jp $20a4
.a:     ld a,(FLOW)
        dec a
        jp z,$21e2
        ld hl,OVER2
        call FAR7
        jp $20a4
@sec HCST
        in a,($00)
        cpl
        and $03
        ret z
        ld (WHO),a
        ret
@sec HCONT
        ld a,(TWOP)
        and a
        jr nz,.a
        ld a,($e025)
        ld ($f3a0),a
        ret
.a:     ld hl,CONT2
        jp FAR7
@sec HNAM
        ld a,(TWOP)
        and a
        jp z,$50d2
        xor a
.l:     ld ($e900),a
        ld hl,PST
        add a,l
        ld l,a
        ld a,(hl)
        and a
        call nz,.n
        ld a,($e900)
        inc a
        cp $02
        jr c,.l
        ret
.n:     call $03fd
        ld a,$02
        call $0365
        ld a,$04
        call $0391
        ld d,$02
        call $03d0
        call $0304
        ld a,$2e
        call $03e2
        ld hl,WHOT
        call FAR7
        jp $50d2
@sec H21E2
        ld a,(TWOP)
        and a
        jr z,.z
        xor a
        ld ($e900),a
        ld ($f3e0),a
        inc a
        ld ($f3a0),a
        ld ix,$f3c0
        ld iy,$f3e0
        ld hl,RESIDP
        call FAR7
        jr nz,.z
        xor a                   ; no queda nadie
        ld (TWOP),a
        pop hl
        jp $23d3
.z:     jp $03fd
@sec HTIME
        ld a,(TWOP)
        and a
        ld hl,TIME2
        jp nz,FAR7
        ld a,$40
        ld ($f400),a
        ret
@sec HSHH
        push bc
        push hl
        ld a,(TWOP)
        and a
        ld hl,SHUD
        call nz,FAR7
        pop hl
        pop bc
        jp $0310
@sec H5A8A
        ld ix,$f400
        ld a,(TWOP)
        and a
        jp z,$5a8e
        ld hl,LANDED
        call FAR7
        jp nc,$192b
        ld ix,$f400
        jp $5aac
@sec HSCE
        xor a
        ld (SCN),a
        ld a,(TWOP)
        and a
        ld hl,HIDE2
        call nz,FAR7
        ld a,$02
        jp $0109
; --- hombres de piedra, tiendas y puertas
@sec HTCH
        ld a,(CUR)
        ld (TOUCH),a
        ld a,(ix+11)
        cp $28
        ret
@sec HSHOP
        ld a,(TWOP)
        and a
        ld hl,SHOP2
        call nz,FAR7
        ld a,$01
        jp $0109
@sec HSHX
        ld a,(TWOP)
        and a
        jr z,.a
        ld hl,NEXTSH
        call FAR7
        jr z,.a
        pop hl                  ; ahora compra el otro
        jp $63a7
.a:     xor a
        ld ($e905),a
        ret
@sec HWIN
        ld a,(TWOP)
        and a
        ld hl,WIN2
        call nz,FAR7
        ld a,$01
        jp $0109
@sec HWARP
        ld a,(TWOP)
        and a
        ld hl,WARP2
        call nz,FAR7
        ld a,$80
        jp $0386
@sec F24B2
        call $24b2
        ld a,$07
        jp $034b

; ================= BANCO 7 =================
@bank 7
@sec SETCTX
        ld hl,CUR
        cp (hl)
        ret z
        push af
        ld a,(hl)
        call CBASE              ; guardar el cargado
        ld hl,$f400
        ldi
        ld hl,$f405
        call L15
        call L15
        call L15
        call L15
        call L15
        ld a,($f440)            ; los eslabones del latigo, solo si esta fuera
        cp $80
        jr nz,.k
        ld hl,$f460
.f:     ld bc,$0007
        ldir
        ld c,$19
        add hl,bc
        ld a,h
        cp $f5
        jr nz,.f
        jr .j
.k:     ld hl,35
        add hl,de
        ex de,hl
.j:     ld hl,$f3a0
        ldi
        inc l
        call L15
        ld hl,$f3b4
        call L3
        ld hl,$e901
        call L8
        ld hl,$e911
        call L5
        ld hl,$e918
        ldi
        ldi
        ld hl,$e028
        ldi
        ld l,$54
        ldi
        ld l,$e8
        ldi
        pop af
        push af
        ld (CUR),a
        call CBASE
        ex de,hl
        ld de,$f400
        ldi
        ld de,$f405
        call L15
        call L15
        call L15
        call L15
        call L15
        ld a,($f440)
        cp $80
        jr nz,.m
        ld de,$f460
.g:     ld bc,$0007
        ldir
        ex de,hl
        ld c,$19
        add hl,bc
        ex de,hl
        ld a,d
        cp $f5
        jr nz,.g
        jr .n
.m:     xor a
        ld ($f460),a
        ld ($f480),a
        ld ($f4a0),a
        ld ($f4c0),a
        ld ($f4e0),a
        ld bc,35
        add hl,bc
.n:     ld de,$f3a0
        ldi
        inc e
        call L15
        ld de,$f3b4
        call L3
        ld de,$e901
        call L8
        ld de,$e911
        call L5
        ld de,$e918
        ldi
        ldi
        ld de,$e028
        ldi
        ld e,$54
        ldi
        ld e,$e8
        ldi
        pop af
        ret
@sec L15
        ldi
        ldi
        ldi
        ldi
        ldi
L10:    ldi
        ldi
L8:     ldi
        ldi
        ldi
L5:     ldi
L4:     ldi
L3:     ldi
        ldi
        ldi
        ret
@sec CBASE
        ld de,C0
        and a
        ret z
        ld de,C1
        ret
; HL = tabla + A
@sec IDX
        add a,l
        ld l,a
        ret nc
        inc h
        ret
; Z si el jugador A esta jugando (estado 1). Conserva A y DE
@sec PLAYS
        push af
        ld hl,PST
        add a,l
        ld l,a
        ld a,(hl)
        dec a
        jr z,.z
        pop hl
        ld a,h
        or a
        inc h                   ; NZ (H = 1 o 2)
        ret
.z:     pop hl
        ld a,h
        cp a
        ret
; F401-F404 = posicion en pantalla del jugador A
@sec LDSP
        ld hl,SP
        add a,a
        add a,a
        call IDX
        ld de,$f401
        ld bc,$0004
        ldir
        ret
@sec KSEL
        ld hl,KNUM
        ld (hl),$09
        and a
        jr nz,.b
        ld hl,$fc80
        ld (KBP),hl
        ld l,$a0
        ld (KB1),hl
        ld hl,$fe00
        ld (KSP),hl
        ret
.b:     ld hl,K2B
        ld (KBP),hl
        ld l,$80
        ld (KB1),hl
        ld hl,K2S
        ld (KSP),hl
        ret
; --- objetos y enemigos a dos: primero todos se mueven una vez, luego los choques con cada jugador
@sec PASB
        ld a,($f400)
        cp $80
        ret nz
        ld a,($f401)
        ld hl,$f403
        or (hl)
        ret nz
        ld a,(CUR)
        call SPKP
        ld de,$fe24
        ld bc,$0004
        ldir
        ld hl,(KB1)             ; ultimo grupo de cuchillos en el aire
        ld de,$0020
        ld bc,$0900
.v:     ld a,(hl)
        and a
        jr z,.v1
        ld c,b
.v1:    add hl,de
        djnz .v
        ld a,c                  ; C = 9 - indice del ultimo activo (0 = ninguno)
        and a
        ld b,$09
        jr z,.v3
        ld b,$03
        cp $07
        jr nc,.v3
        ld b,$06
        cp $04
        jr nc,.v3
        ld b,$09
.v3:    ld a,b
        ld (KNUM),a
        ld a,($f440)
        cp $80
        ld a,$00
        jr z,.w
        ld a,c
        sub $01
        sbc a,a
.w:     ld (FASTP),a
        ld hl,ACT
.l:     ld a,(ACP)
        cp l
        jr z,.e
        ld e,(hl)
        inc l
        ld d,(hl)
        inc l
        ld b,(hl)
        inc l
        ld a,(hl)
        ld (AUP),a
        inc l
        push hl
        push de
        pop ix
        ld a,(ix+0)
        and a
        jr z,.n
        ld a,(ix+12)
        and $03
        cp $03
        jr z,.n
        ld a,b
        cp $02
        jr nc,.b
        ld a,(FASTP)
        and a
        jr z,.s
        ld a,($e003)            ; sin armas en el aire: solo el choque con el cuerpo, en su fotograma
        xor b
        rrca
        jr c,.n
        ld a,($f402)            ; lejos: ni mirar
        sub (ix+2)
        jr nc,.x
        neg
.x:     cp $48
        jr nc,.n
        ld hl,$30f8
        dec b
        jr nz,.c
        ld hl,$3450
        jr .c
.s:     ld hl,$30b4
        dec b
        jr nz,.c
        ld hl,$340c
        jr .c
.b:     ld hl,$3968
        jr z,.c
        ld hl,$4304
.c:     call HITB
.n:     pop hl
        jr .l
.e:     ld a,(CUR)
        call SPKP
        ex de,hl
        ld hl,$fe24
        ld bc,$0004
        ldir
        ld a,($f400)
        cp $80
        ret z
        ld a,(CUR)              ; ha caido: fuera escudo y latigo
        ld hl,VS0+2
        and a
        jr z,.k
        ld hl,VS1+2
.k:     ld de,$0004
        ld b,$07
.k1:    ld (hl),$00
        add hl,de
        djnz .k1
        ret
; choque de IX con el jugador cargado; si cae, apunta quien ha sido
@sec HITB
        call THKB
HITC:   ld a,(ix+0)
        cp $40
        ret nz
        ld hl,(AUP)
        ld a,(CUR)
        ld (hl),a
        ret
@sec SPKP
        ld hl,SPK
        and a
        ret z
        ld l,SPK+4&255
        ret
; objetivo del objeto IX: el jugador mas cercano. Solo hace falta cuando va a decidir
@sec TGT
        ld a,(ix+10)
        dec a
        ret nz
        ld a,(PST)
        dec a
        jr nz,.p2
        ld a,(PST+1)
        dec a
        jr nz,.p1
        ld hl,SP
        call .d
        ld (TGX),hl
        ld hl,SP+4
        call .d
        ld de,(TGX)
        and a
        sbc hl,de
        jr c,.p2
.p1:    xor a
        jp LDSP
.p2:    ld a,$01
        jp LDSP
.d:     ld d,(hl)               ; |dx|+|dy|
        inc hl
        ld e,(hl)
        inc hl
        push hl
        ld h,(ix+1)
        ld l,(ix+2)
        call ABSD
        ex (sp),hl
        ld d,(hl)
        inc hl
        ld e,(hl)
        ld h,(ix+3)
        ld l,(ix+4)
        call ABSD
        pop de
        add hl,de
        ret
@sec ABSD
        and a
        sbc hl,de
        bit 7,h                 ; con signo: las posiciones pueden ser negativas
        ret z
        ld a,l
        cpl
        ld l,a
        ld a,h
        cpl
        ld h,a
        inc hl
        ret
; --- trampas: la planta suelta a quien tenga
; objetos y enemigos a dos: primero todos se mueven una vez; luego, por jugador, cuchillos, choques y dibujo
@sec OBJ2
        ld a,$01
        ld (NOCOL),a
        ld hl,ACT
        ld (ACP),hl
        ld hl,AUT
        ld (AUP),hl
        ld hl,$f520
        ld bc,$2100+(AUT&255)
.s:     ld a,(hl)
        and a
        jr z,.n
        push bc
        push hl
        ld a,c
        ld (AUP),a
        push hl
        pop ix
        call TGT
        ld hl,$2fe7
        call THK
        pop hl
        pop bc
        ld e,$00
        call .add
.n:     ld de,$0020
        add hl,de
        inc c
        djnz .s
        ld a,($e90d)
        cp $02
        jp z,.b2
        cp $03
        jp z,.b3
        ld b,$0f
.m0:    ld hl,$f940
.m:     ld a,(hl)
        and a
        jr z,.o
        push bc
        push hl
        ld a,c
        ld (AUP),a
        push hl
        pop ix
        call TGT
        ld hl,$32c7
        call THK
        pop hl
        pop bc
        ld e,$01
        call .add
.o:     ld de,$0030
        add hl,de
        inc c
        djnz .m
        xor a
        ld (NOCOL),a
        ld a,(CUR)
        push af
        call POST
        pop af
        xor $01
        call POST
        ld hl,SPK               ; chispas a su sitio
        ld de,$fe24
        ld bc,$0004
        ldir
        ld de,P2K
        ld c,$04
        ldir
        ld a,(HC)               ; las apariciones miran a uno y a otro por turnos
        and $01
        call PLAYS
        jr z,.t
        ld a,(CUR)
.t:     call LDSP
        ld hl,OVR
        ld a,($e004)
        and a
        jr nz,.r
        inc (hl)                ; muy cargado: cede un fotograma de cada 8 a las demas tareas
        ld a,(hl)
        cp $08
        jr c,.q
        ld (hl),$00
        jp SLP
.r:     ld (hl),$00
.q:     jp $2f33
.add:   ld a,(hl)
        and a
        ret z
        push hl
        ex de,hl
        ld a,l
        ld hl,(ACP)
        ld (hl),e
        inc l
        ld (hl),d
        inc l
        ld (hl),a
        inc l
        ld (hl),c
        inc l
        ld (ACP),hl
        pop hl
        ret
.b2:    ld hl,$fb60
        ld de,$364c
        ld a,$02
        call .bx
        ld b,$0b
        jp .m0
.b3:    ld hl,$faa0
        ld de,$3d8c
        ld a,$03
        call .bx
        ld b,$07
        jp .m0
.bx:    push bc
        push af
        push hl
        push de
        ld a,AUT+47&255
        ld (AUP),a
        push hl
        pop ix
        call TGT
        pop hl
        call THK
        pop hl
        pop af
        ld e,a
        ld c,AUT+47&255
        call .add
        pop bc
        ret
@sec HPAD
        ld a,(TWOP)
        and a
        jr nz,.a
        in a,($04)
        cpl
        and $80
        jp nz,$8020
        jp $8019
.a:     ld a,(CUR)
        and a
        jp z,$8020
        jp $8024
@sec HPEND
        ld a,(TWOP)
        and a
        jp nz,PRET
        call $9085
        jp $a0b9
@sec HKEND
        ld a,(TWOP)
        and a
        jp nz,KRET
        jp $2ece
@sec HPLAY
        xor a
        ld (NOCOL),a
        call KSEL
        ld a,(TWOP)
        and a
        jr nz,TWO
        ld a,($e010)
        and a
        jr z,.g
        ld a,($e90e)
        and a
        jr nz,.g
        in a,($00)
        bit 1,a
        jr nz,.r
        ld hl,STH
        bit 1,(hl)
        jr nz,.g
        set 1,(hl)
        ld a,($e1ff)
        and a
        jr z,.g
        ld a,($f400)
        cp $80
        jr nz,.g
        call ENTER2
        jr TWO
.r:     xor a
        ld (STH),a
.g:     jp $8000
; ---------- una vuelta a dos ----------
TWO:    ld hl,HC
        inc (hl)
        call P2MODE
        call JOINCHK
        call RESPCHK
        ld hl,$e030
        ld de,RCS
        ld bc,$0004
        ldir
        ld a,$01
        ld (SWF),a
        ld a,(CUR)
        ld (PH0),a
        call RUNP
        ld a,(PH0)
        xor $01
        call RUNP
        call CLAMPJ
        call CAMERA
        xor a
        ld (SWF),a
        ld a,($e90e)            ; fin de fase: ya no hay objetos
        and a
        jr z,.o
        ld a,(CUR)
        push af
        call POST
        pop af
        xor $01
        call POST
        jp $2ece
.o:     ld sp,$e340
        ld hl,$e030
        call RDBE
        push hl
        ld hl,($e050)
        and a
        sbc hl,de
        ld (DLX),hl
        pop hl
        call RDBE
        ld hl,($e052)
        and a
        sbc hl,de
        ld (DLX+2),hl
        jp OBJ2
; ejecuta el codigo original del jugador A con su camara virtual
@sec RUNP
        call PLAYS
        ret nz
        call SETCTX
        ld a,($f3a0)            ; vidas ganadas con objetos
        dec a
        jr z,.a
        ld c,a
        ld a,$01
        ld ($f3a0),a
        ld a,(CUR)
        ld hl,LIV
        call IDX
        ld a,(hl)
        add a,c
        ld (hl),a
.a:     call VCPTR
        push hl
        ld de,$e030
        ld bc,$0004
        ldir
        pop hl
        ld de,OVC
        ld c,$04
        ldir
        call LDVIRT
        call SPKQ
        ld de,$fe24
        ld bc,$0004
        ldir
        call LDSPR
        ld a,($e90e)
        and a
        jr z,.b
        ld a,($f419)            ; fin de fase: sin mando; si esta en un poste, baja
        and a
        jr z,.c
        ld a,$04
.c:     ld ($e0e8),a
.b:     ld (SSP),sp
        call $8000
PRET:   ld sp,(SSP)
        call SVSPR
        call SPKQ
        ex de,hl
        ld hl,$fe24
        ld bc,$0004
        ldir
        call VYPTR
        ex de,hl
        ld hl,$f403
        ld bc,$0002
        ldir
        call CLAMPP
        call VCPTR
        ex de,hl
        ld hl,$e030
        ld bc,$0004
        ldir
        ret
@sec SPKQ
        ld a,(CUR)
        jp SPKP
@sec VCPTR
        ld a,(CUR)
VCP:    ld hl,VC
        add a,a
        add a,a
        jp IDX
@sec VYPTR
        ld a,(CUR)
        ld hl,VY
        add a,a
        jp IDX
@sec LDVIRT
        ld hl,$7000
        ld ($f401),hl
        call VYPTR
        ld de,$f403
        ld bc,$0002
        ldir
        ret
@sec VSPTR
        ld a,(CUR)
        ld hl,VS0
        and a
        ret z
        ld hl,VS1
        ret
@sec LDSPR
        call VSPTR
        ld de,$ffc4
        call L4
        ld de,$ffd4
        call L15
        call L15
        call L10
        ret
@sec SVSPR
        call VSPTR
        ex de,hl
        ld hl,$ffc4
        call L4
        ld hl,$ffd4
        call L15
        call L15
        call L10
        ret
; Z si el jugador A esta jugando y vivo (no muriendo)
@sec ALIVE
        call PLAYS
        ret nz
        ld hl,CUR
        cp (hl)
        ld hl,$f400
        jr z,.a
        push de
        call CBASE
        ex de,hl
        pop de
.a:     ld a,(hl)
        cp $80
        ret
; DE = palabra con el byte alto primero en (HL)
@sec RDBE
        ld d,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ret
; limite de separacion: no deja que el jugador cargado se aleje mas del otro
@sec CLAMPP
        ld a,($f400)
        cp $80
        ret nz
        ld a,(CUR)
        xor $01
        call ALIVE
        ret nz
        ld hl,$e030
        ld de,OVC
        ld bc,$0000
        call .w
        ld c,MAXX
        call .t
        jr nc,.y
        ld hl,(OVC)
        ld ($e030),hl
        ld a,$01
        call .m
.y:     ld hl,$e032
        ld de,OVC+2
        ld b,$02
        call .w
        ld c,MAXY
        call .t
        ret nc
        ld hl,(OVC+2)
        ld ($e032),hl
        ld a,$03
.m:     ld hl,BLKF
        add a,(hl)
        ld (hl),a
        ld a,(CUR)
        ld (BP),a
        ret
; HL = |ahora - otro|, DE = |antes - otro|
.w:     push de
        push bc
        call RDBE
        push de
        ld a,(CUR)
        xor $01
        call VCP
        pop de
        pop bc
        push de
        ld a,b
        call IDX
        call RDBE
        pop hl
        push de
        call ABSD
        pop de
        ex (sp),hl
        push de
        call RDBE
        ex de,hl
        pop de
        call ABSD
        ex de,hl
        pop hl
        ret
; C si |ahora| > limite C y mayor que antes
.t:     ld a,h
        and a
        jr nz,.u
        ld a,c
        cp l
        ret nc
.u:     ex de,hl
        and a
        sbc hl,de
        ret
@sec CLAMPJ
        ld hl,BLKF
        ld a,(hl)
        ld (hl),$00
        ld hl,STK
        and a
        jr nz,.a
        ld (hl),a
        ret
.a:     add a,(hl)
        ld (hl),a
        cp 45
        ret c
        ld (hl),$00
        ld a,(BP)
        call ALIVE
        ret nz
        ld a,(BP)
        xor $01
        call ALIVE
        ret nz
        ld a,(BP)
        xor $01
        call SETCTX
        call JOINPOS
        ld hl,120
        jp INVUL
@sec INVUL
        ld ($f424),hl
        ld a,$01
        ld ($e905),a
        xor a
        ld ($f423),a
        ret
; pone al jugador cargado donde esta el otro, cayendo
@sec JOINPOS
        ld a,(CUR)
        xor $01
        ld c,a
        call VCP
        push hl
        ld a,c
        ld hl,VY
        add a,a
        call IDX
        inc hl
        ld a,(hl)               ; altura virtual del otro
        sub $90
        ld e,a
        ld d,$00
        jr nc,.p
        dec d
.p:     push de
        call VCPTR
        pop de
        ex (sp),hl              ; HL = VC del otro, pila = la nuestra
        ld b,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld l,(hl)
        ld h,a
        add hl,de
        ex de,hl
        pop hl
        ld (hl),b
        inc hl
        ld (hl),c
        inc hl
        ld (hl),d
        inc hl
        ld (hl),e
        call VYPTR
        ld (hl),$00
        inc hl
        ld (hl),$90
        jp RSTMOT
@sec RSTMOT
        ld hl,$f406
        ld de,$f407
        ld bc,$0004
        ld (hl),$00
        ldir
        ld hl,$f411
        ld de,$f412
        ld bc,$000a
        ld (hl),$00
        ldir
        ld a,$01
        ld ($f418),a
        ld a,($e902)            ; mirando a un lado, no a un poste
        and $04
        ld ($e901),a
        ld ($e902),a
        xor a
        ld ($f426),a
        ld ($f427),a
        ld ($f421),a
        ld ($e054),a
        ld ($e906),a
        ld ($e908),a
        ld ($f447),a
        ld ($f44a),a
        ld ($f44b),a
        ld ($f440),a
        ld ($f460),a
        ld ($f480),a
        ld ($f4a0),a
        ld ($f4c0),a
        ld ($f4e0),a
        call VSPTR              ; sin latigo a la vista
        inc hl
        inc hl
        ld de,$0004
        ld b,$07
.l:     ld (hl),$00
        add hl,de
        djnz .l
        ld a,(CUR)
        call SPKP
        inc hl
        inc hl
        ld (hl),$00
        ret
; ---------- camara real ----------
@sec CAMERA
        xor a
        call ALIVE
        ld c,$00
        jr nz,.a
        inc c
.a:     push bc
        ld a,$01
        call ALIVE
        pop bc
        jr nz,.b
        set 1,c
.b:     ld hl,RCS
        ld a,c
        and a
        jr z,.one
        ld hl,VC
        dec a
        jr z,.one
        ld hl,VC+4
        dec a
        jr z,.one
        ld hl,VC                ; los dos: punto medio; en vertical, que quepa el de abajo
        call RDBE
        push hl
        ld hl,VC+4
        call MID
        ld (RDX),hl
        pop hl
        call RDBE
        push de
        ld hl,VC+6
        call MID                ; HL = medio, DE = y de P2, BC = d
        pop bc
        push hl
        ld h,b
        ld l,c
        and a
        sbc hl,de               ; y1 - y2
        bit 7,h
        jr nz,.e                ; el mas bajo es P2 (DE)
        ld d,b
        ld e,c
.e:     ld hl,-$38
        add hl,de               ; minimo para que se vea al de abajo
        ex de,hl
        pop hl
        push hl
        and a
        sbc hl,de
        bit 7,h
        pop hl
        jr z,.g
        ex de,hl
.g:     ex de,hl                ; DE = y
        ld hl,(RDX)
        jr .s
.one:   call RDBE
        push de
        call RDBE
        pop hl
.s:     push de
        ex de,hl                ; DE = objetivo x
        ld hl,RCS
        ld a,$04
        call GLIDE
        ld a,h
        ld h,l
        ld l,a
        ld ($e030),hl
        pop de
        ld hl,RCS+2
        ld a,$06
        call GLIDE
        ld a,h
        ld h,l
        ld l,a
        ld ($e032),hl
        xor a
        ld (SNAP),a
        call SETSP
        ld a,$01
; SP[A] = VC[A] + F401-4 virtuales - camara
SETSP:  push af
        call VCP
        call RDBE
        push de
        call RDBE
        ld hl,($e032)
        call .w
        pop de
        push hl                 ; dy
        ld hl,($e030)
        call .w
        ld de,$0070
        add hl,de
        ex de,hl
        pop bc
        pop af
        push af
        push bc
        ld hl,SP
        add a,a
        add a,a
        call IDX
        ld (hl),d
        inc hl
        ld (hl),e
        inc hl
        ex de,hl
        pop hl                  ; dy
        pop af
        push de
        push hl
        ld hl,VY
        add a,a
        call IDX
        call RDBE
        pop hl
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        inc hl
        ld (hl),e
        ret
.w:     ld a,h                  ; HL = DE - (HL al reves)
        ld h,l
        ld l,a
        ex de,hl
        and a
        sbc hl,de
        ret
; HL -> palabra BE; DE = v0. Devuelve HL = v0+(v1-v0)/2 y DE = v1
@sec MID
        push de
        call RDBE
        pop hl
        push hl
        ex de,hl
        push hl
        and a
        sbc hl,de
        sra h
        rr l
        add hl,de
        pop de
        pop bc
        ret
; HL -> camara actual (BE), DE = objetivo, A = paso maximo. Devuelve HL
@sec GLIDE
        ld c,a
        ld a,(SNAP)
        and a
        jr z,.a
        ex de,hl
        ret
.a:     ld b,(hl)
        inc hl
        ld l,(hl)
        ld h,b                  ; HL = actual
        push hl
        ex de,hl
        and a
        sbc hl,de               ; objetivo - actual
        bit 7,h
        jr nz,.n
        ld a,h
        and a
        jr nz,.p
        ld a,c
        cp l
        jr nc,.k
.p:     ld h,$00
        ld l,c
.k:     pop de
        add hl,de
        ret
.n:     ld a,h
        inc a
        jr nz,.m
        ld a,c
        cpl
        inc a
        cp l
        jr c,.k
        jr z,.k
.m:     ld h,$ff
        ld a,c
        cpl
        inc a
        ld l,a
        jr .k
; ---------- despues de fijar la camara: cuchillos, sprites y marcador ----------
@sec POST
        ld c,a
        call PLAYS
        ld a,c
        jr z,.a
        call HIDE
        ld a,c
        jp OUTHUD
.a:     call SETCTX
        ld a,(CUR)
        call LDSP
        ld a,(CUR)
        call KSEL
        ld (SSP),sp
        jp $a0b9
KRET:   ld sp,(SSP)
        ld a,($e90e)
        and a
        call z,PASB
        call RENDER
        jp DRAWHUD
; quita de la pantalla al jugador A y sus cuchillos
@sec HIDE
        push bc
        push af
        call KSEL
        pop af
        ld hl,$ffd6
        ld de,$ffc6
        and a
        jr z,.a
        ld hl,(P2SP)
        inc l
        inc l
        ld de,P2H+2
.a:     xor a
        ld (de),a
        ld de,$0004
        ld b,$0a
.l:     ld (hl),a
        add hl,de
        djnz .l
        ld hl,(KSP)
        inc hl
        inc hl
        ld b,$09
.m:     ld (hl),a
        add hl,de
        djnz .m
        ld hl,(KB1)
        ld de,$0020
        ld b,$09
.n:     ld (hl),a
        add hl,de
        djnz .n
        pop bc
        push bc
        ld a,c
        call SPKP
        inc hl
        inc hl
        ld (hl),$00
        pop bc
        ret
@sec HIDE2
        ld a,$01
        ld c,a
        jp HIDE
; dibuja al jugador cargado en la pantalla real a partir de sus sprites virtuales
@sec RENDER
        ld hl,($f401)           ; L=F401 H=F402
        ld a,h
        sub $70
        ld e,a
        ld a,l
        sbc a,$00
        ld d,a
        ld (RDX),de             ; desplazamiento x (16 bits, RDY queda como byte alto)
        call VYPTR
        inc hl
        ld a,($f404)
        sub (hl)
        ld e,a
        ld a,($f403)
        sbc a,$00
        ld d,a
        ld a,(CUR)
        and a
        ld hl,VS0
        ld iy,$ffc4
        jr z,.a
        call PAL2
        call VYPTR
        inc hl
        ld a,($f404)
        sub (hl)
        ld e,a
        ld a,($f403)
        sbc a,$00
        ld d,a
        ld hl,VS1
        ld iy,P2H
.a:     push de
        call SPR1
        pop de
        ld iy,$ffd4
        ld a,(CUR)
        and a
        jr z,.b
        ld iy,(P2SP)
.b:     ld b,$0a
        ld a,($f400)            ; vivo y sin latigo: solo el cuerpo
        cp $80
        jr nz,.l
        ld a,($f440)
        cp $80
        jr z,.l
        xor a
        ld (iy+2),a
        ld (iy+6),a
        ld (iy+10),a
        ld (iy+14),a
        ld (iy+18),a
        ld (iy+22),a
        ld bc,$0018
        add hl,bc
        add iy,bc
        ld b,$04
.l:     push bc
        push de
        call SPR1
        ld de,$0004
        add iy,de
        pop de
        pop bc
        djnz .l
        ret
; un sprite: HL -> virtual (codigo, atributo, y, x), DE = desplazamiento y
@sec SPR1
        ld a,(hl)
        ld (iy+0),a
        inc hl
        ld c,(hl)
        ld a,(CUR)
        and a
        jr z,.c
        ld a,c
        and $07
        jr nz,.c
        ld a,(PCUR)
        or c
        ld c,a
.c:     inc hl
        ld a,(hl)
        inc hl
        and a
        jr z,.h
        push hl
        ld l,a
        ld h,$00
        add hl,de
        ld a,h
        and a
        ld a,l
        pop hl
        jr nz,.h
        cp $f0
        jr nc,.h
        ld b,a                  ; y
        push hl
        ld l,(hl)
        ld h,$00
        ld de,(RDX)
        add hl,de
        ld a,h
        and a
        jr z,.x
        inc a
        jr nz,.o
        ld a,l
        cp $f0
        jr c,.o
        set 4,c
.x:     ld (iy+3),l
        ld (iy+1),c
        ld (iy+2),b
        pop hl
        inc hl
        ret
.o:     pop hl
.h:     ld (iy+2),$00
        inc hl
        ret
; paleta de P2 = la de P1 con la armadura en verde
@sec PAL2
        ld a,(HC)
        and $07
        ret nz
PAL2A:
        ld hl,$da0a
        ld de,PBUF+$0a
        ld bc,$0006
        ldir
        ld hl,$de0a
        ld de,PBUF+$1a
        ld c,$06
        ldir
        ld a,($f3ad)
        add a,a
        ld l,a
        ld h,$00
        ld de,$1acb
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld de,PBUF+$00
        ld b,$06
.a:     ld a,(hl)               ; rojo a la mitad
        srl a
        and $70
        ld c,a
        ld a,(hl)
        and $0f
        or c
        ld (de),a
        inc hl
        inc de
        djnz .a
        ld a,($e915)
        and a
        jr z,.b
        ld hl,$1b41
        ld bc,$0004
        ldir
        ld de,PBUF+$16
        ld c,$04
        ldir
        jr .w
.b:     ld bc,$0004
        ldir
        ld de,PBUF+$10
        ld b,$06
.c:     ld a,(hl)
        srl a
        ld (de),a
        inc hl
        inc de
        djnz .c
        ld c,$04
        ldir
        ld a,($f3ad)            ; sin armadura no queda verde: P2, mas moreno
        and a
        jr nz,.w
        ld hl,TAN
        ld de,PBUF+$06
        ld c,$04
        ldir
        ld de,PBUF+$16
        ld c,$04
        ldir
.w:     ld a,(PCUR)
        call PADR
        ld hl,PBUF
        jp PCOP
; DE = DA00 + 16 x A
@sec PADR
        add a,a
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,$da
        ret
; copia una paleta (16+16 seguidos en HL) a DE y DE+400
@sec PCOP
        push de
        ld bc,$0010
        ldir
        pop de
        ld a,d
        add a,$04
        ld d,a
        ld c,$10
        ldir
        ret
; sitio y paleta de P2 segun haya jefe grande o no
@sec P2MODE
        ld a,($e90d)
        ld hl,$ff9c
        ld b,$07
        cp $02
        jr z,.a
        cp $03
        jr nz,.b
        ld l,$1c
        jr .c
.a:     ld l,$5c
.c:     ld b,$05
.b:     ld (P2SP),hl
        ld a,(PCUR)
        cp b
        ret z
        xor a
        ld (HC),a
        ld a,b
; P2 pasa a usar la paleta A (0 = ninguna): devuelve la que tenia y guarda la nueva
SETPAL: push af
        ld a,(PCUR)
        and a
        jr z,.n
        call PADR
        ld hl,PSAV
        call PCOP
.n:     pop af
        ld (PCUR),a
        and a
        ret z
        call PADR
        ex de,hl
        ld de,PSAV
        push hl
        ld bc,$0010
        ldir
        pop hl
        ld a,h
        add a,$04
        ld h,a
        ld c,$10
        ldir
        ret
; fin de tramo: devuelve la paleta prestada antes de que el juego cargue las suyas
@sec PFREE
        xor a
        jp SETPAL
@sec TAN
        db $62,$84,$b6,$d9,$01,$02,$03,$04
; ---------- entrar, morir y reaparecer ----------
@sec JOINCHK
        in a,($00)
        cpl
        and $03
        ld c,a
        ld hl,STH
        ld a,(hl)
        cpl
        and c
        ld (hl),c
        ld c,a
        ld a,($e90e)
        and a
        ret nz
        ld a,c
        and a
        ret z
        rrca
        ld a,$00
        push bc
        call c,.j
        pop bc
        bit 1,c
        ret z
        ld a,$01
.j:     ld c,a
        ld hl,PST
        call IDX
        ld a,(hl)
        and a
        jr z,.k
        cp $03
        ret nz
.k:     ld a,($e1ff)
        and a
        ret z
        ld a,c
; compra: el jugador A entra con un credito
BUY:    push af
        ld hl,$e1ff
        call $0528
        pop af
        push af
        ld hl,PST
        call IDX
        ld (hl),$02
        pop af
        push af
        ld hl,TMR
        call IDX
        ld (hl),$01
        pop af
        push af
        ld hl,LIV
        call IDX
        ld a,($e025)
        ld (hl),a
        pop af
        push af
        call SETCTX
        call INITF3
        ld bc,0
        call HPOS
        ld de,BLANK
        call TXT
        pop af
        and a
        ld hl,$e1e8             ; sus puntos, a cero
        ld e,$01
        jr z,.z
        ld hl,$e1f0
        inc e
.z:     ld b,$08
.y:     ld (hl),$00
        inc hl
        djnz .y
        ld d,$00
        push hl
        call $03d0
        pop hl
        ld a,(CUR)
        and a
        push af
        call z,$053f
        pop af
        jp nz,$0547
        ret
; lo que lleva encima quien entra de nuevas (cargado)
@sec INITF3
        ld hl,$f3a2
        ld de,$f3a3
        ld bc,$000e
        ld (hl),$00
        ldir
        ld a,$01
        ld ($f3a0),a
        inc a
        ld ($f3ad),a
        ld hl,$13be
        ld ($f3b4),hl
        ld a,(CUR)
        xor $01
        call CBASE
        ld hl,O3B6
        add hl,de
        ld a,(hl)
        and a
        jr nz,.a
        inc a
.a:     ld ($f3b6),a
        ld hl,$00c8
        ld ($f3a7),hl
        ld a,$28
        jp $4faf
; de uno a dos a mitad de partida
@sec ENTER2
        ld hl,TWOP
        ld (hl),$01
        xor a
        ld (CUR),a
        ld (SWF),a
        ld (SCN),a
        ld (STK),a
        ld (BLKF),a
        inc a
        ld (PST),a
        ld a,($f3a0)
        ld (LIV),a
        ld a,$01
        ld ($f3a0),a
        ld hl,$e030
        ld de,VC
        ld bc,$0004
        ldir
        ld hl,$f403
        ld de,VY
        ld c,$02
        ldir
        ld hl,$fe24
        ld de,SPK
        ld c,$04
        ldir
        call SVSPR
        call CLRHUD
        ld a,$01
        jp BUY
@sec RESPCHK
        xor a
        call .p
        ld a,$01
.p:     ld c,a
        ld hl,PST
        call IDX
        ld a,(hl)
        cp $02
        ret nz
        ld a,c
        ld hl,TMR
        call IDX
        dec (hl)
        ret nz
        inc (hl)                ; a la espera de que el otro pueda
        ld a,($e90e)
        and a
        ret nz
        ld a,c
        xor $01
        push bc
        call ALIVE
        pop bc
        ret nz
        ld a,c
        ld hl,PST
        call IDX
        ld (hl),$01
        ld a,c
        call SETCTX
        call INITDYN
        call JOINPOS
        ld hl,INVT
        jp INVUL
; variables de movimiento y combate del jugador cargado, como al empezar
@sec INITDYN
        ld hl,TPL
        ld de,$f400
        ld bc,$0040
        ldir
        ld hl,$f440
        ld de,$f441
        ld bc,$00bf
        ld (hl),$00
        ldir
        ld hl,$e901
        ld de,$e902
        ld bc,$0007
        ld (hl),$00
        ldir
        xor a
        ld ($e911),a
        ld ($e912),a
        ld ($e915),a
        ld ($e918),a
        ld ($e919),a
        ld ($e028),a
        ld ($e054),a
        ld a,($f3b6)
        ld ($f40e),a
        ld a,($f3ad)
        cp $02
        jr nc,.a
        ld a,$02
        ld ($f3ad),a
.a:     jp F24B2
@sec TPL
        db $80,$00,$70,$00,$90,$00,$00,$00,$00,$00,$00,$03,$08,$00,$03,$00
        db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        db 1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        db 0,0,0,0,0,0,0,0,0,0,0,0,0,$01,$07,$9c
; el jugador cargado ha terminado de morir
@sec CONT2
        ld a,(WHO)
        rrca
        ld a,$00
        jr c,.b
        inc a
.b:     ld ($e900),a
        push af
        ld hl,PST
        call IDX
        ld (hl),$01
        pop af
        push af
        ld hl,LIV
        call IDX
        ld a,($e025)
        ld (hl),a
        pop af
        call SETCTX
        ld a,$01
        ld ($f3a0),a
        ld a,$02
        ld ($f3ad),a
        ret
@sec SHOP2
        xor a
        ld (NOCOL),a
        ld (SDONE),a
        ld a,(TOUCH)
        call PLAYS
        ret nz
        jp SETCTX
; en la tienda: marcador al dia y de quien es el turno
@sec SHUD
        call HUD4
        ld hl,$d0e1
        ld a,(CUR)
        inc a
        ld (hl),a
        inc hl
        ld (hl),$50
        ret
@sec HUD4
        ld hl,HC
        ld b,$04
.h:     inc (hl)
        push bc
        push hl
        call DRAWHUD
        pop hl
        pop bc
        djnz .h
        ret
@sec WHOT
        ld hl,$d38c
        ld de,.t
        call TXT
        ld a,($e900)
        inc a
        ld ($d393),a
        ret
.t:     db "PLAYER 1",0
@sec WIN2
        call VCPTR              ; la vuelta sera a donde esta el que entra
        ld de,$e030
        ld bc,$0004
        ldir
        ret
; fin de partida: los dos fuera
@sec OVER2
        ld hl,PST
        call .o
        inc hl
        call .o
        ld a,(CUR)
        ld ($e900),a
        ret
.o:     ld a,(hl)
        and a
        ret z
        ld (hl),$03
        ret
; Z = no hay otro que pueda comprar; si lo hay, queda cargado
@sec NEXTSH
        ld a,(SDONE)
        xor $01
        ret z
        ld (SDONE),a
        ld a,(CUR)
        xor $01
        push af
        call ALIVE
        pop bc
        ld a,$00
        jr nz,.n
        ld a,b
        call SETCTX
        ld a,$01
.n:     and a
        ret
; deja cargado a alguien que siga en la partida (estado 1 o 2). Z = nadie
@sec RESIDP
        call PFREE
RESID:
        ld a,(CUR)
        call .t
        ret nz
        ld a,(CUR)
        xor $01
        push af
        call .t
        pop hl
        ret z
        ld a,h
        call SETCTX
        or $01
        ret
.t:     ld hl,PST
        call IDX
        ld a,(hl)
        and a
        ret z
        cp $03
        ret
@sec HDEAD
        ld a,(TWOP)
        and a
        jp z,$2013
        ld a,$02
        ld ($f3ad),a
        xor a
        ld ($e908),a
        ld a,(CUR)
        ld hl,TMR
        call IDX
        ld (hl),30
        ld a,(CUR)
        ld hl,LIV
        call IDX
        dec (hl)
        ld b,$02
        jr nz,.a
        inc b
.a:     ld a,(CUR)
        ld hl,PST
        call IDX
        ld (hl),b
        ld a,(CUR)
        xor $01
        call PLAYS
        jp z,PRET               ; el otro sigue
        xor a
        ld (SWF),a
        ld (FLOW),a
        ld hl,PST
        ld a,(hl)
        cp $02
        jr z,.b
        inc hl
        ld a,(hl)
        cp $02
        jr nz,.c
.b:     ld a,$01
        ld (FLOW),a
.c:     jp $2013
; tiempo agotado: caen los dos
@sec TIME2
        ld a,(CUR)
        call PLAYS
        jr nz,.a
        ld a,$40
        ld ($f400),a
.a:     ld a,(CUR)
        xor $01
        ld c,a
        call ALIVE
        ret nz
        ld a,c
        call CBASE
        ld a,$40
        ld (de),a
        ld hl,$1e+O4
        add hl,de
        ld (hl),$00
        ld hl,O3AD
        add hl,de
        ld (hl),$00
        ret
; ---------- principio de tramo ----------
@sec NEWRND
        ld a,(FIRST)
        and a
        jr z,.a
        xor a
        ld (FIRST),a
        ld (CUR),a
        inc a
        ld (PST),a
        ld (PST+1),a
        ld ($f3a0),a
        ld a,($e025)
        ld (LIV),a
        ld (LIV+1),a
        ld a,$01
        call SETCTX
        call INITF3
        ld de,$0002
        call $03d0
        call $0547
        xor a
        call SETCTX
.a:     ld hl,PST
        call .r
        inc hl
        call .r
        xor a
        ld (STK),a
        ld (BLKF),a
        ld (FLOW),a
        ld (SCN),a
        ld (SWF),a
        ld (NOCOL),a
        ld (SPK+2),a
        ld (SPK+6),a
        ld (WTN),a
        inc a
        ld (SNAP),a
        call INITDYN
        call SVSPR
        call VCPTR
        ex de,hl
        ld hl,$e030
        ld bc,$0004
        push hl
        ldir
        pop hl
        ld de,RCS
        ld c,$04
        ldir
        call VYPTR
        ld (hl),$00
        inc hl
        ld (hl),$90
        ld a,(CUR)
        ld (PH0),a
        xor $01
        call PLAYS
        call z,PLACE
        ld a,(PH0)
        call SETCTX
        call CAMERA
        call CLRHUD
        call P2MODE
        xor a
        ld (HC),a
        call .d
        ld a,(PH0)
        xor $01
        call PLAYS
        jr nz,.x
        call SETCTX
        call .d
        ld a,(PH0)
        jp SETCTX
.x:     ld c,a
        jp HIDE
.r:     ld a,(hl)
        cp $02
        ret nz
        ld (hl),$01
        ret
.d:     ld a,(CUR)
        call LDSP
        ld a,(CUR)
        and a
        call nz,PAL2A
        call RENDER
        jp HUD4
; el jugador A, al lado del que esta cargado si hay suelo
@sec PLACE
        call SETCTX
        call INITDYN
        ld a,(PH0)
        call VCP
        push hl
        call VCPTR
        pop de
        ex de,hl
        ld bc,$0004
        ldir
        call VYPTR
        ld (hl),$00
        inc hl
        ld (hl),$90
        ld hl,VS0
        ld de,VS1
        ld a,(CUR)
        and a
        jr nz,.c
        ex de,hl
.c:     ld bc,44
        ldir
        call LDVIRT
        ld de,-$18
        call .t
        ret z
        ld de,$0018
.t:     ld a,(PH0)
        push de
        call VCP
        call RDBE
        ex de,hl
        pop bc
        add hl,bc
        ld a,h
        ld h,l
        ld l,a
        ld ($e030),hl
        ld a,(de)
        ld l,a
        inc de
        ld a,(de)
        ld h,a
        ld ($e032),hl
        ld ix,$f400
        call $85cd
        jr z,.f
        call $85e3
        jr z,.f
        call $85c2
        jr nz,.f
        call $85ee
        jr nz,.f
        call VCPTR
        ex de,hl
        ld hl,$e030
        ld bc,$0004
        ldir
        xor a
        ret
.f:     or $01
        ret
@sec RDYT
        ld hl,$d153
        ld a,($f3a1)
        inc a
        ld (hl),a
        ld hl,$d1ee
        ld de,.t
        call TXT
        ld hl,$d22b
        ld de,.u
        call TXT
        ld a,(LIV)
        ld ($d22e),a
        ld a,(LIV+1)
        ld ($d234),a
        ret
.t:     db "READY",0
.u:     db "1P    2P  ",0
; texto DE en HL, atributo 0
@sec TXT
        ld a,(de)
        and a
        ret z
        ld (hl),a
        set 2,h
        ld (hl),$00
        res 2,h
        inc hl
        inc de
        jr TXT
; ---------- fin de fase ----------
@sec CLR2
        call PFREE
        xor a
        ld (SCN),a
        ld ($e900),a
        call RESID
        ld a,(CUR)
        push af
        xor $01
        ld hl,PST
        push af
        call IDX
        pop bc
        ld a,(hl)
        dec a
        cp $02
        jr nc,.x
        ld a,b
        call SETCTX             ; el premio de fase, tambien para el otro
        ld a,($f3a1)
        dec a
        ld c,a
        ld b,$00
        ld hl,$5e1a
        add hl,bc
        push bc
        ld a,(hl)
        call $4faf
        pop bc
        ld hl,$5e22
        add hl,bc
        add hl,bc
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld hl,($f3a7)
        add hl,de
        ld ($f3a7),hl
.x:     pop af
        jp SETCTX
; C = los dos en el suelo: prepara la escena
@sec LANDED
        ld hl,WTN
        inc (hl)
        ld a,(hl)
        cp 240
        jr nc,.go
        xor a
        call .t
        ret nz
        ld a,$01
        call .t
        ret nz
.go:    xor a
        ld (WTN),a
        call P2MODE
        ld a,$01
        call PLAYS
        jr nz,.p1
        call SETCTX
        ld a,($f3ad)
        cp $02
        jr nc,.a
        ld a,$02
        ld ($f3ad),a
.a:     ld a,$01
        call LDSP
        call RENDER
        xor a
        ld (P2H+2),a
        call PLAYS
        jr nz,.solo
        call SETCTX
        ld a,(SP+5)
        ld hl,SP+1
        sub (hl)
        ld (DXS),a
        ld a,(SP+7)
        ld hl,SP+3
        sub (hl)
        ld (DYS),a
        ld a,$01
        ld (SCN),a
.p1:    xor a
        call LDSP
        call RENDER
        scf
        ret
.solo:  call PAL2A
        ld hl,(P2SP)               ; solo queda P2: usa los sprites y la paleta de P1 con sus colores
        ld de,$ffd4
        ld b,$0a
.l:     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        ld a,(hl)
        ld c,a
        ld a,(PCUR)
        xor c
        and $07
        ld a,c
        jr nz,.m
        and $f8
.m:     ld (de),a
        inc hl
        inc de
        ld a,(hl)
        ld (de),a
        ld (hl),$00
        inc hl
        inc de
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .l
        ld hl,PBUF
        ld de,$da00
        call PCOP
        scf
        ret
; Z si el jugador A no juega o ya esta quieto en el suelo; NC y NZ si hay que esperar
.t:     push af
        call PLAYS
        pop bc
        ld a,b
        jr z,.u
        xor a
        ret
.u:     ld hl,CUR
        cp (hl)
        ld hl,$f412
        jr z,.v
        call CBASE
        ld hl,$12+O4
        add hl,de
.v:     ld a,(hl)
        ld de,$0006
        add hl,de
        or (hl)                 ; F418
        inc hl
        or (hl)                 ; F419
        ret
; ---------- puerta: los dos al otro lado ----------
@sec WARP2
        ld hl,$e030
        push hl
        call VCPTR
        ex de,hl
        pop hl
        ld bc,$0004
        push hl
        ldir
        pop hl
        ld de,RCS
        ld c,$04
        ldir
        call VYPTR
        ld (hl),$00
        inc hl
        ld (hl),$90
        ld a,(CUR)
        ld (PH0),a
        xor $01
        call PLAYS
        ret nz
        call SETCTX
        ld a,($f400)
        cp $80
        jr nz,.a
        call JOINPOS
        call LDVIRT
.a:     ld a,(PH0)
        jp SETCTX
; ---------- marcador a dos ----------
@sec CLRHUD
        ld hl,$d340
        ld de,$d341
        ld bc,$007f
        ld (hl),$20
        ldir
        ld hl,$d740
        ld de,$d741
        ld bc,$007f
        ld (hl),$00
        ldir
        ret
; tabla de posiciones: barra, moneda, cifras, llave, arma, armadura, pocion, letrero
@sec HTAB
        dw $d0a7,$d0b8,$d0de,$d361,$d364,$d367,$d36a,$d341
        dw $d0e7,$d0f8,$d11e,$d373,$d376,$d379,$d37c,$d353
@sec HPOS
        ld a,(CUR)
HPOA:   ld hl,HTAB
        and a
        jr z,.a
        ld l,HTAB+16&255
.a:     add hl,bc
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ret
; marcador del jugador cargado, una parte en cada fotograma
@sec DRAWHUD
        ld a,(HC)
        and $03
        jp z,.bar
        dec a
        jr z,.zen
        dec a
        jr z,.ico
        ld bc,6                 ; llaves y pociones
        call HPOS
        ld de,$0041
        add hl,de
        call .two
        ld bc,12
        call HPOS
        ld de,$0041
        add hl,de
        ld de,$f3af
        jp $5049
.two:   ld de,$f3aa
        jp $5032
.zen:   ld bc,2
        call HPOS
        ld de,IB20C
        call $0597
        ld bc,4
        call HPOS
        jp $501a
.ico:   ld bc,6
        call HPOS
        ld de,IB214
        call $0597
        ld bc,12
        call HPOS
        ld de,IB21C
        call $0597
        ld bc,8
        call HPOS
        ld a,($f3ac)
        ld bc,TWPN
        call ICOT
        ld bc,10
        call HPOS
        ld a,($f3ad)
        ld bc,TARM
        call ICOT
        ld a,($e90a)            ; en la tienda, sin letrero: pisa el recuadro
        and a
        ret nz
        ld bc,14
        call HPOS
        ld a,(CUR)
        inc a
        ld (hl),a
        inc hl
        ld (hl),$50
        inc hl
        inc hl
        ex de,hl
        ld a,(CUR)
        ld hl,LIV
        call IDX
        ld a,(hl)
        ld (de),a
        ret
.bar:   ld bc,0
        call HPOS
        ld a,($f3b6)
        and a
        ret z
        ld b,a
        ld de,BTAB
        ld a,($f40e)
        ld c,a
.b:     push bc
        ld a,c
        and a
        ld c,$82
        jr z,.c
        ld c,$80
.c:     ld a,(de)
        ld (hl),c
        set 2,h
        ld (hl),a
        res 2,h
        inc hl
        inc c
        ld (hl),c
        set 2,h
        ld (hl),a
        res 2,h
        inc hl
        inc de
        pop bc
        ld a,c
        and a
        jr z,.d
        dec c
.d:     djnz .b
        ret
@sec BTAB
        db $29,$2a,$2b,$2b,$2b,$2b,$2b,$2b,$2b,$2b
; el que esta fuera: GAME OVER (o PUSH START si hay credito) en el sitio de su barra
@sec OUTHUD
        ld c,a
        push bc
        ld bc,14
        call HPOA
        inc hl
        inc hl
        inc hl
        ex de,hl
        pop bc
        ld a,c
        ld hl,LIV
        call IDX
        ld a,(hl)
        ld (de),a
        ld a,c
        ld hl,PST
        call IDX
        ld a,(hl)
        cp $03
        ret nz
        ld a,(HC)
        and $1f
        ret nz
        ld a,c
        ld bc,0
        call HPOA
        ld de,.g
        ld a,($e1ff)
        and a
        jr z,.a
        ld a,(HC)
        and $20
        jr z,.a
        ld de,.p
.a:     jp TXT
.g:     db " GAME OVER      ",0
.p:     db " PUSH START     ",0
@sec BLANK
        db "                ",0
; iconos copiados del banco 6
@sec TWPN
        dw IB236,IB23E,IB246,IB24E,IB256
@sec TARM
        dw IB270,IB278,IB280,IB288,IB290,IB298,IB2A0,IB2A8,IB2B0
@sec IB20C
        db $a0,$28,$a1,$28,$b0,$28,$b1,$28
@sec IB214
        db $a4,$34,$a5,$34,$b4,$34,$b5,$34
@sec IB21C
        db $8e,$27,$8f,$27,$9e,$27,$9f,$27
@sec IB236
        db $c0,$22,$c1,$22,$d0,$22,$d1,$22
@sec IB23E
        db $c2,$23,$c3,$23,$d2,$23,$d3,$23
@sec IB246
        db $c4,$24,$c5,$24,$d4,$24,$d5,$24
@sec IB24E
        db $c6,$25,$c7,$25,$d6,$25,$d7,$25
@sec IB256
        db $c8,$26,$c9,$26,$d8,$26,$d9,$26
@sec IB270
        db $20,$00,$20,$00,$20,$00,$20,$00
@sec IB278
        db $e4,$22,$e5,$22,$f4,$22,$f5,$22
@sec IB280
        db $e6,$23,$e7,$23,$f6,$23,$f7,$23
@sec IB288
        db $e8,$24,$e9,$24,$f8,$24,$f9,$24
@sec IB290
        db $ea,$25,$eb,$25,$fa,$25,$fb,$25
@sec IB298
        db $ec,$26,$ed,$26,$fc,$26,$fd,$26
@sec IB2A0
        db $ca,$39,$cb,$39,$da,$39,$db,$39
@sec IB2A8
        db $cc,$3a,$cd,$3a,$dc,$3a,$dd,$3a
@sec IB2B0
        db $ce,$3b,$cf,$3b,$de,$3b,$df,$3b
@sec ICOT
        push hl
        ld l,a
        ld h,$00
        add hl,hl
        add hl,bc
        ld e,(hl)
        inc hl
        ld d,(hl)
        pop hl
        jp $0597
