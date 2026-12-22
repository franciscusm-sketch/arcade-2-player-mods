; ===========================================================================
; hud.asm - marcador (filas 0-1) con la fuente de la ROM del Spectrum
; ===========================================================================
ROMFONT     EQU $3D00

; print_at: HL = texto (0 final), B = fila, C = columna, A = atributo
print_at:
        ld (PATTR),a
.l:     ld a,(hl)
        or a
        ret z
        push hl
        push bc
        call print_char
        pop bc
        pop hl
        inc hl
        inc c
        jr .l

; print_char: A = carácter, B = fila, C = columna, atributo PATTR
print_char:
        sub 32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,ROMFONT
        add hl,de
        ex de,hl                ; DE = glifo
        ld a,b
        and $18
        or $40
        ld h,a
        ld a,b
        and 7
        rrca
        rrca
        rrca
        or c
        ld l,a
        push hl
        ld b,8
.r:     ld a,(de)
        ld (hl),a
        inc de
        inc h
        djnz .r
        pop hl
        ; atributo
        ld a,h
        and $18
        rrca
        rrca
        rrca
        or $58
        ld h,a
        ld a,(PATTR)
        ld (hl),a
        ret

; print_bcd: A = byte BCD, B/C = posición (avanza C en 2)
print_bcd:
        push af
        rrca
        rrca
        rrca
        rrca
        and 15
        add a,'0'
        push bc
        call print_char
        pop bc
        inc c
        pop af
        and 15
        add a,'0'
        push bc
        call print_char
        pop bc
        inc c
        ret

hud_labels:
        ld hl,TXT_HUD
        ld bc,$0000
        ld a,$46                ; amarillo brillante
        call print_at
        ret

draw_hud:
        xor a
        ld (HUD_DIRTY),a
        ld a,$47
        ld (PATTR),a
        ld bc,$0006             ; puntuación
        ld a,(SCORE)
        call print_bcd
        ld a,(SCORE+1)
        call print_bcd
        ld a,(SCORE+2)
        call print_bcd
        ld bc,$0012             ; tiempo m:ss
        ld a,(TIME_M)
        add a,'0'
        call print_char
        ld bc,$0014
        ld a,(TIME_S)
        call print_bcd
        ld bc,$001E             ; vidas
        ld a,(LIVES)
        add a,'0'
        call print_char
        ret

TXT_HUD:    DB "SCORE 000000 TIME 0:00  LIVES 0",0
