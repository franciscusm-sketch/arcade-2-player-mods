        INCLUDE "comun.inc"
P1      EQU $4410
P2      EQU $48F0
LIV2    EQU $54A0       ; hombres que le quedan a P2 (el sitio del modo alterno)

        ORG $F3EC
; ---------------- mando de P2 y entrada a mitad ----------------
INP     CLR <EA1
        JSR $82B8
        LDA <$02
        CMPA #6
        BEQ IP1
        CLR <TWO
IP0     LDD #P1
        STD <TG1
        RTS
IP1     LDA <$04
        CMPA #8
        BEQ IP2
        LDA #1
        STA <HUDD
        CLR <BUYT
        BRA IP3
IP2     TST <TWO
        BEQ IP2A
        STA $8400
        INC <EA1
IP2A    JSR JOIN
IP3     TST <TWO
        BEQ IP0
; el mando de P2 con su contexto, leyendo siempre el segundo mando
        LDD <$0A
        LDX <$0C
        PSHS D,X
        LDA <$CE
        LDB <$1E
        PSHS D
        LDD <C0A
        STD <$0A
        LDD <C0C
        STD <$0C
        LDA <CCE
        STA <$CE
        CLR <$1E
        JSR $82B8
        LDD <$0A
        STD <C0A
        LDD <$0C
        STD <C0C
        PULS D
        STA <$CE
        STB <$1E
        PULS D,X
        STD <$0A
        STX <$0C
        RTS

; Vuelta que se pasa de un fotograma: el original pierde el siguiente entero, porque reconoce la
; interrupcion al salir y borra la que hubiera llegado. A dos se reconoce al entrar y, si al salir no
; hay columnas ni objetos por cargar en el bucle principal, la pendiente entra enseguida.
ACK1    PSHS A
        LDA <EA1
        BEQ AC1
        LDA <$B3
        CMPA <$B4
        BNE AC1
        LDA <$6E
        CMPA <$6F
        BEQ AC2
AC1     STA $8400
AC2     PULS A,PC

; START en plena partida: compra de un credito al microcontrolador ($419A/$419B)
JOIN    TST <BUYT
        BEQ JO2
        DEC <BUYT
        BEQ JO1
        RTS
JO1     CLR $419B
        LDA $41A5
        CMPA <BUYC
        BCS JO5
JOR     RTS
JO2     LDA $41A5
        BEQ JOR
        LDA <$91
        ORA <$1F
        BNE JOR
        TST $4261       ; START2
        BEQ JO3
        TST <TWO
        BEQ JO2A
        TST <ST2
        BNE JO3
JO2A    LDA #2
        BRA JO4
JO3     TST $4263       ; START1
        BEQ JOR
        TST <TWO
        BEQ JOR
        TST <ST1
        BNE JOR
        LDA #1
JO4     STA <BUYP
        LDA $41A5
        STA <BUYC
        LDA #1
        STA $419A
        STA $419B
        LDA #6
        STA <BUYT
        RTS
JO5     LDA <BUYP
        CMPA #2
        BNE JO6
        TST <TWO
        BNE JO5A
        JSR ZERO
        LDA #1
        STA <ST1
JO5A    JSR NEW2
        LDA #2
        STA <ST2
        LDA #1
        STA <TM2
        STA <HUDD
        STA <TWO
        RTS
JO6     LDY #$9D0B
        LDA $424D
        LDA A,Y
        STA <$C0
        LDA #$40
        STA <$C1
        LDD #$0050
        STD <$CA
        LDD #0
        STD <$CC
        STD <$14
        STD $5454
        STA $5456
        STA <$CE
        STA <$D0
        LDA #2
        STA <ST1
        LDA #1
        STA <TM1
        STA <HUDD
        RTS

; borra todo lo del hack
ZERO    LDX #$5696
        LDD #0
ZE1     STD ,X++
        CMPX #$56A0
        BCS ZE1
        STD <CCA
        STD <CCC
        STA <CCE
        STA <CC1
        STA <CD0
        STA <NP
        STA <BLK
        STA <STK
        STD <OFF1
        LDX #$56EA
ZE2     STD ,X++
        CMPX #$5700
        BCS ZE2
        STA LIV2
        LDD #P1
        STD <TG1
        LDD #$0410
        STD <TG2
        RTS
; P2 recien llegado: hombres, energia, balas y puntos
NEW2    LDY #$9D0B
        LDA $424D
        LDA A,Y
        STA LIV2
        LDD #0
        STD $5458
        STA $545A
        STA <CD0
        STD <PE1
        STD <PE2
RES2    LDA #$40
        STA <CC1
        LDD #$0050
        STD <CCA
        LDD #0
        STD <CCC
        STA <CCE
        STD <C14
        STD <C0A
        STD <C0C
        RTS

; ---------------- principio de partida ----------------
INI0    LDA $418E       ; el micro dice si fue START2 (dos creditos)
        PSHS A
        CLR $418E
        LDA <$D9        ; al continuar, los puntos de P2 siguen, como los de P1
        LDB $545A
        LDX $5458
        PSHS D,X        ; ,S = continua  1,S = puntos bajos  2,S = puntos  4,S = START2
        JSR $9C2B
        LDA <NSOLO
        PSHS A
        JSR ZERO
        CLR <NSOLO
        PULS A
        TSTA
        BNE IN0B
        TST 4,S
        BEQ INR
IN0B    STA <TMPX
        JSR NEW2
        LDA ,S
        BEQ IN0C
        LDX 2,S
        STX $5458
        LDB 1,S
        STB $545A
IN0C    LDD #$0101
        STD <ST1
        STA <TWO
        TST <TMPX
        BEQ INR
        CLR <ST1
INR     LEAS 5,S
        RTS

; carga de la vida ($A124): descuenta un hombre a cada uno
LOAD    TST <TWO
        BEQ LO9
        TST <ST1
        BEQ LO1
        LDA $5480
        BNE LO2
LO1     CLR <ST1
        LDA #1
        STA $5480
        BRA LO3
LO2     LDA #1
        STA <ST1
LO3     TST <ST2
        BEQ LO4
        LDA LIV2
        BNE LO5
LO4     CLR <ST2
        BRA LO8
LO5     ADDA #$99
        DAA
        STA LIV2
        LDA #1
        STA <ST2
LO8     JSR RES2
        CLR <TM1
        CLR <TM2
LO9     JMP $A124

; ---------------- fin de vida, de area y de partida ----------------
; Z = 1 si no queda nadie en pie
ALLD    LDA P1
        CMPA #$FF
        BNE ALR
        TST <TWO
        BEQ ALZ
        LDA P2
        CMPA #$FF
ALR     RTS
ALZ     CLRA
        RTS
; >= si todos los que estan en pie han salido por la derecha
ENDX    TST <TWO
        BNE EX1
        LDD $440A
        CMPD #$1280
        RTS
EX1     LDA P1
        BMI EX2
        LDD $440A
        CMPD #$1280
        BLT EXR
EX2     LDA P2
        BMI EX3
        LDD $48EA
        CMPD #$1280
        BLT EXR
EX3     LDD #$1280
        CMPD #$1280
EXR     RTS
; NZ si a alguien le quedan hombres
LIVQ    JSR $A225
        TST <$C0
        BNE LQR
        TST <TWO
        BEQ LQR
        TST <ST2
        BEQ LQR
        LDA LIV2
LQR     RTS
; area superada: energia y minimo de balas tambien para P2
CLR2    TST <TWO
        BEQ CL9
        LDA #$40
        STA <CC1
        LDD #$0050
        CMPD <CCA
        BLS CL8
        STD <CCA
CL8     LDD #0
        STD <C14
CL9     JMP $A4FD

; letreros "PLAYER ONE" fuera a dos
INTR    JSR $A6E6
        JSR TXT0
        TST <TWO
        BEQ TXR
        JSR HUDL        ; el marcador a dos, ya durante el READY
        BSR INT2
INT2    JMP HU8
OVER    JSR $A8E6
        BSR LIMPIA
        BRA TXT0
FINA    JSR $ACD1
TXT0    TST <TWO
        BEQ TXR
        LDY #$3722
        LDA #$FF
        LDB #10
TX1     STA ,Y++
        DECB
        BNE TX1
TXR     RTS
; borra las dos filas del marcador (al acabar la partida a dos)
LIMPIA  TST <TWO
        BEQ TXR
        JMP HUDC
FIN6    BSR LIMPIA
        JMP $ADCC

; ---------------- firma del record: primero P1, luego P2 ----------------
NAMES   TST <TWO
        BNE NA1
        JMP $A9FE
NA1     BSR NAMX
        BNE NAR
        INC <$06
        INC <$07
NAR     RTS
NAMES2  TST <TWO
        BNE NB1
        JMP $AE66
NB1     BSR NAMX
        BNE NAR
        CLR <$E8
        INC <$06
        INC <$07
        RTS
NAMX    LDA <NP
        STA <$01
        JSR $9630
        CLR <$01
        TST $5431
        BEQ NX2
        LDU #$B0BF      ; de quien es el turno (textos del juego)
        TST <NP
        BEQ NX0
        LDU #$B0CA
NX0     LDY #$3BA2
        LDX #10
        LDB #$FC
NX1     LDA ,U+
        STD ,Y++
        LEAX -1,X
        BNE NX1
        LDA #1
        RTS
NX2     LDX #$3BA2
        LDA #$FF
NX4     STA ,X++
        CMPX #$3BB6
        BCS NX4
        TST <NP
        BNE NX3
        INC <NP
        CLR $542D
        LDA #1
        STA $5431
        RTS
NX3     CLR <NP
        CLRA
        RTS

; continuar solo P2 con un credito
CONT    TST <BUYT
        BEQ CO2
        DEC <BUYT
        BNE CO9
        CLR $419B
        LDA $41A5
        CMPA <BUYC
        BCC CO9
        LDA #1
        STA <NSOLO
        STA $418C
        CLR $418E
        BRA CO9
CO2     TST $4261
        BEQ CO9
        TST $418C
        BNE CO9
        LDA $41A5
        CMPA #1
        BNE CO9
        STA <BUYC
        STA $419A
        STA $419B
        LDA #6
        STA <BUYT
CO9     JMP $9B02

; ---------------- puntos ----------------
PTS1    LDU #$545C
        PSHS A
        LDA <TWO
        BEQ PT9
        LDA 15,X
        ANDA #1
        BEQ PT9
        LDU #$56F8
PT9     PULS A,PC
; suma lo pendiente de P2 con la rutina del juego
SCO2    LDD <PE1
        BNE SC1
        LDD <PE2
        BEQ SCR
SC1     LDD <PE1
        STD $545C
        LDD <PE2
        STD $545E
        LDD #0
        STD <PE1
        STD <PE2
        LDA <$C0
        STA $5480
        LDB <$D0
        PSHS D
        LDA LIV2
        STA <$C0
        LDA <CD0
        STA <$D0
        INC <$01
        JSR $937A
        CLR <$01
        LDA <$C0
        STA LIV2
        LDA <$D0
        STA <CD0
        PULS D
        STA <$C0
        STB <$D0
SCR     RTS
; premio de tiempo: para los dos
BONUS   TST <TWO
        BNE BO1
        JMP $937A
BO1     LDD $545C
        TST <ST2
        BEQ BO2
        STD <PE1
BO2     TST <ST1
        BNE BO3
        LDD #0
        STD $545C
BO3     JSR $937A
        BRA SCO2

; ---------------- marcador a dos ----------------
HUD     TST <TWO
        BNE HU1
        JMP $92F7
HU1     JSR $937A
        JSR SCO2
; energia que baja poco a poco
        LDA P1
        BMI HU3
        TST <$10
        BEQ HU1A
        TST $440C
        BMI HU1A
        CLR <$14
        CLR <$15
HU1A    TST <$C1
        BEQ HU3
        TST <$14
        BEQ HU2
        DEC <$14
        DEC <$C1
        BRA HU3
HU2     TST <$15
        BEQ HU3
        DEC <$15
        DEC <$C1
HU3     LDA P2
        BMI HU6
        TST <$10
        BEQ HU3A
        TST $48EC
        BMI HU3A
        CLR <C14
        CLR <C15
HU3A    TST <CC1
        BEQ HU6
        TST <C14
        BEQ HU5
        DEC <C14
        DEC <CC1
        BRA HU6
HU5     TST <C15
        BEQ HU6
        DEC <C15
        DEC <CC1
; tiempo: es de los dos
HU6     LDD <$11
        BEQ HU7
        TST <$91
        BNE HU7
        LDA <$13
        INCA
        ANDA #$3F
        STA <$13
        BNE HU7
        LDU #$5611
        LDD #$9999
        JSR $98EF
        LDD <$11
        BNE HU7
        LDB #$60
        STB $4417
        STB $48F7
HU7     TST <HUDD
        BEQ HU8
        JSR HUDL
        CLR <HUDD
HU8     LDU #$957A      ; color del tiempo (tabla del juego)
        LDD <$11
HU8A    CMPD ,U++
        BCC HU8B
        LEAU 1,U
        BRA HU8A
HU8B    LDB ,U+
        LDX #$5611
        LDU #$3FA8
        JSR $9583
; un jugador por vuelta
        COM <SINX
        BMI HUP2
        LDU #$3F08
        LDX #$3F88
        LDA <ST1
        BNE HUP1
        LDU #$3F8E
        JMP GOVR
HUP1    LDA <$CE
        LDY #$56CC
        BSR HUDM
        LDX #$56CA
        LDU #$3F8E
        LDB #$FC
        JSR $9583
        LDX #$3F96
        LDA <$C1
        BRA BAR
HUP2    LDA <ST2
        BNE HUP3
        LDU #$3FB2
        BRA GOVR
HUP3    LDA <CCE
        LDY #$56D5
        LDU #$3F3C
        BSR HUDM
        LDX #$56D3
        LDU #$3FC4
        LDB #$FC
        JSR $9583
        LDX #$3FB2
        LDA <CC1
; barra de 8 casillas: X = sitio, A = energia
BAR     LDB #$E8
        CMPA #$20
        BCC BA1
        LDB #$F0
        CMPA #$10
        BCC BA1
        LDB #$E4
BA1     PSHS A
        LDA #8
        PSHS A
BA2     LDA 1,S
        CMPA #8
        BCS BA3
        SUBA #8
        STA 1,S
        LDA #$61
        BRA BA4
BA3     NEGA
        ADDA #$68
        CLR 1,S
BA4     STD ,X++
        DEC ,S
        BNE BA2
        PULS D,PC
; municion de ametralladora en la fila de arriba: U = sitio, Y = cifra, A = arma
HUDM    PSHS A,Y
        LDA #$FF
        LDB #10
HM1     STA ,U++
        DECB
        BNE HM1
        LEAU -20,U
        PULS A,X
        CMPA #1
        BNE HMR
        LDD #$16E4      ; M
        STD ,U++
        LDA #$10        ; G
        STD ,U++
        LEAU 2,U
        LDB #$E4
        JMP $9583
HMR     RTS
; GAME OVER en su lado
GOVR    LDX #GOTX
        LDB #$E4
GO1     LDA ,X+
        BEQ HMR
        STD ,U++
        BRA GO1
GOTX    FCB $10,$0A,$16,$0E,$FF,$18,$1F,$0E,$1B,0
; borra las dos filas y pone los rotulos
HUDL    BSR HUDC
        BRA HL3
HUDC    LDX #$3F08
        LDA #$FF
HL1     STA ,X++
        CMPX #$3F50
        BCS HL1
        LDX #$3F88
HL2     STA ,X++
        CMPX #$3FD0
        BCS HL2
        RTS
HL3     LDD #$01FC
        STD $3F88
        LDD #$02FC
        STD $3FCC
        LDA #$19
        STD $3F8A
        STD $3FCE
        RTS

; decorado y puertas: se crean con las interrupciones cerradas (ver CREAR en la CPU2)
CREAR1  PSHS CC
        ORCC #$10
        LDD ,Y++
        ORA #$80
        STA ,X
        JSR $D78C
        PULS CC,PC
; el tiempo del premio, en su sitio nuevo
TPOS    TST <TWO
        BEQ TP1
        LDU #$3FA8
TP1     JMP $9583
; ---------------- enemigos: a quien miran ----------------
NEAR1   TST <TWO
        BNE NR1
        JMP $BCDA
NR1     LDU #P1
        JSR QDIST       ; A = distancia a P1 ($FF si no esta)
        PSHS A
        LDU #P2
        JSR QDIST
        PSHS A          ; ,S = P2   1,S = P1
        LDB 15,X        ; histeresis: el que ya tenia sale ganando
        BITB #2
        BNE NR2
        ADDA #2
        BCC NR3
        LDA #$FF
        BRA NR3
NR2     LDB 1,S
        ADDB #2
        BCC NR2A
        LDB #$FF
NR2A    CMPB ,S
        BHI NRP2
        BRA NRP1
NR3     CMPA 1,S
        BCS NRP2
NRP1    LDA 15,X
        ANDA #$FD
        STA 15,X
        LDD #P1
        STD <TG1
        LDA ,S
        CMPA #4
        BCC NR5
        LDA 13,X
        STA 1,S
        JSR C1_BCDA
        LDA 1,S
        STA 13,X
NR5     LEAS 2,S
        JMP $BCDA
NRP2    LDA 15,X
        ORA #2
        STA 15,X
        LDD #P2
        STD <TG1
        LDA 1,S
        CMPA #4
        BCC NR6
        LDA 13,X
        STA ,S
        JSR $BCDA
        LDA ,S
        STA 13,X
NR6     LEAS 2,S
        JMP C1_BCDA
QDIST   LDA ,U
        BMI QDF
        LDA 1,U
        ANDA #$F0
        CMPA #$60
        BEQ QDM
        LDD -4,U
        SUBD -4,X
        BPL QD1
        COMA
QD1     ANDA #$1F
        PSHS A
        LDD -6,U
        SUBD -6,X
        BPL QD2
        COMA
QD2     ADDA ,S+
        CMPA #$78
        BLS QDR
        LDA #$78
QDR     RTS
QDM     LDA #$7C        ; muriendo: solo si no hay otro
        RTS
QDF     LDA #$FF
        RTS
SUBT1   PSHS U
        LDU <TG1
        SUBD -6,U
        PULS U,PC
; fuego y vapor: contra los dos
FIRE1   JSR $DD8E
        TST <TWO
        BEQ FIR
        JMP C1_DD8E
FIRE2   JSR $DE0A
        TST <TWO
        BEQ FIR
        JMP C1_DE0A
FIR     RTS
;@CLON C1_BCDA BCDA BE6A
;@CLON C1_DD8E DD8E DE0A
;@CLON C1_DE0A DE0A DE86
FIN1

; ================= ganchos =================
;@G original
        ORG $81E5       ;@ 3 6d215d3f
        JMP INP
        ORG $9C11       ;@ 4 69d54178
        FDB INI0,LOAD
        ORG $9D30       ;@ 5 5e6f2034
        JSR ALLD
        NOP
        NOP
        ORG $9DA5       ;@ 7 c6eddebd
        JSR ENDX
        NOP
        NOP
        NOP
        NOP
        ORG $A1C1       ;@ 4 5bee1249
        JSR LIVQ
        NOP
        ORG $A326       ;@ 2 48bee5b3
        FDB CLR2
        ORG $A6E2       ;@ 2 f0ed4edd
        FDB INTR
        ORG $A8D2       ;@ 6 9415f163
        FDB OVER,$A958,NAMES
        ORG $AC91       ;@ 2 b2bf0358
        FDB FINA
        ORG $AC97       ;@ 2 c8a25ec0
        FDB FIN6
        ORG $AC9D       ;@ 2 d58c47f5
        FDB NAMES2
        ORG $9933       ;@ 2 3d622002
        FDB CONT
        ORG $9D61       ;@ 3 52693b76
        JSR HUD
        ORG $A444       ;@ 3 d87bf5aa
        JSR BONUS
        ORG $AD77       ;@ 3 d87bf5aa
        JSR BONUS
        ORG $B640       ;@ 3 1cb16e2f
        JSR NEAR1
        ORG $BF24       ;@ 3 4c99fa44
        JSR SUBT1
        ORG $CCC0       ;@ 3 4c99fa44
        JSR SUBT1
        ORG $CB5A       ;@ 3 edd2f83d
        LDU <TG1
        NOP
        ORG $C280       ;@ 3 d87ae7d7
        JSR PTS1
        ORG $C59E       ;@ 3 d87ae7d7
        JSR PTS1
        ORG $C85F       ;@ 3 d87ae7d7
        JSR PTS1
        ORG $D1F6       ;@ 3 d87ae7d7
        JSR PTS1
        ORG $DAFD       ;@ 3 0c51a124
        JSR FIRE1
        ORG $DB0E       ;@ 3 0c51a124
        JSR FIRE1
        ORG $DBEE       ;@ 3 0c51a124
        JSR FIRE1
        ORG $DBFD       ;@ 3 0c51a124
        JSR FIRE1
        ORG $DCB9       ;@ 3 cda9b5de
        JSR FIRE2
        ORG $96FC       ;@ 3 ee6a9f67
        LDA #1
        NOP
        ORG $971A       ;@ 3 ee6a9f67
        LDA #1
        NOP
        ORG $973F       ;@ 3 ee6a9f67
        LDA #1
        NOP
        ORG $9577       ;@ 3 d9a9308d
        JMP TPOS
        ORG $858F       ;@ 3 60bf6cc8
        JSR ACK1
        ORG $859E       ;@ 3 60bf6cc8
        JSR ACK1
        ORG $D786       ;@ 6 f541ecb4
        JMP CREAR1
        NOP
        NOP
        NOP
