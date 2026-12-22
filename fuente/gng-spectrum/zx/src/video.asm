; ===========================================================================
; video.asm - dibujo del fondo (desde el mapa) y de los sprites
;
; Zona de juego: filas de caracteres 2..23 (22 filas = 176 px), 32 columnas.
; El fondo se redibuja entero cuando la cámara cambia de columna (scroll a
; saltos de 8 px). Si no, sólo se restaura lo que había debajo de los
; sprites (buffer "save-under") y se vuelven a pintar.
; ===========================================================================

PLAY_ROW0   EQU 2

; ---------------------------------------------------------------------------
; draw_view: redibuja la zona de juego completa (16 o 17 columnas de stiles x
; 11 filas). Los 8 bytes de cada carácter se copian con POP: la pila apunta a
; los gráficos, así que las interrupciones están desactivadas y no se usa
; CALL/RET dentro (las "subrutinas" vuelven con JP (IY)).
; Coste medido: ~150K T-states (unos 2 frames).
; ---------------------------------------------------------------------------
draw_view:
        di
        ld (DV_SP),sp
        ld hl,(CAMC)
        ld a,l
        and 1
        ld (DV_ODD),a
        srl h
        rr l
        ld (DV_SC),hl           ; columna de stile del mundo
        neg
        ld (DV_X),a             ; x de pantalla del char izquierdo (0 o -1)
        ld hl,DV_ODD
        ld a,16
        add a,(hl)
        ld (DV_NC),a            ; 16 o 17 columnas de stile
.col:   ld hl,(DV_SC)
        ld a,l
        and 1
        ld (DV_SUB),a
        srl h
        rr l
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl               ; columna de bloque * 6
        ld de,LEVELMAP
        add hl,de
        ld (DV_MP),hl
        xor a
        ld (DV_R),a
.row:   ; stile = BLOCKS[ LEVELMAP[col*6 + R/2]*4 + (R&1)*2 + SUB ]
        ld a,(DV_R)
        srl a
        ld hl,(DV_MP)
        add a,l
        ld l,a
        jr nc,.n1
        inc h
.n1:    ld l,(hl)
        ld h,0
        add hl,hl
        add hl,hl
        ld de,BLOCKS
        add hl,de
        ld a,(DV_R)
        and 1
        add a,a
        ld e,a
        ld a,(DV_SUB)
        add a,e
        add a,l
        ld l,a
        jr nc,.n2
        inc h
.n2:    ld a,(hl)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld c,l
        ld b,h                  ; bc = stile*4
        add hl,hl
        add hl,hl
        add hl,hl               ; *32
        ld de,STPIX
        add hl,de
        ld (DV_PX),hl
        ld hl,STATTR
        add hl,bc
        ld (DV_AT),hl
        ; fila de caracteres de arriba: 2 + 2R -> direcciones de las dos filas
        ld a,(DV_R)
        add a,a
        add a,PLAY_ROW0
        ld l,a
        ld h,0
        add hl,hl
        ld de,CHROW
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,(DV_X)
        add a,e
        ld e,a
        ld (DV_T),de            ; píxeles fila de arriba (x)
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,(DV_X)
        add a,e
        ld e,a
        ld (DV_B),de            ; píxeles fila de abajo (x)
        ld a,(DV_R)
        add a,a
        add a,PLAY_ROW0
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(DV_X)
        ld e,a
        rla
        sbc a,a
        ld d,a
        add hl,de
        ld de,$5800
        add hl,de
        ld (DV_A),hl            ; atributo fila de arriba (x)
        ; --- mitad izquierda (si x >= 0)
        ld a,(DV_X)
        bit 7,a
        jr nz,.noL
        ld hl,(DV_AT)
        ld a,(hl)
        ld hl,(DV_A)
        ld (hl),a
        ld hl,(DV_AT)
        inc hl
        inc hl
        ld a,(hl)
        ld hl,(DV_A)
        ld de,32
        add hl,de
        ld (hl),a
        ld sp,(DV_PX)
        ld hl,(DV_T)
        ld iy,.rL1
        jp pop_char
.rL1:   ld hl,(DV_PX)
        ld de,16
        add hl,de
        ld sp,hl
        ld hl,(DV_B)
        ld iy,.noL
        jp pop_char
.noL:   ; --- mitad derecha (si x+1 <= 31)
        ld a,(DV_X)
        inc a
        cp 32
        jr z,.noR
        ld hl,(DV_AT)
        inc hl
        ld a,(hl)
        ld hl,(DV_A)
        inc hl
        ld (hl),a
        ld hl,(DV_AT)
        inc hl
        inc hl
        inc hl
        ld a,(hl)
        ld hl,(DV_A)
        ld de,33
        add hl,de
        ld (hl),a
        ld hl,(DV_PX)
        ld de,8
        add hl,de
        ld sp,hl
        ld hl,(DV_T)
        inc l
        ld iy,.rR1
        jp pop_char
.rR1:   ld hl,(DV_PX)
        ld de,24
        add hl,de
        ld sp,hl
        ld hl,(DV_B)
        inc l
        ld iy,.noR
        jp pop_char
.noR:   ; siguiente fila de stiles
        ld a,(DV_R)
        inc a
        ld (DV_R),a
        cp 11
        jp nz,.row
        ; siguiente columna
        ld hl,(DV_SC)
        inc hl
        ld (DV_SC),hl
        ld a,(DV_X)
        add a,2
        ld (DV_X),a
        ld hl,DV_NC
        dec (hl)
        jp nz,.col
        ld sp,(DV_SP)
        ei
        ret

; pop_char: copia 8 bytes desde la pila a la pantalla HL (8 líneas); vuelve con JP (IY)
pop_char:
        pop de
        ld (hl),e
        inc h
        ld (hl),d
        inc h
        pop de
        ld (hl),e
        inc h
        ld (hl),d
        inc h
        pop de
        ld (hl),e
        inc h
        ld (hl),d
        inc h
        pop de
        ld (hl),e
        inc h
        ld (hl),d
        jp (iy)

; ---------------------------------------------------------------------------
; scroll_view: la cámara se ha movido exactamente 1 columna. Desplaza la zona
; de juego (píxeles y atributos) 8 px y dibuja sólo la columna nueva.
; A = +1 (cámara a la derecha: contenido a la izquierda) o -1.
; Coste: ~110K T-states, sin desactivar interrupciones.
; ---------------------------------------------------------------------------
scroll_view:
        cp 1
        jr nz,.right
        ; --- contenido hacia la izquierda
        ld b,176
        ld ix,ROWTAB+16*2
.ll:    ld l,(ix+0)
        ld h,(ix+1)
        ld e,l
        ld d,h
        inc hl
        push bc
        call ldi31
        pop bc
        inc ix
        inc ix
        djnz .ll
        ld hl,$5800+PLAY_ROW0*32+1
        ld de,$5800+PLAY_ROW0*32
        ld b,22
.la:    push bc
        call ldi31
        inc hl
        inc de
        pop bc
        djnz .la
        ld a,31
        jr .newcol
.right: ; --- contenido hacia la derecha
        ld b,176
        ld ix,ROWTAB+16*2
.rl:    ld a,(ix+0)
        or 31
        ld e,a
        ld d,(ix+1)
        ld l,a
        ld h,d
        dec l
        push bc
        call ldd31
        pop bc
        inc ix
        inc ix
        djnz .rl
        ld hl,$5800+PLAY_ROW0*32+30
        ld de,$5800+PLAY_ROW0*32+31
        ld b,22
.ra:    push bc
        call ldd31
        ld bc,63
        add hl,bc
        ex de,hl
        add hl,bc
        ex de,hl
        pop bc
        djnz .ra
        xor a
.newcol:
        ; dibujar la columna de pantalla A con la columna de mundo CAMC+A
        ld (CX),a
        ld e,a
        ld d,0
        ld hl,(CAMC)
        add hl,de
        ld (WC),hl
        jp draw_column

; draw_column: columna de pantalla CX <- columna de mundo WC (11 stiles)
draw_column:
        ld hl,(WC)
        ld a,l
        and 1
        ld (COLOFS),a           ; 0 = char izquierdo del stile, 1 = derecho
        ld a,l
        and 2
        rrca
        ld (SSEL),a             ; stile izquierdo o derecho del bloque
        srl h
        rr l
        srl h
        rr l
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl               ; *6
        ld de,LEVELMAP
        add hl,de
        ld (MPTR),hl
        xor a
        ld (CY),a
.st:    ; stile de la fila CY/2
        ld a,(CY)
        rrca
        rrca
        and $3F                 ; CY/4 = fila de bloque
        ld hl,(MPTR)
        add a,l
        ld l,a
        jr nc,.n1
        inc h
.n1:    ld l,(hl)
        ld h,0
        add hl,hl
        add hl,hl
        ld de,BLOCKS
        add hl,de
        ld a,(CY)
        and 2                   ; stile de arriba o de abajo del bloque -> +2
        ld e,a
        ld a,(SSEL)
        add a,e
        add a,l
        ld l,a
        jr nc,.n2
        inc h
.n2:    ld a,(hl)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        push hl                 ; stile*4
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,STPIX
        add hl,de
        ld a,(COLOFS)
        rlca
        rlca
        rlca
        add a,l
        ld l,a                  ; + 8 si es el char derecho
        ld (SRC),hl
        pop hl
        ld de,STATTR
        add hl,de
        ld a,(COLOFS)
        add a,l
        ld l,a
        jr nc,.n3
        inc h
.n3:    ld (ASRC),hl
        ; char de arriba
        ld a,(CY)
        call char_addr
        ld bc,(ASRC)
        ld a,(bc)
        ld (de),a
        ld de,(SRC)
        call copy_char
        ; char de abajo
        ld a,(CY)
        inc a
        call char_addr
        ld bc,(ASRC)
        inc bc
        inc bc
        ld a,(bc)
        ld (de),a
        ld de,(SRC)
        ld a,e
        add a,16
        ld e,a
        call copy_char
        ld a,(CY)
        add a,2
        ld (CY),a
        cp 22
        jp nz,.st
        ret

; char_addr: A = fila de la zona de juego (0..21), columna CX
;            -> HL = dirección de píxeles, DE = dirección de atributo
char_addr:
        add a,PLAY_ROW0
        ld c,a
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(CX)
        add a,l
        ld l,a
        ld a,h
        add a,$58
        ld d,a
        ld e,l
        ld a,c
        and $18
        or $40
        ld h,a
        ld a,c
        and 7
        rrca
        rrca
        rrca
        ld l,a
        ld a,(CX)
        or l
        ld l,a
        ret

; copy_char: DE = 8 bytes (alineados a 8) -> pantalla HL (8 líneas)
copy_char:
        ld b,7
.l:     ld a,(de)
        ld (hl),a
        inc e
        inc h
        djnz .l
        ld a,(de)
        ld (hl),a
        ret

; 31 LDI / 31 LDD desenrollados
ldi31:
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
ldd31:
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ldd
        ret

; ===========================================================================
; SPRITES
; ===========================================================================

; restore_sprites: deshace los sprites dibujados (en orden inverso)
; Cada entrada del buffer: dirección (2) + 5 bytes
restore_sprites:
        ld hl,(SAVEPTR)
.l:     ld de,SAVEBUF
        or a
        push hl
        sbc hl,de
        pop hl
        jr z,.end
        ld de,-7
        add hl,de
        push hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ldi
        ldi
        ldi
        ldi
        ldi
        pop hl
        jr .l
.end:   ld (SAVEPTR),hl
        ret

; ---------------------------------------------------------------------------
; draw_sprite: SP_FRAME, SP_X (16 bits, píxel izquierdo de la caja de 32),
;              SP_Y (16 bits, línea superior en la zona de juego),
;              SP_FLIP (0/1), SP_INK (0-7, o $FF = no tocar atributos)
; La caja debe caber entera en horizontal (0 <= x <= 216); si no, no se pinta.
; Desplazamiento con tablas: SHTAB + 512*(s-1): página par = b>>s,
; página impar = b<<(8-s). Cada byte fuente: (m, d) con m = 1 donde hay
; sprite. Pantalla = (pantalla AND NOT m) OR d.
; Coste: ~150 T por byte y fila (+~250 T por fila).
; ---------------------------------------------------------------------------
draw_sprite:
        ld hl,(SP_X)
        ld a,h
        or a
        ret nz
        ld a,l
        cp 217
        ret nc
        push ix
        push iy
        and 7
        ld (SHIFT),a
        ld a,l
        rrca
        rrca
        rrca
        and 31
        ld (BX),a
        ld a,(SP_FLIP)
        or a
        ld a,(SP_FRAME)
        jr z,.nf
        add a,N_FRAMES
.nf:    ld l,a
        ld h,0
        add hl,hl
        ld de,SPRITE_TABLE
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl                ; HL = frame
        ld c,(hl)               ; yoff
        inc hl
        ld b,(hl)               ; alto
        inc hl
        ld a,(BX)
        add a,(hl)              ; + bytes vacíos a la izquierda
        ld (BX),a
        inc hl
        ld a,(hl)
        ld (SP_NB),a
        add a,a
        ld (SP_STRIDE),a
        inc hl
        ld (FPTR),hl
        ld hl,(SP_Y)
        ld e,c
        ld d,0
        add hl,de
        ld (ROWY),hl
        ld (TOPY),hl
        ld a,b
        ld (SP_H),a
        ld a,(SHIFT)
        dec a
        add a,a
        add a,SHTAB/256
        ld (SHPAGE),a
.row:   push bc
        ld hl,(ROWY)
        ld a,h
        or a
        jr nz,.skip
        ld a,l
        cp 176
        jr nc,.skip
        add a,16
        ld l,a
        ld h,0
        add hl,hl
        ld de,ROWTAB
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld a,(BX)
        add a,l
        ld l,a
        call save5
        ld de,(FPTR)
        ld a,(SP_NB)
        ld iyl,a
        ld a,(SHIFT)
        or a
        jr nz,.sh
.f0:    ld a,(de)               ; --- sin desplazamiento
        inc de
        cpl
        and (hl)
        ld c,a
        ld a,(de)
        inc de
        or c
        ld (hl),a
        inc l
        dec iyl
        jr nz,.f0
        jr .done
.skip:  ld hl,(FPTR)
        ld a,(SP_STRIDE)
        add a,l
        ld l,a
        jr nc,.sk
        inc h
.sk:    ld (FPTR),hl
        jr .next
.sh:    ld a,(SHPAGE)           ; --- con desplazamiento
        ld b,a
        xor a
        ld ixh,a
        ld ixl,a
.by:    ld a,(de)               ; máscara
        inc de
        ld c,a
        ld a,(bc)
        or ixh
        cpl
        and (hl)
        ld (hl),a
        inc b
        ld a,(bc)
        ld ixh,a
        dec b
        ld a,(de)               ; dato
        inc de
        ld c,a
        ld a,(bc)
        or ixl
        or (hl)
        ld (hl),a
        inc b
        ld a,(bc)
        ld ixl,a
        dec b
        inc l
        dec iyl
        jr nz,.by
        ld a,ixh                ; último byte: lo que sobra por la derecha
        cpl
        and (hl)
        or ixl
        ld (hl),a
.done:  ld (FPTR),de
.next:  ld hl,(ROWY)
        inc hl
        ld (ROWY),hl
        pop bc
        dec b
        jp nz,.row
        pop iy
        pop ix
        ld a,(SP_INK)
        cp $FF
        ret z
        jp sprite_attrs

; save5: guarda HL y los 5 bytes de pantalla en el buffer (conserva HL)
save5:
        push hl
        ex de,hl
        ld hl,(SAVEPTR)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ex de,hl                ; DE = destino en buffer, HL = pantalla
        ldi
        ldi
        ldi
        ldi
        ldi
        ld (SAVEPTR),de
        pop hl
        ret

; sprite_attrs: pone tinta SP_INK en las celdas cubiertas (conserva papel/brillo)
sprite_attrs:
        ld hl,(TOPY)
        ; primera fila de caracteres (con recorte)
        bit 7,h
        jr z,.p
        ld hl,0
.p:     ld a,h
        or a
        ret nz
        ld a,l
        cp 176
        ret nc
        rrca
        rrca
        rrca
        and 31
        ld (AR0),a
        ld hl,(TOPY)
        ld a,(SP_H)
        ld e,a
        ld d,0
        add hl,de
        dec hl                  ; última línea
        bit 7,h
        ret nz
        ld a,h
        or a
        jr nz,.cl
        ld a,l
        cp 176
        jr c,.ok
.cl:    ld a,175
.ok:    rrca
        rrca
        rrca
        and 31
        ld (AR1),a
        ld a,(AR0)
.r:     push af
        add a,PLAY_ROW0
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(BX)
        add a,l
        ld l,a
        ld a,h
        add a,$58
        ld h,a
        call save5
        ld a,(SP_INK)
        ld c,a
        ld b,5
.c:     ld a,(hl)
        and $F8
        or c
        ld (hl),a
        inc l
        djnz .c
        pop af
        ld hl,AR1
        cp (hl)
        ret z
        inc a
        jr .r

; ---------------------------------------------------------------------------
; draw_objects: lanzas, zombis y Arthur (en ese orden: Arthur delante)
; ---------------------------------------------------------------------------
draw_objects:
        ; --- zombis
        ld iy,ZOMBIES
        ld b,N_ZOMBIES
.zl:    push bc
        ld a,(iy+Z_ST)
        or a
        jr z,.zn
        ld l,(iy+Z_X)
        ld h,(iy+Z_X+1)
        ld e,(iy+Z_Y)
        ld d,(iy+Z_Y+1)
        call set_sprite_pos
        ld a,(iy+Z_DIR)
        ld (SP_FLIP),a
        ld a,5                  ; cian
        ld (SP_INK),a
        ld a,(iy+Z_ST)
        cp 1
        jr nz,.zw
        ; saliendo: frame de salida, hundido en el suelo según el tiempo
        ld a,40
        sub (iy+Z_T)
        srl a
        ld e,a
        ld d,0
        ld hl,(SP_Y)
        add hl,de
        ld (SP_Y),hl
        ld a,F_ZRISE
        jr .zd
.zw:    cp 2
        jr nz,.zdie
        ld a,(iy+Z_ANIM)
        rrca
        rrca
        rrca
        rrca
        and 3
        cp 3
        jr nz,.za
        ld a,1
.za:    add a,F_ZOMB0
        jr .zd
.zdie:  ld a,(iy+Z_T)
        srl a
        srl a
        srl a
        add a,F_PUFF0
        ld b,a
        ld a,2                  ; rojo
        ld (SP_INK),a
        ld a,b
.zd:    ld (SP_FRAME),a
        call draw_sprite
.zn:    ld de,ZSIZE
        add iy,de
        pop bc
        djnz .zl
        ; --- lanzas
        ld ix,LANCES
        ld b,N_LANCES
.ll:    push bc
        ld a,(ix+0)
        or a
        jr z,.ln
        dec a
        ld (SP_FLIP),a
        ld l,(ix+1)
        ld h,(ix+2)
        ld e,(ix+3)
        ld d,0
        ld bc,24                ; caja de 16: la lanza queda centrada en Y
        ex de,hl
        add hl,bc
        ex de,hl
        call set_sprite_pos
        ld a,F_LANCE
        ld (SP_FRAME),a
        ld a,7
        ld (SP_INK),a
        call draw_sprite
.ln:    inc ix
        inc ix
        inc ix
        inc ix
        pop bc
        djnz .ll
        ; --- Arthur
        ld a,(AINV)
        and 2
        ret nz                  ; parpadeo mientras es invulnerable
        ld hl,(AX)
        ld de,(AY)
        inc de
        call set_sprite_pos
        ld a,(ADIR)
        ld (SP_FLIP),a
        ld a,7
        ld (SP_INK),a
        call arthur_frame
        ld (SP_FRAME),a
        jp draw_sprite

; set_sprite_pos: HL = X centro mundo, DE = Y pies -> SP_X, SP_Y de la caja 32x32
set_sprite_pos:
        push de
        ld de,(CAMX)
        or a
        sbc hl,de
        ld de,-16
        add hl,de
        ld (SP_X),hl
        pop hl
        ld de,-32
        add hl,de
        ld (SP_Y),hl
        ret

; arthur_frame: devuelve en A el frame según el estado
arthur_frame:
        ld a,(ASTATE)
        cp ST_DEAD
        jr nz,.alive
        ld a,(ADEAD_T)
        cp 40
        ld a,F_SKEL0
        ret c
        ld a,F_SKEL1
        ret
.alive: call .base
        ld b,a
        ld a,(AARMOR)
        or a
        ld a,b
        ret nz
        add a,F_N_STAND-F_A_STAND
        ret
.base:  ld a,(ASTATE)
        cp ST_CLIMB
        jr nz,.nc
        ld a,(AY)
        and 8
        rrca
        rrca
        rrca
        ld (SP_FLIP),a
        ld a,F_A_CLIMB
        ret
.nc:    cp ST_AIR
        jr nz,.gr
        ld hl,(AVX)
        ld a,h
        or l
        ld a,F_A_JUMP
        ret z
        ld a,F_A_JUMPF
        ret
.gr:    ld a,(ATHROW)
        or a
        jr z,.nt
        ld b,a
        ld a,(ACROUCH)
        or a
        ld a,b
        jr nz,.ct
        cp 6
        ld a,F_A_THROW1
        ret c
        ld a,F_A_THROW0
        ret
.ct:    cp 6
        ld a,F_A_CTHROW1
        ret c
        ld a,F_A_CTHROW0
        ret
.nt:    ld a,(ACROUCH)
        or a
        ld a,F_A_CROUCH
        ret nz
        ld a,(AWALK)
        or a
        ld a,F_A_STAND
        ret z
        ld a,(AANIM)
        rrca
        rrca
        and 7                   ; 0..7 -> ciclo 0 1 2 3 2 1 0 1...
        ld hl,WALK_CYCLE
        add a,l
        ld l,a
        jr nc,.w
        inc h
.w:     ld a,(hl)
        ret

WALK_CYCLE: DB F_A_WALK0,F_A_WALK1,F_A_WALK2,F_A_WALK3,F_A_WALK2,F_A_WALK1,F_A_WALK0,F_A_WALK1
