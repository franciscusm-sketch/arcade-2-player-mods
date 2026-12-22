; ===========================================================================
;  GHOSTS'N GOBLINS - Nivel 1 (cementerio + bosque) - ZX Spectrum 48K
;  Port a partir de los datos de la recreativa (Capcom 1985, set gngb)
;
;  Ensamblar:  python tools/z80asm.py zx/src/gng48.asm zx/build/gng48.bin
;  Empaquetar: python tools/make_tap.py   (genera .tap y .sna)
;
;  Controles: O izquierda  P derecha  Q arriba (escalera)  A abajo/agacharse
;             ESPACIO saltar   M disparar lanza
;
;  Mapa de memoria:
;    $4000-$5AFF  pantalla
;    $6000-...    código + datos (este fichero)
;    $FC00-$FCFF  tabla de espejo de bits (para sprites mirando a la izquierda)
;    $FD00-$FDFC  pila
;    $FDFD        JP isr  (vector IM2)
;    $FE00-$FF00  tabla de vectores IM2 (257 x $FD)
;
;  Coordenadas:
;    mundo X  : 0..3583 píxeles (16 bits).  Y "banda": 0..175 = líneas 64..239
;               del arcade; es la zona de juego (filas de pantalla 2..23).
;    Arthur/zombis: X = centro, Y = pies.
;    Cámara   : CAMC = columna de caracteres del mundo que se ve en la columna 0
;               (scroll a saltos de 8 píxeles).
; ===========================================================================

        INCLUDE "../data/level_info.asm"

SHTAB       EQU $EE00       ; 7 x 2 páginas de tablas de desplazamiento
MIRROR      EQU $FC00
STACK_TOP   EQU $FDFC
ISR_JP      EQU $FDFD
IM2_TABLE   EQU $FE00

; bits de entrada
B_RIGHT     EQU 0
B_LEFT      EQU 1
B_DOWN      EQU 2
B_UP        EQU 3
B_FIRE      EQU 4
B_JUMP      EQU 5

; flags de stile (ver tools/build_zx_level.py)
FL_HMASK    EQU $1F
FL_LADDER   EQU $20
FL_SOLID    EQU $40

; estados de Arthur
ST_GROUND   EQU 0
ST_AIR      EQU 1
ST_CLIMB    EQU 2
ST_DEAD     EQU 3

; física (unidades 8.8, por frame de 50 Hz; arcade x1.2 en velocidad)
WALK_SPD    EQU $015A       ; 1.35 px/frame
JUMP_VY     EQU -$051A      ; 5.1 px/frame hacia arriba
GRAVITY     EQU $0058       ; 0.344 px/frame^2
MAX_VY      EQU $0600
LANCE_SPD   EQU 6
ZOMB_SPD    EQU $0070       ; 0.44 px/frame

N_LANCES    EQU 3
N_ZOMBIES   EQU 4
ZSIZE       EQU 12          ; bytes por zombi

; START_X y START_Y vienen de ../data/level_objs.asm
; CHECK_X (punto de control), GOAL_X (meta) y ZONES (zonas de zombis) vienen de
; ../data/level_objs.asm, generado desde la ROM o desde un proyecto del editor.
CAM_OFS     EQU 120         ; Arthur se mantiene a ~120 px del borde izquierdo
MAXCAMC     EQU (LEVEL_W-256)/8

        ORG $6000

; ---------------------------------------------------------------------------
START:
        di
        ld sp,STACK_TOP
        call init_system
        jp new_game

; ---------------------------------------------------------------------------
; init_system: interrupciones IM2, tablas, pantalla
; ---------------------------------------------------------------------------
init_system:
        ; tabla IM2: 257 bytes a $FD -> el vector siempre es $FDFD
        ld hl,IM2_TABLE
        ld de,IM2_TABLE+1
        ld bc,256
        ld (hl),$FD
        ldir
        ld a,$C3                ; JP isr
        ld (ISR_JP),a
        ld hl,isr
        ld (ISR_JP+1),hl
        ld a,IM2_TABLE/256
        ld i,a
        im 2
        ; tabla de espejo: MIRROR[n] = n con los bits invertidos
        ld hl,MIRROR
.mir:   ld a,l
        ld b,8
        ld c,0
.mb:    rra
        rl c
        djnz .mb
        ld (hl),c
        inc l
        jr nz,.mir
        ; tabla de direcciones de fila de píxeles (192 filas)
        ld ix,ROWTAB
        ld b,0                  ; y
.rt:    ld a,b
        and $C0
        rrca
        rrca
        rrca
        or $40
        ld h,a                  ; $40 | (y&$C0)>>3
        ld a,b
        and 7
        or h
        ld h,a                  ; + (y&7)
        ld a,b
        and $38
        rlca
        rlca
        ld l,a                  ; (y&$38)<<2
        ld (ix+0),l
        ld (ix+1),h
        inc ix
        inc ix
        inc b
        ld a,b
        cp 192
        jr nz,.rt
        ; direcciones de las 24 filas de caracteres
        ld ix,CHROW
        ld b,0
.cr:    ld a,b
        and $18
        or $40
        ld (ix+1),a
        ld a,b
        and 7
        rrca
        rrca
        rrca
        ld (ix+0),a
        inc ix
        inc ix
        inc b
        ld a,b
        cp 24
        jr nz,.cr
        ; tablas de desplazamiento: para s = 1..7
        ;   SHTAB+512*(s-1)+n     = n >> s
        ;   SHTAB+512*(s-1)+256+n = (n << (8-s)) AND 255
        ld h,SHTAB/256
        ld c,1                  ; s
.ts:    ld l,0
.tn:    ld a,l
        ld b,c
.t1:    srl a
        djnz .t1
        ld (hl),a
        inc h
        ld a,8
        sub c
        ld b,a
        ld a,l
.t2:    add a,a
        djnz .t2
        ld (hl),a
        dec h
        inc l
        jr nz,.tn
        inc h
        inc h
        inc c
        ld a,c
        cp 8
        jr nz,.ts
        call cls
        xor a
        out ($FE),a
        ei
        ret

; ---------------------------------------------------------------------------
isr:
        push af
        push hl
        ld hl,(FRAMES)
        inc hl
        ld (FRAMES),hl
        pop hl
        pop af
        ei
        reti

; ---------------------------------------------------------------------------
cls:
        ld hl,$4000
        ld de,$4001
        ld bc,6143
        ld (hl),0
        ldir
        ld hl,$5800
        ld de,$5801
        ld bc,767
        ld (hl),7
        ldir
        ret

; ---------------------------------------------------------------------------
; Partida y nivel
; ---------------------------------------------------------------------------
new_game:
        ld a,3
        ld (LIVES),a
        xor a
        ld (SCORE),a
        ld (SCORE+1),a
        ld (SCORE+2),a
        ld (CHECKPT),a
        ld hl,$1234
        ld (RNG),hl
restart_level:
        di
        ld sp,STACK_TOP
        ei
        call cls
        call clear_objects
        ld hl,START_X
        ld a,(CHECKPT)
        or a
        jr z,.nc
        ld hl,CHECK_X
.nc:    ld (AX),hl
        ld hl,0
        ld (AVX),hl
        ld (AVY),hl
        xor a
        ld (AXF),a
        ld (AYF),a
        ld (ADIR),a
        ld (AINV),a
        ld (ATHROW),a
        ld (AANIM),a
        ld (ACROUCH),a
        ld (AWALK),a
        ld (GSTATE),a
        ld (IN_STATE),a
        ld a,1
        ld (AARMOR),a
        ld a,ST_AIR
        ld (ASTATE),a
        ld hl,START_Y           ; cae desde arriba hasta el suelo
        ld (AY),hl
        ld a,$02
        ld (TIME_M),a
        xor a
        ld (TIME_S),a
        ld a,50
        ld (TIME_F),a
        ld a,40
        ld (SPAWN_T),a
        call update_camera
        ld a,1
        ld (FULLDRAW),a
        ld hl,SAVEBUF
        ld (SAVEPTR),hl
        call hud_labels
        ld a,1
        ld (HUD_DIRTY),a
        ld hl,(FRAMES)
        ld (LAST_FRAMES),hl
        ; cae al bucle principal

; ---------------------------------------------------------------------------
; Bucle principal: lógica a 50 Hz (con recuperación de frames perdidos),
; dibujo tan rápido como se pueda.
; ---------------------------------------------------------------------------
game_loop:
.wait:  ld hl,(FRAMES)
        ld de,(LAST_FRAMES)
        or a
        sbc hl,de
        jr nz,.go
        halt
        jr .wait
.go:    ld a,h
        or a
        jr nz,.cap
        ld a,l
        cp 4
        jr c,.n
.cap:   ld a,3
.n:     ld (NSTEPS),a
        ld hl,(FRAMES)
        ld (LAST_FRAMES),hl
.step:  call read_input
        call update_arthur
        call update_lances
        call update_zombies
        call spawn_zombies
        call update_timer
        ld hl,TICK
        inc (hl)
        ld a,(NSTEPS)
        dec a
        ld (NSTEPS),a
        jr nz,.step
        call update_camera
        ; --- dibujo
        ld a,(FULLDRAW)
        or a
        jr z,.nofull
        xor a
        ld (FULLDRAW),a
        ld hl,(CAMC)
        ld (DRAWN_CAMC),hl
        ld hl,SAVEBUF
        ld (SAVEPTR),hl
        call draw_view
        jr .spr
.nofull:
        call restore_sprites
        ld hl,(CAMC)
        ld de,(DRAWN_CAMC)
        or a
        sbc hl,de
        jr z,.spr
        ld de,(CAMC)
        ld (DRAWN_CAMC),de
        ; diferencia de 1 columna -> scroll; si no -> redibujado completo
        ld a,h
        or a
        jr nz,.neg
        ld a,l
        cp 1
        jr nz,.full
        call scroll_view
        jr .spr
.neg:   ld a,h
        inc a
        jr nz,.full
        ld a,l
        cp $FF
        jr nz,.full
        call scroll_view
        jr .spr
.full:  call draw_view
.spr:   call draw_objects
        ld a,(HUD_DIRTY)
        or a
        call nz,draw_hud
        ; --- transiciones de estado
        ld a,(GSTATE)
        cp 1
        jp z,level_clear
        cp 2
        jp z,lose_life
        jp game_loop

; Arthur ha muerto y terminó la animación
lose_life:
        ld hl,LIVES
        dec (hl)
        jp z,game_over
        jp restart_level

game_over:
        ld hl,TXT_GAMEOVER
        ld bc,$0B0B
        ld a,$46
        call print_at
        ld b,150
.w:     halt
        djnz .w
        jp new_game

level_clear:
        ld hl,TXT_CLEAR
        ld bc,$0B0A
        ld a,$46
        call print_at
        ld b,200
.w:     halt
        djnz .w
        xor a
        ld (CHECKPT),a
        jp restart_level

; ---------------------------------------------------------------------------
clear_objects:
        ld hl,LANCES
        ld b,N_LANCES*4
.l:     ld (hl),0
        inc hl
        djnz .l
        ld hl,ZOMBIES
        ld b,N_ZOMBIES*ZSIZE
.z:     ld (hl),0
        inc hl
        djnz .z
        ret

; ---------------------------------------------------------------------------
; Entrada: teclado (O P Q A ESPACIO M)
; ---------------------------------------------------------------------------
read_input:
        ld c,0
        ld a,$DF                ; Y U I O P
        in a,($FE)
        rra
        jr c,.np
        set B_RIGHT,c
.np:    rra
        jr c,.no
        set B_LEFT,c
.no:    ld a,$FB                ; Q W E R T
        in a,($FE)
        rra
        jr c,.nq
        set B_UP,c
.nq:    ld a,$FD                ; A S D F G
        in a,($FE)
        rra
        jr c,.na
        set B_DOWN,c
.na:    ld a,$7F                ; ESPACIO SYM M N B
        in a,($FE)
        rra
        jr c,.ns
        set B_JUMP,c
.ns:    rra
        rra
        jr c,.nm
        set B_FIRE,c
.nm:    ld a,(IN_STATE)
        cpl
        and c
        ld (IN_EDGE),a
        ld a,c
        ld (IN_STATE),a
        ret

; ---------------------------------------------------------------------------
; Número aleatorio (xorshift 16 bits) -> A
; ---------------------------------------------------------------------------
random:
        ld hl,(RNG)
        ld a,h
        rra
        ld a,l
        rra
        xor h
        ld h,a
        ld a,l
        rra
        ld a,h
        rra
        xor l
        ld l,a
        xor h
        ld h,a
        ld (RNG),hl
        ret

; ---------------------------------------------------------------------------
; Tiempo: 2:00 cuenta atrás
; ---------------------------------------------------------------------------
update_timer:
        ld a,(ASTATE)
        cp ST_DEAD
        ret z
        ld hl,TIME_F
        dec (hl)
        ret nz
        ld (hl),50
        ld a,1
        ld (HUD_DIRTY),a
        ld a,(TIME_S)
        or a
        jr nz,.s
        ld a,(TIME_M)
        or a
        jp z,arthur_die         ; se acabó el tiempo
        dec a
        ld (TIME_M),a
        ld a,$60
.s:     sub 1
        daa
        ld (TIME_S),a
        ret

; ---------------------------------------------------------------------------
; Cámara: sigue a Arthur, a saltos de 8 px
; ---------------------------------------------------------------------------
update_camera:
        ld hl,(AX)
        ld de,CAM_OFS
        or a
        sbc hl,de
        jr nc,.p
        ld hl,0
.p:     srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld de,MAXCAMC
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,.ok
        ex de,hl
.ok:    ld (CAMC),hl
        ; CAMX = CAMC*8
        add hl,hl
        add hl,hl
        add hl,hl
        ld (CAMX),hl
        ret

; ---------------------------------------------------------------------------
; Suma de puntos: A = centenas en BCD (p.ej. $01 = 100)
; ---------------------------------------------------------------------------
add_score:
        ld hl,SCORE+1           ; SCORE = 3 bytes BCD, big endian (SCORE+2 = unidades)
        add a,(hl)
        daa
        ld (hl),a
        dec hl
        ld a,(hl)
        adc a,0
        daa
        ld (hl),a
        ld a,1
        ld (HUD_DIRTY),a
        ret

; ---------------------------------------------------------------------------
; Sonido mínimo por el beeper: B = duración, C = tono
; ---------------------------------------------------------------------------
beep:
        ld a,$10
.l:     out ($FE),a
        push bc
        ld b,c
.d:     djnz .d
        pop bc
        xor $10
        djnz .l
        xor a
        out ($FE),a
        ret

        INCLUDE "map.asm"
        INCLUDE "arthur.asm"
        INCLUDE "enemies.asm"
        INCLUDE "video.asm"
        INCLUDE "hud.asm"

; ===========================================================================
; DATOS
; ===========================================================================
TXT_GAMEOVER:   DB "GAME  OVER",0
TXT_CLEAR:      DB "STAGE CLEAR!",0

        INCLUDE "../data/sprites.asm"

        ALIGN 32
STPIX:      INCBIN "../data/stpix.bin"      ; N_STILES x 32 bytes
STATTR:     INCBIN "../data/stattr.bin"     ; N_STILES x 4 atributos
SFLAGS:     INCBIN "../data/sflags.bin"     ; N_STILES flags
BLOCKS:     INCBIN "../data/blocks.bin"     ; bloques 2x2 stiles
LEVELMAP:   INCBIN "../data/levelmap.bin"   ; MAP_COLS x 6 bloques (por columnas)
        INCLUDE "../data/level_objs.asm"    ; CHECK_X, GOAL_X, ZONES

; ===========================================================================
; VARIABLES (no se guardan en el fichero: se ponen a cero al arrancar)
; ===========================================================================
        INCLUDE "vars.asm"

        DISPLAY "Fin de programa: ",END_OF_PROGRAM
        ASSERT END_OF_PROGRAM < SHTAB
