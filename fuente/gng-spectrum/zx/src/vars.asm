; ===========================================================================
; vars.asm - variables (se ensamblan como ceros dentro del binario)
; ===========================================================================
VARS_START:
FRAMES:     DW 0        ; contador de interrupciones
LAST_FRAMES:DW 0
NSTEPS:     DB 0
TICK:       DB 0
GSTATE:     DB 0        ; 0 jugando, 1 nivel superado, 2 vida perdida
LIVES:      DB 0
SCORE:      DS 3        ; BCD
CHECKPT:    DB 0
TIME_M:     DB 0
TIME_S:     DB 0        ; BCD
TIME_F:     DB 0
HUD_DIRTY:  DB 0
PATTR:      DB 0
RNG:        DW 0
SPAWN_T:    DB 0
IN_STATE:   DB 0
IN_EDGE:    DB 0
; cámara
CAMC:       DW 0        ; columna de caracteres
CAMX:       DW 0        ; = CAMC*8
DRAWN_CAMC: DW 0
FULLDRAW:   DB 0
; Arthur
AX:         DW 0
AXF:        DB 0
AY:         DW 0
AYF:        DB 0
AVX:        DW 0
AVY:        DW 0
ADIR:       DB 0        ; 0 derecha, 1 izquierda
ASTATE:     DB 0
AARMOR:     DB 0
AINV:       DB 0
ATHROW:     DB 0
AANIM:      DB 0
ACROUCH:    DB 0
AWALK:      DB 0
ADEAD_T:    DB 0
OLDY:       DW 0
NEWX:       DW 0
NEWXF:      DB 0
TMP16:      DW 0
; consultas al mapa
PX:         DW 0
PY:         DW 0
PY0:        DW 0
LASTFLAGS:  DB 0
; dibujo del fondo
WC:         DW 0
CX:         DB 0
CY:         DB 0
COLOFS:     DB 0
SSEL:       DB 0
MPTR:       DW 0
ST_TOP:     DB 0
ST_BOT:     DB 0
CUR_ST:     DB 0
SRC:        DW 0
ASRC:       DW 0
; sprites
SP_FRAME:   DB 0
SP_X:       DW 0
SP_Y:       DW 0
SP_FLIP:    DB 0
SP_INK:     DB 0
SP_H:       DB 0
SHPAGE:     DB 0
SP_NB:      DB 0
SP_STRIDE:  DB 0
DV_SP:      DW 0
DV_ODD:     DB 0
DV_SC:      DW 0
DV_X:       DB 0
DV_NC:      DB 0
DV_SUB:     DB 0
DV_MP:      DW 0
DV_R:       DB 0
DV_PX:      DW 0
DV_AT:      DW 0
DV_T:       DW 0
DV_B:       DW 0
DV_A:       DW 0
SHIFT:      DB 0
BX:         DB 0
FPTR:       DW 0
ROWY:       DW 0
TOPY:       DW 0
AR0:        DB 0
AR1:        DB 0
            ALIGN 16
MBUF:       DS 5
DBUF:       DS 5
; objetos
LANCES:     DS N_LANCES*4
ZOMBIES:    DS N_ZOMBIES*ZSIZE
SAVEPTR:    DW 0
            ALIGN 2
ROWTAB:     DS 192*2
CHROW:      DS 24*2
SAVEBUF:    DS 3200
END_OF_PROGRAM:
