; ===========================================================================
; arthur.asm - el jugador
;
; Física medida en el arcade (60 Hz) y escalada a 50 Hz:
;   andar 1.125 px/f -> 1.35 ; salto vy0 4.25 -> 5.1, g 0.24 -> 0.344
;   (misma altura, ~40 px, y misma duración en segundos)
; El salto fija la dirección al despegar, como en el original.
; ===========================================================================

update_arthur:
        ld a,(ASTATE)
        cp ST_DEAD
        jp z,arthur_dead
        ld hl,AINV
        ld a,(hl)
        or a
        jr z,.i
        dec (hl)
.i:     ld hl,ATHROW
        ld a,(hl)
        or a
        jr z,.t
        dec (hl)
.t:     ; ¿llegó a la puerta?
        ld hl,(AX)
        ld de,GOAL_X
        or a
        sbc hl,de
        jr c,.ng
        ld a,1
        ld (GSTATE),a
        ret
.ng:    ; punto de control
        ld hl,(AX)
        ld de,CHECK_X
        or a
        sbc hl,de
        jr c,.nc
        ld a,1
        ld (CHECKPT),a
.nc:    ld a,(ASTATE)
        cp ST_AIR
        jp z,arthur_air
        cp ST_CLIMB
        jp z,arthur_climb

; ------------------------------------------------------------- en el suelo
arthur_ground:
        xor a
        ld (AWALK),a
        ld (ACROUCH),a
        ld a,(IN_EDGE)
        bit B_FIRE,a
        call nz,throw_lance
        ld a,(IN_EDGE)
        bit B_JUMP,a
        jp nz,start_jump
        ld a,(IN_STATE)
        bit B_UP,a
        jr z,.noup
        call try_climb_up
        ret c
.noup:  ld a,(IN_STATE)
        bit B_DOWN,a
        jr z,.nodown
        call try_climb_down
        ret c
        ld a,1
        ld (ACROUCH),a
        jr .chk
.nodown:
        ld a,(ATHROW)
        or a
        jr nz,.chk              ; mientras lanza no anda
        ld a,(IN_STATE)
        bit B_RIGHT,a
        jr z,.nr
        xor a
        ld (ADIR),a
        call walk
        jr .chk
.nr:    bit B_LEFT,a
        jr z,.chk
        ld a,1
        ld (ADIR),a
        call walk
.chk:   ld hl,(AX)
        ld (PX),hl
        ld hl,(AY)
        ld (PY),hl
        call find_ground
        jr nc,.fall
        ld (AY),hl
        ret
.fall:  ld a,ST_AIR             ; se acabó el suelo: cae en vertical
        ld (ASTATE),a
        ld hl,0
        ld (AVY),hl
        ld (AVX),hl
        ret

; walk: avanza en la dirección ADIR si no hay una lápida delante
walk:
        ld a,1
        ld (AWALK),a
        ld hl,AANIM
        inc (hl)
        ld de,WALK_SPD
        ld a,(ADIR)
        or a
        jr z,.r
        ld de,-WALK_SPD
.r:     call move_x
        ret

; move_x: X += DE (8.8 con signo) con choque contra lápidas y bordes.
; CF=1 si choca.
move_x:
        ld a,d
        rla
        sbc a,a
        ld b,a                  ; b = extensión de signo
        ld a,(AXF)
        add a,e
        ld (NEWXF),a
        ld hl,(AX)
        ld e,d
        ld d,b
        adc hl,de
        ld (NEWX),hl
        ; límites del nivel
        ld de,12
        or a
        sbc hl,de
        jr c,.block
        ld hl,(NEWX)
        ld de,LEVEL_W-12
        or a
        sbc hl,de
        jr nc,.block
        ; no salir por la izquierda de la cámara
        ld hl,(NEWX)
        ld de,(CAMX)
        or a
        sbc hl,de
        jr c,.block
        ld de,10
        sbc hl,de
        jr c,.block
        ; lápida delante (a la altura de pies y del pecho)
        ld hl,(NEWX)
        ld de,9
        ld a,(ADIR)
        or a
        jr z,.r
        ld de,-9
.r:     add hl,de
        ld (PX),hl
        ld hl,(AY)
        dec hl
        dec hl
        ld (PY),hl
        call is_solid
        jr c,.block
        ld hl,(AY)
        ld de,-18
        add hl,de
        ld (PY),hl
        call is_solid
        jr c,.block
        ld hl,(NEWX)
        ld (AX),hl
        ld a,(NEWXF)
        ld (AXF),a
        or a
        ret
.block: scf
        ret

start_jump:
        ld hl,JUMP_VY
        ld (AVY),hl
        ld hl,0
        ld a,(IN_STATE)
        bit B_RIGHT,a
        jr z,.nr
        xor a
        ld (ADIR),a
        ld hl,WALK_SPD
        jr .s
.nr:    bit B_LEFT,a
        jr z,.s
        ld a,1
        ld (ADIR),a
        ld hl,-WALK_SPD
.s:     ld (AVX),hl
        ld a,ST_AIR
        ld (ASTATE),a
        ld bc,$0830
        call beep
        ret

; ------------------------------------------------------------- en el aire
arthur_air:
        ld a,(IN_EDGE)
        bit B_FIRE,a
        call nz,throw_lance
        ; vy += g, con tope
        ld hl,(AVY)
        ld de,GRAVITY
        add hl,de
        bit 7,h
        jr nz,.vok
        ld de,MAX_VY
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,.vok
        ld hl,MAX_VY
.vok:   ld (AVY),hl
        ; y += vy (24 bits)
        ld hl,(AY)
        ld (OLDY),hl
        ld de,(AVY)
        ld a,d
        rla
        sbc a,a
        ld c,a
        ld a,(AYF)
        add a,e
        ld (AYF),a
        ld hl,(AY)
        ld e,d
        ld d,c
        adc hl,de
        ld (AY),hl
        ; x += vx
        ld de,(AVX)
        ld a,d
        or e
        jr z,.nox
        call move_x
        jr nc,.nox
        ld hl,0                 ; chocó: pierde el impulso horizontal
        ld (AVX),hl
.nox:   ; ¿cayó al agua / fuera del mapa?
        ld hl,(AY)
        bit 7,h
        jr nz,.land_chk
        ld de,176+40
        or a
        sbc hl,de
        jp nc,arthur_die
.land_chk:
        ld a,(AVY+1)
        bit 7,a
        ret nz                  ; subiendo: no aterriza
        ld hl,(AX)
        ld (PX),hl
        ld hl,(AY)
        ld (PY),hl
        call tile_surface
        ret nc
        ; aterriza si OLDY <= s <= AY
        ld (TMP16),hl
        ld de,(OLDY)
        or a
        sbc hl,de               ; s - oldy
        bit 7,h
        ret nz
        ld hl,(AY)
        ld de,(TMP16)
        or a
        sbc hl,de               ; ay - s
        bit 7,h
        ret nz
        ld hl,(TMP16)
        ld (AY),hl
        xor a
        ld (AYF),a
        ld (ASTATE),a           ; ST_GROUND
        ld hl,0
        ld (AVY),hl
        ld (AVX),hl
        ret

; ------------------------------------------------------------- escaleras
; Las escaleras miden 32 px de ancho y están alineadas a 32: centro = x|16
ladder_x_ok:                    ; CF=1 si (AX & 31) está entre 6 y 26
        ld a,(AX)
        and 31
        cp 6
        ccf
        ret nc
        cp 27
        ret

snap_ladder:
        ld hl,(AX)
        ld a,l
        and $E0
        or 16
        ld l,a
        ld (AX),hl
        xor a
        ld (AXF),a
        ld a,ST_CLIMB
        ld (ASTATE),a
        ret

try_climb_up:
        call ladder_x_ok
        ret nc
        ld hl,(AX)
        ld (PX),hl
        ld hl,(AY)
        ld (PY),hl
        call get_flags          ; los pies no deben estar ya en la escalera (arriba)
        and FL_LADDER
        ret nz                  ; CF=0
        ld hl,(AY)
        ld de,-8
        add hl,de
        ld (PY),hl
        call get_flags
        and FL_LADDER
        ret z
        call snap_ladder
        scf
        ret

try_climb_down:
        call ladder_x_ok
        ret nc
        ld hl,(AX)
        ld (PX),hl
        ld hl,(AY)
        ld (PY),hl
        call get_flags
        and FL_LADDER
        ret z
        call snap_ladder
        ld hl,(AY)
        inc hl
        inc hl
        ld (AY),hl
        scf
        ret

arthur_climb:
        ld hl,(AX)
        ld (PX),hl
        ld a,(IN_STATE)
        bit B_UP,a
        jr z,.nu
        ld hl,(AY)
        dec hl
        ld (AY),hl
        ld (PY),hl
        ld hl,AANIM
        inc (hl)
        ; arriba: suelo dentro de un stile de escalera y pies por encima
        call tile_surface
        ret nc
        ld a,(LASTFLAGS)
        and FL_LADDER
        ret z
        ld de,(AY)
        ex de,hl                ; hl = ay, de = s
        or a
        sbc hl,de
        jr z,.top
        ret nc
.top:   ld (AY),de
        xor a
        ld (ASTATE),a
        ld (AYF),a
        ret
.nu:    bit B_DOWN,a
        ret z
        ld hl,(AY)
        inc hl
        ld (AY),hl
        ld (PY),hl
        ld hl,AANIM
        inc (hl)
        ; abajo: suelo que no es escalera y pies por debajo
        call tile_surface
        ret nc
        ld a,(LASTFLAGS)
        and FL_LADDER
        ret nz
        ld de,(AY)
        ex de,hl
        or a
        sbc hl,de               ; ay - s
        ret c
        ld (AY),de
        xor a
        ld (ASTATE),a
        ret

; ------------------------------------------------------------- daño y muerte
arthur_hit:
        ld a,(AINV)
        or a
        ret nz
        ld a,(ASTATE)
        cp ST_DEAD
        ret z
        ld a,(AARMOR)
        or a
        jp z,arthur_die
        xor a
        ld (AARMOR),a           ; pierde la armadura
        ld a,120
        ld (AINV),a
        ld hl,-$0300            ; pequeño retroceso
        ld (AVY),hl
        ld hl,-$0100
        ld a,(ADIR)
        or a
        jr z,.k
        ld hl,$0100
.k:     ld (AVX),hl
        ld a,ST_AIR
        ld (ASTATE),a
        ld bc,$1060
        call beep
        ret

arthur_die:
        ld a,ST_DEAD
        ld (ASTATE),a
        xor a
        ld (ADEAD_T),a
        ld bc,$1890
        call beep
        ret

arthur_dead:
        ld hl,ADEAD_T
        inc (hl)
        ld a,(hl)
        cp 120
        ret c
        ld a,2
        ld (GSTATE),a
        ret

; ------------------------------------------------------------- lanzas
throw_lance:
        ld a,(ATHROW)
        cp 4
        ret nc                  ; cadencia
        ld ix,LANCES
        ld b,N_LANCES
.f:     ld a,(ix+0)
        or a
        jr z,.free
        inc ix
        inc ix
        inc ix
        inc ix
        djnz .f
        ret
.free:  ld a,(ADIR)
        inc a
        ld (ix+0),a             ; 1 = derecha, 2 = izquierda
        ld hl,(AX)
        ld de,12
        dec a
        jr z,.r
        ld de,-12
.r:     add hl,de
        ld (ix+1),l
        ld (ix+2),h
        ld a,(ACROUCH)
        or a
        ld a,(AY)
        jr z,.st
        add a,-9                ; agachado: más baja
        jr .y
.st:    add a,-21
.y:     ld (ix+3),a
        ld a,10
        ld (ATHROW),a
        ld bc,$0410
        call beep
        ret

update_lances:
        ld ix,LANCES
        ld b,N_LANCES
.l:     push bc
        ld a,(ix+0)
        or a
        jr z,.next
        ld l,(ix+1)
        ld h,(ix+2)
        ld de,LANCE_SPD
        cp 1
        jr z,.r
        ld de,-LANCE_SPD
.r:     add hl,de
        ld (ix+1),l
        ld (ix+2),h
        ; fuera de la cámara -> desaparece
        ld de,(CAMX)
        or a
        sbc hl,de
        jr c,.kill
        ld de,256
        or a
        sbc hl,de
        jr nc,.kill
        ; choca con una lápida
        ld l,(ix+1)
        ld h,(ix+2)
        ld (PX),hl
        ld l,(ix+3)
        ld h,0
        ld (PY),hl
        call is_solid
        jr c,.kill
        ; choca con un zombi
        call lance_vs_zombies
        jr nc,.next
.kill:  ld (ix+0),0
.next:  inc ix
        inc ix
        inc ix
        inc ix
        pop bc
        djnz .l
        ret
