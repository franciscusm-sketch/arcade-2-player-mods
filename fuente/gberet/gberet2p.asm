; Green Beret 2P simultaneo - parche sobre el set "gberet" (Konami 1985, GX577)
; El codigo original trabaja siempre con el jugador CARGADO en D200. El otro espera en D500 (sombra).
; CTX = 0: cargado P1. CTX = 1: cargado P2. SWAP los intercambia. En reposo siempre CTX = 0.

; ---------- RAM del hack (D400-D5FF, nunca usada por el juego) ----------
TWOP    equ $d400       ; 1 = partida a dos
CTX     equ $d401       ; jugador cargado
SHP     equ $d402       ; disparos del jugador cargado (3*40)
KNP     equ $d404       ; objeto cuchillo/arma en la mano
SPK     equ $d406       ; chispazo
SHA     equ $d408       ; disparos que ve la IA (alterna)
TG      equ $d40a       ; objetivo del enemigo en curso: pagina, x, piso, estado, puntero
TPTR    equ $d40e
PM1     equ $d410       ; P1: +0 en juego, +1 espera tras morir, +2 inmunidad, +3 pedir reunion
PM2     equ $d418       ; P2: igual
ALV     equ $d420       ; bit 0 P1 en pie, bit 1 P2 en pie
SCR     equ $d422       ; avance de camara de esta vuelta
PUSH    equ $d424
LAG     equ $d425
TP1     equ $d428       ; datos de P1 como objetivo (6)
TP2     equ $d42e       ; datos de P2 como objetivo (6)
BUF     equ $d434       ; 12 bytes
OFS     equ $d440       ; separacion de P2 en las escenas
SH      equ $d500       ; sombra de D200-D235
SHIN    equ $d538       ; sombra de DBE0-DBE5
SHDEAD  equ $d53c       ; sombra de DBE4

DEADT   equ 70          ; vueltas (30 por segundo) hasta reaparecer
INVT    equ 90          ; 3 segundos de inmunidad
LAGT    equ 45          ; 1,5 s frenando el avance
PAL2    equ $0d         ; paleta del uniforme de P2

; ================= PARCHES =================
@patch 00e8 | jp 07307h
        jp BOOT
@patch 0727 | ld (0db1ch),a
        call NEWG
@patch 0886 | ld hl,(0db28h)
        jp QOWN
@patch 0b19 | ld a,(0db1ah) / cp 000h
        ld a,($db1a)
        and a
@patch 0d17 | ld a,(0dbb0h) / sub 001h / ret c
        jp LIVES
@patch 0df5 | ld a,(0db1ah) / inc a
        call WHOB
@patch 0ef6 | or a / jr z,00f0ch
        jr $0f0c
@patch 1065 | call 04ec8h
        call INITP
@patch 10ab | ld ix,0d200h / jp 0033dh
        jp INTRD
@patch 10bd | call 0479fh
        call COLL
@patch 130a | jp z,003d8h / call 0033dh
        jp z,SDR6
        call SDRAW
@patch 132f | call 0033dh
        call SDRAW
@patch 13ce | ld hl,0dbb0h / dec (hl)
        call DECL
@patch 1404 | ld a,(0dbb0h)
        call ANYL
@patch 1418 | ld a,(0dbb0h)
        call ANYL
@patch 147b | ld a,(0dbb0h)
        call ANYL
@patch 1481 | ld a,(0da00h) / or a / call nz,0149eh
        jr $1488
@patch 14c9 | call 01ac2h / call 04f1bh
        call PLAYERS
@patch 14d5 | call 05733h
        call SHOTS
@patch 14de | call 0591ah
        call LEND
@patch 1520 | or a / jr z,01537h
        jr $1537
@patch 1557 | ld a,(0da00h) / or a / jp nz,01485h
        call REC2
@patch 16a3 | call 0033dh
        call SDRAW
@patch 16be | ld hl,0033dh
        ld hl,SDRAW
@patch 199d | call nz,019c8h
        call nz,EHK
@patch 1ac2 | ld ix,0d2e0h
        ld ix,(SPK)
@patch 1ad2 | ld hl,0d2e0h
        ld hl,(SPK)
@patch 225a | ld de,0d240h / ld hl,00078h / jr 0224fh
        jp FLCLR
@patch 2272 | ld iy,0d240h
        ld iy,(SHP)
@patch 3b5e | call 072b8h
@patch 48d8 | ld b,042h / call 008a6h
        call DSND
@patch 49d8 | ld iy,0d2b8h
        ld iy,(KNP)
@patch 4bd2 | ld ix,0d2e0h
        ld ix,(SPK)
@patch 4d02 | ld iy,0d2b8h
        ld iy,(KNP)
@patch 4d6e | ld iy,0d240h
        ld iy,(SHA)
@patch 4f8a | ld iy,0d2b8h
        ld iy,(KNP)
@patch 4f9a | ld ix,0d2b8h
        ld ix,(KNP)
@patch 5061 | ld iy,0d2b8h
        ld iy,(KNP)
@patch 5095 | ld hl,0d2b8h
        ld hl,(KNP)
@patch 50f8 | call 0033dh
        call PDRAW
@patch 511d | xor a / sla l
        jp C511
@patch 525f | call 0033dh
        call PDRAW
@patch 54d6 | ld hl,0d240h
        ld hl,(SHP)
@patch 5738 | ld ix,0d240h
        ld ix,(SHP)
@patch 5909 | ld a,004h / ld (0d261h),a
        call SFLAM
@patch 72b4 | ld (0dbe4h),a / ret
        jp TOUT
@patch 7f06 | ld a,(0dbe4h) / bit 7,a
        call SNDD

; --- lo que los enemigos miran del jugador
@patch 1e3e | ld a,(0d200h)
        ld a,(TG)
@patch 1e0f | ld a,(0d203h)
        ld a,(TG+1)
@patch 1e3a | ld a,(0d203h)
        ld a,(TG+1)
@patch 1e78 | ld a,(0d203h)
        ld a,(TG+1)
@patch 1fd1 | ld a,(0d203h)
        ld a,(TG+1)
@patch 2033 | ld a,(0d203h)
        ld a,(TG+1)
@patch 20e0 | ld a,(0d203h)
        ld a,(TG+1)
@patch 2119 | ld a,(0d203h)
        ld a,(TG+1)
@patch 213c | ld a,(0d203h)
        ld a,(TG+1)
@patch 217d | ld a,(0d203h)
        ld a,(TG+1)
@patch 256d | ld a,(0d203h)
        ld a,(TG+1)
@patch 1dce | ld a,(0d217h)
        ld a,(TG+2)
@patch 2557 | ld a,(0d217h)
        ld a,(TG+2)
@patch 36bf | ld a,(0d217h)
        ld a,(TG+2)
@patch 3727 | ld a,(0d217h)
        ld a,(TG+2)
@patch 7075 | ld a,(0d217h)
        ld a,(TG+2)
@patch 20fd | ld hl,0d21ah
        ld hl,TG+3
@patch 2135 | ld a,(0d21ah)
        ld a,(TG+3)
@patch 207f | ld hl,0d240h
        ld hl,(SHA)
@patch 2735 | ld iy,0d200h
        ld iy,(TPTR)
@patch 274d | ld iy,0d200h
        ld iy,(TPTR)
@patch 279f | ld iy,0d200h
        ld iy,(TPTR)
@patch 27b3 | ld iy,0d200h
        ld iy,(TPTR)
@patch 2ba6 | ld iy,0d200h
        ld iy,(TPTR)
@patch 65a0 | ld iy,0d200h
        ld iy,(TPTR)
@patch 6901 | ld iy,0d200h
        ld iy,(TPTR)

; ================= ARRANQUE =================
; sustituye al autotest (7307-76D1). Sin pila.
@sec BOOT
        ld a,1
        ld ($f600),a
        ld hl,$c000
        ld de,$c001
        ld bc,$1fff
        ld (hl),0
        ldir
        ld ($f600),a
        ld hl,$e000
        ld de,$e001
        ld bc,$003f
        ld (hl),0
        ldir
        ld h,b
        ld l,b
        ld ($e040),hl
        ld a,2
        ld ($e042),a
        ld hl,PTAB
        ld de,SHP
        ld bc,14
        ldir
        jp $00eb
@sec PTAB
        dw $d240,$d2b8,$d2e0,$d240,0,0,$d200

; ================= PARTIDA =================
; START: A = 0 un jugador, 1 dos
@sec NEWG
        ld ($db1c),a
        ld (TWOP),a
RSTP:   ld hl,PTAB
        ld de,SHP
        ld bc,14
        ldir
        xor a
        ld (CTX),a
        ld (LAG),a
        ld hl,PM1
        ld b,16
        rst $18
        ld hl,SH
        rst $18                 ; B=0: 256 bytes
        ret

; empezar o repetir un tramo
@sec INITP
        call $4ec8
        call RSTP
        ld a,(TWOP)
        or a
        ret z
        ld a,($da00)
        ld (PM2),a
        ld a,($dbb0)
        ld (PM1),a
        or a
        ld a,$40
        jr nz,.a
        ld hl,$d200
        ld b,$28
        rst $18
        ld a,$58
.a:     ld b,a
        ld a,(PM2)
        or a
        jp z,GOT
        push bc
        call SWAP
        call $4ec8
        pop af
        ld ($d203),a
        call SWAP
        jp GOT

@sec SWAP
        ld hl,$d200
        ld de,SH
        ld b,28
        call XCH
        ld hl,$d2f8
        ld de,$d5f8
        ld b,5
        call XCH
        ld hl,$dbe0
        ld de,SHIN
        ld b,3
        call XCH
        ld a,(CTX)
        xor 1
        ld (CTX),a
        ld b,a
        add a,a
        add a,b
        add a,$d2
        ld (SHP+1),a
        ld (KNP+1),a
        ld (SPK+1),a
        ret

@sec PMX
        ld hl,PM1
        ld a,(CTX)
        or a
        ret z
        ld l,lo(PM2)
        ret
; HL = vidas del cargado
@sec LVX
        ld hl,$dbb0
        ld a,(CTX)
        or a
        ret z
        ld hl,$da00
        ret
; NZ si el companero (sombra) esta en pie
@sec OTHA
        ld a,(TWOP)
        or a
        ret z
        ld hl,PM2
        ld a,(CTX)
        or a
        jr z,.a
        ld l,lo(PM1)
.a:     ld a,(hl)
        or a
        ret z
        ld a,(SHDEAD)
        cpl
        and $80
        ret
; con CTX=0: A = bit 0 P1 en pie, bit 1 P2 en pie
@sec ALIVE
        ld e,0
        ld a,(PM1)
        or a
        jr z,.a
        ld a,($dbe4)
        rla
        jr c,.a
        inc e
.a:     ld a,(PM2)
        or a
        jr z,.b
        ld a,(SHDEAD)
        rla
        jr c,.b
        set 1,e
.b:     ld a,e
        or a
        ret

; ================= VUELTA DE LOGICA =================
@sec PLAYERS
        ld a,(TWOP)
        or a
        jr nz,.two
        call $1ac2
        call $4f1b
        ld hl,$d200
        ld de,TG
        jp CPT
.two:   call CAM
        call PONE
        call SWAP
        ld hl,$dbe0
        ld de,$f601
        call $05fc
        call PONE
        ld hl,SH
        ld de,TP1
        call CPT
        ld hl,$d200
        ld de,TP2
        call CPT
        ; objetivo para las apariciones y disparos que ve la IA: se alternan
        ld a,($db1d)
        and 2
        ld a,$d2
        jr z,.s
        ld a,$d5
.s:     ld (SHA+1),a
        ld a,(ALV)
        cp 2
        jr z,.b
        jr c,.a
        ld a,($db1d)
        and 2
        jr nz,.b
.a:     ld hl,TP1
        jr SETG
.b:     ld hl,TP2
SETG:   ld de,TG
        ldi
        ldi
        ldi
        ldi
        ldi
        ldi
        ret

@sec CPT
        ldi
        inc l
        inc l
        ldi
        ld a,l
        add a,19
        ld l,a
        ldi
        inc l
        inc l
        ldi
        xor a
        ld (de),a
        inc de
        ld a,h
        ld (de),a
        ret

; un jugador: chispazo, movimiento y disparos
@sec PONE
        call PMX
        ld a,(hl)
        or a
        ret z
        inc l
        inc l
        ld a,(hl)
        or a
        jr z,.i
        dec (hl)
.i:     call $1ac2
        call $4f1b
        ld hl,(SCR)
        ld ($dba2),hl
        jp $5733

@sec SHOTS
        ld a,(TWOP)
        or a
        jp z,$5733
        ret

@sec LEND
        call $591a
        ld a,(CTX)
        or a
        ret z
        ld a,($db12)
        cp 4
        ret z
        jp SWAP

; objetivo de cada enemigo: mismo piso primero, luego el mas cercano
@sec EHK
        ld a,(TWOP)
        or a
        call nz,TSEL
        jp $19c8
@sec TSEL
        ld a,(ALV)
        ld hl,TP1
        cp 2
        jr z,.b
        jr c,.s
        ld c,(ix+23)
        ld a,(TP1+2)
        cp c
        jr z,.a1
        ld a,(TP2+2)
        cp c
        jr z,.b
        jr .d
.a1:    ld a,(TP2+2)
        cp c
        jr nz,.s
.d:     ld e,(ix+3)
        ld a,(ix+0)
        and 3
        dec a
        jr z,.e
        ld e,0
        jp m,.e
        dec e
.e:     ld a,(TP1+1)
        sub e
        jr nc,.f
        neg
.f:     ld d,a
        ld a,(TP2+1)
        sub e
        jr nc,.g
        neg
.g:     cp d
        jr nc,.s
.b:     ld hl,TP2
.s:     jp SETG

; ================= CAMARA =================
; Avanza con el que va delante (umbral original, x=60h) mientras no saque al otro por la izquierda.
@sec CAM
        call ALIVE
        ld (ALV),a
        ld c,a
        ld hl,0
        ld (SCR),hl
        ld a,($dbff)
        or a
        jp nz,.ap
        ld b,0
        bit 0,c
        jr z,.n1
        ld de,$d200
        call XP
        call EX
        jr c,.n1
        ld b,1
.n1:    bit 1,c
        jr z,.n2
        ld de,SH
        call XP
        call EX
        jr c,.n2
        ld b,2
.n2:    ld a,b
        or a
        jr z,.nl
        ld a,($dbe0)
        dec b
        jr z,.p1
        ld a,(SHIN)
.p1:    ld b,$28
        and 2
        ld (PUSH),a
        jr z,.m
        ld b,8
.m:     ld a,c
        cp 3
        jr nz,.cap
        ld de,$d200
        call XP
        call LIM
        ld de,SH
        call XP
        call LIM
.cap:   ld hl,(SCR)
        ld a,h
        cp 3
        jr c,.ok
        ld hl,$0300
        ld (SCR),hl
.ok:    ld a,h
        or l
        jr nz,.nl
        ld a,(PUSH)
        or a
        jr z,.nl
        ld a,c
        cp 3
        jr nz,.nl
        ld a,(SH+3)
        ld hl,$d203
        cp (hl)
        ld de,PM2+3             ; se queda atras P2
        ld a,(hl)
        jr c,.l
        ld e,lo(PM1+3)
        ld a,(SH+3)
.l:     cp $c8
        jr c,.nl
        ld hl,LAG
        inc (hl)
        ld a,(hl)
        cp LAGT
        jr c,.ap
        ld a,1
        ld (de),a
.nl:    xor a
        ld (LAG),a
.ap:    ld de,$d200
        call SUBX
        ld de,SH
        call SUBX
        ld hl,(SCR)
        ld ($dba2),hl
        ret
; HL = x (8.8) del objeto DE
@sec XP
        push de
        inc e
        inc e
        inc e
        ld a,(de)
        ld h,a
        inc e
        ld a,(de)
        ld l,a
        pop de
        ret
; SCR = max(SCR, x-60h); C si no lo cambia
@sec EX
        ld de,$6000
        or a
        sbc hl,de
        ret c
        call SC
        ret c
        ld (SCR),hl
        ret
@sec SC
        ld de,(SCR)
        push hl
        or a
        sbc hl,de
        pop hl
        ret
; SCR = min(SCR, x-B)
@sec LIM
        ld a,h
        sub b
        jr nc,.k
        xor a
        ld l,a
.k:     ld h,a
        call SC
        ret nc
        ld (SCR),hl
        ret
@sec SUBX
        ld a,(de)
        or a
        ret z
        call XP
        push de
        ld de,(SCR)
        or a
        sbc hl,de
        pop de
        jr nc,.k
        ld a,(de)
        dec a
        ld (de),a
.k:     inc e
        inc e
        inc e
        ld a,h
        ld (de),a
        inc e
        ld a,l
        ld (de),a
        ret

; tope derecho del jugador: a dos puede adelantarse a la camara hasta E0h
@sec C511
        ld a,(TWOP)
        or a
        jr nz,.two
        sla l
        jp $5120
.two:   ld de,$2000
        xor a
        sbc hl,de
        jp c,$50f8
        jp $514f

; ================= CHOQUES, MUERTES, ENTRADAS =================
@sec COLL
        ld a,(TWOP)
        or a
        jr nz,.two
        ld a,($db1e)            ; partida de uno: START2 entra
        or a
        ret z
        ld a,($f603)
        bit 4,a
        ret nz
        call CRED
        ret z
        call RSTP
        ld a,1
        ld (TWOP),a
        ld ($db1c),a
        ld (PM1),a
        call SWAP
.two:   pop hl
        call CONE
        call SWAP
        call CONE
        call ALIVE
        jp z,$1116
        jp $10e3

@sec CONE
        call PMX
        ld a,(hl)
        or a
        jr z,MGR
        ld a,($dbe4)
        rla
        jr c,MGR
        inc l
        inc l
        ld a,(hl)
        push af
        call $47a0
        pop af
        or a
        jr nz,.inv
        call $4839
        call $4917
.inv:   call $49d2
        ld a,($dbb1)
        and 3
        cp 3
        jr nz,MGR
        ld a,($dbff)
        or a
        call nz,$4d01
MGR:    call PMX
        ld a,(hl)
        inc l
        or a
        jr nz,.in
; fuera: puede entrar con su START y un credito
        ld a,(CTX)
        or a
        ld a,($f603)
        jr z,.s1
        rra
.s1:    and 8
        ret nz
        call CRED
        ret z
        call OTHA
        ret z
        ld a,($d800)
        or a
        jr nz,.fp
        ld a,($db1f)
        sub 1
        daa
        ld ($db1f),a
.fp:    ld hl,$db00
        ld a,(CTX)
        or a
        jr z,.z
        ld l,3
.z:     ld b,3
        rst $18
        call LVX
        ld a,($d803)
        ld (hl),a
        inc l
        inc l
        ld a,($d805)
        ld (hl),a
        ld a,l
        add a,14
        ld l,a
        ld (hl),0
        call $0f12              ; marcador completo, con su color
        jp SPN0
.in:    ld a,($dbe4)
        rla
        jr c,.dy
        inc l
        inc l
        ld a,(hl)
        ld (hl),0
        or a
        ret z
        ld a,($d201)            ; reunion: conserva el arma
        push af
        call SPAWN
        pop af
        ld ($d201),a
        ret
.dy:    ld a,(hl)
        or a
        jr nz,.dt
        ld (hl),DEADT
        call LVX
        ld a,(hl)
        or a
        ret z
        dec (hl)
        ld bc,$0400
        jp $0886
.dt:    dec (hl)
        ret nz
        call LVX
        ld a,(hl)
        or a
        jp nz,SPN0
; sin vidas
        call PMX
        ld (hl),0
        ld hl,$d200
        ld b,$36
        rst $18
        ld ($dbe4),a
        ld ($dbe5),a
        ld hl,(SHP)
        ld b,$b8
        rst $18
        call $658a
        jp GOT

@sec SPN0
        ld hl,$d228
        ld b,14
        rst $18
        call $658a              ; sin arma especial
; aparece cayendo junto al companero y se posa en el primer piso
SPAWN:  call $4ec8
        ld a,(SH)
        and 1
        ld a,(SH+3)
        jr nz,.a
        ld a,$60
.a:     cp $28
        jr c,.b
        sub $10
.b:     ld ($d203),a
        ld a,(SH+23)            ; al piso del companero, desde un poco mas arriba
        and 3
        ld ($d217),a
        ld b,a
        ld a,$48
        jr z,.d
.c:     add a,$30
        djnz .c
.d:     ld hl,0
        ld ($d204),hl
        ld ($d206),hl
        ld ($d205),a
        ld ix,$d200
        call $329a
        ld hl,0
        ld ($d20c),hl
        ld hl,(KNP)
        ld b,$28
        rst $18
        ld ($dbe4),a
        ld ($dbe5),a
        call PMX
        ld (hl),1
        inc l
        ld (hl),0
        inc l
        ld (hl),INVT
        inc l
        ld (hl),0
        jp GOT

@sec CRED
        ld a,($d800)
        or a
        ret nz
        ld a,($db1f)
        or a
        ret

; tiempo agotado: caen los dos
@sec TOUT
        ld ($dbe4),a
        ld a,(PM2)
        or a
        ret z
        ld hl,SH+2
        ld a,(hl)
        or $c0
        ld (hl),a
        ld a,$80
        ld (SHDEAD),a
        ret

; ================= VIDAS Y PUNTOS =================
@sec ANYL
        push hl
        ld hl,$da00
        ld a,($dbb0)
        or (hl)
        pop hl
        ret
@sec DECL
        ld a,(TWOP)
        or a
        ret nz
        ld hl,$dbb0
        dec (hl)
        ret
; tarea nueva: los puntos llevan de quien son en el bit 7
@sec QOWN
        ld a,b
        cp 2
        jr nz,.a
        ld a,(CTX)
        rrca
        or c
        ld c,a
.a:     ld hl,($db28)
        jp $0889
@patch 91ff | dw 0b10
        dw SCORE
@sec SCORE
        bit 7,c
        jp z,$0b10
        res 7,c
        di
        push bc
        call XLIV
        pop bc
        ld a,1
        ld ($db1a),a
        call $0b10
        xor a
        ld ($db1a),a
        call XLIV
        ei
        jp LIVES
@sec XLIV
        ld hl,$dbb0
        ld de,$da00
        call .x
        inc l
        inc e
        call .x
        ld l,$c0
        ld e,$10
.x:     ld b,1
        jp $07bb
@sec LIVES
        ld a,(TWOP)
        or a
        ld a,($dbb0)
        jr nz,.two
        sub 1
        ret c
        jp $0d1d
.two:   ld hl,$c8c1
        call .d
        ld a,($da00)
        ld hl,$c8d1
.d:     sub 1
        jr nc,.k
        xor a
.k:     ld c,a
        ld b,5
.l:     ld de,$0a10
        ld a,c
        or a
        jr z,.n
        dec c
        ld de,$40f5
        bit 4,l                 ; los de P2, de blanco
        jr z,.n
        ld d,$4a
.n:     ld (hl),e
        res 3,h
        ld (hl),d
        set 3,h
        inc hl
        djnz .l
        ret
; rotulo que parpadea: a dos se alternan 1UP y 2UP
@sec WHOB
        ld a,(TWOP)
        or a
        jr nz,.t
        ld a,($db1a)
        inc a
        ret
.t:     ld a,($db1d)
        and $20
        ld a,1
        ret z
        inc a
        ret
; GAME OVER de cada uno en su lado (fila 4)
@sec GOT
        ld a,(TWOP)
        or a
        ret z
        ld a,(PM1)
        ld hl,$c902
        call .g
        ld a,(PM2)
        ld hl,$c914
.g:     or a
        ld de,TGO
        jr z,PRT
        ld de,TGB
PRT:    ld b,9
.l:     ld a,(de)
        ld (hl),a
        res 3,h
        ld (hl),$0a
        set 3,h
        inc hl
        inc de
        djnz .l
        ret
; termina el record de P1: pasa a P2
@sec REC2
        ld a,(TWOP)
        or a
        ret z
        ld hl,$db1a
        ld a,(hl)
        or a
        jr nz,.fin
        inc (hl)
        inc l
        inc (hl)
        call $14f3
        ld a,$ff
        ld ($d94a),a
        ld a,2
        ld ($db14),a
        pop hl
        ret
.fin:   xor a
        ld (TWOP),a
        ret

; ================= SONIDO =================
@sec DSND
        call OTHA
        ld b,$42
        jr z,.a
        ld b,$30
.a:     jp $08a6
@sec SNDD
        ld a,($dbe4)
        and $80
        ret z
        ld a,(TWOP)
        or a
        jr z,.a
        ld a,($db12)
        cp 4
        ret z
.a:     or 1
        ret

; ================= ARMAS =================
@sec SFLAM
        ld a,(SHP+1)
        ld h,a
        ld l,$61
        ld (hl),4
        ret
@sec FLCLR
        ld de,(SHP)
        ld hl,$0078
        jp $224f

; ================= DIBUJO =================
@sec PDRAW
        ld a,(TWOP)
        or a
        jp z,$033d
        ld c,(ix+11)
        push bc
        ld a,(CTX)
        or a
        call nz,PCOL
        call PMX
        inc l
        inc l
        ld a,(hl)
        and 2
        jr z,.n
        ld hl,($db0b)           ; parpadeo: se anima pero no se ve
        push hl
        ld a,($d80c)
        push af
        call $033d
        pop af
        ld ($d80c),a
        pop hl
        ld ($db0b),hl
        jr .e
.n:     call $033d
.e:     pop bc
        ld (ix+11),c
        ret
@sec PCOL
        ld a,(ix+11)
        and $0f
        ret nz
        ld a,(ix+11)
        or PAL2
        ld (ix+11),a
        ret
@sec INTRD
        ld ix,$d200
        ld a,(TWOP)
        or a
        jp z,$033d
        ld a,(PM1)
        or a
        call nz,PDRAW
        ld a,(PM2)
        or a
        ret z
        call SWAP
        ld ix,$d200
        call PDRAW
        jp SWAP
; escenas sin control: P2 al lado de P1, o en su lugar si esta solo
@sec SDRAW
        ld hl,$033d
SDRX:   ld a,(TWOP)
        or a
        jr z,.go
        ld a,(PM2)
        or a
        jr z,.go
        push hl
        ld hl,$d200
        ld de,BUF
        ld bc,12
        ldir
        pop hl
        push hl
        call PCOL
        ld a,(PM1)
        or a
        jr z,.solo
        ld hl,OFS               ; separacion: 24 px
        ld a,($db12)
        cp 6
        jr nz,.r
        ld a,($db14)            ; valla: P1 ya ha salido; P2 sigue hasta salir tambien
        cp 5
        jr c,.r
        ld a,(hl)
        or a
        jr z,.s
        dec (hl)
        jr .s
.r:     ld (hl),$18
.s:     ld a,(ix+3)
        sub (hl)
        ld (ix+3),a
        pop hl                  ; rutina de dibujo
        push hl
        jr nc,.c
        dec (ix+0)
.c:     call .go
        ld hl,BUF
        ld de,$d200
        ld bc,12
        ldir
        pop hl
.go:    jp (hl)
.solo:  call .go
        pop hl
        ld a,(BUF+11)
        ld (ix+11),a
        ret
SDR6:   ld hl,$03d8
        jr SDRX
@sec TGO
        db $17,$11,$1d,$15,$10,$1f,$26,$15,$22
TGB:    db $10,$10,$10,$10,$10,$10,$10,$10,$10

; ================= OPTIMIZACION DE ESPACIO =================
; 03D8 (2x3 sprites) y 0493 (3x3) eran codigo desenrollado de 437 bytes. Mismo resultado y mismo orden de sprites.
@org 03d8 03e2
        exx
        ld bc,$0002             ; C = columnas
        ld de,$0306             ; D = filas, E = sprites
        jp GEN
@org 0493 049d
        exx
        ld bc,$0003
        ld de,$0309
        jp GEN
@sec GEN
        ld a,($d80c)
        sub e
        exx
        ret c
        ld ($d80c),a
        ld ($dffa),sp
        ld sp,($db0b)
        ld h,(ix+8)
        ld l,(ix+7)
        inc hl
        ld a,(ix+5)
        add a,16
        neg
        ld d,a
        ld a,(ix+11)
        and $0f
        or (hl)
        ld b,a
        inc hl
        ld a,$f0
        ex af,af'
        bit 4,(ix+11)
        jr z,.a
        ld a,b
        xor $10
        ld b,a
        exx
        ld a,e
        exx
        ld e,a
        cp 9                    ; con 3 columnas volteadas se empieza por arriba
        jr nz,.o
        ld a,d
        sub $20
        ld d,a
        ex af,af'
        neg
        ex af,af'
.o:     ld a,l                  ; ultimo tile
        dec e
        add a,e
        ld l,a
        jr nc,.a
        inc h
.a:     ld e,(ix+3)
        bit 0,(ix+0)
        jr nz,.col
        set 7,b
.col:   exx
        ld b,d
        exx
.row:   ld c,(hl)
        push de
        push bc
        inc hl
        bit 4,(ix+11)
        jr z,.f
        dec hl
        dec hl
.f:     exx
        dec b
        exx
        jr z,.ec
        ex af,af'
        ld c,a
        add a,d
        ld d,a
        ld a,c
        ex af,af'
        jr .row
.ec:    ex af,af'
        neg
        ex af,af'
        ld a,e
        add a,16
        ld e,a
        jr nc,.n
        ld a,b
        xor $80
        ld b,a
.n:     exx
        dec c
        exx
        jr nz,.col
        bit 4,(ix+11)
        jr z,.q
        exx
        ld a,e
        exx
        ld e,a
        ld d,0
        inc de
        add hl,de
.q:     jp $058d
; municion especial: P1 a la izquierda, P2 a la derecha
@patch 6552 | ld hl,0cf41h
        call AMH
@patch 658a | ld hl,0c741h / ld de,0cf41h
        jp AMC
@sec AMH
        ld hl,$cf41
        ld a,(CTX)
        or a
        ret z
        ld l,$50
        ret
@sec AMC
        ld hl,$cf41
        ld bc,$1ec0
        ld a,(TWOP)
        or a
        jr z,.a
        ld a,($db12)
        cp 4
        jr nz,.a
        call AMH
        ld b,$0f
.a:     ld d,h
        ld e,l
        res 3,h
        ld a,$f6
        jp $6595

; firma de records: de quien es el turno
@patch 617a | ld b,049h / call 008b1h
        call RECT
@sec RECT
        ld b,$49
        call $08b1
        ld a,(TWOP)
        or a
        ret z
        ld hl,$c90c
        ld de,TPL
        call PRT
        ld a,($db1a)
        inc a
        ld ($c913),a
        ret
@sec TPL
        db $20,$1c,$11,$29,$15,$22,$10,$01,$10

; cambia 2*B bytes entre HL y DE
@sec XCH
.l:     ld c,(hl)
        ld a,(de)
        ld (hl),a
        ld a,c
        ld (de),a
        inc l
        inc e
        ld c,(hl)
        ld a,(de)
        ld (hl),a
        ld a,c
        ld (de),a
        inc hl                  ; el paso de pagina cae siempre en par
        inc de
        djnz .l
        ret
; a dos, los choques se descartan antes por distancia horizontal (>= 64 px): mismo resultado, menos ciclos
@patch 4853 | call nz,04862h
        call nz,QA
@patch 4931 | call nz,04940h
        call nz,QB
@patch 4a1d | call nz,04a2ch
        call nz,QC
@sec QA
        ld a,(TWOP)
        or a
        jp z,$4862
        call QX
        ret nc
        jp $4862
@sec QB
        ld a,(TWOP)
        or a
        jp z,$4940
        call QX
        ret nc
        jp $4940
@sec QC
        ld a,(TWOP)
        or a
        jp z,$4a2c
        ld a,(iy+3)
        call QY
        ret nc
        jp $4a2c
@sec QX
        ld a,($d203)
QY:     sub (ix+3)
        add a,$40
        cp $80
        ret

; al caer de una reaparicion o reunion no se agarra a las escaleras: quedaba colgado arriba (visto por el usuario, 26-12)
@patch 31a0 | ld a,(0db69h)
        call NOLAD
@sec NOLAD
        push af                 ; el original usa despues el acarreo que traia
        ld a,(TWOP)
        or a
        jr z,.o
        ld a,ixh
        cp $d2
        jr nz,.o
        push hl
        call PMX
        inc l
        inc l
        ld a,(hl)
        pop hl
        cp INVT-24
        jr c,.o
        pop af
        ld a,0
        ret
.o:     pop af
        ld a,($db69)
        ret
