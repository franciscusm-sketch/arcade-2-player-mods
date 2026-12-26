; =====================================================================================
;  Ghosts'n Goblins (set gngb) - hack de 2 jugadores simultáneos
;  CPU MC6809. Ver ../NOTAS_JUEGO.md para el mapa de memoria y las rutinas originales.
;
;  Diseño:
;   - P1 sigue en su sitio: estructura de Arthur $0500-$052F (puntero $0510), armas en
;     4 huecos de $40 desde $0530 (punteros $0540,$0580,$05C0,$0600).
;   - P2 vive en RAM libre: estructura $1D00-$1D2F (puntero $1D10), armas $1C00-$1CFF
;     (punteros $1C10...). La rutina original de Arthur ($90AE) y la de armas ($9C6B)
;     se llaman con el puntero de P2: casi todo el código usa direccionamiento indexado.
;   - Variables de página directa que usa Arthur y son de cada jugador ($60 vidas, $73 arma,
;     $90 muerte, $99, $AC armadura, $AD invulnerable, $AE, $4B/$4C mando, $A0-$A3 posición)
;     se intercambian mientras corre P2 (CTXIN/CTXOUT).
;   - Bloque de jugador: P1 en $60-$8F, P2 en $0440-$046F (el del modo alterno original):
;     así el marcador PLAYER 2 sale solo. "Hueco principal" = $0500 + bloque $60.
;     <$27 = qué jugador ocupa el hueco principal (cambia con el relevo).
; =====================================================================================

BANKSEL  EQU $3E00

; ---------------------------------------------------------------- RAM del hack
P2W      EQU $1C10          ; armas de P2 (4 huecos de $40, base $1C00)
P2S      EQU $1D00          ; estructura de Arthur de P2
P2A      EQU $1D10          ; puntero de Arthur P2 (como $0510 para P1)
C99      EQU $1D30          ; contexto de P2 (copias de las variables de página directa)
CAC      EQU $1D31
CAD      EQU $1D32          ; CAD/CAE contiguos (como <$AD/<$AE)
CAE      EQU $1D33
C90      EQU $1D34
C73      EQU $1D35
SIMUL    EQU $1D40          ; 1 = partida a 2 jugadores simultáneos
P2ON     EQU $1D41          ; el hueco 2 está en juego (vivo o esperando reaparecer)
P2ST     EQU $1D42          ; 0 vivo, 1 esperando reaparecer
P2TMR    EQU $1D43
P2CUR    EQU $1D44          ; mando del hueco 2 (actual / anterior)
P2PREV   EQU $1D45
WBASE    EQU $1D46          ; puntero al primer hueco de armas del jugador que se ejecuta
NEARP    EQU $1D48          ; puntero de Arthur más cercano al objeto que se procesa
NEARACT  EQU $1D4A          ; copia de su byte de "activo"
VX       EQU $1D4B          ; objetivo virtual de la cámara (3 bytes, como $0506-$0508)
SVA0     EQU $1D50          ; <$A0-$A3 guardados
SV4B     EQU $1D54          ; <$4B/<$4C guardados
SVA1     EQU $1D56          ; <$A0-$A3 de P1 tras su actualización (4 bytes)
NEWG     EQU $1D5A          ; partida nueva pendiente de preparar
P1ST     EQU $1D5B          ; hueco principal: 0 vivo, 1 esperando reaparecer
P1TMR    EQU $1D5C
TMPB     EQU $1D5D
TMPW     EQU $1D5E          ; 2 bytes
FARTGT   EQU $1D60          ; 2 bytes
DUAL     EQU $1D62          ; 1 = los dos jugadores vivos (los enemigos eligen al más cercano)
MIDX     EQU $1D63          ; punto medio X de los dos (2 bytes)
TLX      EQU $1D65          ; objetivo del lado izquierdo: X, Y (como <$A0/<$A2)
TLY      EQU $1D67
TRX      EQU $1D69          ; objetivo del lado derecho
TRY      EQU $1D6B
VY       EQU $1D6D          ; objetivo vertical de la cámara (2 bytes)
VXF      EQU $1D6F          ; fotograma (<$21) en que se calcularon VX/VY
P2WACT   EQU $1D70          ; distinto de 0 si P2 tiene algún hueco de arma ocupado
VXOK     EQU $1D75          ; VX/VY válidos (se ponen a 0 al preparar cada fase)
OFFT1    EQU $1D76          ; fotogramas fuera de pantalla por arriba (hueco principal / hueco 2)
OFFT2    EQU $1D77
MAPPV    EQU $1D78          ; botones del fotograma anterior (saltar el mapa)
HSW      EQU $1D79
HSWCC    EQU $1D7A          ; marcador con los puntos cambiados de lado
DLT      EQU $1D71          ; copia del desplazamiento de la plataforma (4 bytes; la tabla está en el banco 4)

RESPT    EQU 90             ; fotogramas hasta reaparecer
RESPINV  EQU 180            ; invulnerabilidad al reaparecer (3 s)
P2COL    EQU $20            ; paleta de sprites de P2 (bits 4-5 del atributo)

; =====================================================================================
;  GANCHOS sobre el código original
; =====================================================================================
        BANK FIJA
; --- mundo: actualización de Arthur (bucle de $800A)
        ORG $800F
        JSR HOOK_ART            ; era JSR $90AB
        ORG $801B
        JSR PRESTAT             ; era JSR $E2B4 (objetos fijos)
        ORG $801E
        JSR POSTOBJ             ; era JSR $E612
; --- enemigos (40 huecos de $0880): elegir al jugador más cercano antes de cada uno
        ORG $A0C1
        JSR TGT                 ; era LDB 5,X / ASLB
; --- lápidas y objetos sólidos: también frenan a P2
        ORG $E51F
        JSR TOMB2               ; era LDU #$0510
        ORG $E5A8
        NOP                     ; era LDU #$0510 (U ya apunta al Arthur que se comprueba)
        NOP
        NOP
; --- plataformas móviles y balsa: llevan a quien vaya subido
        ORG $E4D9
        JMP PLATS               ; era LDB 9,X / BEQ / PSHS X / LDX #$0510 / ... / PULS X,PC
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
; --- recoger arma del suelo: la toca el jugador más cercano
        ORG $E76A
        JSR ITEMSEL             ; era LDB $0500 / LSRB / BCC $E79D
        BCC $E79D
        NOP
        ORG $E7B7
        JMP PICKW               ; era LDB -14,X / DECB / STB <$73 / LDD #$0800 / JMP $6909
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
; --- armas: creación y recuento por jugador
        ORG $9B3B
        LDU WBASE               ; era LDU #$0540
        ORG $9F9A
        LDY WBASE               ; era LDY #$0540
        ORG $A078
        JSR DECW                ; era DEC $0529
; --- colisiones enemigos/balas contra Arthur
        ORG $EF1E
        JSR COLA                ; era JSR $F0FB
        ORG $EF27
        JSR COLB                ; era JSR $F530
        ORG $EF2A
        JMP FALL2               ; era JMP $F762 (muerte por caída)
; --- bucles que recorren las armas: seguir con las de P2
        ORG $F016
        JMP WL_EF               ; era DEC <$E1 / LBNE $EF88  (enemigos contra armas)
        NOP
        NOP
        NOP
        ORG $F711
        JMP WL_F6               ; era DEC <$E1 / BNE $F6CB
        NOP
        ORG $F444
        JMP WL_F4               ; era DEC <$E1 / BNE $F40F
        NOP
        ORG $DE13
        JMP WL_DD               ; era DEC <$E1 / BNE $DDD3
        NOP
        ORG $B8C0
        JMP WL_B8               ; era DEC <$E1 / BNE $B893
        NOP
        ORG $F7F6
        JMP WL_DR               ; era DEC <$EE / BNE $F7EC   (dibujo de las armas)
        NOP
; --- dibujo de la presentación (princesa): también un segundo Arthur
        ORG $7ACA
        JSR DRAWI               ; era LDX #$0510 / JSR $F83D
        NOP
        NOP
        NOP
; --- dibujo de Arthur
        ORG $F7A7
        JSR DRAWA               ; era JSR $F7C3
; --- puntos: los de las armas de P2 van a P2
        ORG $EFDB
        JSR SCQ                 ; era JSR $6909
; --- cámara: seguir al punto medio de los dos jugadores
        ORG $819E
        JSR CAMX                ; era LDD $0506
        ORG $81B9
        JSR CAMX7               ; era LDD $0507
        ORG $8435
        JSR CAMX7               ; era LDD $0507
        ORG $86C8
        JSR CAMY                ; era LDD $0509
        ORG $86EE
        JSR CAMY                ; era LDD $0509
; --- muerte del hueco principal detectada fuera de su actualización (caída): si el compañero
;     sigue vivo, no reiniciar la fase
        ORG $72B0
        JSR DCHK                ; era LDB <$90 / BEQ $72BE / BSR $72BF
        BEQ $72BE
        NOP
; --- arranque de partida y preparación de cada fase
        ORG $6979
        JSR GSTART              ; era STA <$26 / CLR <$27
        NOP
        ORG $6C7A
        JSR INIT2P              ; era JSR $6D25
; --- mando del hueco principal: con el relevo, P2 juega en el hueco principal
; --- muere el jefe: si el hueco principal está esperando reaparecer, que reaparezca ya (sólo él coge la llave)
        ORG $E851
        JSR FAR2                ; era LDB #2 / STB <$08 / CLRA / STA <$0B / STA <$0E
        FDB ENDLVB
        BRA $E85A
; --- música de muerte: si el compañero sigue vivo no se corta la música
        ORG $9BAC
        JSR FAR2                ; era LDB <$60 / DECB / BNE $9BB6
        FDB $8000+DSNDX
        BRA $9BB9               ; era JSR $7A19
        ORG $F77D
        JSR FAR2                ; era LDB <$60 / DECB / LBEQ $7A19 / JMP $7A29 (caída: siempre el hueco principal)
        FDB $8000+DSNDP1
        RTS
        ORG $6924
        JSR SELIN4              ; banco 3: salta a SELIN; banco 4: SELIN4. era LDB <$27 / BEQ $692C / LDB <$53 / BNE $6931
        BNE $6931
        BRA $692C
        NOP
; --- disparadores ocultos: miran al jugador más cercano y el caldero sale siempre
        ORG $E3CB
        JSR TRIG                ; era LDD -10,X / SUBD <$A0
        NOP
        ORG $E402
        NOP                     ; era LDB <$AC / BEQ $E424 (solo sin armadura)
        NOP
        NOP
        NOP
; --- coger la armadura: para quien la coge
        ORG $E7A6
        PSHS X                  ; era CLR <$AC / PSHS X / LDX NEARP / JSR $9A33 / PULS X,PC
        JSR FAR2
        FDB ARMB
        PULS X,PC
        NOP
        NOP
        NOP
; --- el cambio de jugador del modo alterno original ya no se usa (<$26 siempre 0):
;     su rutina $77EC-$7812 queda libre para código de la ROM fija
        ORG $77D7
        BRA $77E2
        ORG $78F9
        BRA $790A
        ORG $77EC
; tareas 7 (vidas) y 8 (cuadro del arma) del bucle principal: en el banco 2
TASK7F  LDA #14                 ; (el despachador deja A=3: el número de tarea se pone aquí)
        BRA TASKF
TASK8F  LDA #16
TASKF   PSHS B                  ; (<$D9 = banco del bucle principal: la IRQ lo repone al salir)
        LDB #2
        STB <$D9
        STB BANKSEL
        PULS B
        LDX #TTAB-14
        JSR [A,X]
        LDB #3
        STB <$D9
        STB BANKSEL
        RTS
TASKFIN EQU *
        ORG $6196
        FDB TASK7F              ; tarea 7 (era $513B)
        FDB TASK8F              ; tarea 8 (era $523F)
; --- puntos de los tesoros: para el jugador que los coge
        ORG $E7E6
        JMP SCQ2                ; era JMP $6909
        ORG $E803
        JMP SCQ2                ; era JMP $6909
; --- suma de puntos (tarea del bucle principal, banco 3)
        BANK 3
; --- textos: "READY !" y "GAME OVER" sin número de jugador (centrados)
        ORG $4DB6
        FCB $21,$EC,$0B
        FCC "READY !"
        FCB 0
        ORG $4DCC
        FCB $21,$EC,$0B
        FCC "READY !"
        FCB 0
        ORG $4A28
        FCB $21,$CC,$00
        FCC "GAME OVER"
        FCB 0
        ORG $4A42
        FCB $21,$CC,$00
        FCC "GAME OVER"
        FCB 0
; --- logotipo: debajo, PROMISCUOUS PRIN-PRIN EDITION
        ORG $519D
        JMP LOGOE               ; era DEC <$FD / BNE $518C / PULS U,PC
        NOP
        NOP
        NOP
; --- marcador al empezar la fase: cada puntuación en el lado de su jugador
        ORG $4831
        JSR HUDN                ; era LDB <$26 / ANDB #$01  (¿dibujar PLAYER 2?)
        NOP
        ORG $4859
        JMP HUDE                ; era CLR <$F0 / RTS
        BANK FIJA
; --- reinicio tras morir: si el hueco principal se queda sin vidas y el compañero tiene, sigue él
        ORG $77A5
        JSR DTH3                ; era CLR <$0E / DEC <$60 / BNE $77BB
        BNE $77BB
        NOP
; --- continuar: sigue el jugador que pulsa su START
        ORG $7894
        JSR CONT                ; era JSR $6C33
; --- mapa entre fases: un botón lo salta
        ORG $71DC
        JSR MAPSK               ; era LDX <$09 / LEAX -1,X / STX <$09
        NOP
        NOP
        NOP
        ORG $720F
        JSR MAPSK
        NOP
        NOP
        NOP
        BANK 3
        ORG $53F4
        JMP SCORE2              ; era LDA <$28 / BEQ $53F3
        NOP

; =====================================================================================
;  ROM FIJA  ($FF11-$FFF7): lo que se ejecuta con cualquier banco activo
; =====================================================================================
        BANK FIJA
        ORG $FF11
; ---- colisiones contra P2: mismas rutinas, con Y = Arthur P2 y su invulnerabilidad
COLA    JSR $F0FB
        LDY #$F103              ; entrada de F0FB tras LDY #$0510
        BRA COLX
COLB    JSR $F530
        LDY #$F538              ; entrada de F530 tras LDY #$0510
COLX    TST P2ON
        BEQ COLR
        TST P2ST
        BNE COLR
        LDD <$AD
        PSHS D
        LDD CAD
        STD <$AD
        TST <$AD
        BNE COLS                ; invulnerable: no comprobar
        PSHS Y
        LDY #P2A
        JSR [,S++]
COLS    LDD <$AD
        STD CAD
        PULS D
        STD <$AD
COLR    RTS
; ---- bucles de armas que pueden correr con otro banco activo
WL_F6   DEC <$E1
        LBNE $F6CB
        BSR P2NU
        LBNE $F6CB
        JMP $F715
WL_F4   DEC <$E1
        LBNE $F40F
        BSR P2NU
        LBNE $F40F
        JMP $F448
; P2NU: tras los 4 huecos de P1 (U=$0640) pasar a los de P2. Z=0 -> seguir el bucle
P2NU    TST P2WACT
        BEQ P2NUZ
        CMPU #$0640
        BNE P2NUZ
        LDU #P2W
        LDB #4
        STB <$E1                ; Z=0
        RTS
P2NUZ   ORCC #$04
        RTS
; ---- cámara: el cálculo está en el banco 2
CAMX    BSR CAMOK
        BNE CAMX1
        LDD VX
        RTS
CAMX1   LDD $0506
        RTS
CAMX7   BSR CAMOK
        BNE CAMX71
        LDD VX+1
        RTS
CAMX71  LDD $0507
        RTS
CAMY    BSR CAMOK
        BNE CAMY1
        LDD VY
        RTS
CAMY1   LDD $0509
        RTS
; Z=1 si hay objetivo de 2 jugadores calculado en este fotograma
CAMOK   LDB SIMUL           ; partida a dos y objetivo ya calculado en esta fase -> Z=1
        ANDB VXOK
        EORB #1
        RTS
; ---- llamada lejana del banco 4 al banco 2:  JSR FAR2 / FDB destino
; (todos los que la usan corren con el banco 4). D y X llegan intactos al destino;
; a la vuelta se conservan D, X, Y, U y CC.
FAR2    PSHS D,X
        LDX 4,S
        LDD ,X++
        STD FARTGT
        STX 4,S
        LDB #2
        LDA FARTGT              ; FDB $8000+destino -> banco 1
        BPL FR1
        ANDA #$7F
        STA FARTGT
        DECB
FR1     STB BANKSEL
        PULS D,X
        JSR [FARTGT]
        PSHS B,CC
        LDB #4
        STB BANKSEL
        PULS B,CC,PC
; ---- caída al vacío o al agua: comprobarla para los dos jugadores
FALL2   TST P1ST                ; P1 esperando reaparecer: su posición no cuenta
        BNE FL1
        JSR $F762
FL1     TST P2ON
        BEQ FL9
        TST P2ST
        BNE FL9
        LDD P2S+9
        SUBD <$9E
        CMPD #$0020
        BHI FL9
        LDB #1
        STB C90                 ; P2 muere: lo recoge CTXOUT en su próxima actualización
FL9     RTS
FIJAFIN EQU *

; =====================================================================================
;  BANCO 4 ($5E37-$5FFF): actualización del mundo (bucle de $800A), dibujo, objetos
; =====================================================================================
        BANK 4
        ORG $5E37
; ---- entrada en $691C cuando el banco activo es el 4 (secuencia de fin de fase)
SELIN4  LDB <$27
        BEQ SL41
        LDB <$53
        ORB SIMUL
SL41    RTS
HOOK_ART
        JSR FAR2                ; entrar a mitad de partida (START del que no juega)
        FDB JOIN
        ; ---------------- hueco principal
HA2     TST P1ST
        BNE HAW1
        JSR $90AB
        LDD <$A0
        STD SVA1
        LDD <$A2
        STD SVA1+2
        LDB <$90
        BEQ HAP2
        JSR FAR2
        FDB P1DIED
        BRA HAP2
HAW1    JSR FAR2
        FDB P1WAIT
        ; ---------------- hueco 2
HAP2    TST P2ON
        BEQ HADONE
        TST P2ST
        BEQ HAALIVE
        JSR FAR2
        FDB P2WAIT
        BRA HAEND
HAALIVE JSR FAR2
        FDB CTXIN
        LDX #P2A
        JSR $90AE               ; Arthur P2 (su invulnerabilidad se descuenta en CTXOUT)
        LDX #P2W
        JSR $9C6B               ; armas de P2
        JSR FAR2
        FDB CTXOUT              ; (incluye PREPT)
        BRA HAEND
HADONE  CLR DUAL                ; hueco 2 fuera de juego
HAEND   TST SIMUL
        BEQ HAD0
        JSR FAR2                ; partida a dos: reaparición si se sale por arriba y cámara suavizada
        FDB $8000+CAMW
HAD0    RTS

TGT     TST DUAL            ; enemigos: el jugador del lado en que está (1 comparación)
        BEQ TGT9
        LDD -10,X
        CMPD MIDX
        BCC TGTR
        LDD TLX
        STD <$A0
        LDD TLY
        STD <$A2
        BRA TGT9
TGTR    LDD TRX
        STD <$A0
        LDD TRY
        STD <$A2
TGT9    LDB 5,X
        ASLB
        RTS
ITEMSEL JSR FAR2            ; armas del suelo: el más cercano; C = está activo
        FDB TGC
        LDB NEARACT
        LSRB
        RTS
PRESTAT JSR FAR2
        FDB $8000+PRESB
        JMP $E2B4
POSTOBJ JSR $E612
        JSR FAR2
        FDB $8000+POSTB
        RTS

; ---- recoger un arma
PICKW   JSR FAR2
        FDB PICKWB
        RTS

; ---- un arma desaparece: restar del recuento de su dueño
DECW    CMPX #$1C00
        BCC DW2
        DEC $0529
        RTS
DW2     DEC P2S+$29
        RTS

; ---- puntos por arma: los de P2 llevan el bit 7
TRIG    JSR FAR2                ; disparadores ocultos (caldero de armadura): el jugador más cercano
        FDB TRIGB
        RTS
SCQ2    PSHS Y                  ; tesoros: puntos para quien lo ha cogido
        LDY NEARP
        BSR SCQ
        PULS Y,PC
SCQ     CMPY #$1C00
        BCS SQ1
        ORB #$80
SQ1     JMP $6909

; ---- <$90 puesto (muerte del hueco principal): Z=1 -> seguir jugando
DCHK    LDB <$90
        BEQ DCH9
        JSR FAR2
        FDB DCHKB
DCH9    RTS
; ---- lápidas: probar también con P2 si está cerca del objeto
TOMB2   LDA P2ST                ; P2 vivo <=> P2ON=1 y P2ST=0
        CMPA P2ON
        BEQ TB1
        LDD -10,X
        SUBD P2S+6
        ADDD #$40
        CMPD #$80
        BHI TB1
        JSR FAR2
        FDB TOMBP2
TB1     LDU #$0510
        RTS
PLATS   LDD ,U                  ; la tabla de desplazamientos está en el banco 4: copiarla
        STD DLT
        LDD 2,U
        STD DLT+2
        JSR FAR2
        FDB PLATB
        RTS

; ---- dibujar Arthur(s)
DRAWI   PSHS Y                  ; presentación: P1 sólo si es visible, y el segundo Arthur
        LDX #$0510
        JSR $F83D
        BRA DA1
DRAWA   PSHS Y                  ; Y = siguiente entrada libre de la lista de sprites
        TST P1ST
        BNE DA1
        JSR $F7C3               ; hueco principal
DA1     PULS U
        LDA <$27                ; tras un relevo el hueco principal es el jugador 2: morado
        ANDA SIMUL
        BEQ DA4
        BSR DA3
DA4     TST <$71                ; presentación de la partida a dos: un segundo Arthur
        BNE DA5
        JSR FAR2                ; presentación: segundo Arthur y su armadura (dibujados en el banco 2)
        FDB INTROB
        RTS
DA5     TST P2ON
        BEQ DA2
        TST P2ST
        BNE DA2
DA6     PSHS Y
        LDX #P2A
        JSR $F83D
        PULS U
        TST <$27                ; el hueco 2 es el jugador 1 tras el relevo: sin recolorear
        BNE DA2
DA3     PSHS Y                  ; recolorear las entradas de U a Y
        CMPU ,S++
        BCC DA2
        LDA 1,U
        ANDA #$CF
        ORA #P2COL
        STA 1,U
        LEAU 4,U
        BRA DA3
DA2     RTS

; ---- bucles de armas (banco 4)
WL_EF   DEC <$E1
        LBNE $EF88
        BSR P2NY                 ; P2 sin armas en vuelo: no recorrer sus huecos
        LBNE $EF88
        PULS X,PC
WL_DD   DEC <$E1
        LBNE $DDD3
        BSR P2NY
        LBNE $DDD3
        RTS
WL_B8   DEC <$E1
        LBNE $B893
        BSR P2NY
        LBNE $B893
        JMP $B8C4
P2NY    TST P2WACT
        BEQ P2NYZ
        CMPY #$0640
        BNE P2NYZ
        LDY #P2W
        LDB #4
        STB <$E1
        RTS
P2NYZ   ORCC #$04
        RTS
WL_DR   DEC <$EE
        LBNE $F7EC
        TST P2WACT
        BEQ WDR1
        CMPX #$0640
        BNE WDR1
        LDX #P2W
        LDB #4
        STB <$EE
        JMP $F7EC
WDR1    RTS
B4FIN   EQU *


; =====================================================================================
;  BANCO 3 ($5E02-$5FEF): arranque, preparación de fase, mando, puntos de P2
; =====================================================================================
        BANK 2
        ORG $5C98               ; $5A82-$5CBF: el juego lee ahí una tabla ($5C33-$5C94) aunque valga $FF
; ---- hueco principal muerto (<$90 puesto por la rutina de Arthur)
P1DIED  TST P2ON                ; sin compañero vivo: flujo original (reinicio de fase)
        BEQ PD9
        TST P2ST
        BNE PD9
        CLR <$90
        DEC <$60
        LBEQ RELEVO
        LDB #1
        STB P1ST
        LDB #RESPT
        STB P1TMR
        CLR $0500
        CLR $0501
        LDD #$0700
        JMP $6909
PD9     RTS
; entrar a mitad de partida: START del jugador que no está jugando (con crédito)
JOIN    LDB P2CUR               ; mando del hueco 2: el del jugador que no está en el principal
        STB P2PREV
        LDB <$48
        TST <$27
        BEQ JNA
        LDB <$46
JNA     STB P2CUR
        TST P2ON
        LBNE JN9
        TST <$28                ; demo
        LBEQ JN9
        LDB <$08
        CMPB #1                 ; solo durante el juego
        LBNE JN9
        LDB <$43
        COMB
        ANDB <$42               ; botones recién pulsados
        LDA <$27
        BNE JN1
        ANDB #$02               ; START 2 (P2 entra)
        BRA JN2
JN1     ANDB #$01               ; tras el relevo, el que entra es P1
JN2     BEQ JN9
        TST <$51                ; juego libre
        BNE JN3
        LDD <$22
        LBEQ JN9
        SUBD #1
        STD <$22
        STD <$24
JN3     LDB #1
        STB SIMUL
        STB P2ON
        STB P2ST                ; aparece junto al compañero en cuanto esté en el suelo
        STB P2TMR
        STB C73                 ; lanza
        LDB <$50
        STB $0440               ; vidas
        CLR $0443               ; vidas extra: etapa 0, umbral inicial
        LDX <$55
        LDD ,X
        STD $0444
        LDD #0
        STD C99                 ; C99, CAC
        STD CAD                 ; CAD, CAE
        STB C90
        STD $0448               ; puntos a cero
        STD $044A
        CLR P2S
        CLR P2S+1
        LDX #P2W
        LBSR WCLR4
        CLR P2WACT
        LDD #$0202              ; marcador (tareas del bucle principal): PLAYER 2, PLAYER 1
        JSR $6909
        LDD #$0201
        JSR $6909
        LDD #$0C80              ; y los puntos del que entra (suma 0 al hueco 2)
        JSR $6909
        LDD #$0700              ; vidas y cuadros de arma
        JSR $6909
        LDD #$0800
        JSR $6909
JN9     RTS


; ---- hueco principal esperando reaparecer junto al compañero
P1WAIT  DEC P1TMR
        BNE PW9
        LDB P2S+3
        CMPB #1                 ; compañero de pie en el suelo
        BEQ PW1
        INC P1TMR
PW9     RTS
PW1     LDX #$0510
        LDU #P2A
        LBSR RESP
        CLR P1ST
        CLR <$AC
        LDB #RESPINV
        STB <$AD
        RTS
; ---- ¿algún hueco de arma de P2 ocupado? ($1C00,$1C40,$1C80,$1CC0)
WACT    LDA P2S-$100
        ORA P2S-$C0
        ORA P2S-$80
        ORA P2S-$40
        STA P2WACT
        RTS
; ---- hueco 2 esperando reaparecer
P2WAIT  LBSR WACT
        DEC P2TMR
        BNE PW9
        TST P1ST
        BNE P2W1
        LDB $0503
        CMPB #1
        BEQ P2W2
P2W1    INC P2TMR
        RTS
P2W2    LDX #P2A
        LDU #$0510
        LBSR RESP
        CLR P2ST
        CLR CAC
        LDB #RESPINV
        STB CAD
        RTS
; ---- contexto de P2 (variables de página directa)
CTXIN   LBSR SWAPV
        LDD <$4B
        STD SV4B
        LDA P2CUR
        LDB P2PREV
        STD <$4B
        LDD <$A0
        STD SVA0
        LDD <$A2
        STD SVA0+2
        LDD #P2W
        STD WBASE
        RTS
CTXOUT  LDB <$AD                ; invulnerabilidad de P2 (como EF07)
        BEQ CXI1
        DEC <$AD
        BNE CXI1
        LDD P2A
        STD P2A+3
CXI1    LDB <$90                ; ¿ha muerto P2 en este fotograma?
        STB TMPB
        CLR <$90
        LBSR SWAPV
        LDD SV4B
        STD <$4B
        LDD SVA0
        STD <$A0
        LDD SVA0+2
        STD <$A2
        LDD #$0540
        STD WBASE
        TST TMPB
        LBEQ PREPT
        ; P2 ha muerto
        TST P1ST
        BNE COALL
        DEC $0440
        BEQ COOUT
        LDB #1
        STB P2ST
        LDB #RESPT
        STB P2TMR
        CLR P2S
        CLR P2S+1
CO8     LDD #$0700              ; repintar las vidas
        JSR $6909
CO9     LBRA PREPT
COOUT   CLR P2ON
        CLR P2S
        CLR P2S+1
        LDX #P2W
        LBSR WCLR4
        CLR P2WACT
        LDD #$0800              ; quitar su cuadro de arma
        JSR $6909
        BRA CO8
COALL   DEC $0440               ; los dos caídos: reinicio de fase original
        BNE COA1
        CLR P2ON
COA1    INC <$60                ; el flujo original volverá a restar esta vida
        CLR P1ST
        LDB #1
        STB <$90
        RTS
; ---- recoger un arma: se la queda quien la toca
PICKWB  LDB -14,X
        DECB
        PSHS B
        LDD NEARP
        CMPD #P2A
        PULS B
        BNE PK1
        STB C73
        BRA PK9
PK1     STB <$73
PK9     LDD #$0800
        JMP $6909
SWAPV   LDX #SWTAB              ; variables de página directa <-> contexto de P2 ($1D30-)
        LDU #C99
SWV1    LDB ,X+
        BEQ SWV2
        CLRA
        TFR D,Y
        LDA ,Y
        LDB ,U
        STB ,Y
        STA ,U+
        BRA SWV1
SWV2    LDA <$60
        LDB $0440
        STA $0440
        STB <$60
        RTS
SWTAB   FCB $99,$AC,$AD,$AE,$90,$73,0

; ---- reaparecer: X = Arthur que reaparece, U = compañero (posición)
RESP    LDD #$0101
        STD -16,X
        CLRA
        CLRB
        STD -13,X
        STB -11,X
        STB 25,X
        LDD -10,U
        STD -10,X
        LDB -8,U
        STB -8,X
        LDD -7,U
        STD -7,X
        LDB -5,U
        STB -5,X
        LDB #3
        STB -1,X
        LDB -2,U
        STB -2,X
        LDD #$9733
        STD ,X
        CLR 2,X
        JMP $9074

; ---- relevo: el hueco principal se queda sin vidas y el compañero sigue
RELEVO  TST P2ST
        BEQ RV1
        LDX #P2A
        LDU #$0510
        BSR RESP
        CLR P2ST
        CLR CAC
RV1     LDX #$0500              ; intercambiar estructuras
        LDU #P2S
        LDB #48
RV2     LDA ,X
        PSHS A
        LDA ,U
        STA ,X+
        PULS A
        STA ,U+
        DECB
        BNE RV2
        LDX #RVTAB              ; datos de cada jugador: vidas, ampliaciones, puntos
RV3     LDB ,X+
        BEQ RV4
        CLRA
        TFR D,U
        LDA ,U
        PSHS A
        LDA $03E0,U             ; misma variable en el bloque $0440 ($60 + $03E0)
        STA ,U
        PULS A
        STA $03E0,U
        BRA RV3
RV4     JSR SWAPV               ; contexto ($73 arma, armadura...) y vidas
        JSR WCLR
        LDA <$27
        EORA #1
        STA <$27
        CLR P2ON
        CLR P2S
        CLR P2S+1
        RTS
RVTAB   FCB $63,$64,$65,$68,$69,$6A,$6B,0   ; ($60 lo cambia SWAPV)

; ---- borrar todas las armas de los dos jugadores
WCLR    LDX #$0540
        BSR WCLR4
        LDX #P2W
WCLR4   LDB #4
WC1     CLR -16,X
        CLR -15,X
        CLR -13,X
        CLR -12,X
        CLR -11,X
        LEAX 64,X
        DECB
        BNE WC1
        CLR $0529
        CLR P2S+$29
        RTS

; ---- mantener a los dos dentro de la pantalla (cámara en $0636)
CLAMP   TST P2ST
        BNE CLR0
        TST P1ST
        BNE CLR0
        LDD $0636
        ADDD #12
        CMPD $0506
        BLS CL1
        STD $0506
CL1     CMPD P2S+6
        BLS CL2
        STD P2S+6
CL2     ADDD #232
        CMPD $0506
        BCC CL3
        STD $0506
CL3     CMPD P2S+6
        BCC CLR0
        STD P2S+6
CLR0    RTS

; ---- cámara: objetivo = punto medio si hay dos jugadores vivos (VX 3 bytes, VY)
; ---- disparadores ocultos: distancia al jugador más cercano
TRIGB   LBSR TGC
        LDD -10,X
        SUBD <$A0
        RTS
; ---- coger la armadura (la armadura del caldero): para quien la coge
ARMB    PSHS Y
        LDD NEARP
        CMPD #P2A
        BEQ AR2
        CLR <$AC
        LDX #$0510
        JSR $9A33
        PULS Y,PC
AR2     LBSR SWAPV              ; con el contexto de P2 ($98F3 mira <$AC)
        CLR <$AC
        LDX #P2A
        JSR $9A33
        LBSR SWAPV
        PULS Y,PC
; icono 2x2 del arma B en X con atributo A
ICON    PSHS A
        LDU #ICTAB
        ASLB
        ASLB
        LEAU B,U
        LDD ,U++
        STD ,X
        LDD ,U
        STD 32,X
        PULS A
        TFR A,B
        STD 1024,X
        STD 1056,X
        RTS
ICTAB   RMB 20                  ; iconos de las armas: los copia build.py de la ROM (banco 3 $52A5)
B2AFIN  EQU *
        ORG $5A82               ; segundo tramo libre del banco 2 (antes de la tabla de $5C33)
; ---- vidas extra de P2 por puntos (como $ED96, con el bloque $0440)
EXT2    LDB <$21
        ANDB #$07
        BNE EX9
        LDB $0443
        CMPB #2
        BCC EX9
        LDD $0444
        CMPD $0448
        BHI EX9
        INC $0440
        LDD #$0700
        JSR $6909               ; sonido de vida extra
        LDU <$55
        TST $0443
        BNE EX1
        LDD 4,U
        STD $0444
        INC $0443
EX9     RTS
EX1     LDA $0445
        ADDA 9,U
        DAA
        STA $0445
        LDA $0444
        ADCA 8,U
        DAA
        STA $0444
        RTS
; ---- muerte del hueco principal vista en $72B0 (Z=1 -> seguir jugando)
DCHKB   TST P2ON
        BEQ DK1
        LBSR P1DIED             ; si el compañero sigue vivo, borra <$90 y gestiona la muerte
        LDB <$90
        BEQ DK9
DK1     JSR $72BF               ; lo que hacía el BSR original
        ANDCC #$FB              ; Z=0 -> flujo original (reinicio de fase)
DK9     RTS
; ---- lápida/objeto sólido X contra P2 (la misma rutina original, con el contexto de P2)
TOMBP2  LDD <$A0
        PSHS D
        LDD <$A2
        PSHS D
        LDD P2S+6
        STD <$A0
        LDD P2S+9
        STD <$A2
        LDU #P2A
        JSR $E522
        PULS D
        STD <$A2
        PULS D
        STD <$A0
        RTS
; ---- plataforma X (U = su desplazamiento): mover a quien vaya subido
PLATB   LDU #DLT
        TST P2ON
        BNE PL2
        LDB 9,X                 ; 1 jugador: como el original
        BEQ PL9
        PSHS X
        LDX #$0510
        BSR MOVEA
        PULS X,PC
PL2     PSHS X
        CMPX $052E              ; ¿P1 va subido a esta plataforma?
        BNE PLA
        TST $0515
        BEQ PLA
        TST P1ST
        BNE PLA
        LDX #$0510
        BSR MOVEA
        LDX ,S
PLA     CMPX P2S+$2E            ; ¿y P2?
        BNE PLB
        TST P2S+$15
        BEQ PLB
        TST P2ST
        BNE PLB
        LDX #P2A
        BSR MOVEA
PLB     PULS X,PC
PL9     RTS
MOVEA   LDB #$02
        CMPB -13,X
        BNE MV1
        JMP $E4FD
MV1     JMP $E4F0
PREPT   LBSR WACT
        LBSR EXT2
        LBSR CLAMP
        CLR DUAL                ; preparar el reparto de objetivos de este fotograma
        TST P2ON
        BEQ HAD9
        TST P2ST
        BNE HAD9
        TST P1ST
        BNE HADP2
        INC DUAL
        LDD $0506
        ADDD P2S+6
        RORA
        RORB
        STD MIDX
        LDD $0506
        CMPD P2S+6
        BHI HADL2
        LDD SVA1
        STD TLX
        LDD SVA1+2
        STD TLY
        LDD P2S+6
        STD TRX
        LDD P2S+9
        STD TRY
        RTS
HADL2   LDD SVA1
        STD TRX
        LDD SVA1+2
        STD TRY
        LDD P2S+6
        STD TLX
        LDD P2S+9
        STD TLY
        RTS
HADP2   LDD P2S+6               ; solo P2 vivo: todos a por él
        STD <$A0
        LDD P2S+9
        STD <$A2
HAD9    RTS
; ---- elegir el jugador más cercano al objeto X (pone <$A0/<$A2, NEARP, NEARACT)
TGC     TST P2ON
        BEQ TGR
        TST P1ST
        BNE TG2
        TST P2ST
        BNE TG1
        LDD -10,X
        SUBD $0506
        BPL TGA
        COMA
        COMB
        ADDD #1
TGA     STD TMPW
        LDD -10,X
        SUBD P2S+6
        BPL TGB
        COMA
        COMB
        ADDD #1
TGB     CMPD TMPW
        BCS TG2
TG1     LDD SVA1
        STD <$A0
        LDD SVA1+2
        STD <$A2
        LDD #$0510
        STD NEARP
        LDB $0500
        STB NEARACT
TGR     RTS
TG2     LDD P2S+6
        STD <$A0
        LDD P2S+9
        STD <$A2
        LDD #P2A
        STD NEARP
        LDB P2S
        STB NEARACT
        RTS
; ---- fin de fase (muere el jefe)
ENDLVB  TST P1ST
        BEQ EL1
        TST P2ON
        BEQ EL1
        TST P2ST
        BNE EL1
        LBSR PW1
EL1     LDB #2
        STB <$08
        CLR <$0B
        CLR <$0E
        RTS
B2FIN   EQU *


        BANK 3
        ORG $5E02               ; hueco antes de $5E37
; mapa entre fases: X = tiempo restante - 1; un botón nuevo (disparo, salto o START) lo acaba
MAPSK   LDB <$46
        ORB <$48
        ANDB #$30
        LDA MAPPV
        STB MAPPV
        COMA
        ANDA MAPPV              ; disparo/salto recién pulsados
        PSHS A
        LDB <$43
        COMB
        ANDB <$42
        ANDB #3                 ; START recién pulsado
        ORB ,S+
        LDX <$09
        TSTB
        BEQ MK1
        LDX #1
MK1     LEAX -1,X
        STX <$09
        RTS
RVT3    FCB $60,$63,$64,$65,$66,$67
RVT3S   FCB $68,$69,$6A,$6B,0
B3HFIN  EQU *
        ORG $5E37               ; = SELIN4 del banco 4: $691C se llama con el banco 3 o el 4 activo
        JMP SELIN
GSTART  STA SIMUL               ; A = 1 si se empezó con START de 2 jugadores
        STA NEWG
        CLR P2ON
        CLR <$26                ; para la lógica original es una partida de 1 jugador
        CLR <$27
        RTS

INIT2P  JSR $6D25               ; prepara a Arthur P1 (original)
        CLR VXOK                ; la cámara a dos empieza directa
        CLR OFFT1
        CLR OFFT2
        LDD #$0540
        STD WBASE
        CLR P1ST
        TST <$28                ; demo: nada de P2
        BNE IP1
        CLR SIMUL
        CLR P2ON
        CLR NEWG
        LDD #$0282              ; demo: borrar PLAYER 2 y sus puntos del marcador
        JSR $6909
        LDD #$2020
        LDX #$2075
        STD ,X
        STD 2,X
        STD 4,X
        STD 6,X
        RTS
IP1     TST SIMUL
        BEQ IPX
        TST NEWG
        BEQ IP2
        CLR NEWG
        JSR $6C20               ; bloque de P2 = copia del de P1 recién preparado
        LDB <$73
        STB C73
        LDB #1
        STB P2ON
IP2     TST P2ON
        BEQ IPX
        LDX #$0500              ; Arthur P2 = copia de P1, un poco delante
        LDU #P2S
        LDB #48
IP3     LDA ,X+
        STA ,U+
        DECB
        BNE IP3
        LDD P2S+6
        ADDD #24
        STD P2S+6
        CLR P2S+$29
        LDX #P2W                ; sin armas
        LDB #4
IP4     CLR -16,X
        CLR -15,X
        CLR -13,X
        CLR -12,X
        CLR -11,X
        LEAX 64,X
        DECB
        BNE IP4
        CLR P2ST
        CLR CAC
        CLR CAD
        CLR CAE
        CLR C90
        CLR C99
IPX     RTS

; marcador al empezar cada fase: a dos, tras el relevo, cambiar los puntos de lado
HUDN    LDB SIMUL
        ANDB <$28
        STB HSW
        ORB <$26
        ANDB #1                 ; ¿PLAYER 2?
        PSHS B
        LDB HSW
        ANDB <$27
        STB HSW
        BEQ HD1
        TFR CC,A                ; sin IRQ mientras los puntos están cambiados (y luego se deja como estaba)
        STA HSWCC
        ORCC #$10
        LBSR SWSC
HD1     PULS B
        TSTB
        RTS
HUDE    TST HSW
        BEQ HE1
        LBSR SWSC
        CLR HSW
        LDA HSWCC
        TFR A,CC
HE1     CLR <$F0
        RTS
; logotipo dibujado: añadir el subtítulo
LOGOE   DEC <$FD
        LBNE $518C
        LDU #PPTXT
        JMP $48A7               ; imprime y hace el PULS U,PC de la rutina original
PPTXT   FCB $21,$82,$08
        FCC "PROMISCUOUS PRIN-PRIN EDITION"
        FCB 0
; muerte con reinicio de fase: Z=0 -> seguir (como el BNE original)
DTH3    CLR <$0E
        DEC <$60
        BNE DT9
        TST P2ON                ; sin vidas: ¿le quedan al compañero?
        BEQ DT9
        TST $0440
        BEQ DT9
        BSR SWID                ; sigue el compañero en el hueco principal
        CLR P2ON
        CLR P2ST
        CLR P1ST
        LDB #1
DT9     RTS
; intercambiar los datos de los dos jugadores (bloque $60 <-> $0440, arma) y <$27
SWID    PSHS X,U                ; (U lo usan las tareas siguientes como pila: no tocarlo)
        LDA <$73
        LDB C73
        STA C73
        STB <$73
        LDX #RVT3
        BRA SWL
SWSC    PSHS X,U
        LDX #RVT3S              ; sólo los puntos (y <$27)
SWL     LDB ,X+
        BEQ SWL2
        CLRA
        TFR D,U
        LDA ,U
        LDB $03E0,U
        STB ,U
        STA $03E0,U
        BRA SWL
SWL2    LDA <$27
        EORA #1
        STA <$27
        PULS X,U,PC

; mando del hueco principal: Z=0 -> usar el de P2 (<$48)
SELIN   LDB <$27
        BEQ SEL1
        LDB <$53
        ORB SIMUL
SEL1    RTS

; suma de puntos: B bit 7 = para el hueco 2
SCORE2  LDA <$28
        BEQ SC9
        TSTB
        BMI SC2
        JMP $53F8
SC2     ANDB #$7F               ; puntos del hueco 2: la rutina original con los datos cambiados
        PSHS CC                 ; (sin IRQ mientras tanto)
        ORCC #$10
        PSHS B
        LBSR SWSC
        PULS B
        TSTB                    ; B=0: solo repintar (la tabla 0 suma lo que haya en $2C-$2F)
        BNE SC3
        BSR SCDR
        BRA SC4
SC3     JSR $53F8
SC4     LBSR SWSC
        PULS CC
SC9     RTS
SCDR    PSHS U                  ; parte de la rutina original que solo pinta (acaba en PULS U,PC)
        JMP $5442
; continuar: START 1 -> sigue el jugador 1; START 2 -> el jugador 2
CONT    TST SIMUL
        BEQ CN9
        LDB <$42
        ANDB #3
        CMPB #2
        BEQ CN1
        CLRB                    ; START 1 (o los dos)
        BRA CN2
CN1     LDB #1
CN2     CMPB <$27
        BEQ CN9
        LBSR SWID
CN9     JMP $6C33
B3FIN   EQU *

; =====================================================================================
;  BANCO 1: hueco libre al final ($5EB0-$5FE7). Se llama con JSR FAR2 / FDB $8000+destino
; =====================================================================================
        BANK 1
        ORG $5EB0
; ---- un jugador que se queda más de 45 fotogramas por encima de la pantalla (plataforma
;      vertical, escalera...) pasa a "esperando" y reaparece junto al otro, sin perder vida
CAMW    TST P2ON
        BEQ WR9
        TST P2ST
        BNE WR9
        TST P1ST
        BNE WR9
        LDD $0509
        SUBD <$9E
        CMPD #$00E0
        BLT WR1Z
        INC OFFT1
        LDB OFFT1
        CMPB #45
        BCS WR2
        LDB #1
        STB P1ST
        STB P1TMR
        CLR $0500
        CLR $0501
WR1Z    CLR OFFT1
WR2     LDD P2S+9
        SUBD <$9E
        CMPD #$00E0
        BLT WR2Z
        INC OFFT2
        LDB OFFT2
        CMPB #45
        BCS WR9
        LDB #1
        STB P2ST
        STB P2TMR
        CLR P2S
        CLR P2S+1
WR2Z    CLR OFFT2
WR9
CAMV    TST P2ON                ; objetivo: TLX (3 bytes) y TRY
        BEQ CV1
        TST P2ST
        BNE CV1
        TST P1ST
        BNE CV2
        LDD $0507               ; X: punto medio
        ADDD P2S+7
        STD TLX+1
        LDA $0506
        ADCA P2S+6
        RORA
        ROR TLX+1
        ROR TLX+2
        STA TLX
        LDD $0509               ; Y: punto medio, pero sin dejar al de más abajo
        CMPD P2S+9              ;    a más de 32 px por debajo de donde iría él solo
        BLS CY1
        LDD P2S+9
CY1     ADDD #32
        STD TRX
        LDD $0509
        ADDD P2S+9
        RORA
        RORB
        CMPD TRX
        BLE CY2
        LDD TRX
CY2     STD TRY
        BRA CVS
CV2     LDD P2S+6
        STD TLX
        LDA P2S+8
        STA TLX+2
        LDD P2S+9
        STD TRY
        BRA CVS
CV1     LDD $0506
        STD TLX
        LDA $0508
        STA TLX+2
        LDD $0509
        STD TRY
CVS     TST VXOK                ; primera vez en la fase: directo
        BNE CVX
        LDD TLX
        STD VX
        LDA TLX+2
        STA VX+2
        LDD TRY
        STD VY
        LDB #1
        STB VXOK
        RTS
CVX     LDD TLX                 ; después, como mucho 8 px por fotograma en X
        SUBD VX                 ; (la pantalla dibuja una columna nueva cada 16 px)
        CMPD #8
        BGT CX1
        CMPD #-8
        BLT CX2
        LDD TLX
        STD VX
        LDA TLX+2
        STA VX+2
        BRA CVY
CX1     LDD VX
        ADDD #8
        STD VX
        BRA CVY
CX2     LDD VX
        SUBD #8
        STD VX
CVY     LDD TRY                 ; (en Y la cámara ya tiene su propia velocidad máxima)
        STD VY
        RTS
B1FIN   EQU *

; =====================================================================================
;  BANCO 2, tramo $48C0-$4AFF: relleno de ceros antes de la tabla de objetos de $4B00
;  (vigilancia de lecturas en las 7 fases y la demo: solo lo lee la suma de control)
; =====================================================================================
        BANK 2
        ORG $48C0
TTAB    FDB TASK7B,TASK8B
; ---- tarea 8: cuadro del arma. Uno: como el original (en $234E). Dos: el del jugador 1
;      a la izquierda ($234A) y el del jugador 2 a la derecha ($2352)
TASK8B  PSHS U
        STB TMPB                ; B<>0: solo el marco (como el original)
        TST SIMUL
        BNE T8D
        LDX #$234E
        LDB <$73
        BSR DBOX1
        PULS U,PC
T8D     LDX #$234E              ; quitar el cuadro del centro
        BSR BOXE
        LDX #$234A              ; hueco principal: a la izquierda si es el jugador 1
        TST <$27
        BEQ T8A
        LDX #$2352
T8A     LDB <$73
        BSR DBOX1
        LDX #$2352              ; hueco 2 al otro lado
        TST <$27
        BEQ T8C
        LDX #$234A
T8C     TST P2ON
        BNE T8E
        BSR BOXE
        PULS U,PC
T8E     LDB C73
        LDU #$049C              ; paleta 7 (libre: no la usan ni el juego ni los textos)
        LDA #$07
        BSR DBOX
        PULS U,PC
DBOX1   LDU #$04BC              ; paleta 15 (como $5223)
        LDA #$0F
; cuadro en X con el arma B, atributo A, colores en la paleta U
DBOX    PSHS D,X,U
        BSR BOXF
        TST TMPB
        BNE DB9
        LDB 1,S
        LDX 4,S
        BSR WPAL
        LDD ,S
        LDX 2,S
        LEAX 33,X
        JSR ICON
DB9     LEAS 6,S
        RTS
; marco 4x4 en X
BOXF    LDU #FRTAB
        LDB #4
        STB <$FC                ; contador como el original
BF1     LDD ,U++
        STD ,X
        LDD ,U++
        STD 2,X
        LDD #$0E0E
        STD 1024,X
        STD 1026,X
        LEAX 32,X
        DEC <$FC
        BNE BF1
        RTS
BOXE    LDB #4                  ; borrar 4x4
        LDU #$2020
BE1     STU ,X
        STU 2,X
        LEAX 32,X
        DECB
        BNE BE1
        RTS
; colores del icono del arma B en la paleta de X (RG en X, B en X+$40), como $5223
WPAL    LDU #WPTAB
        ASLB
        ASLB
        ASLB
        LEAU B,U
        LDB #4
WP1     LDA 4,U
        STA 64,X
        LDA ,U+
        STA ,X+
        DECB
        BNE WP1
        RTS
FRTAB   RMB 16                  ; marco del cuadro del arma: lo copia build.py de la ROM (banco 3 $5295)
WPTAB   RMB 40                  ; colores de cada arma: los copia build.py de la ROM (banco 3 $51FB)
; ---- tarea 7: vidas. Uno: como el original. Dos: las del jugador 1 a la izquierda y las
;      del jugador 2 a la derecha (de derecha a izquierda)
TASK7B  PSHS U
        TST SIMUL
        BNE T7D
        LDB #7
        LDX #$23A0
        LDA #$20
T71     STA ,X+
        DECB
        BNE T71
        LDB <$60
        LDX #$23A0
        LDA #7
        BSR HEADR
        PULS U,PC
T7D     LDX #$2380              ; borrar columnas 0-9 y 22-31 de las dos filas de vidas
        BSR CLR10
        LDX #$2396
        BSR CLR10
        LDX #$23A0
        BSR CLR10
        LDX #$23B6
        BSR CLR10
        LDB <$60                ; hueco principal
        LDX #$23A0
        TST <$27
        BEQ T73
        LDX #$23BE
T73     LDA #5                  ; (a dos, como mucho 5 cabezas: no tapan los cuadros)
        BSR HEADS
        TST P2ON
        BEQ T79
        LDB $0440               ; hueco 2
        LDX #$23BE
        TST <$27
        BEQ T74
        LDX #$23A0
T74     LDA #5
        BSR HEADS
T79     PULS U,PC
CLR10   LDU #$2020
        LDB #5
CLQ1    STU ,X++
        DECB
        BNE CLQ1
        RTS
; B = vidas (se pintan vidas-1, como mucho A) desde X; X>=$23B0: hacia la izquierda
HEADS   CMPX #$23B0
        BCS HEADR
        LDU #-2
        BRA HDS
HEADR   LDU #2
HDS     STU TMPW
        TSTB
        BEQ HD9
        DECB
        BEQ HD9
        PSHS A
        CMPB ,S+
        BLS HS1
        TFR A,B
HS1     PSHS B
HD2     LDD #$0D0D
        STD 1024,X
        STD 992,X
        LDD #$8A8B
        STD -32,X
        LDD #$9A9B
        STD ,X
        LDD TMPW
        LEAX D,X
        DEC ,S
        BNE HD2
        LEAS 1,S
        CLR <$FC
HD9     RTS
; ---- presentación de una partida a dos: segundo Arthur y su armadura al otro lado de la
;      princesa, mirándola (copias de $0510 y $0540, reflejadas)
INTROB  LDA <$28
        ANDA SIMUL
        BNE IB1
        CLR P2S+1
        RTS
IB1     LDX #$0500
        LDU #P2S
        BSR CP48
        TST $15B3               ; princesa en pantalla
        BEQ IB2
        LDD $15B8
        ASLB
        ROLA
        STD TMPW                ; 2 * X de la princesa
        SUBD $0506
        STD P2S+6
        LDX #P2A
        BSR DRMIR
        TST $0531               ; su armadura en el suelo
        BEQ IB9
        LDX #$0530
        LDU #P2W-16
        BSR CP48
        LDD TMPW
        SUBD $0536
        STD P2W-10
        LDX #P2W
        BRA DRMIR
IB2     LDD $0506               ; sin princesa: detrás de P1
        SUBD #20
        STD P2S+6
        LDX #P2A
        JMP $F83D
IB9     RTS
CP48    LDB #48
CP1     LDA ,X+
        STA ,U+
        DECB
        BNE CP1
        RTS
; dibujar el objeto X y reflejar sus sprites alrededor de su X en pantalla (Y = lista)
DRMIR   LDD -10,X
        SUBD <$9C
        ASLB
        ROLA
        SUBD #16
        STD TLY                 ; 2*X en pantalla - 16
        PSHS Y
        JSR $F83D
        PULS U                  ; U..Y = sus entradas
DM5     PSHS Y
        CMPU ,S++
        BCC DM9
        LDB 1,U                 ; X con signo (bit 0 del atributo = X-256)
        ANDB #1
        NEGB
        TFR B,A
        LDB 3,U
        PSHS D
        LDD TLY
        SUBD ,S++
        STB 3,U
        ANDA #1
        PSHS A
        LDA 1,U
        ANDA #$FE
        EORA #$04               ; dar la vuelta al sprite
        ORA ,S+
        STA 1,U
        LEAU 4,U
        BRA DM5
DM9     RTS
B2NFIN  EQU *

; ---- más huecos del banco 1 (rellenos de ceros al final de bloques de datos; sin lecturas)
        BANK 1
        ORG $57C8
; ---- sonido de muerte: X = Arthur que muere
DSNDX   CMPX #P2A
        BNE DSNDP1
        TST P1ST
        BNE DSO
        RTS                     ; el otro sigue jugando: sin música de muerte
DSNDP1  TST P2ON
        BEQ DSO
        TST P2ST
        BNE DSO
        RTS
DSO     LDB <$60
        DECB
        BNE DSO1
        JMP $7A19
DSO1    JMP $7A29
PRESB   LDD #$0510
        STD NEARP
        LDB $0500
        STB NEARACT
        RTS
B1BFIN  EQU *
        ORG $4FE0
; ---- los objetos fijos han usado <$A0/<$A2 del más cercano: dejar los de P1
POSTB   TST P2ON
        BEQ POB1
        LDD SVA1
        STD <$A0
        LDD SVA1+2
        STD <$A2
POB1    RTS
B1CFIN  EQU *
