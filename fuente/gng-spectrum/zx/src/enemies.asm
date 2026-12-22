; ===========================================================================
; enemies.asm - zombis
;
; Estructura de cada zombi (ZSIZE bytes, apuntada por IY):
;   +0 estado: 0 libre, 1 saliendo de la tierra, 2 andando, 3 muriendo
;   +1,+2 X (centro)   +3 fracción X   +4,+5 Y (pies)   +6 dirección (0 der, 1 izq)
;   +7 temporizador    +8,+9 vida restante (frames)    +10 animación
; ===========================================================================
Z_ST    EQU 0
Z_X     EQU 1
Z_XF    EQU 3
Z_Y     EQU 4
Z_DIR   EQU 6
Z_T     EQU 7
Z_LIFE  EQU 8
Z_ANIM  EQU 10

update_zombies:
        ld iy,ZOMBIES
        ld b,N_ZOMBIES
.l:     push bc
        ld a,(iy+Z_ST)
        or a
        jr z,.next
        cp 1
        jr z,.rise
        cp 2
        jr z,.walk
        ; muriendo
        inc (iy+Z_T)
        ld a,(iy+Z_T)
        cp 18
        jr c,.next
        ld (iy+Z_ST),0
        jr .next
.rise:  inc (iy+Z_T)
        ld a,(iy+Z_T)
        cp 40
        jr c,.next
        ld (iy+Z_ST),2
        ld (iy+Z_LIFE),0
        ld (iy+Z_LIFE+1),2      ; 512 frames
        call face_arthur
        jr .next
.walk:  call zombie_walk
.next:  ld de,ZSIZE
        add iy,de
        pop bc
        djnz .l
        ret

face_arthur:
        ld l,(iy+Z_X)
        ld h,(iy+Z_X+1)
        ld de,(AX)
        or a
        sbc hl,de
        ld a,0
        jr c,.r
        inc a
.r:     ld (iy+Z_DIR),a
        ret

zombie_walk:
        ; vida
        ld l,(iy+Z_LIFE)
        ld h,(iy+Z_LIFE+1)
        dec hl
        ld (iy+Z_LIFE),l
        ld (iy+Z_LIFE+1),h
        ld a,h
        or l
        jp z,.free
        inc (iy+Z_ANIM)
        ; lejos de la cámara -> desaparece
        ld l,(iy+Z_X)
        ld h,(iy+Z_X+1)
        ld de,(CAMX)
        or a
        sbc hl,de
        jr c,.cfar
        ld de,256+48
        or a
        sbc hl,de
        jp nc,.free
        jr .mv
.cfar:  ld de,-48
        or a
        sbc hl,de
        jp c,.free
.mv:    ; nueva X
        ld de,ZOMB_SPD
        ld a,(iy+Z_DIR)
        or a
        jr z,.r
        ld de,-ZOMB_SPD
.r:     ld a,d
        rla
        sbc a,a
        ld b,a
        ld a,(iy+Z_XF)
        add a,e
        ld c,a
        ld l,(iy+Z_X)
        ld h,(iy+Z_X+1)
        ld e,d
        ld d,b
        adc hl,de
        ld (NEWX),hl
        ld (PX),hl
        ld l,(iy+Z_Y)
        ld h,(iy+Z_Y+1)
        ld (PY),hl
        push bc
        call find_ground
        pop bc
        jr nc,.turn
        ; sigue el suelo
        ld (iy+Z_Y),l
        ld (iy+Z_Y+1),h
        ld hl,(NEWX)
        ld (iy+Z_X),l
        ld (iy+Z_X+1),h
        ld (iy+Z_XF),c
        jr .hit
.turn:  ld a,(iy+Z_DIR)
        xor 1
        ld (iy+Z_DIR),a
.hit:   ; contacto con Arthur: |dx| < 13 y |dy| < 24
        ld l,(iy+Z_X)
        ld h,(iy+Z_X+1)
        ld de,(AX)
        or a
        sbc hl,de
        ld de,13
        add hl,de
        ld a,h
        or a
        ret nz
        ld a,l
        cp 26
        ret nc
        ld l,(iy+Z_Y)
        ld h,(iy+Z_Y+1)
        ld de,(AY)
        or a
        sbc hl,de
        ld de,24
        add hl,de
        ld a,h
        or a
        ret nz
        ld a,l
        cp 48
        ret nc
        jp arthur_hit
.free:  ld (iy+Z_ST),0
        ret

; ---------------------------------------------------------------------------
; lance_vs_zombies: IX = lanza. CF=1 si ha dado a un zombi (y lo mata)
; ---------------------------------------------------------------------------
lance_vs_zombies:
        ld iy,ZOMBIES
        ld b,N_ZOMBIES
.l:     ld a,(iy+Z_ST)
        cp 2
        jr nz,.next
        ; |lx - zx| < 12
        ld l,(ix+1)
        ld h,(ix+2)
        ld e,(iy+Z_X)
        ld d,(iy+Z_X+1)
        or a
        sbc hl,de
        ld de,12
        add hl,de
        ld a,h
        or a
        jr nz,.next
        ld a,l
        cp 24
        jr nc,.next
        ; ly entre zy-30 y zy
        ld a,(iy+Z_Y)
        sub (ix+3)
        jr c,.next
        cp 31
        jr nc,.next
        ; ¡tocado!
        ld (iy+Z_ST),3
        ld (iy+Z_T),0
        push bc
        ld a,$01                ; 100 puntos
        call add_score
        ld bc,$0C20
        call beep
        pop bc
        scf
        ret
.next:  ld de,ZSIZE
        add iy,de
        djnz .l
        or a
        ret

; ---------------------------------------------------------------------------
; spawn_zombies: de vez en cuando sale un zombi de la tierra cerca de Arthur
; ---------------------------------------------------------------------------
spawn_zombies:
        ld a,(ASTATE)
        cp ST_DEAD
        ret z
        ld hl,SPAWN_T
        dec (hl)
        ret nz
        call random
        and 63
        add a,50
        ld (SPAWN_T),a
        ; sólo dentro de alguna zona de zombis (ZONES: n, n x (x1, x2))
        ld hl,ZONES
        ld b,(hl)
        inc hl
        ld a,b
        or a
        ret z
.zl:    ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ld hl,(AX)
        or a
        sbc hl,de               ; AX - x1
        pop hl
        jr c,.zskip
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ld hl,(AX)
        or a
        sbc hl,de               ; AX - x2
        pop hl
        jr c,.inzone
        jr .znext
.zskip: inc hl
        inc hl
.znext: djnz .zl
        ret
.inzone:
        ; hueco libre (máximo 3 activos)
        ld iy,ZOMBIES
        ld b,N_ZOMBIES
        ld c,0
        ld ix,0
.f:     ld a,(iy+Z_ST)
        or a
        jr z,.fr
        inc c
        jr .fn
.fr:    push iy
        pop ix                  ; ix = último hueco libre
.fn:    ld de,ZSIZE
        add iy,de
        djnz .f
        ld a,c
        cp 3
        ret nc
        push ix
        pop iy
        ld a,iyh
        or iyl
        ret z
        ; posición: Arthur +- (40..167)
        call random
        and 127
        add a,40
        ld e,a
        ld d,0
        ld a,(RNG+1)
        and 1
        ld hl,(AX)
        jr z,.ahead
        or a
        sbc hl,de
        jr .px
.ahead: add hl,de
.px:    ; dentro de la pantalla: CAMX+24 .. CAMX+232
        ld (NEWX),hl
        ld de,(CAMX)
        or a
        sbc hl,de
        jr c,.no
        ld a,h
        or a
        jr nz,.no
        ld a,l
        cp 24
        jr c,.no
        cp 232
        jr nc,.no
        ; buscar un suelo de arriba a abajo; preferir el de la altura de Arthur
        ld hl,(NEWX)
        ld (PX),hl
        ld hl,$FFFF
        ld (TMP16),hl           ; mejor superficie encontrada
        ld b,11
        ld hl,8
.s:     push bc
        push hl
        ld (PY),hl
        call tile_surface
        jr nc,.sn
        ld a,(LASTFLAGS)
        and FL_SOLID|FL_LADDER
        jr nz,.sn
        ld (TMP16),hl
        ; si está a menos de 40 px de los pies de Arthur nos vale
        ld de,(AY)
        or a
        sbc hl,de
        ld de,40
        add hl,de
        ld a,h
        or a
        jr nz,.sn
        ld a,l
        cp 80
        jr c,.found
.sn:    pop hl
        ld de,16
        add hl,de
        pop bc
        djnz .s
        jr .chk
.found: pop hl
        pop bc
.chk:   ld hl,(TMP16)
        ld a,h
        cp $FF
        ret z
        ld (iy+Z_Y),l
        ld (iy+Z_Y+1),h
        ld hl,(NEWX)
        ld (iy+Z_X),l
        ld (iy+Z_X+1),h
        ld (iy+Z_XF),0
        ld (iy+Z_T),0
        ld (iy+Z_ANIM),0
        ld (iy+Z_ST),1
        ret
.no:    ret
