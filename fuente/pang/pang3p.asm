; Pang a 3 jugadores. Codigo nuevo en la ROM fija (visible desde cualquier banco).
; P1 = $E200, P2 = $E280 y P3 = $E300: el codigo original ya trabaja relativo a IX.
; (ix+7) = numero de jugador 0,1,2. Arpones: dueno en (ix+8). Globos, objetos y enemigos: autor en (ix+$18).
P3     equ $e300
H3     equ $ee20            ; (EE00 es el hueco de sobra del original cuando no caben mas globos) dos arpones de P3 ($20 cada uno)
B3     equ $ee60            ; cuatro balas de P3 ($20)
SHD3   equ $eee0            ; chispa del disparo ($20)
P3IN   equ $f900            ; mando de P3: actual y anterior (como FA80)
PORT3  equ $f902            ; 1 = el puerto del tercer mando existe
MRK    equ $f904            ; inicio del tramo de sprites en curso (2)
PALON  equ $f906            ; 1 = la paleta de sprites 6 es nuestra
HN     equ $f907            ; panel que toca
SAV6   equ $f8e0            ; paleta 6 original ($20)
HB     equ $f840            ; panel: 88 bytes de fichas
HC     equ $f898            ; 44 de color
PAL6   equ $c0c0
PAL2   equ $c040

; ---------------------------------------------------------------- utilidades
; indice de tabla: P3 usa los dibujos de P1
IDX:    ld a,(ix+7) | cp 2 | ret nz | xor a | ret
ADDI:   push bc | ld b,a | call IDX | add a,b | pop bc | ret
JPHL:   jp (hl)
ALV3:   ld a,($e200) | ld hl,$e280 | or (hl) | ld hl,P3 | or (hl) | ret
; alguien muriendo: el juego se congela
FRZ:    ld a,($e243) | ld hl,$e2c3 | or (hl) | ld hl,P3+$43 | or (hl) | ret
; llama con P2 y con P3 a la rutina que va detras del call
DO23:   pop hl | ld e,(hl) | inc hl | ld d,(hl) | inc hl | push hl | push de
        ld ix,$e280 | ex de,hl | call JPHL
        pop hl | ld ix,P3 | jp (hl)
; D = orden de puntos del jugador A (0,1,2 -> 6,7,9)
D6:     add a,6 | cp 8 | jr nz,.f | inc a
.f:     ld d,a | ret
; A = dueno (distinto de 0): direcciones de P2 o de P3
SELIY:  ld iy,$e280 | cp 2 | ret nz | ld iy,P3 | ret
SEL3A:  ld hl,$e2ba | cp 2 | ret nz | ld hl,P3+$3a | ret
SEL44:  ld hl,$e2c4 | cp 2 | ret nz | ld hl,P3+$44 | ret
SEL2F:  ld hl,$e2af | cp 2 | ret nz | ld hl,P3+$2f | ret
SPAD:   ld hl,($fa82) | cp 2 | ret nz | ld hl,(P3IN) | ret
SELH:   ld hl,$e3c0 | cp 2 | ret nz | ld hl,H3 | ret
SELB:   ld hl,$e480 | cp 2 | ret nz | ld hl,B3 | ret
SELS:   ld iy,$ef40 | cp 2 | ret nz | ld iy,SHD3 | ret

; ---------------------------------------------------------------- mandos y monedas
RDPAD:  call $00ad
        ld hl,(P3IN) | ld h,l
        in a,($09) | bit 1,a | jr z,.no
        cpl | and $fd | ld l,a | ld (P3IN),hl
        ld a,1 | ld (PORT3),a | ret
.no:    xor a | ld l,a | ld h,a | ld (P3IN),hl | ld (PORT3),a | ret
RD0:    in a,($00) | cpl | ld (de),a
        in a,($09) | bit 1,a | ret z
        bit 0,a | ret nz
        ld a,(de) | or $80 | ld (de),a | ret

; ---------------------------------------------------------------- entrar
; partida nueva: ficha de P3 a cero
CLR3:   ld hl,P3 | ld de,P3+1 | ld bc,$007f | ld (hl),0 | ldir
        ld a,2 | ld (P3+7),a
        xor a | ld ($e00c),a | ret
; START3 en el titulo: partida solo con P3
TIT3:   ld a,(P3IN) | bit 2,a | jr nz,.si | ld a,($fa84) | ret
.si:    pop hl
        xor a | ld ($e018),a | ld ($e019),a
        call $0fb9 | call JOIN3 | ld b,1 | jp $3c07
; como 101A para P2
JOIN3:  ld ix,P3 | ld hl,($e018) | ld (P3+$24),hl
        ld a,($faa5) | ld (ix+$30),a | ld (ix+0),4 | ld (ix+$21),$78 | ld (ix+7),2
        xor a | ld (P3+$3d),a | ld (P3+$3e),a | ld (P3+$3f),a | ld (P3+$3c),a
        ld a,(ix+$39) | or a | call z,$10a4
        ld a,($e00c) | or 4 | ld ($e00c),a
        ld (ix+$32),2 | ld (ix+$33),0 | ret
; entra quien diga (ix+7): 1 = P2, 2 = P3
JOINX:  ld a,(ix+7) | cp 2 | jp nz,$0428
        call JOIN3 | ld a,1 | ld ($e278),a | ld a,4 | ld (P3),a | ret
; boton de P2 o de P3 (A = jugador)
BTN:    cp 2 | jr z,.p3 | ld a,($fa82) | ret
.p3:    ld a,(P3IN) | ret
; START2 o START3, siempre en el bit 1
STA:    cp 2 | jr z,.p3 | ld a,($fa84) | ret
.p3:    ld a,(P3IN) | rrca | and 2 | ret
; tarea de entrar, continuar y firmar
TK4:    call $028f
        ld a,(PORT3) | or a | ret z
        ld ix,P3 | jp $029a
; quita a uno de la lista de los que juegan (bits 1, 2 y 4)
MASK:   ld b,6 | ld a,(ix+7) | or a | ret z | ld b,5 | dec a | ret z | ld b,3 | ret

; ---------------------------------------------------------------- disparos de P3
CL3:    call $88c2
INIT3:  ld hl,H3 | ld de,H3+1 | ld bc,$00df | ld (hl),0 | ldir
        ld a,1 | ld (H3+6),a | ld (H3+$26),a
        inc a | ld (H3+8),a | ld (H3+$28),a
        ld (B3+6),a | ld (B3+$26),a | ld (B3+$46),a | ld (B3+$66),a
        ld (B3+8),a | ld (B3+$28),a | ld (B3+$48),a | ld (B3+$68),a
        ld hl,0 | ld (P3+2),hl | ld (P3+4),hl | ret
H97:    call $97bc | ld b,2 | ld ix,H3 | ld de,$0020 | jp $97c5
B9D:    call $9d7e | call MRK0 | ld b,4 | ld ix,B3 | ld de,$0020 | call $9d87 | jr RECOL
SPK3:   call $a046 | call MRK0 | ld ix,SHD3 | call $a051 | jr RECOL
DH3:    call $979c | call MRK0 | ld b,2 | ld ix,H3 | ld de,$0020 | call $97a5 | jr RECOL
DR3:    call $a0c3 | call MRK0 | ld ix,P3 | call $a0ce | jr RECOL
MRK0:   ld hl,($e010) | ld (MRK),hl | ret
; los sprites recien puestos con la paleta de P1 (2) pasan a la de P3 (6)
RECOL:  ld hl,($e010) | ld de,(MRK) | or a | sbc hl,de | ret z
        add hl,hl | add hl,hl | add hl,hl | ld b,h | ex de,hl
        call $09b1
        inc l | ld de,$0020
.l:     ld a,(hl) | and $0f | cp 2 | jr nz,.n | ld a,(hl) | xor 4 | ld (hl),a
.n:     add hl,de | djnz .l
        jp $09b7

; ---------------------------------------------------------------- jugador
UPD23:  ld a,($e280) | or a | jr z,.p3
        ld hl,($fa82) | ld ($fa8d),hl | ld ix,$e280 | call $805d | call $944c
.p3:    ld a,(P3) | or a | ret z
        ld hl,(P3IN) | ld ($fa8d),hl | ld ix,P3 | call $805d | jp $944c
; al empezar vida: P3 no tiene rotulos que pintar
XINI:   ld a,(ix+7) | cp 2 | ret nz | pop af | ret
S24:    ld ($e2a4),hl | ld (P3+$24),hl | ret
S26:    ld ($e2a6),a | ld (P3+$26),a | ret
S43:    ld ($e2c3),a | ld (P3+$43),a | ret
S80:    ld ($e280),a | ld (P3),a | ret
; fase terminada: basta con que uno este en pie
AL2:    ld a,($e280) | cp 1 | ret z | ld a,(P3) | ret
; fallo dormido del original: si alguien acaba de morir justo en el fotograma en que se da la fase por terminada,
; el estado (ya 14, repetir) se incrementaba a 15, que no existe, y el juego se colgaba
FIX4:   ld hl,$e000 | ld a,(hl) | cp 4 | ret z | pop af | ret
FIX5:   ld hl,$e000 | ld a,(hl) | cp 5 | ret z | pop af | ret
; colocar a P3 al empezar la fase
PR3:    call $106e
        ld ix,P3 | call $8c4d
        ld a,($e019) | add a,a | ld hl,POSTAB | rst $08 | ld e,(hl) | inc hl | ld d,(hl)
        ld (ix+$0a),e | ld (ix+$0b),d
        ld a,(P3+$30) | or a | ret z | ld a,(P3) | or a | ret z
        jp $10ac
; tiempo agotado: una vida menos
TOV:    ld a,(P3) | or a | jr z,.f
        ld a,(P3+$30) | or a | jr z,.z | sub 1 | daa | ld (P3+$30),a | jr nz,.f
.z:     xor a | ld (P3),a
.f:     ld a,($e280) | ret
; final: cada vida vale puntos
FINV:   ld a,(P3) | or a | jr z,.f
.l:     ld a,(P3+$30) | or a | jr z,.f | dec a | ld (P3+$30),a
        ld de,$5000 | ld hl,P3+$3f | call $0caf
        ld de,$5000 | ld hl,P3+$3f | call $0caf | jr .l
.f:     ld a,($e280) | ret
; premio de tiempo
BON3:   ld a,(P3) | or a | jr z,.f
        ld hl,($ef00) | ld a,($ef02)
        add hl,hl | adc a,a | add hl,hl | adc a,a | add hl,hl | adc a,a | add hl,hl | adc a,a
        ld c,a | ex de,hl | ld hl,P3+$40 | call $0cc8
        push ix | ld ix,P3 | call $0d58 | pop ix
.f:     ld a,($e280) | ret
; pantalla de premio: la proxima vida extra. Si P3 juega solo, sale la suya en el sitio de P1
NXT:    ld a,($e200) | or a | ret nz | ld a,($e280) | or a | jr nz,.n | ld a,(P3) | ret
.n:     xor a | ret
NXC:    ld a,($e200) | or a | ld a,($e23c) | ret nz | ld a,(P3+$3c) | ret
; puntos de P3 (orden 9)
SC3:    ld a,($e046) | or a | ret nz
        ld a,($e144) | ld hl,$0cde | rst $30 | ld hl,P3+$3f | call $0caf
        ld ix,P3 | call $0d58 | ld hl,P3+$3d | jp $0e7d
; ---- pantallas sin accion
; saltar mapas: tambien P3
SK3:    ld a,($e00c) | bit 2,a | ret z
        ld hl,P3IN+1 | ld a,(hl) | cpl | dec l | and (hl) | and 8 | jr nz,.s
        ld a,($e00c) | ret
.s:     pop hl | jp $4810
; elegir ciudad: P1, y si no juega, P3
MAPIN:  ld hl,$fa81 | ld a,($e00c) | bit 0,a | ret nz | bit 2,a | ret z | ld hl,P3IN+1 | ret
IC3:    ld a,($e00c) | and 3 | ret nz | inc a | ret
; ---- enemigo que cae sobre quien pase por debajo (banco 1)
NEAR3:  ld a,(P3) | or a | jr z,.f
        ld a,(P3+$0d) | ld hl,(P3+$0a) | call $9eb5 | jr nc,.f
        pop hl | ret
.f:     ld a,($e280) | ret
; el que anda (banco 1): va hacia el mas cercano de los que juegan
AIMN:   ld a,(P3) | or a | jr nz,.t | ld a,($e200) | ret
.t:     pop hl | ld de,$7fff | ld bc,0                    ; DE = distancia, BC = x del elegido
        ld hl,$e200 | call .m | ld hl,$e280 | call .m | ld hl,P3 | call .m
        ld h,b | ld l,c | jp $983e
.m:     ld a,(hl) | or a | ret z
        ld a,l | add a,$0a | ld l,a | ld a,(hl) | inc hl | ld h,(hl) | ld l,a
        push hl | push de | ld e,(ix+$0a) | ld d,(ix+$0b) | or a | sbc hl,de | jr nc,.p
        ex de,hl | ld hl,0 | or a | sbc hl,de
.p:     pop de | push hl | or a | sbc hl,de | pop hl | jr nc,.no
        ex de,hl | pop bc | ret
.no:    pop hl | ret
; premio para todos los que juegan
PRE3:   ld a,(P3) | or a | jr z,.f | ld de,$090c | call $0a98
.f:     ld a,($e280) | ret
AIM3:   ld hl,($e20a) | ld a,($e200) | or a | ret nz | ld a,(P3) | or a | ret z | ld hl,(P3+$0a) | ret

; textos que ya no se pintan: los paneles viejos de P1 y P2
FILT:   cp $0f | jr c,.ok | cp $1b | jr c,.no
        cp $1f | jr z,.no | cp $20 | jr z,.no | cp $33 | jr z,.no | cp $34 | jr z,.no
.ok:    ex af,af' | ld a,5 | ret
.no:    pop af | ret

; ---------------------------------------------------------------- final de cada fotograma: color y marcador
EOF:    call $141c
        ld a,(P3) | or a | jr nz,.on
; otra pantalla, o P3 fuera: la paleta 6 vuelve a ser la del juego
SUELTA: ld a,(PALON) | or a | jp z,HUD3
        xor a | ld (PALON),a
        ld hl,(SAV6+$1e) | ld de,($c0de) | ld a,d | cp $0a | jp nz,HUD3    ; ya la ha recargado el juego
        ld hl,SAV6 | ld de,PAL6 | ld bc,$0020 | ldir | jp HUD3
EOF_on: ld a,(PALON) | or a | jr nz,.pi
        inc a | ld (PALON),a
        ld hl,PAL6 | ld de,SAV6 | ld bc,$0020 | ldir
.pi:    ld hl,PAL2 | ld de,PAL6 | call TINTE
        ld a,$0a | ld ($c0df),a                    ; marca: el nibble alto de la ultima palabra no se ve
        jp HUD3
EOF2:   call $141c | jr SUELTA
; copia una paleta pasando los tonos azulados a verde: verde = azul, rojo y azul = mitad del rojo
TINTE:  ld b,16
.l:     ld a,(hl) | ld c,a | inc hl | and $0f | jr z,.ig
        push bc | ld b,a | ld a,c | rrca | rrca | rrca | rrca | and $0f | cp b | ld a,b | pop bc | jr nc,.ig      ; no es azulado
        rlca | rlca | rlca | rlca | ld c,a
        ld a,(hl) | and $0f | rrca | and 7 | or c | ld (de),a | inc de
        and $0f | ld (de),a | jr .s
.ig:    ld a,c | ld (de),a | inc de | ld a,(hl) | ld (de),a
.s:     inc hl | inc de | djnz .l | ret

; ---------------------------------------------------------------- marcadores: P1, P2 y P3 a la izquierda (11 columnas cada uno), fase y record a la derecha
; Se compone un panel en RAM (4 filas x 11 fichas y sus colores) y se copia. Uno por fotograma.
;      ficha, fichas, colores, cifra, color del texto, color de la cara, tono
HTAB:  dw $e200,$dd90,$cec8 | db '1',$3b,$02,$09,$df,0,0,0,0,0
       dw $e280,$dda6,$ced3 | db '2',$3c,$01,$0f,$ac,0,0,0,0,0
       dw P3,$ddbc,$cede    | db '3',$3d,$3e,$08,$f8,0,0,0,0,0
HUD3:   ; solo si en pantalla esta el record (HI:) o es la firma del final
        ld a,($df58) | cp 'H' | jr nz,.fin | ld a,($df5a) | cp 'I' | jr nz,.fin | ld a,($df5c) | cp ':' | ld c,0 | jr z,.si
.fin:   ld a,($e042) | or a | ret z | ld a,($e026) | or a | ret z
        ld c,1
        ld a,($e000) | cp $0b | jr nz,.si | ld a,($e002) | cp 3 | ret nz
.si:    ld a,(HN) | inc a | cp 3 | jr c,.n | xor a
.n:     ld (HN),a
        add a,a | add a,a | add a,a | add a,a | ld hl,HTAB | rst $08
        ld e,(hl) | inc hl | ld d,(hl) | inc hl | push de | pop ix
        ld a,c | or a | jr z,.hay | ld a,(ix+$32) | cp 3 | ret c      ; en el final, solo al que firma
.hay:   ld e,(hl) | inc hl | ld d,(hl) | inc hl | push de
        ld e,(hl) | inc hl | ld d,(hl) | inc hl | push de
        push hl | pop iy
        ld hl,HB | ld b,44
.c:     ld (hl),$20 | inc l | ld (hl),0 | inc l | djnz .c
        ld b,44
.d:     ld (hl),$10 | inc l | djnz .d
        call HPAL
        call ESTA | cp 5 | jr z,.copia
        push af
        ld hl,HB | ld a,(iy+0) | ld (hl),a | inc l | inc l | ld (hl),'P'
        ld hl,HC | ld a,(iy+1) | ld (hl),a | inc l | ld (hl),a
        pop af | push af | or a | call nz,HPTS
        ld hl,.copia | pop af | push hl
        rst $18
        dw HINV,HJUE,HCON,HNOM,HFIN
.copia: pop de | push de | ld hl,HC | ld b,4
.k1:    push bc | ld bc,11 | ldir | ld a,53 | add a,e | ld e,a | jr nc,.k2 | inc d
.k2:    pop bc | djnz .k1
        pop hl | pop de | ld hl,HB | ld b,4
.k3:    push bc | ld bc,22 | ldir | ld a,106 | add a,e | ld e,a | jr nc,.k4 | inc d
.k4:    pop bc | djnz .k3 | ret
; en que esta: 0 puede entrar, 1 juega, 2 continuar, 3 firma, 4 game over, 5 nada
ESTA:   ld a,(ix+$30) | or a | ld a,1 | ret nz
        ld a,(ix+$32) | cp 2 | jr c,.inv
        jr z,.con | cp 3 | jr z,.nom
        ld a,4 | ret
.con:   ld a,(ix+$33) | or a | ld a,2 | ret nz | jr .na
.nom:   ld a,(ix+$33) | cp 1 | ld a,3 | ret z | jr .na
.inv:   ld a,($e042) | or a | jr nz,.na
        ld a,($e000) | cp $0c | jr z,.na
        ld a,(ix+7) | cp 2 | jr nz,.si | ld a,(PORT3) | or a | jr z,.na
.si:    xor a | ret
.na:    ld a,5 | ret
; paletas de fichas propias (nadie las usa): el color del rotulo de cada uno, y en P3 la de las caras
HPAL:   ld a,(iy+1) | ld l,a | ld h,0 | add hl,hl | add hl,hl | add hl,hl | add hl,hl | add hl,hl
        ld de,$c000 | add hl,de | ex de,hl | ld hl,$c200 | ld b,16
.l:     ld a,(hl) | inc hl | ld c,(hl) | inc hl
        inc c | jr z,.t | ld a,c | cp $10 | jr z,.t | dec c | dec hl | dec hl | ld a,(hl) | ld (de),a | inc hl | inc hl | inc de | ld a,c | ld (de),a | inc de | jr .s
.t:     ld a,(iy+4) | ld (de),a | inc de | ld a,(iy+3) | ld (de),a | inc de
.s:     djnz .l
        ld a,(ix+7) | cp 2 | ret nz
        ld hl,PAL2 | ld de,$c7c0 | jp TINTE
; puntos: 6 cifras sin ceros a la izquierda y un 0 fijo
HPTS:   push ix | pop hl | ld a,l | add a,$3d | ld e,a | ld d,h
        ld hl,HB+6 | ld c,1
        call .par | call .par | call .par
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
; dos cifras pequenas: A = BCD en HL
HDP:    push af | rrca | rrca | rrca | rrca | and $0f | add a,'0' | ld (hl),a | inc l | inc l | pop af | and $0f | add a,'0' | ld (hl),a | ret
; Z si no hay credito
HCRE:   ld a,($e048) | or a | ret nz | ld a,($faa2) | or a | ret
HINV:   ld a,($e008) | and $20 | ret z
        call HCRE | ld hl,TXPUS | jr nz,.t | ld hl,TXINS
.t:     call HTX | inc hl | jp HTX
HFIN:   ld hl,TXFIN | jp HTX
HCON:   ld hl,TXCON | call HTX
        ld a,(ix+$35) | cp 10 | jr nc,.n | ld hl,$0979 | rst $08 | ld c,(hl) | ld b,3 | ld a,23 | ld d,$10 | call HBIG
.n:     ld a,($e008) | and $20 | ret z
        call HCRE | ld hl,TXPU1 | jr nz,.t | ld hl,TXIN1
.t:     call HTX | inc hl | jp HTX
; firma: tres letras, la que se elige parpadea
HNOM:   ld hl,TXNOM | call HTX
        ld a,(ix+$7c) | ld hl,HB+38 | call HDP
        push ix | pop hl | ld a,l | add a,$60 | ld l,a
        ld e,0
.l:     ld a,e | cp (ix+$7a) | jr c,.pon | jr nz,.sig
        ld a,($e008) | and 8 | jr z,.sig
.pon:   push hl | ld a,(hl) | add a,a | ld hl,$08d6 | rst $08 | ld c,(hl) | inc hl | ld b,(hl)
        ld a,e | add a,a | add a,22 | ld d,$10 | call HBIG | pop hl
.sig:   inc hl | inc e | ld a,e | cp 4 | jr c,.l | ret
; vidas y arma
HJUE:   ld a,(ix+$30) | sub 1 | daa | jr z,.w
        ld b,3 | cp 4 | jr nc,.mas | ld b,a | jr .ic
.mas:   push af | ld hl,HB+78 | push hl | call HDP | pop hl | ld a,(hl) | cp '0' | jr nz,.dd
        inc l | inc l | ld a,(hl) | ld (hl),' ' | dec l | dec l | ld (hl),a
.dd:    pop af
.ic:    ld e,22
.i:     push bc | ld bc,$0388 | ld d,(iy+2) | ld a,e | call HBIG | pop bc | inc e | inc e | djnz .i
.w:     ld bc,$03ac | ld a,(ix+$29) | or a | jr nz,.a
        ld c,$ae | ld a,(ix+$2c) | or a | jr nz,.a
        ld c,$8c | ld a,(ix+$44) | or a | ret z
.a:     ld a,30 | ld d,$05 | jp HBIG
TXPUS:  db 11,$10,"PUSH",0,22,$10,"BUTTON",0
TXINS:  db 11,$10,"INSERT",0,22,$10,"COIN",0
TXFIN:  db 22,$10,"GAME OVER",0
TXCON:  db 11,$10,"CONTINUE?",0
TXPU1:  db 26,$10,"PUSH",0,37,$10,"BUTTON",0
TXIN1:  db 26,$10,"INSERT",0,37,$10,"COIN",0
TXNOM:  db 11,$10,"NAME",0

; ================================================================ parches: banco, direccion, bytes y original
@f:005b 3 "~a683a8e2"
 call RDPAD
@f:00a3 4 "~9d8a7f26"
 call RD0
@f:0284 3 "~8bc39d2a"
 call TK4
@f:02f7 3 "~e8d5188a"
 ret
@f:0340 3 "~c1c62fd4"
 ret
@f:039a 3 "~57550d5c"
 call BTN
@f:03a4 3 "~c9d63ed3"
 call JOINX
@f:03c3 3 "~128ee2d2"
 call STA
@f:03cd 3 "~a29e2cff"
 call JOINX
@f:03e8 3 "~cc3cd2ec"
 call STA
@f:03ee 3 "~e8c369f2"
 call JOINX
@f:0415 3 "~d7610a9c"
 ret
@f:0453 3 "~e6fa660f"
 call S26
@f:0469 7 "~9df473ce"
 call ALV3
@f:04a2 3 "~9c835852"
 nop
@f:04ad 3 "~b3a4a5e0"
 ret
@f:0516 3 "~7a084be5"
 ret
@f:0532 3 "~b9c30e80"
 nop
@f:053a 3 "~86c7b7bf"
 ret
@f:04d2 3 "~a91c5539"
 jp $04eb
@f:056b 10 "~6122ea4c"
 call MASK
@f:0590 3 "~72d7f61b"
 ret
@f:063c 7 "~3c5c1223"
 call ALV3
@f:0658 3 "~ef2a5dae"
 nop
@f:0663 3 "~59577280"
 nop
@f:06a6 3 "~4c92914b"
 ret
@f:06d3 3 "~0982a310"
 ret
@f:0778 3 "~c6d47ca2"
 call SPAD
@f:0821 7 "~a9963428"
 call ALV3
@f:0886 4 "~dcbceb20"
 ret
@f:0b18 3 "~b606128a"
 call FILT
@f:0db1 2 "~4e90828c"
 ret
@f:0dc5 3 "~ff1bb67d"
 ret
@f:0dde 2 "~18cbfe7b"
 ret
@f:0de6 2 "~18cbfe7b"
 ret
@f:0dee 3 "~f63dcc98"
 ret
@f:0e39 2 "~34c700b1"
 ret
@f:0fb9 4 "~ae2cf588"
 call CLR3
@f:13c3 3 "~e6692842"
 call H97
@f:13c6 3 "~2de5234d"
 call B9D
@f:13cc 3 "~56cf8542"
 call DR3
@f:13cf 3 "~14714256"
 call SPK3
@f:13d2 3 "~4ee0f976"
 call DH3
@f:13dd 3 "~c9cbff1f"
 jp EOF
@f:35ea 3 "~a383809b"
 jp EOF2
@f:3bf2 3 "~ff936a9c"
 call TIT3
@f:416a 3 "~8a56a270"
 call S24
@f:419a 3 "~18198bf6"
 call S43
@f:4246 3 "~fb3d7442"
 call PR3
@f:42ae 3 "~ae142022"
 call AL2
@f:42b7 3 "~edc1ddcc"
 call FIX4
@f:42c9 3 "~5367505b"
 call FIX5
@f:42e1 7 "~f7885d25"
 call DO23 | dw $42eb
@f:446f 3 "~e00829e9"
 call FINV
@f:46c7 3 "~79d372bb"
 call S80
@f:47b9 3 "~cef52ff2"
 call TOV
@f:47d6 7 "~ecd48fd8"
 call ALV3
@f:4800 3 "~65df82e3"
 call SK3
@f:12fc 2 "=~99ade59d"
 dw SC3
; ---- jugador (banco 2)
@2:801d 3 "~34780909"
 jp UPD23
@2:80b2 3 "~3069750b"
 call IDX
@2:80be 3 "~68b427b4"
 call XINI
@2:8102 7 "~7376b9f5"
 call FRZ
@2:94dc 7 "~585b5c77"
 call FRZ
@2:97e5 7 "~327cdb0f"
 call FRZ
@2:981d 7 "~d17e0826"
 call FRZ
@2:9dbe 7 "~91f344cd"
 call FRZ
@2:a0a8 7 "~2641a837"
 call FRZ
@2:a25d 7 "~3e4f96a6"
 call FRZ
@4:852c 7 "~d084d288"
 call FRZ
@4:87d6 7 "~e1d8727c"
 call FRZ
@1:9a07 7 "~33196e1d"
 call FRZ
@2:8173 3 "~91e6a9e8"
 call ADDI
@2:834d 3 "~52c3493d"
 call ADDI
@2:8968 3 "~53564ebf"
 call SELH
@2:89a1 4 "~468d1466"
 call SELS
@2:89bd 3 "~23e0d05b"
 call SELB
@2:9834 3 "~fc88b9ab"
 call SEL3A
@2:9896 7 "~08103617"
 ld a,(ix+8) | call D6
@2:9927 3 "~d618e6e4"
 call SEL44
@2:993a 3 "~9927eb30"
 call SPAD
@2:99eb 3 "~296d481f"
 call SEL2F
@2:a086 4 "~90663c38"
 call SELIY
@2:a77f 3 "~312c0028"
 call D6
; ---- objetos (banco 4)
@4:85d4 3 "~930b2e34"
 call D6
@4:8865 3 "~c1c10dcf"
 call D6
@4:887c 4 "~c2482b16"
 call SELIY
@4:8a4d 7 "~0318d046"
 ld a,($e02c) | call D6
@4:96b1 3 "~e425d66a"
 call BON3
@4:96de 3 "~4579ac17"
 call NXT
@4:96e7 3 "~a34a6fd8"
 call NXC
; ---- enemigos y mapa (banco 1)
@1:8993 3 "~81757722"
 call IC3
@1:9e58 3 "~cfdcfe23"
 call AIM3
@1:9eaa 3 "~7c14b0b2"
 call NEAR3
@1:9eea 7 "~dadd8130"
 ld a,(ix+$18) | call D6
@1:a816 3 "~dd9c4f91"
 call MAPIN
@3:889a 3 "~66c78130"
 call CL3
; ---- fase y record 17 columnas a la derecha
@f:0e24 3 "~4c33b8ba"
 ld hl,$ded8
@f:0e34 3 "~240d6849"
 ld hl,$dede
@f:0ea5 3 "~3fe31822"
 ld hl,$df5e
@5:9ebc 2 "=~6e37d06e"
 dw $df58
@5:a0bc 2 "=~2a27fc41"
 dw $ded8
@5:a213 2 "=~91e60180"
 dw $de58
@5:a221 2 "=~f3cac8bd"
 dw $deda
@5:a833 2 "=~0b95be41"
 dw $ddda
@5:a83e 2 "=~289f0f0a"
 dw $ddd8
@5:a84b 2 "=~d3eb498d"
 dw $ddda
@5:a856 2 "=~4edf5d7e"
 dw $de5a
@5:a860 2 "=~084f5ad8"
 dw $ddd8
@5:a86e 2 "=~932b9868"
 dw $ddd8
@5:a87b 2 "=~af04a527"
 dw $ddd8
@5:a888 2 "=~19613ef8"
 dw $ddd8
@5:a895 2 "=~ef7cc967"
 dw $dddc
@5:a89e 2 "=~3959d3fe"
 dw $dddc
@5:a8a8 2 "=~c627080b"
 dw $ddd8
@5:a8b5 2 "=~ef7cc967"
 dw $dddc
@5:a8bf 2 "=~edf3e217"
 dw $dddc
@5:a8c8 2 "=~07f3c56f"
 dw $dddc
@5:a8d1 2 "=~572cd4eb"
 dw $ddda
@5:a8dd 2 "=~4d80dcd7"
 dw $ddde
@5:a8e5 2 "=~a4f0157a"
 dw $ddd8
@5:a8f2 2 "=~9f17e699"
 dw $dddc
@5:a8fc 2 "=~fd60f10a"
 dw $de5c
; titulo
@5:9f2e 15 "=~134f0495"
 db "1 TO 3 PLAYERS."
@1:90b2 7 "~a4c7825c"
 call FRZ
@1:932f 7 "~be17089f"
 call FRZ
@1:96f7 7 "~4d807cf2"
 call FRZ
@1:a0d4 7 "~32869c4e"
 call FRZ
@1:91d3 7 "~633dc167"
 ld a,(ix+$18) | call D6
@1:951c 7 "~51329f6a"
 ld a,(ix+$18) | call D6
@1:9977 7 "~1b97bc63"
 ld a,(ix+$18) | call D6
@1:a41c 7 "~dfac9229"
 ld a,(ix+$18) | call D6
@1:a5fc 7 "~556a2f54"
 ld a,(ix+$18) | call D6
@1:980b 3 "~b7222f8f"
 call AIMN
@1:a595 3 "~6340308e"
 call PRE3
@4:98b1 3 "~71a69761"
 call BON3
; ---- P3 usa los dibujos de P1
@2:81f4 3 "~f0bf535a"
 call IDX
@2:838c 3 "~0384d132"
 call IDX
@2:83a9 3 "~76a409da"
 call IDX
@2:8407 3 "~1e657349"
 call IDX
@2:842b 3 "~d0c97cd3"
 call IDX
@2:8449 3 "~b18a3e68"
 call IDX
@2:84ae 3 "~aa5b790d"
 call IDX
@2:84cb 3 "~6da27eb5"
 call IDX
@2:8639 3 "~5d9010f6"
 call IDX
@2:864f 3 "~24ceb3ca"
 call IDX
@2:86bb 3 "~dd37d31e"
 call IDX
@2:86f5 3 "~67e132c5"
 call IDX
@2:8728 3 "~40aef4bb"
 call IDX
@2:873e 3 "~a4ab3ed4"
 call IDX
@2:8ce8 3 "~271227ea"
 call IDX
@2:8cf8 3 "~94c0567a"
 call IDX
@2:8d05 3 "~67651c3b"
 call IDX
@2:8f01 3 "~6c6a6146"
 call IDX
@2:8f3c 3 "~c743fad0"
 call IDX
@2:8f54 3 "~0a77499e"
 call IDX
@2:8f70 3 "~1af06e6a"
 call IDX
@2:8f8e 3 "~06b49eb9"
 call IDX
@2:8fd5 3 "~a4cc714c"
 call IDX
@2:901f 3 "~a970dba4"
 call IDX
@2:913c 3 "~e9ed2d85"
 call IDX
; ---- posiciones de P3 al empezar cada fase (x)
@libre
POSTAB: dw $0100,$00d0,$0100,$0100,$00d0,$00d0,$00d0,$0100,$00d0,$0100,$00d0,$00d0,$00d0,$0100,$00d0,$0130,$00d0,$00d0,$00d0,$00d0,$00d0,$0100,$0100,$00d0,$00d0,$00d0,$0130,$0130,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$00d0,$0100,$00d0,$0130,$0130,$0100,$00d0,$0130,$00d0,$00d0
