; ===========================================================================
; map.asm - acceso al mapa del nivel y colisiones
;
; Estructura (generada por tools/build_zx_level.py):
;   LEVELMAP: por cada columna de bloques (32 px) 6 bytes = índices de bloque
;             de arriba a abajo (bloque = 32x32 px)
;   BLOCKS  : 4 bytes por bloque = stiles TL, TR, BL, BR (stile = 16x16 px)
;   SFLAGS  : 1 byte por stile: b0-4 altura del suelo, b5 escalera, b6 sólido
; ===========================================================================

; ---------------------------------------------------------------------------
; get_stile: HL = X mundo (0..LEVEL_W-1), A = Y banda (0..175) -> A = stile
; Conserva: nada
; ---------------------------------------------------------------------------
get_stile:
        ld c,a                  ; c = y
        ld a,l
        and $10
        ld b,a                  ; b = bit 4 de x (columna de stile dentro del bloque)
        ld a,l                  ; a:h -> x >> 5
        srl h
        rra
        srl h
        rra
        srl h
        rra
        srl h
        rra
        srl h
        rra                     ; a = columna de bloque (0..111)
        ld l,a
        ld h,0
        add hl,hl               ; *2
        ld d,h
        ld e,l
        add hl,hl               ; *4
        add hl,de               ; *6
        ld a,c
        rlca
        rlca
        rlca
        and 7                   ; fila de bloque = y >> 5
        add a,l
        ld l,a
        jr nc,.n1
        inc h
.n1:    ld de,LEVELMAP
        add hl,de
        ld l,(hl)               ; bloque
        ld h,0
        add hl,hl
        add hl,hl
        ld de,BLOCKS
        add hl,de
        ld a,c
        and $10                 ; fila de stile dentro del bloque -> +2
        rrca
        rrca
        rrca
        ld e,a
        ld a,b
        rrca
        rrca
        rrca
        rrca                    ; columna -> +1
        or e
        add a,l
        ld l,a
        jr nc,.n2
        inc h
.n2:    ld a,(hl)
        ret

; ---------------------------------------------------------------------------
; get_flags: (PX, PY) en píxeles -> A = flags del stile (0 si fuera del mapa)
; También deja el resultado en LASTFLAGS.
; ---------------------------------------------------------------------------
get_flags:
        ld hl,(PY)
        ld a,h
        or a
        jr nz,.out              ; y < 0 o y > 255
        ld a,l
        cp 176
        jr nc,.out
        ld hl,(PX)
        ld a,h
        cp LEVEL_W/256
        jr nc,.out
        ld a,(PY)
        call get_stile
        ld hl,SFLAGS
        add a,l
        ld l,a
        jr nc,.n
        inc h
.n:     ld a,(hl)
        ld (LASTFLAGS),a
        ret
.out:   xor a
        ld (LASTFLAGS),a
        ret

; ---------------------------------------------------------------------------
; tile_surface: si el stile que contiene (PX,PY) es suelo -> CF=1, HL = Y de
; la superficie. Si no -> CF=0.  LASTFLAGS = flags del stile.
; ---------------------------------------------------------------------------
tile_surface:
        call get_flags
        bit 6,a
        jr z,.nh
        ld a,16
        jr .h
.nh:    and FL_HMASK
        ret z                   ; CF=0 (AND limpia el acarreo)
.h:     neg
        add a,16                ; 16 - altura
        ld c,a
        ld a,(PY)
        and $F0
        add a,c
        ld l,a
        ld h,0
        scf
        ret

; ---------------------------------------------------------------------------
; find_ground: busca suelo cerca de los pies (PX,PY): acepta superficies a
; +-5 px, probando primero 5 px más arriba (así se suben escalones y rampas).
; CF=1 y HL = Y superficie si hay; CF=0 si no.
; ---------------------------------------------------------------------------
find_ground:
        ld hl,(PY)
        ld (PY0),hl
        ld de,-5
        call .try
        ret c
        ld de,0
        call .try
        ret c
        ld de,5
        call .try
        ret c
        ld hl,(PY0)
        ld (PY),hl
        or a
        ret
; prueba el stile de PY0+DE: CF=1 y HL = superficie si está a +-5 px de PY0
.try:   ld hl,(PY0)
        add hl,de
        ld (PY),hl
        call tile_surface
        ret nc
        ld (TMP16),hl
        ld de,(PY0)
        or a
        sbc hl,de               ; s - y
        ld de,5
        add hl,de               ; aceptar si 0 <= s-y+5 <= 10
        ld a,h
        or a
        jr nz,.bad
        ld a,l
        cp 11
        jr nc,.bad
        ld hl,(TMP16)
        ld (PY),hl
        scf
        ret
.bad:   or a
        ret

; ---------------------------------------------------------------------------
; is_solid: CF=1 si (PX,PY) cae en un stile sólido (lápida)
; ---------------------------------------------------------------------------
is_solid:
        call get_flags
        and FL_SOLID
        ret z
        scf
        ret
