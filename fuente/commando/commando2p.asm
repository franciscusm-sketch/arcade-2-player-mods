; Commando 2P simultaneo - parche sobre el set "commando" (World)
; Contextos: PRINCIPAL = objeto E100 (el que usa el codigo original); SOMBRA = objeto SH, el otro jugador.
; e019 = numero (0=P1, 1=P2) del jugador que ocupa el contexto principal en cada momento.

; ---------- RAM del hack (EA00-EBFF, nunca escrita por el juego) ----------
SH      equ $ea00       ; objeto del jugador sombra (32)
SHG     equ $ea20       ; granada de P2 (32)
BUL2    equ $ea40       ; balas de P2 (6*32)
SHON    equ $eb00       ; 1 = hay un segundo jugador en juego
TWOP    equ $eb01       ; 1 = la partida ha sido de dos en algun momento
MINV    equ $eb02       ; inmunidad del principal (fotogramas)
SINV    equ $eb03       ; inmunidad de la sombra
OWN     equ $eb04       ; autor de los puntos que se encolan (FF = contexto actual)
GOWN    equ $eb05       ; autor de la ultima granada
BOOM    equ $eb06
NOFF    equ $eb07       ; 1 = explosion de granada propia: no dania al companiero
DONE2   equ $eb08       ; ya se ha mirado el record del otro
NBOR    equ $eb09       ; sprites tomados prestados
SWF     equ $eb0a       ; contextos intercambiados durante el paso de objetos y enemigos
A1SV    equ $eb0b
C9SV    equ $eb0c
V1      equ $eb0e       ; avance que pide el principal
V2      equ $eb10       ; avance que pide la sombra
S1      equ $eb12       ; sombra de eda8,e089,e07c
SGREN   equ $eb12
S2      equ $eb16       ; sombra de eda0,eda5,eda6 (vidas, vida extra)
BON0    equ $eb1a
ENN     equ $eb90       ; enemigos vivos y su lista (3*8)
ENL     equ $eb91
SPSV    equ $ebb0
BSP     equ $ebb2
SPRB    equ $eb20       ; punteros del contexto: sprites del cuerpo
GRNP    equ $eb22       ; objeto granada
GRNS    equ $eb24       ; sprite granada
BULB    equ $eb26       ; tabla de balas
SPBUF   equ $eb28       ; sprites de P2: 3 cuerpo, 1 granada, 6 balas (40)
BOR     equ $eb50       ; direcciones de los sprites prestados (20)
OBD     equ $eb6d       ; hay obstaculos rompiendose
STK     equ $eb6e       ; fotogramas que el rezagado lleva frenando el avance
OBN     equ $eb6f       ; obstaculos activos
OBL     equ $eb70       ; lista compacta (3*8): Y+EB, W9-X, W10
INVT    equ 150         ; 2,5 segundos

PALP2   equ $30         ; paleta 3 (verde)

; ================= PARCHES =================
@patch 0038 | ld hl,(0ed80h)
        jp ENQ
@patch 02cb | call 002fah
        call TICK
@patch a63c | call 09f8bh
        call HBG
@patch 0461 | call 004f8h
        call HATR
@patch 0358 | jr nz,00360h
        jr $0360
@patch 03d5 | jp nz,005fch
@patch 06bb | call 09819h
        call INITG
@patch 07a0 | ld a,(0e019h) / and 001h
        xor a
@patch 07bc | ld a,(0e019h) / and 001h / add a,00bh / ld e,a / rst 038h
        call PLN
@patch 07e8 | call 0aa03h
        call HELI
@patch 07ff | call 09f09h
        call HSCR
@patch 0802 | call 08939h
        call HPL
@patch 080e | call 0931dh
        call HAFT
@patch 0814 | call 0ae95h
        call HEND
@patch 086c | ld hl,0eda0h / dec (hl) / jr z,0089ch
        jp HMD
@patch 08a0 | ld a,(0e019h) / and 001h / add a,00bh / ld e,a / rst 038h
        call PLN
@patch 842e | dw 4020
        db "S@"
@patch 0a7a | ld a,(0e100h) / and a / call nz,088a6h
        call HFIN
@patch 0a81 | call 0a8a8h
        call HELF
@patch 0d3f | call 0985eh
        call HWHO
@patch 0d4b | ld a,(0e01ah)
        call HREC
@patch 0fbf | jp 01786h
        jp HED
@patch 1d80 | ld ix,0e200h
        ld ix,(BULB)
@patch 2a58 | call 02a6fh
        call HOA
@patch 2a69 | call 02ad3h
        call HOD
@patch 3522 | ld iy,0e200h
        ld iy,(BULB)
@patch 6ce2 | ld hl,0e103h
        call TGT
@patch 8033 | dw 851c
        dw HSCO
@patch 8076 | call 0811dh
        call HMED
@patch 8130 | call 08153h
        jp HGRE
@patch 8183 | ld a,(0eda0h)
        jp HLIV
@patch 88aa | ld iy,0ff38h
        ld iy,(SPRB)
@patch 8906 | call 0890ch
        call HCRE
@patch 891b | ld iy,0ff38h
        ld iy,(SPRB)
@patch 893d | ld iy,0ff38h
        ld iy,(SPRB)
@patch 8a42 | call 086bbh / call 0863dh / call 0867fh / call 08706h
        call DSND
@patch 8e5c | ld a,(0e039h) / and 001h
        jr $8e69
@patch 9103 | ld ix,0e140h / ld iy,0ff44h
        ld ix,(GRNP)
        ld iy,(GRNS)
@patch 917c | call 0920dh
        call GBOOM
@patch 91bb | ld (ix+0),03fh / inc (iy+0)
        call MKG
@patch 91ed | ld (ix+0),03fh / inc (iy+0)
        call MKO
@patch 923c | ld a,(0e100h) / inc a
        call HBL
@patch 9302 | ld ix,0e140h / dec (ix+0) / ld (ix+21),030h / ld a,(0e103h) / ld (ix+3),a / ld a,(0e105h) / ld (ix+5),a / call 08656h
        ld d,(ix+3)
        ld e,(ix+5)
        ld ix,(GRNP)
        dec (ix+0)
        ld (ix+21),$30
        ld (ix+3),d
        ld (ix+5),e
        jp $8656
@patch 936f | ld ix,0e200h
        ld ix,(BULB)
@patch 8041 | dw af28
        dw HBUL
@patch a489 | ld d,005h / ld e,002h / rst 038h
        call HOBST

; --- optimizacion: choque con obstaculos (8B93 y 903F eran dos bucles iguales de 1000 ciclos)
@patch 8b93 | push ix / ld hl,08bcch / push hl
        ld h,(ix+7)
        jr $8b99
@patch 8b99 | ld h,(ix+7) / ld l,(ix+9)
        ld l,(ix+9)
        jp OBC
@patch 903f | push ix / ld hl,09078h / push hl / ld h,(ix+3) / ld l,(ix+5) / ld b,008h / ld de,00010h / ld ix,0e800h / ld a,(ix+0) / inc a / jr nz,09072h / ld a,l / sub (ix+5) / cp 0ebh / jr c,09072h / ld a,h / sub (ix+3) / add a,(ix+9) / cp (ix+10) / jr nc,09072h
        ld h,(ix+3)
        ld l,(ix+5)
OBC:    ld a,(OBN)
        and a
        ret z
        ld b,a
        ld d,h
        ld e,l
        ld hl,OBL
.l:     ld a,e
        sub (hl)
        inc l
        cp $15
        jr c,.h
        inc l
        inc l
        djnz .l
        xor a
        ret
.h:     ld a,d
        add a,(hl)
        inc l
        cp (hl)
        inc l
        jr c,.si
        djnz .l
        xor a
        ret
.si:    ld a,1                  ; el juego usa despues el valor exacto de A
        and a
        ret
@patch 2b88 | ld b,(ix+4) / ld c,(ix+5)
        jp MSPR

@patch 8fc0 | exx / add ix,de / add iy,bc / dec h / ret z / jp 08eaah
        exx
        jp NXB
@patch a3f4 | ld b,a / ld de,00008h / ld (iy+2),000h / ld (iy+6),000h / add iy,de / djnz 0a3f8h / ret
        ld b,a
        push iy
        pop hl
        inc l
        inc l
        ld de,4
        xor a
.l:     ld (hl),a
        add hl,de
        ld (hl),a
        add hl,de
        djnz .l
        ret

; ================= CODIGO NUEVO =================

; HL=jugador. Choque con enemigos (sustituye a AEE5)
@sec CHKE
        call CHK0
        ret nz
        ld hl,$e600
.l:     ld a,(hl)
        inc a
        jr nz,.n
        set 0,l
        set 2,l
        ld a,e
        sub (hl)
        cp c
        jr nc,.r
        dec l
        dec l
        ld a,(hl)
        add a,d
        cp c
        jr c,.hit
.r:     ld a,l
        and $e0
        ld l,a
.n:     ld a,l
        add a,$20
        ld l,a
        djnz .l
        exx
        ret
.hit:   exx
        ld (hl),$3f
        ret
; HL=jugador -> Z si esta vivo; D=6-X, E=Y, B=8, C=13 en el juego alternativo
@sec CHK0
        ld a,(hl)
        inc a
        ret nz
        push hl
        exx
        pop hl
        inc l
        inc l
        inc l
        ld a,6
        sub (hl)
        ld d,a
        inc l
        inc l
        ld e,(hl)
        ld bc,$080d
        xor a
        ret
; choque con balas enemigas (sustituye a AEA3)
@sec CHKB
        call CHK0
        ret nz
        ld hl,$e2c0
.l:     ld a,(hl)
        inc a
        jr nz,.n
        set 0,l
        set 2,l
        ld a,(hl)
        sub e
        cp c
        jr nc,.r
        dec l
        dec l
        ld a,(hl)
        add a,d
        cp c
        jr c,.hit
.r:     ld a,l
        and $e0
        ld l,a
.n:     ld a,l
        add a,$20
        ld l,a
        jr nc,.m
        inc h
.m:     djnz .l
        exx
        ret
.hit:   ld a,l
        and $e0
        ld l,a
        ld (hl),1
        exx
        ld (hl),$3f
        ret

; siguiente bala: salta rapido los huecos vacios
@sec NXB
        add ix,de
        add iy,bc
        dec h
        ret z
        ld a,(ix+0)
        and a
        jr z,NXB
        jp $8eaa


; lista compacta de obstaculos activos, una vez por fotograma
@sec OBB
        ld hl,$e800
        ld de,OBL
        ld bc,$0800
        xor a
        ld (OBD),a
.l:     ld a,(hl)
        inc a
        jr nz,.d
        inc c
        push bc
        inc l
        inc l
        inc l
        ld c,(hl)
        inc l
        inc l
        ld a,(hl)
        add a,$eb
        ld (de),a
        inc e
        inc l
        inc l
        inc l
        inc l
        ld a,(hl)
        sub c
        ld (de),a
        inc e
        inc l
        ld a,(hl)
        ld (de),a
        inc e
        pop bc
        ld a,l
        and $f0
        ld l,a
.n:     ld a,l
        add a,$10
        ld l,a
        djnz .l
        ld a,c
        ld (OBN),a
        ret
.d:     dec a
        jr z,.n
        ld (OBD),a
        jr .n

; dibuja un objeto de varios sprites (sustituye a 2B88, mismo resultado)
@sec MSPR
        push iy
        pop hl
        ld a,(de)
        inc de
        ld b,a
        ld a,(ix+4)
        and 1
        ld c,a
        ld a,(de)
        inc de
        add a,c
        ld c,a
        ld a,(ix+3)
        ld iyh,a
        ld a,(ix+5)
        ld iyl,a
        inc hl
        inc hl
        inc hl
.l:     ld a,(de)
        rlca
        rlca
        rlca
        rlca
        and $f0
        jp m,.neg
        add a,iyl
        ld (hl),a
        ld a,c
        jr nc,.w
.x:     xor 1
.w:     dec hl
        dec hl
        ld (hl),a
        inc hl
        ld a,(de)
        inc de
        and $f0
        add a,iyh
        ld (hl),a
        dec hl
        dec hl
        ld a,(de)
        inc de
        ld (hl),a
        ld a,l
        add a,7
        ld l,a
        jr nc,.nc
        inc h
.nc:    djnz .l
        dec hl
        dec hl
        dec hl
        push hl
        pop iy
        ret
.neg:   add a,iyl
        ld (hl),a
        ld a,c
        jr nc,.x
        jr .w


; --- cola de tareas: a los puntos (tarea 5) se les anota el jugador en el bit 7
@sec ENQ
        ld a,d
        cp 5
        jr nz,.g
        ld a,(OWN)
        inc a
        jr nz,.o
        ld a,(e019)
        inc a
.o:     dec a
        and 1
        rrca
        or e
        ld e,a
.g:     ld hl,($ed80)
        ld a,(hl)
        inc a
        ret nz                  ; cola llena: se pierde la tarea, pero no se desfasa la cola
        jp $003b

; --- si las tareas del bucle principal se acumulan, le cede un fotograma entero
@sec TICK
        ld a,(TWOP)
        and a
        jr z,.go
        ld a,($e001)
        cp 4
        jr nz,.go
        ld hl,$ed82
        ld a,($ed80)
        sub (hl)
        and $3f
        cp 6
        ret nc
.go:    jp $02fa

; --- a dos se carga un tramo de fondo mas por adelantado
@sec HBG
        call $9f8b
        ld a,(TWOP)
        and a
        ret z
        jp $9f8b
e019    equ $e019

; --- tarea 5: sumar puntos al jugador que toca
@sec HSCO
        ld hl,$ed84
        ld a,(hl)
        res 7,(hl)
        rlca
        ld hl,e019
        xor (hl)
        rrca
        jp nc,$851c
        di
        call SSWAP
        call $851c
        call SSWAP
        ei
        ret

; intercambia vidas y vida extra, y el numero de jugador
@sec SSWAP
        ld hl,TS
        ld de,S2
        call SWL
        ld hl,e019
        ld a,(hl)
        xor 1
        ld (hl),a
        ret
TS:     dw $eda0,$eda5,$eda6,0

; intercambia variables sueltas: HL=lista de direcciones, DE=almacen
@sec SWL
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        inc b
        dec b
        ret z
        ld a,(bc)
        ex af,af'
        ld a,(de)
        ld (bc),a
        ex af,af'
        ld (de),a
        inc de
        jr SWL

; intercambia B bytes entre HL y DE
@sec SWB
        ld c,(hl)
        ld a,(de)
        ld (hl),a
        ld a,c
        ld (de),a
        inc l
        inc e
        djnz SWB
        ret

; intercambio ligero: posicion, estado, granadas y disparo
@sec LSWAP
        call LSW0
TOG:    ld hl,e019
        ld a,(hl)
        xor 1
        ld (hl),a
SETP:   ld a,(e019)
        rrca
        jr c,.b
        ld hl,$ff38
        ld (SPRB),hl
        ld l,$44
        ld (GRNS),hl
        ld hl,$e140
        ld (GRNP),hl
        ld hl,$e200
        ld (BULB),hl
        ret
.b:     ld hl,SPBUF
        ld (SPRB),hl
        ld l,lo(SPBUF)+12
        ld (GRNS),hl
        ld hl,SHG
        ld (GRNP),hl
        ld l,lo(BUL2)
        ld (BULB),hl
        ret
@sec LSW0
        ld hl,($e100)
        ld de,(SH)
        ld ($e100),de
        ld (SH),hl
        ld hl,($e102)
        ld de,(SH+2)
        ld ($e102),de
        ld (SH+2),hl
        ld hl,($e104)
        ld de,(SH+4)
        ld ($e104),de
        ld (SH+4),hl
        ld hl,$e116             ; gesto de lanzar granada
        ld a,(SH+22)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (SH+22),a
LSW1:   ld de,S1
        ld hl,$eda8
        ld a,(de)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        inc e
        ld hl,$e089
        ld a,(de)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        inc e
        ld l,$7c
        ld a,(de)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        ret

; relevo: la sombra pasa a ser el principal, de forma permanente
@sec FSWAP
        ld hl,$e100
        ld de,SH
        ld b,32
        call SWB
        call LSW1
        ld hl,TS
        ld de,S2
        call SWL
        ld hl,(MINV)            ; MINV,SINV
        ld a,h
        ld h,l
        ld l,a
        ld (MINV),hl
        jp TOG

; --- inicio de partida
@sec INITG
        ld a,($e01a)
        ld (TWOP),a
        ld (SHON),a
        xor a
        ld ($e01a),a
        ld (DONE2),a
        ld (SWF),a
        ld (NBOR),a
        ld (BOOM),a
        ld (NOFF),a
        dec a
        ld (OWN),a
        ld hl,($edc5)
        ld (BON0),hl
        call SETP
        call INISH
        jp $9819

; variables de un jugador que empieza: vidas, granadas, vida extra
@sec INISH
        ld a,($e024)
        ld (S2),a
        ld hl,(BON0)
        ld (S2+1),hl
        ld hl,6
        ld (S1),hl
        ld l,h
        ld (S1+1),hl
        ret

; "PLAYER n" solo en partidas de uno
@sec PLN
        ld a,(TWOP)
        and a
        ret nz
PLN2:   ld a,(e019)
        and 1
        add a,$0b
        ld e,a
        rst $38
        ret

; en la entrada de nombre a dos, decir de quien es
@sec HWHO
        ld a,(TWOP)
        and a
        ret z
        ld d,0
        jp PLN2

; --- records: primero el que queda, luego el otro
@sec HREC
        ld a,(TWOP)
        and a
        ret z
        ld hl,DONE2
        ld a,(hl)
        and a
        jr nz,.fin
        inc (hl)
        ld hl,e019
        ld a,(hl)
        xor 1
        ld (hl),a
        ld a,1
        ld ($e047),a
        ld a,8
        ld ($e001),a
        pop hl
        ret
.fin:   xor a
        ld (TWOP),a
        ld (e019),a
        ret

; --- helicoptero de entrada
@sec HELI
        call REST
        call $aa03
        ld a,(TWOP)
        and a
        ret z
        call SOLD
        ret nz
        jp PLACE

; el mismo salto tras el fuerte final
@sec HELF
        call $a8a8
        ld a,(TWOP)
        and a
        ret z
; salto a dos: Z si no hay nadie saltando
SOLD:   xor a
        ld ($fe06),a
        ld ($fe0a),a
        ld ($fe0e),a
        ld a,($e420)            ; soldado saltando del helicoptero
        and a
        ret z
        ld a,(e019)
        rrca
        ld bc,$0030             ; B = color del que salta por la derecha, C = el otro
        jr nc,.c
        ld b,c
        ld c,0
.c:     ld hl,$fe3d
        ld de,4
        call .t
        call .t
        call .t
        ld a,(SHON)
        and a
        call nz,HESP
        or 1
        ret
.t:     ld a,(hl)
        or b
        ld (hl),a
        add hl,de
        ret

; el companiero salta a la vez por el otro lado: copia en espejo, sprites FE04-FE0F. C = color
@sec HESP
        ld a,($e434)
        cp 3
        ld b,0
        jr nz,.a
        ld a,$a2                ; al caminar se acerca menos, para quedar al lado y no encima
        ld hl,$e423
        sub (hl)
        ld b,a
        add a,a
        add a,b
        rrca
        rrca
        rrca
        and $1f
        ld b,a
.a:     ld a,$ee
        sub b
        ld b,a                  ; B = eje: X' = B - X
        ld hl,$fe3c
        ld de,$fe04
.l:     ld a,(hl)
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        and $cf
        or c
        xor 8                   ; volteado
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        and a
        jr z,.z
        ld a,b
        sub (hl)
.z:     ld (de),a
        inc l
        inc e
        ld a,(hl)
        ld (de),a
        inc l
        inc e
        ld a,e
        cp $10
        jr nz,.l
        ret

; --- presentacion: el jugador verde junto al azul
@sec HATR
        call $04f8
        ld hl,$ff38
        ld de,$ff40
        ld b,2
.l:     ld a,(hl)
        ld (de),a
        inc l
        inc e
        ld a,PALP2
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        sub $14
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        ld (de),a
        inc l
        inc e
        djnz .l
        ld a,($e047)            ; ultimo fotograma: el juego solo borra los suyos
        dec a
        ret nz
        ld ($ff46),a
        ret

; --- crear jugadores al empezar vida o zona
@sec HCRE
        call OBB
        call $890c
        call REST
        xor a
        ld (MINV),a
        ld (SWF),a
        ld a,(TWOP)
        and a
        ret z
        ld hl,SHG
        ld b,$e0
        xor a
.l:     ld (hl),a
        inc l
        djnz .l
        ld hl,SPBUF
        ld b,40
.m:     ld (hl),a
        inc l
        djnz .m
        ld (SH),a
        ld ($fe06),a            ; por si la escena acaba con el salto a medias
        ld ($fe0a),a
        ld ($fe0e),a
        ld hl,0
        ld (V1),hl
        ld (V2),hl
        ld a,(SHON)
        and a
        ret z
        call RESH
        xor a
        ld (SINV),a
        ret

; reaparece la sombra junto al principal
@sec RESH
        ld ix,SH
        call OSPR
        ld hl,$e100
        call RESP
        ld a,INVT
        ld (SINV),a
        ret

; lo mismo, el principal junto a la sombra
@sec REMA
        ld ix,$e100
        ld iy,(SPRB)
        ld hl,SH
        call RESP
        ld a,INVT
        ld (MINV),a
        ret

; IY = sprites de la sombra
@sec OSPR
        ld iy,SPBUF
        ld a,(e019)
        rrca
        ret nc
        ld iy,$ff38
        ret

; IX=objeto que reaparece, HL=companiero, IY=sprites
@sec RESP
        push hl
        push ix
        pop de
        ld hl,$892b
        ld bc,14
        ldir
        xor a
        ld b,18
.z:     ld (de),a
        inc e
        djnz .z
        pop hl
        ld a,l
        add a,26
        ld l,a
        ld a,(hl)
        and a
        jr z,.nx
        ld (ix+26),1            ; el companiero ya esta saliendo de la zona
        ld (ix+28),$c0
.nx:    ld a,l
        sub 23
        ld l,a
        ld d,(hl)
        inc l
        inc l
        ld e,(hl)
        ld (ix+5),e
        ld (ix+9),e
        ld a,d
        sub $13
        call TRY
        jr z,.ok
        ld a,d
        add a,$13
        call TRY
        jr z,.ok
        ld (ix+3),d
        ld (ix+7),d
.ok:    jp $8cb1

; Z si la X de A esta libre
@sec TRY
        ld (ix+3),a
        ld (ix+7),a
        sub $18
        cp $c0
        jr nc,.no
        push de
        call $970a
        pop de
        ret
.no:    or 1
        ret

; --- desplazamiento: manda el que mas empuja; no avanza si dejaria atras al otro
@sec HSCR
        call REST
        ld a,(SHON)
        and a
        jr z,.uno
        ld a,($e09f)
        and a
        jr z,.dos
.uno:   call $9f09
        jp OBB
.dos:
        ld hl,(V1)
        ld de,(V2)
        and a
        sbc hl,de
        jr c,.a
        add hl,de
        ex de,hl
.a:     ld a,d                  ; DE = avance pedido
        or e
        jr z,.s
        ld hl,$e100
        ld bc,(V1)
        call LAG
        ld hl,SH
        ld bc,(V2)
        call LAG
        ld a,d
        or e
        jr nz,.av
        ld hl,STK               ; bloqueado
        inc (hl)
        ld a,(hl)
        cp 90
        ld de,0
        jr c,.s
        ld (hl),d
        push de
        ld a,($e105)
        ld hl,SH+5
        cp (hl)
        jr c,.pr
        call RESH               ; el rezagado se reune con el companiero
        jr .re
.pr:    call REMA
.re:    pop de
        jr .s
.av:    xor a
        ld (STK),a
.s:     ld ($e057),de
        ld a,d
        or e
        jr nz,.mv
        ld a,($e002)            ; sin avance y sin obstaculos rompiendose: basta 1 de cada 4
        and 3
        jr z,.mv
        ld a,(OBD)
        and a
        jr nz,.mv
        ld ($e062),a
        ret
.mv:    call $9f09
        call OBB
        ld hl,($e057)
        ld a,h
        or l
        ret z
        ld ix,$e100
        ld iy,(SPRB)
        ld hl,(V1)
        call SHIFT
        ld ix,SH
        call OSPR
        ld hl,(V2)
; el jugador se queda quieto en el mundo: suma su avance y resta lo desplazado
SHIFT:  ld a,(ix+0)
        and a
        ret z
        ld b,(ix+5)
        ld d,b
        ld e,(ix+6)
        add hl,de
        ld a,($e062)
        ld c,a
        ld a,h
        sub c
        cp 3
        ret c
        ld (ix+5),a
        ld (ix+6),l
        sub b
        ret z
        ld c,a
        ld a,(iy+3)
        add a,c
        ld (iy+3),a
        ld a,(iy+7)
        add a,c
        ld (iy+7),a
        ld a,(iy+11)
        add a,c
        ld (iy+11),a
        ret

; HL=objeto, BC=su avance, DE=avance pedido: si esta vivo, abajo y se quedaria atras, DE=0
@sec LAG
        ld a,(hl)
        inc a
        ret nz
        ld a,l
        add a,5
        ld l,a
        ld a,(hl)
        cp $0c
        ret nc
        ld h,b
        ld l,c
        and a
        sbc hl,de
        ret nc
        ld de,0
        ret

; --- los dos jugadores
@sec HPL
        ld a,(SHON)
        and a
        jr nz,.two
        call $8939
        jp JOIN
.two:   ld hl,0
        ld ($e057),hl
        call $8939
        ld hl,($e057)
        ld (V1),hl
        ld hl,0
        ld ($e057),hl
        ld (V2),hl
        ld a,($e0a1)
        ld (A1SV),a
        ld a,(SH)
        and a
        jp z,SHDED
        call TOG
        ld ix,SH
        ld iy,(SPRB)
        ld a,(ix+26)
        and a
        jr nz,.walk
        ld a,($e11a)            ; el principal ya sale de la zona: salen los dos
        and a
        jr z,.no
        ld a,(ix+0)
        inc a
        jr nz,.no
        inc (ix+26)
        jr .walk
.no:    call $8941
        jr .aft
.walk:  ld (ix+22),0
        xor a
        ld ($e0a1),a
        call $8751
        ld a,($eda9)
        and 3
        cp 3
        jr z,.r
        ld a,($e0a1)
        and a
        jr nz,.r
        ld (A1SV),a             ; aun no ha llegado: la zona espera
.r:     ld a,(A1SV)
        ld ($e0a1),a
.aft:   ld hl,($e057)
        ld (V2),hl
        ld hl,(V1)
        ld ($e057),hl
        call LSW0               ; la sombra ocupa e100-e105
        call $931d              ; disparo
        ld a,($e09c)
        ld (C9SV),a
        xor a
        ld (BOOM),a
        call $9103              ; granada
        ld a,(BOOM)
        and a
        jr nz,.b
        ld a,(C9SV)
        ld ($e09c),a
.b:     ld a,($e002)
        rrca
        jp nc,LSWAP
        ld a,1                  ; objetos y enemigos miran a la sombra este fotograma
        ld (SWF),a
        ret

@sec HAFT
        ld hl,SWF
        ld a,(hl)
        and a
        ld (hl),0
        call nz,LSWAP
        jp $931d

; la sombra ha muerto del todo
@sec SHDED
        ld a,($e100)
        inc a
        ret nz                  ; el otro tambien cae: lo resuelve HMD
        ld hl,S2
        dec (hl)
        jr z,OUT
        call RESH
HUDQ:   ld d,$0a
        rst $38
        ld d,$0b
        rst $38
        ret
OUT:    xor a
        ld (SHON),a
        ld a,(e019)             ; limpia granada y sprites del que se va
        rrca
        jr c,.p1
        xor a
        ld (SHG),a
        ld (SPBUF+14),a
        jr HUDQ
.p1:    xor a
        ld ($e140),a
        ld ($ff46),a
        jr HUDQ

; el principal ha muerto del todo (sustituye a eda0--)
@sec HMD
        ld a,(SHON)
        and a
        jr nz,.two
.one:   ld hl,$eda0
        dec (hl)
        jp z,$089c
        jp $0872
.two:   ld a,(SH)
        and a
        jr z,.both
        inc a
        ret nz                  ; el otro esta cayendo: esperar
        ld hl,$eda0
        dec (hl)
        jr z,.out
        call REMA
        jp HUDQ
.out:   call FSWAP
        jp OUT
.both:  ld hl,S2
        dec (hl)
        jr nz,.b1
        xor a
        ld (SHON),a
.b1:    ld a,($eda0)
        dec a
        jr nz,.one
        ld a,(SHON)
        and a
        jr z,.one
        call FSWAP
        xor a
        ld (SHON),a
        ld hl,$eda0
        inc (hl)
        jr .one

; --- entrar a mitad de partida con START y un credito
@sec JOIN
        ld a,($e003)
        and 3
        ret z
        ld b,a
        ld a,($e11a)
        and a
        ret nz
        ld a,($e100)
        inc a
        ret nz
        ld a,(e019)
        rrca
        ld a,2
        jr nc,.a
        ld a,1
.a:     and b
        ret z
        ld a,($e030)
        and a
        ret z
        sub 1
        daa
        ld ($e030),a
        call INISH
        ld hl,$ee91
        ld de,2                 ; rotulo 2UP
        ld a,(e019)
        rrca
        jr c,.b
        ld l,$94
        jr .c
.b:     dec e
.c:     xor a
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        ld (V1),a
        ld (V1+1),a
        ld (MINV),a
        inc a
        ld hl,TWOP
        ld b,(hl)
        ld (hl),a
        ld (SHON),a
        rst $38
        ld d,6
        dec b
        jr z,.ya
        rst $38
.ya:
        call RESH
        call $86a7
        ld d,$0d
        rst $38
        ret

; --- fin de fotograma
@sec HEND
        ld hl,$e100
        ld a,(TWOP)
        and a
        ld a,($e002)
        jr nz,.dos
        rrca
        jr nc,.par
        call CHKE               ; a uno, como el original: impares choques, pares tarea 12
        jp CHKB
.par:   ld d,$0c
        rst $38
        ret
.dos:   rrca
        push af
        call c,CHKE             ; a dos, repartido: cada jugador una cosa por fotograma
        pop af
        push af
        call nc,CHKB
        ld hl,SH
        pop af
        push af
        call nc,CHKE
        pop af
        push af
        call c,CHKB
        pop af
        jr c,.imp
        ld d,$0c
        rst $38
.imp:
        ld ix,BUL2
        ld h,6
        ld de,$20
        ld iy,SPBUF+16
        ld bc,4
        call $8eaa
        ld hl,$e100
        ld de,MINV
        ld iy,(SPRB)
        call INVF
        call OSPR
        ld hl,SH
        ld de,SINV
        call INVF
        jp PLACE

; inmunidad y parpadeo
@sec INVF
        ld a,(de)
        and a
        ret z
        dec a
        ld (de),a
        and 4
        jr z,.v
        ld a,$c0                ; banco 3: no se dibuja
.v:     ld c,a
        ld b,3
        ld de,4
.l:     ld a,(iy+1)
        and $3f
        or c
        ld (iy+1),a
        add iy,de
        djnz .l
        ld a,(hl)
        cp $3f
        ret nz
        ld (hl),$ff
        ret

; copia los sprites de P2 a huecos libres de la tabla
@sec PLACE
        ld hl,SPBUF+1           ; uniforme verde
        ld a,(hl)
        or PALP2
        ld (hl),a
        ld l,lo(SPBUF)+5
        ld a,(hl)
        or PALP2
        ld (hl),a
        ld l,lo(SPBUF)+9
        ld a,(hl)
        or PALP2
        ld (hl),a
        ld (SPSV),sp
        ld sp,BOR+20
        ld l,lo(SPBUF)+2
        ld de,$ff7e
        ld bc,$0aff
.l:     ld a,(hl)
        and a
        jr z,.n
.f:     ld a,(de)
        and a
        jr z,.g
        ld a,e
        sub 4
        ld e,a
        jr nc,.f
        dec d
        ld a,d
        cp $fd
        jr nz,.f
        jr .fin
.g:     dec l
        dec l
        dec e
        dec e
        ldi
        ldi
        push de
        ldi
        ldi
        inc l
        inc l
        dec e                   ; el siguiente hueco, 4 menos
        dec e
        ld a,e
        sub 4
        ld e,a
        jr nc,.m
        dec d
.m:     djnz .l
        jr .fin
.n:     ld a,l
        add a,4
        ld l,a
        djnz .l
.fin:   ld (BSP),sp
        ld sp,(SPSV)
        ld a,(BSP)
        ld b,a
        ld a,lo(BOR)+20
        sub b
        rrca
        ld (NBOR),a
        ret

; devuelve los sprites prestados
@sec REST
        ld hl,NBOR
        ld a,(hl)
        and a
        ret z
        ld b,a
        xor a
        ld (hl),a
        ld (SPSV),sp
        ld sp,(BSP)
.l:     pop de
        ld (de),a
        djnz .l
        ld sp,(SPSV)
        ret

; --- escena final: los dos corren al helicoptero
@sec HFIN
        call REST
        ld a,($e100)
        and a
        push af
        call nz,$88a6
        pop af
        ld a,(SHON)
        jr z,.gone
        and a
        ret z
        ld ix,SH
        call OSPR
        call $88ae
        jp PLACE
.gone:  and a
        ret z
        xor a
        ld (SH),a
        ld (SPBUF+2),a
        ld (SPBUF+6),a
        ld (SPBUF+10),a
        ld ($ff3a),a
        ld ($ff3e),a
        ld ($ff42),a
        ret

; --- sonido de muerte: si el otro sigue en pie, la musica sigue
@sec DSND
        ld a,(SHON)
        and a
        jr z,.o
        ld a,(SH)
        ld b,a
        push ix
        pop hl
        ld a,h
        cp hi(SH)
        ld a,b
        jr nz,.c
        ld a,($e100)
.c:     inc a
        jp z,$8698
.o:     call $86bb
        call $863d
        call $867f
        jp $8706

; --- explosion: comprueba tambien a la sombra (HL = X,Y)
@sec HBL
        ld a,(SHON)
        and a
        jr z,.m
        ld a,(NOFF)
        and a
        jr nz,.m
        ld a,(SH)
        inc a
        jr nz,.m
        ld a,(SH+3)
        sub h
        add a,$10
        cp $21
        jr nc,.m
        ld a,(SH+5)
        sub l
        add a,$10
        cp $21
        jr nc,.m
        ld a,$3f
        ld (SH),a
.m:     ld a,($e100)
        inc a
        ret

@sec GBOOM
        ld a,1
        ld (NOFF),a
        ld (BOOM),a
        call $920d
        xor a
        ld (NOFF),a
        ld a,(e019)
        ld (GOWN),a
        ret

; --- autor de cada baja
@sec MKG
        ld (ix+0),$3f
        inc (iy+0)
        ld a,(e019)
        ld (ix+29),a
        ret
@sec MKO
        ld (ix+0),$3f
        inc (iy+0)
        ld a,(e019)
        ld (ix+15),a
        push bc
        push de
        push hl
        call OBB
        pop hl
        pop de
        pop bc
        ret
; balas contra enemigos (sustituye a AF28). Lista de enemigos vivos: Y, X+7, dir.
@sec HBUL
        ld hl,$e600
        ld de,ENL
        ld bc,$0800
.v:     ld a,(hl)
        inc a
        jr nz,.vn
        inc c
        push hl
        set 0,l
        set 2,l
        ld a,(hl)
        ld (de),a
        inc e
        dec l
        dec l
        ld a,(hl)
        add a,7
        ld (de),a
        inc e
        pop hl
        ld a,l
        ld (de),a
        inc e
.vn:    ld a,l
        add a,$20
        ld l,a
        djnz .v
        ld a,c
        and a
        ret z
        ld (ENN),a
        ld ix,$e200
        call .c
        ld a,(TWOP)
        and a
        ret z
        ld ix,BUL2
.c:     ld c,6
.b:     ld a,(ix+0)
        inc a
        jr nz,.nb
        ld d,(ix+3)
        ld a,(ix+5)
        add a,4
        ld e,a
        ld hl,ENN
        ld b,(hl)
        inc l
.e:     ld a,e
        sub (hl)
        inc l
        cp $15
        jr c,.y
        inc l
.n:     inc l
        djnz .e
.nb:    ld de,$20
        add ix,de
        dec c
        jr nz,.b
        ret
.y:     ld a,(hl)
        inc l
        sub d
        cp $0f
        jr nc,.n
        push hl
        ld l,(hl)
        ld h,$e6
        ld a,(hl)
        inc a
        jr z,.hit               ; pudo morir en una interrupcion
        pop hl
        jr .n
.hit:   pop de
        ld (ix+0),1
        ld (hl),$3f
        ld a,l
        or $1d
        ld l,a
        ld a,ixh                ; E2 = P1, EA = P2
        rrca
        rrca
        rrca
        and 1
        ld (hl),a
        jr .nb
@sec HOBST
        ld a,(ix+15)
        ld (OWN),a
        ld de,$0502
        rst $38
RSOWN:  ld a,$ff
        ld (OWN),a
        ret
@sec HED
        ld a,(ix+0)
        cp $3f
        jp nz,$1786
        ld a,(ix+29)
        ld (OWN),a
        call $1786
        jp RSOWN
@sec HOD
        ld a,(ix+29)
        ld (OWN),a
        call $2ad3
        jp RSOWN
@sec HOA
        call $2a6f
        ld a,(ix+0)
        cp $3f
        ret nz
        ld a,($e09c)
        and a
        ld a,(GOWN)
        jr nz,.s
        ld a,(e019)
.s:     ld (ix+29),a
        ret

; --- a quien apunta cada enemigo: al vivo mas cercano. HL = &X
@sec TGT
        ld hl,$e103
        ld a,(SHON)
        and a
        ret z
        ld a,(SH)
        inc a
        ret nz
        ld a,($e100)
        inc a
        jr nz,.s
        call DST
        ld d,a
        ld hl,SH+3
        call DST
        cp d
        ret c
        ld hl,$e103
        ret
.s:     ld hl,SH+3
        ret
DST:    ld a,(hl)
        sub (ix+3)
        jr nc,.a
        neg
.a:     ld b,a
        inc l
        inc l
        ld a,(hl)
        dec l
        dec l
        sub (ix+5)
        jr nc,.b
        neg
.b:     add a,b
        ret nc
        ld a,$ff
        ret

; --- marcador inferior a dos: P1 a la izquierda, P2 a la derecha (sin medallas)
@sec HMED
        call $811d
        ld a,(TWOP)
        and a
        ret z
        pop hl
        call $9cb3              ; los dos marcadores
        call $9cc8
        jp HL2
@sec HLIV
        ld a,(TWOP)
        and a
        jr nz,HL2
        ld a,($eda0)
        jp $8186
HL2:    xor a
        call .p
        ld a,1
.p:     ld c,a                  ; C = jugador
        ld de,$20
        rrca
        ld hl,$d041
        jr nc,.a
        ld hl,$d281
.a:     push hl
        ld b,10
        call $8163
        pop hl
        push hl
        dec l
        ld b,10
        bit 0,c
        jr z,.b
        ld l,$c0
        ld b,8
.b:     call $8163
        call GETK
        pop de                  ; DE = principio de su zona
        jr nz,.on
        ex de,hl
        ld de,$83a2             ; "GAME OVER"
        ld c,0
        jp $9c74
.on:    ld a,(hl)
        dec a
        ret z
        bit 0,c
        jr nz,.p2
        cp 6
        jr c,.i
        ld a,5
.i:     ld b,a
        ex de,hl
        ld de,$a40d
        jr .d
.p2:    cp 5
        jr c,.j
        ld a,4
.j:     ld b,a
        ld hl,$d3c1
        ld de,$ffc0
.k:     add hl,de
        djnz .k
        ld b,a
        ld de,$a400+COLP2
.d:     push bc
        push de
        ld bc,$0202
        call $8621
        pop de
        pop bc
        djnz .d
        ret
COLP2   equ $0a

; jugador C: NZ si esta en juego; HL = sus vidas; B = sus granadas
@sec GETK
        ld a,(e019)
        xor c
        rrca
        ld hl,S2
        ld a,(SGREN)
        ld b,a
        ld a,(SHON)
        jr c,.s
        ld hl,$eda0
        ld a,($eda8)
        ld b,a
        ld a,1
.s:     and a
        ret

@sec HGRE
        ld a,(TWOP)
        and a
        jr nz,.two
        call $8153
        jp $8133
.two:   xor a
        call .p
        ld a,1
.p:     ld c,a
        rrca
        ld hl,$d181
        jr nc,.a
        ld hl,$d221
.a:     push hl
        ld de,$20
        ld b,2
        call $8163
        pop hl
        push hl
        dec l
        ld b,5
        call $8163
        call GETK
        ld a,b
        pop hl
        ret z
        push af
        ld de,$a20c
        ld bc,$0202
        call $8621
        dec l
        ld (hl),$3a
        set 2,h
        ld (hl),c
        res 2,h
        ld de,$20
        add hl,de
        pop af
        jp $8169
