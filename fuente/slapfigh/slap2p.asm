; Slap Fight (slapfigh, A77) - 2 jugadores simultaneos.
; Contexto simetrico: el jugador "cargado" vive en las variables originales y el otro en ALT*.
; Un cambio de contexto por fotograma. La interrupcion mira los choques de los dos.
; --- originales
PL      equ $233A       ; tarea del jugador (sin la suma de control)
FILL    equ $08A8       ; rellena B filas de C columnas en HL con A
TXT     equ $097D       ; texto A
SND     equ $0B24       ; sonido A
HIDE    equ $074C       ; esconde A sprites desde L
; --- memoria (libre comprobada con el mapa de accesos)
ALTS    equ $CA00       ; disparos 0-15 del otro (C223-C322)
ALTP    equ $CC00       ; nave y alas del otro (C1BF-C222)
ALTT    equ $CC64       ; disparos 16-19 del otro (C323-C362)
AUT     equ $CF7A       ; quien golpeo a cada enemigo (16) y cada estrella (6)
DUAL    equ $CFE8       ; 1 = los dos en juego
M2      equ $CFE9       ; 1 = partida con segundo jugador
CUR     equ $CFEA       ; jugador cargado (0/1)
PLR     equ $CFEB       ; jugador de puntos, cursor y arma (cambia con el cambio ligero)
PST     equ $CFEC       ; en juego: P1, P2
ACT     equ $CFEE       ; 1 = acaba de caer, 2 = han caido los dos
SIGN    equ $CFEF       ; 1 = el otro tiene un record por firmar
SC2     equ $CFF0       ; C002-C004 del otro
SA8     equ $CFF3       ; C1A8 del otro
SAC     equ $CFF4       ; C1AC del otro
PSEL    equ $CFF5       ; choques: 0 = cargado, 1 = el otro
NVAR    equ $18
COL2    equ $14         ; de paleta 1 a paleta 11

;================ ganchos ================
@patch 0017 | ld bc,0e000h
        call GB
@patch 0673 | ld bc,0e000h
        call GB
@patch 06E8 | ld bc,0e000h
        call GB
@patch 074C | ld bc,0e000h
        call GB
@patch 0766 | ld bc,0e000h
        call GB
@patch 06BC | ld de,0e000h
        call GD
@patch 079A | ld de,0e000h
        call GD
@patch 00A2 | call 068aah
        call IRQC
@patch 00B8 | ld a,(0c1c4h) / ld h,a / ld a,(0c1c1h) / ld l,a
        call NEAR
@patch 0829 | ld de,(0c167h)
        call DROW
@patch 0868 | ld a,(0c809h) / rrca
        call CAB
@patch 0DBF | jp nz,01ac5h
@patch 0DC7 | jp nz,01bbch
@patch 0E4A | call 00918h
        call SGN
@patch 121E | call 019dch
        call STRT
@patch 1509 | ld a,(0c17fh)
        call BLK
@patch 1540 | call 0205eh
@patch 15DC | call 015aeh
@patch 1D5A | call 01a92h
@patch 1D6A | call 0340fh
        call BALS
@patch 1F90 | call 00815h
        call ROWS
@patch 20F6 | call nz,02109h
        call nz,STH
@patch 21A9 | ld bc,(0c167h)
        call BROW
@patch 21DD | ld bc,(0c167h)
        call BROW
@patch 2202 | ld hl,(0c167h)
        call HROW
@patch 2333 | call 01ccfh / or a / call 0c7b3h
        jp W2
@patch 30D0 | cp 0a0h / jp c,03191h
        jp DIE
@patch 3147 | call 00b5bh / ld a,013h / call 00b24h / ld hl,0c1a8h / set 7,(hl)
        call DSND
@patch 37E6 | ld a,(05651h) / sub 0d3h / jp nz,01d5ah
        jp EH
@patch 4DB9 | ld a,(0c181h)
        xor a           ; el original trataba distinto el turno de P2
@patch 171E | ld a,01eh / call 0097dh
        call SGT
@patch 064A | ld hl,0c192h
        call PTS
@patch 3022 | set 6,(iy+6)
        call HMIS
; choques: 68AA-6916 con punteros
@patch 68B1 | ld a,(0c1c5h) / and 0c0h / cp 080h / ret nz / ld ix,0c1bfh
        ld ix,(PS)
        ld a,(ix+6)
        and $C0
        cp $80
        ret nz
@patch 68CD | ld a,(0c1a8h)
        call GA8
@patch 68D5 | ld ix,0c1f3h
        ld ix,(PW)
@patch 68F8 | ld a,(0c1a8h)
        call GA8
@patch 68FE | ld ix,0c1f3h
        ld ix,(PW)
@patch 69F7 | set 6,(ix+6)
        jp HIT

;================ residente en RAM (camino caliente) ================
@res PS                 ; punteros con valor inicial
        dw $C1BF
@res PW
        dw $C1F3
@res SPB                ; base de sprites (byte bajo siempre 0)
        dw $E000
@res GB
        ld bc,(SPB)
        ret
@res GD
        ld de,(SPB)
        ret

@res W2                 ; tarea del jugador
        ld ix,$C1BF
        ld a,(M2)
        or a
        jr nz,.d
        ld hl,$C002
        ld a,(hl)
        call PL
        jp JOINC
.d:     ld a,($C002)
        or a
        call z,ASTART
        call PASS
        call ACTS
        ld a,(DUAL)
        or a
        jp z,JOINC
        call SWAP
        call PASS
        call ACTS
        ld a,(DUAL)
        or a
        ret z
        ld a,($C1AA)    ; cada 64 fotogramas cambia el turno, para que ningun ritmo par vea siempre al mismo
        and $3F
        ret nz
        jp SWAP

@res PASS               ; una pasada del jugador cargado
        call SETB
        ld hl,$C002
        ld a,(DUAL)
        ld b,a
        ld a,(CUR)
        and b
        jr z,.n
        ld a,(hl)       ; P2 se salta el estado 1: es de la fase, no del jugador
        dec a
        jr nz,.n
        ld (hl),$41
        ld a,($C1A8)
        and $80
        or 8
        ld ($C1A8),a
.n:     ld ix,$C1BF
        ld hl,$C002
        call PL
        ld a,(DUAL)     ; recien creados: uno a cada lado
        ld b,a
        ld a,($C002)
        cp b            ; C002 = 1 y DUAL = 1
        jr nz,.r
        dec a
        jr nz,.r
        ld a,(CUR)
        rrca
        rrca
        rrca            ; 0 o 20h
        add a,$2C
        ld ($C1C4),a
.r:     ; sigue en FINP
@res FINP
        ld a,($C1C5)    ; parpadeo mientras es inmune
        cp $84
        jr nz,.c
        ld a,($C1AA)
        and 4
        jr z,.c
        ld l,$F0
        ld a,8
        call HIDE
.c:     ld a,(CUR)
        or a
        jr z,.e
        ld hl,$E5AA     ; color de P2: sprites EA-FB de su mitad
        ld de,4
        ld b,18
.l:     ld a,(hl)
        and $1E
        cp 2
        jr nz,.x
        ld a,(hl)
        xor COL2
        ld (hl),a
.x:     add hl,de
        djnz .l
.e:     ld a,$E0
        ld (SPB+1),a
        ret

@res SETB               ; base de sprites del cargado
        ld a,(CUR)
        add a,a
        add a,$E0
        ld (SPB+1),a
        ret

@res XB                 ; intercambia B bytes de HL y DE
.l:     ld a,(de)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        inc hl
        inc de
        djnz .l
        ret
@res XF                 ; intercambia BC bytes (multiplo de 4), rapido
.l:     ld a,(de)
        ldi
        dec hl
        ld (hl),a
        inc hl
        ld a,(de)
        ldi
        dec hl
        ld (hl),a
        inc hl
        ld a,(de)
        ldi
        dec hl
        ld (hl),a
        inc hl
        ld a,(de)
        ldi
        dec hl
        ld (hl),a
        inc hl
        jp pe,.l
        ret

@res LSW                ; cambio ligero: vidas, arma, puntos pendientes
        ld hl,$C189
        ld de,$C19B
        ld b,1
        call XB
        ld hl,$C18F
        ld de,$C1A1
        ld b,2
        call XB
        ld hl,$C192
        ld de,$C1A4
        ld b,2
        call XB
        ld hl,$C1AC
        ld de,SAC
        ld b,1
        call XB
        ld hl,$C1A8     ; los bits 6 y 7 son de la fase: se quedan
        ld a,(SA8)
        ld c,(hl)
        xor c
        and $3F
        xor c
        ld (hl),a
        ld a,c
        ld (SA8),a
        ld hl,PLR
        ld a,(hl)
        xor 1
        ld (hl),a
        ret

@res SWAP               ; cambio completo
        call LSW
        ld hl,CUR
        ld a,(hl)
        xor 1
        ld (hl),a
        ld hl,$C181
        ld a,(hl)
        xor $40
        ld (hl),a
        ld hl,$C182
        ld de,$C194
        ld b,7
        call XB
        ld hl,$C18A
        ld de,$C19C
        ld b,1
        call XB
        ld hl,$C002
        ld de,SC2
        ld b,3
        call XB
        ld hl,$C1BF
        ld de,ALTP
        ld bc,100
        call XF
        ld hl,$C223
        ld de,ALTS
.s:     ld bc,6         ; solo los disparos que esten vivos en alguno de los dos
        add hl,bc
        ld a,(hl)
        ex de,hl
        add hl,bc
        or (hl)
        jr z,.v
        ld c,$FA
        dec b           ; -6
        add hl,bc
        ex de,hl
        add hl,bc
        ld bc,16
        call XF
        jr .t
.v:     ld c,10
        add hl,bc
        ex de,hl
        add hl,bc
.t:     ld a,e
        or a
        jr nz,.s
        ld hl,$C323
        ld de,ALTT
        ld c,64
        jp XF

@res IRQC               ; choques, una vez por jugador
        ld a,(DUAL)
        or a
        jp z,$68AA
        call $68AA
        ld hl,PSEL
        inc (hl)
        ld a,($C1AA)
        rrca
        jr c,.o
        ld hl,ALTP
        ld (PS),hl
        ld l,$34
        ld (PW),hl
        call $68B1
        ld hl,$C1BF
        ld (PS),hl
        ld l,$F3
        ld (PW),hl
        jr .e
.o:     ld ix,ALTS
        ld c,16
        call $697A
        ld ix,ALTT
        ld c,4
        call $697A
.e:     xor a
        ld (PSEL),a
        ret
@res GA8
        ld a,(PSEL)
        or a
        ld a,($C1A8)
        ret z
        ld a,(SA8)
        ret
@res HIT                ; IX golpea a IY: apunta el autor
        set 6,(ix+6)
        set 6,(iy+6)
        exx
@res MARK               ; autor de lo que le pase a IY (o a IX, si es un objeto que toca un jugador). Conserva todo
        push af
        ld a,(DUAL)
        or a
        jr z,.f
        push hl
        push de
        push iy
        pop hl
        call AIDX
        jr c,.m
        push ix
        pop hl
        call AIDX
        jr nc,.x
.m:     ld a,(PSEL)
        ld d,a
        ld a,(CUR)
        xor d
        ld (hl),a
.x:     pop de
        pop hl
.f:     pop af
        ret
@res AIDX               ; HL = ficha de enemigo o estrella -> HL = su byte en AUT; acarreo = si
        ld de,-$C363
        add hl,de
        ret nc
        ld a,h
        or a
        jr nz,.n
        ld a,l
        cp $60
        jr nc,.n
        rrca
        rrca
        rrca
        rrca
        add a,16
        jr .f
.n:     ld de,-$60
        add hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        cp 16
        ret nc
.f:     add a,lo(AUT)
        ld l,a
        ld h,hi(AUT)
        scf
        ret
@res EH                 ; enemigo: si lo golpeo el otro, actua con el arma y los puntos del otro
        ld l,(ix+30)
        ld h,(ix+31)
        bit 6,(ix+6)
        jr z,.n
        call OTRO
        jr z,.n
        call LSW
        ld hl,.v
        push hl
        ld l,(ix+30)
        ld h,(ix+31)
.n:     jp (hl)
.v:     jp LSW
@res OTRO               ; NZ si el autor del golpe a IX es el no cargado (conserva HL)
        ld a,(DUAL)
        or a
        ret z
        push hl
        push ix
        pop hl
        call AIDX
        ld d,(hl)
        pop hl
        ld a,(CUR)
        jr nc,.z
        xor d
        ret
.z:     xor a
        ret

;================ ROM fija ================
@sec STH                ; estrella: la cobra quien la toca
        bit 6,(ix+6)
        jp z,$2109
        call OTRO
        jp z,$2109
        call LSW
        call $2109
        jp LSW

@sec NEAR               ; HL = posicion del jugador mas cercano a IX
        ld a,($C1C4)
        ld h,a
        ld a,($C1C1)
        ld l,a
        ld a,(DUAL)
        or a
        ret z
        ld de,(ALTP+4)
        ld a,(ALTP+2)
        ld e,a
        call .d
        ld c,a
        ex de,hl
        call .d
        cp c
        ret c
        ex de,hl
        ret
.d:     ld a,l
        sub (ix+2)
        jr nc,.p
        neg
.p:     srl a
        ld b,a
        ld a,h
        sub (ix+5)
        jr nc,.q
        neg
.q:     srl a
        add a,b
        ret

@sec BALS               ; balas enemigas: a dos, por encima de las naves
        ld a,(M2)
        or a
        jp z,$340F
        ld a,$E3
        ld (SPB+1),a
        call $340F
        ld a,$E0
        ld (SPB+1),a
        ret

@sec DROW               ; fila de P2: una columna mas arriba
        ld de,($C167)
        ld a,(PLR)
        add a,e
        ld e,a
        ret
@sec BROW
        ld bc,($C167)
        ld a,(PLR)
        add a,c
        ld c,a
        ret
@sec HROW
        ld hl,($C167)
        ld a,(PLR)
        add a,l
        ld l,a
        ret

@sec CAB                ; mandos: a dos, cada uno el suyo
        ld a,(M2)
        or a
        jr nz,.m
        ld a,($C809)
        rrca
        ret
.m:     pop hl
        ld a,e
        ld (bc),a
        inc bc
        xor a
        ld (bc),a
        ret

@sec DSND               ; al caer uno solo, ni se corta la musica ni callan los enemigos
        ld a,(DUAL)
        or a
        jr z,.o
        ld a,(ALTP+6)
        and $21
        ld a,$10
        jp z,SND
.o:     call $0B5B
        ld a,$13
        call SND
        ld hl,$C1A8
        set 7,(hl)
        ret

@sec DIE                ; A = (HL) = tiempo desde la explosion
        ld b,a
        ld a,(DUAL)
        or a
        ld a,b
        jr nz,.d
        cp $A0
        jp c,$3191
        jp $30D5
.d:     cp $60
        jp c,$3191
        ld (hl),$60     ; espera aqui
        ld a,(ALTP+6)
        and $21
        ld a,1
        jr z,.s
        ld a,(ALTP+7)
        cp $60
        jp c,$3191
        ld a,2
.s:     ld (ACT),a
        jp $3191

@sec ACTS
        ld hl,ACT
        ld a,(hl)
        or a
        ret z
        ld (hl),0
        dec a
        ld a,($C189)
        jr nz,.b
        or a
        jp nz,SPAWN
        jp OUT
.b:     ld hl,$C19B     ; han caido los dos
        or a
        jr nz,.l
        or (hl)
        jr z,.g
        call OUT        ; al cargado no le quedan vidas, al otro si
        jr .r
.l:     ld a,(hl)
        or a
        jr nz,.r
.g:     call OUTS       ; al otro no le quedan
.r:     ld hl,$C18F
        call KURS
        ld hl,$C1A1
        call KURS
        pop hl          ; corta la pasada
        jp $3125
KURS:   ld a,(hl)
        or a
        jr z,.z
        ld (hl),1
.z:     inc hl
        ld (hl),0
        ret

@sec OUT                ; el cargado se queda fuera; queda cargado el otro
        call SETB
        ld l,$9A
        ld a,$60
        call HIDE
        ld a,$E0
        ld (SPB+1),a
        call SWAP
OUTS: ;              ; el no cargado queda fuera
        xor a
        ld (DUAL),a
        inc a
        ld (SIGN),a
        ld hl,PST
        ld a,(CUR)
        xor 1
        add a,l
        ld l,a
        ld (hl),0
        ld a,($C18B)
        ld ($C19D),a
        ld a,($C191)
        ld ($C1A3),a
        jp ROWO

@sec ROWS               ; pinta las filas de los dos
        call LIV
        ld a,(M2)
        or a
        ret z
ROT:    ld a,(DUAL)     ; rotulos fijos a dos
        or a
        jr z,ROWO
        xor a
        call TXT
        ld a,3
        call TXT
ROWO: ;              ; fila del otro
        ld a,(DUAL)
        or a
        jr z,GOV
        call LSW
        call LIV
        call $21A6
        jp LSW
GOV: ;               ; GAME OVER en la fila del otro
        ld a,(CUR)
        xor 1
        ld e,a
        push de
        call ROWC
        pop de
        ld a,$C1
        add a,e
        ld e,a
        ld d,$F1
        ld bc,$B6EA
        ld a,4
        jp $0992
LIV: ;               ; vidas del jugador ligero
        ld a,(M2)
        or a
        jr z,.o
        ld a,(PLR)
        ld e,a
        call ROWC
.o:     jp $0815
ROWC: ;              ; borra la fila E
        ld d,0
        ld hl,($C167)
        add hl,de
        ld de,$F001
        add hl,de
        ld bc,$1E01
        ld a,$2D
        jp FILL

@sec MKALT              ; deja listo el almacen del otro
        ld hl,ALTS
        xor a
.a:     ld (hl),a
        inc l
        jr nz,.a
        ld hl,ALTP
        ld b,$A4
.b:     ld (hl),a
        inc hl
        djnz .b
        ld a,$F0
        ld (ALTP+15),a
        ld a,$9A
        ld (ALTP+$33),a
        ld hl,ALTP+$43
        ld de,16
        ld a,$EA
        ld b,3
        call .i
        ld a,$C2
        ld b,4
        call .i
        ld hl,ALTS+15
        ld a,$A2
        ld b,e
        call .i
        xor a
        ld h,a
        ld l,a
        ld (SC2),hl
        ld (SC2+1),hl
        ld (SA8),hl
        ret
.i:     ld (hl),a
        add hl,de
        add a,2
        djnz .i
        ret

@sec ASTART             ; empieza un tramo
        ld a,(PST)
        ld b,a
        ld a,(PST+1)
        and b
        ld (DUAL),a
        ret z
        call MKALT
        ld a,$40
        ld (SA8),a
        ret

@ban SPAWN              ; el cargado (re)aparece junto al otro
        call SETB
        ld hl,$C18F
        call KURS
        ld a,($C191)
        push af
        and $7F
        ld ($C191),a
        ld a,($C1A8)
        and $40
        or $28
        push af
        ld ix,$C1BF
        ld hl,$C002
        ld (hl),0
        call $2219
        ld a,$41
        ld ($C002),a
        pop af
        ld ($C1A8),a
        pop af
        ld ($C191),a
        ld a,$84        ; 172 fotogramas de inmunidad
        ld ($C1C5),a
        ld a,$D4
        ld ($C1D8),a
        ld a,(ALTP+2)
        ld ($C1C1),a
        ld a,(ALTP+5)
        cp $40
        jr nc,.i
        add a,$20
.i:     sub $10
        ld ($C1C4),a
        call FINP
        call LIV
        jp $21A6

@ban JOINC              ; entra el que falta?
        ld a,($C17F)
        and $EF         ; bit 4 = record superado
        cp 4
        ret nz
        ld a,($C002)
        cp $41
        ret nz
        ld a,($C1C5)
        and $21
        ret nz
        ld a,(CUR)
        or a
        ld b,$20
        jr z,.p
        ld b,$10
.p:     ld a,($C80B)
        and b
        ret z
        ld hl,$C803
        ld a,(hl)
        or a
        ret z
        ld a,($C802)
        rrca
        ret c
        dec (hl)
        ld hl,M2
        ld a,(hl)
        or a
        jr nz,.y
        ld (hl),1
        ld l,$CA        ; las balas cambian de sitio
        ld a,32
        call HIDE
.y:     call MKALT
        call SWAP
        ld a,1
        ld (DUAL),a
        ld (PST),a
        ld (PST+1),a
        call SND
        xor a
        ld (SIGN),a
        ld a,(CUR)      ; puntos a cero, rotulo y marcador
        ld b,a
        add a,a
        add a,b
        ld ($C18A),a
        ld a,($C80A)
        and $0C
        ld hl,$16EC
        ld e,a
        ld d,0
        add hl,de
        ld ($C182),hl
        ld h,d
        ld l,d
        ld ($C192),hl
        ld ($C18F),hl
        call $1A59
        ld a,(CUR)
        or a
        ld de,$F062
        jr z,.q
        ld de,$F5A2
.q:     ld hl,$C186
        call $1688
        call $16BA
        call $0C3A
        ld ($C189),a
        call SPAWN
        jp ROT

@sec STRT               ; empieza la partida
        call CLR
        inc a
        ld (PST),a
        ld a,($C181)
        rlca
        jr nc,.u
        ld a,$90
        ld ($C181),a
        ld hl,$0101
        ld (M2-1),hl
        ld (PST),hl
        xor a
        ld (DUAL),a
        ld a,3
        ld ($C19C),a
.u:     jp $19DC
@sec CLR
        ld hl,DUAL
        ld b,NVAR
        xor a
.l:     ld (hl),a
        inc hl
        djnz .l
        ret
@sec SGN                ; tras firmar uno, firma el otro
        ld a,(SIGN)
        or a
        jr nz,.o
        call CLR
        jp $0918
.o:     xor a
        ld (SIGN),a
        ld ($C17F),a
        call $083D
        ld hl,$C181
        ld a,(hl)
        xor $40
        ld (hl),a
        pop hl
        ret
@sec BLK                ; a dos no parpadea el 1UP
        ld a,(DUAL)
        or a
        ld a,0
        ret nz
        ld a,($C17F)
        ret
@sec SGT                ; a dos, dice de quien es la firma
        ld a,$1E
        call TXT
        ld a,(M2)
        or a
        ret z
        ld bc,$B5F6
        ld a,($C181)
        and $40
        jr z,.a
        ld bc,$B620
.a:     ld de,$F320
        ld a,4
        jp $0992
@sec PTS                ; HL = puntos pendientes de quien golpeo a IX (hay enemigos que pagan fotogramas despues)
        ld hl,$C192
        ld a,(DUAL)
        or a
        ret z
        push de
        push ix
        pop hl
        call AIDX
        ld d,(hl)
        ld hl,$C192
        jr nc,.x
        ld a,(PLR)
        cp d
        jr z,.x
        ld l,$A4        ; C1A4
.x:     pop de
        ret
@sec HMIS               ; el misil teledirigido marca el golpe por su cuenta
        set 6,(iy+6)
        jp MARK
