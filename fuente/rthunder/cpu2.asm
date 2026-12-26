        INCLUDE "comun.inc"
P1      EQU $0410
P2      EQU $08F0
LIV2    EQU $14A0

        ORG $ED54
; ---------------- crear a los jugadores al empezar un tramo ----------------
CREA    JSR $B035
        TST <TWO
        BNE CR1
        RTS
; quien esperaba al acabar el tramo anterior vuelve aqui gastando un hombre
CR1     LDA <ST1
        CMPA #2
        BNE CR3
        CLR <ST1
        LDA <$C0
        BEQ CR3
        ADDA #$99
        DAA
        STA <$C0
        JSR FULL1
        LDA #1
        STA <ST1
CR3     LDA <ST2
        CMPA #2
        BNE CR4
        CLR <ST2
        LDA LIV2
        BEQ CR4
        ADDA #$99
        DAA
        STA LIV2
        JSR FULL2
        LDA #1
        STA <ST2
CR4     CLR <IN1
        CLR <IN2
        CLR <STK
        CLR <OFF1
        CLR <OFF2
        LDD #0
        STD <C14
        STD <C0A
        STD <C0C
        LDX #P1-16
        LDU #P2-16
        LDB #32
CR5     LDA ,X+
        STA ,U+
        DECB
        BNE CR5
        INC <$31
        LDU #P2
        LDA #P2COL
        STA 4,U
        TST <ST1
        BEQ CR7
        LDD -6,U
        SUBD #$0180
        CMPD #$0080
        BGE CR6
        ADDD #$0300
CR6     STD -6,U
CR7     TST <ST1
        BNE CR8
        LDA #$FF
        STA P1
        DEC <$31
CR8     TST <ST2
        BNE CR9
        LDA #$FF
        STA P2
        DEC <$31
CR9     RTS
FULL1   LDA #$40
        STA <$C1
        LDD #$0050
        STD <$CA
        LDD #0
        STD <$CC
        STD <$14
        STA <$CE
        STA <$0B
        STD <$0C
        LDA <$0A
        ANDA #$FC
        STA <$0A
        RTS
FULL2   LDA #$40
        STA <CC1
        LDD #$0050
        STD <CCA
        LDD #0
        STD <CCC
        STD <C14
        STA <CCE
        STA <C0A+1
        STD <C0C
        LDA <C0A
        ANDA #$FC
        STA <C0A
        RTS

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

; interrupcion: igual que en la CPU1 (ver ACK1)
EN2     INC <$0F
        CLR <EA2
        LDA <TWO
        BEQ EN2A
        LDA <$05
        CMPA #8
        BNE EN2A
        STA $8800
        INC <EA2
EN2A    LDA <$00
        RTS
ACK2    PSHS A
        LDA <EA2
        BEQ AC1
        LDA <$67
        CMPA <$68
        BEQ AC2
AC1     STA $8800
AC2     PULS A,PC

; ---------------- los dos jugadores ----------------
; La CPU1 espera parada mientras corre esto: se puede cambiar el contexto.
PLAY    TST <TWO
        BNE PL1
        LDD #P1
        STD <TG2
        JMP $989D
PL1     CLR <$33
        CLR <BLK
        LDU #P2
        JSR SETO
        CLR <CURP
        LDX #P1
        JSR RUNP
        LDD <$8A
        LDX <$88
        PSHS D,X
        ADDD P2-4
        STD P2-4
        LDD <$88
        ADDD P2-6
        STD P2-6
        LDU #P1
        JSR SETO
        INC <CURP
        JSR SWAP
        LDX #P2
        JSR RUNP
        JSR SWAP
        LDD <$8A
        SUBD ,S++
        ADDD P1-4
        STD P1-4
        LDD <$88
        SUBD ,S++
        ADDD P1-6
        STD P1-6
        JSR CENTR
        JSR MANAG
        LDD #P1         ; objetivo de partida para los enemigos que aun no han elegido
        TST P1
        BPL PL2
        LDD #P2
PL2     STD <TG2
        ADDD #$4000
        STD <TG1
        RTS
SETO    LDA ,U
        CMPA #$FF
        BNE SE1
        LDU #0
SE1     STU <OTH
        RTS
RUNP    LDA ,X
        CMPA #$FF
        BNE RU1
        RTS
RU1     JMP $98A2

SWAP    LDD <$0A
        LDU <C0A
        STD <C0A
        STU <$0A
        LDD <$0C
        LDU <C0C
        STD <C0C
        STU <$0C
        LDD <$14
        LDU <C14
        STD <C14
        STU <$14
        LDD <$84
        LDU <C84
        STD <C84
        STU <$84
        LDD <$86
        LDU <C86
        STD <C86
        STU <$86
        LDD <$CA
        LDU <CCA
        STD <CCA
        STU <$CA
        LDD <$CC
        LDU <CCC
        STD <CCC
        STU <$CC
        LDA <$C1
        LDB <CC1
        STA <CC1
        STB <$C1
        LDA <$CE
        LDB <CCE
        STA <CCE
        STB <$CE
        RTS

; ---- camara: no se mueve si deja fuera al otro ----
CKR     TST <TWO
        BEQ CKRO
        LDU <OTH
        BEQ CKRO
        LDD -6,U
        CMPD #$0180
        BLT CKB
CKRO    LDA <$81
        ANDA #7
        JMP $8E72
CKL     TST <TWO
        BEQ CKLO
        LDU <OTH
        BEQ CKLO
        LDD -6,U
        CMPD #$1080
        BGT CKB
CKLO    LDA <$81
        ANDA #7
        JMP $8F9A
CKU     TST <TWO
        BEQ CKUO
        LDU <OTH
        BEQ CKUO
        LDD -4,U
        CMPD #$0080
        BLT CKB
CKUO    LDA <$83
        ANDA #7
        JMP $90F2
CKB     LDA <BLK
        BEQ CKB1
        LDA <BLKP
        CMPA <CURP
        BEQ CKB2
        LDA #2          ; tiran cada uno para su lado: quieta
        STA <BLK
        BRA CKB2
CKB1    LDA #1
        STA <BLK
        LDA <CURP
        STA <BLKP
CKB2    EQU *
        CLRA
        RTS
; si el que tira va lejos del centro y el otro tiene sitio, la camara va 1 px mas deprisa
CENTR   TST <BLK
        BNE CEN9
        LDA P1
        BMI CEN9
        LDA P2
        BMI CEN9
        LDD #0
        STD <OTH
        LDD <$88
        BEQ CEN9
        BPL CENL
; hacia la derecha: el primero pasado del centro y el de atras con sitio
        LDX P1-6
        LDY P2-6
        CMPX P2-6
        BGE CE1
        EXG X,Y
CE1     CMPX #$0800     ; X = el de delante, Y = el de atras
        BLT CEN9
        CMPY #$0300
        BLT CEN9
        JSR $8E6E
        BEQ CEN9
        LDX #P1
        JSR $8EEF
        LDX #-$10
        BRA CEN5
CENL    LDX P1-6
        LDY P2-6
        CMPX P2-6
        BLE CE2
        EXG X,Y
CE2     CMPX #$0500     ; X = el de la izquierda, Y = el de la derecha
        BGT CEN9
        CMPY #$0E00
        BGT CEN9
        JSR $8F96
        BEQ CEN9
        LDX #P1
        JSR $9019
        LDX #$10
CEN5    TFR X,D
        ADDD P1-6
        STD P1-6
        TFR X,D
        ADDD P2-6
        STD P2-6
CEN9    RTS

; ---------------- muertes, regresos, rezagados ----------------
; Z=1 si el jugador U esta en el suelo y manejable
OKG     LDA ,U
        BNE OKR
        LDA 1,U
        ANDA #$FC
        CMPA #$08
        BCS OKZ
        CMPA #$10
        BCS OKR
        CMPA #$20
        BCS OKZ
        LDA #1
OKR     RTS
OKZ     CLRA
        RTS
MANAG   LDX #P1
        LDU #P2
        LDY #$16EB
        JSR MAN1
        LDX #P2
        LDU #P1
        LDY #$16EC
        JSR MAN1
        LDA P2
        CMPA #$FF
        BEQ MA2
        LDA #P2COL
        STA P2+4
MA2     TST <$91
        BEQ MA3
        JMP SALE
MA3     JSR STUCK
        LDX #P1
        LDU #P2
        LDY #$16EB
        JSR FUERA
        LDX #P2
        LDU #P1
        LDY #$16EC
; fuera de pantalla casi un segundo: se reune con el otro
FUERA   LDA ,X
        BMI FUR
        LDA ,U
        BMI FUR
        LDD -4,X
        CMPD #$0E80
        BGT FU1
        CMPD #$FE80
        BLT FU1
        LDD -6,X
        CMPD #$FF00
        BLT FU1
        CMPD #$1200
        BGT FU1
        LDA OFF1-ST1,Y
        BEQ FUR
        DEC OFF1-ST1,Y
FUR     RTS
FU1     INC OFF1-ST1,Y
        LDA OFF1-ST1,Y
        CMPA #50
        BCS FUR
        DEC OFF1-ST1,Y
        JSR OKG
        BNE FUR
        JSR LIBRE
        BNE FUR
        CLR OFF1-ST1,Y
        JMP TELE
; X = jugador, U = el otro, Y = su estado
MAN1    LDA ,Y
        BEQ FUR
        CMPA #2
        BEQ MN5
        LDA ,X
        CMPA #$FF
        BEQ MN3
; inmunidad: caja de golpe anulada
        LDA IN1-ST1,Y
        BEQ FUR
        DEC IN1-ST1,Y
        LDA 11,X
        ORA #$80
        STA 11,X
        RTS
; acaba de morir
MN3     LDA #1
        STA <HUDD
        LDA #2
        STA ,Y
        LDA #ESPERA
        STA TM1-ST1,Y
        JSR VIDAS
        BNE FUR
        CLR ,Y
        RTS
MN5     LDA TM1-ST1,Y
        CMPA #1
        BEQ MN6
        DEC TM1-ST1,Y
        RTS
MN6     TST <$91
        BNE FUR
        LDA ,X          ; al entrar a mitad puede quedar un enemigo en su ficha
        CMPA #$FF
        BNE FUR
        TST <$1F
        BNE FUR
        JSR OKG
        BNE FUR
        JSR VIDAS
        BEQ FUR
        ADDA #$99
        DAA
        CMPX #P1
        BNE MN7
        STA <$C0
        PSHS U
        JSR FULL1
        BRA MN8
MN7     STA LIV2
        PSHS U
        JSR FULL2
MN8     PULS U
        INC <$31
        LDA #1
        STA ,Y
        STA <HUDD
        JMP TELE
VIDAS   CMPX #P1
        BNE VI2
        LDA <$C0
        RTS
VI2     LDA LIV2
        RTS
; Z=1 si X se puede mover de sitio (ni en una puerta ni muriendo)
LIBRE   LDA 1,X
        ANDA #$F0
        CMPA #$50
        BEQ LBN
        CMPA #$60
        BEQ LBN
        CMPA #$A0
        BEQ LBN
        CLRA
        RTS
LBN     LDA #1
        RTS
; X aparece donde esta U, de pie, con inmunidad
TELE    PSHS Y
        LDA #INMU
        STA IN1-ST1,Y
        LDD -6,U
        STD -6,X
        LDD -4,U
        STD -4,X
        LDA 5,U
        STA 5,X
        LDA 1,U
        ANDA #2
        BEQ TE1
        LDA #3
        BRA TE2
TE1     LDA #1
TE2     STA 1,X
        STA 7,X
        LDD #0
        STA ,X
        STD 2,X
        STD -16,X
        STD -12,X
        STD -10,X
        STD -8,X
        STA 6,X
        STA 9,X
        STA 12,X
        STD 13,X
        LDD #$FFF8
        STD -14,X
        CLRA
        CMPX #P2
        BNE TE3
        LDA #P2COL
TE3     STA 4,X
        LDB 7,X
        JSR $993B
        LDA 11,X
        ORA #$80
        STA 11,X
        PULS Y,PC
; uno frena la camara mas de 0,6 s y el otro ya esta en el borde
STUCK   LDA <BLK
        CMPA #1
        BEQ ST10
        CLR <STK
STR     RTS
ST10    LDA <BLKP
        BNE ST11
        LDX #P2
        LDU #P1
        LDY #$16EC
        BRA ST12
ST11    LDX #P1
        LDU #P2
        LDY #$16EB
ST12    LDD -6,U
        CMPD #$0E00
        BGE ST13
        CMPD #$0280
        BLE ST13
        LDD -4,U
        CMPD #$0C00
        BLT STR
ST13    INC <STK
        LDA <STK
        CMPA #40
        BCS STR
        DEC <STK
        JSR OKG
        BNE STR
        JSR LIBRE
        BNE STR
        CLR <STK
        JMP TELE
; fin de area: el que no ha tocado la salida se reune y salen los dos
SALE    LDX #P1
        LDU #P2
        LDA P1
        BMI SAR
        LDA P2
        BMI SAR
        LDA P1+7
        ANDA #$FC
        CMPA #$9C
        BNE SA2
        LDX #P2
        LDU #P1
        LDA P2+7
        ANDA #$FC
        CMPA #$9C
        BEQ SAR
SA2     LDA 7,U
        ANDA #$FC
        CMPA #$9C
        BNE SAR
        LDD -6,U
        SUBD #$0180
        STD -6,X
        LDD -4,U
        STD -4,X
        LDD #0
        STA ,X
        STD -12,X
        STD -10,X
        STD -8,X
        STD 13,X
        LDA #$40
        STA 5,X
        LDB #$9C
        JMP $993B
SAR     RTS

; Fallo dormido del original: el bucle principal crea al enemigo por pasos (tipo, posicion, cuentas).
; Si la interrupcion entra a mitad lo ve con la posicion del anterior, lo borra, y luego se cuenta como
; de la CPU1, que lo busca para siempre. Se crea con las interrupciones cerradas, tambien a uno.
CREAR   PSHS CC
        ORCC #$10
        LDD ,Y++
        ORA #$80
        STA ,X
        JSR $B20B
        PULS CC,PC

; a dos, la ultima ficha es de P2 aunque este esperando para volver: ningun enemigo la puede coger
LIM     TST <TWO
        BNE LIM2
        CMPX #$0900
        RTS
LIM2    CMPX #P2
        RTS

; puerta: de uno en uno (dos dentro a la vez cruzan la municion)
PUERTA  TST <TWO
        BEQ PU1
        LDY <OTH
        BEQ PU1
        CMPU -16,Y
        BNE PU1
        LDA 7,Y
        ANDA #$F0
        CMPA #$50
        BEQ PU2
        CMPA #$A0
        BEQ PU2
PU1     STU -16,X
        RTS
PU2     CLRA
        RTS

; ---------------- dibujo: parpadeo de la inmunidad ----------------
DIBU    PSHS X
        LDU ,X
        CMPU #P1
        BNE DI1
        LDA <IN1
        BRA DI2
DI1     CMPU #P2
        BNE DI3
        LDA <IN2
DI2     ANDA #4
        BNE DI4
DI3     JMP $8347
DI4     PULS X,PC

; ---------------- enemigos ----------------
NEAR2   TST <TWO
        BNE NR1
        JMP $962A
NR1     LDU #P1
        JSR QDIST
        PSHS A
        LDU #P2
        JSR QDIST
        PSHS A
        LDB 15,X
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
        STD <TG2
        LDA ,S
        CMPA #4
        BCC NR5
        LDA 13,X
        STA 1,S
        JSR C2_962A
        LDA 1,S
        STA 13,X
NR5     LEAS 2,S
        JMP $962A
NRP2    LDA 15,X
        ORA #2
        STA 15,X
        LDD #P2
        STD <TG2
        LDA 1,S
        CMPA #4
        BCC NR6
        LDA 13,X
        STA ,S
        JSR $962A
        LDA ,S
        STA 13,X
NR6     LEAS 2,S
        JMP C2_962A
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
SUBT2   PSHS U
        LDU <TG2
        SUBD -6,U
        PULS U,PC
CONT2   JSR $97D0
        BNE CTR
        TST <TWO
        BEQ CTR
        JMP C2_97D0
CTR     RTS

; ---------------- balas ----------------
; dueno de la bala: 0 = P1, 1 = P2
DUENO   LDA <CURP
        STA 8,U
        LDA #$E0
        LDB ,Y+
        RTS
; la bala de P2 corre con sus balas en <CA (la rutina las repone)
BULW    TST <TWO
        BEQ BUL0
        LDA 8,X
        BEQ BUL0
        BSR BUSW
        JSR $D22C
BUSW    LDD <$CA
        LDU <CCA
        STD <CCA
        STU <$CA
        RTS
BUL0    JMP $D22C
; bala contra enemigo: apunta quien le da
HIT2    JSR $D69F
        BEQ HIR
        LDA <TWO
        BEQ HI1
        LDA 15,U
        ANDA #$FE
        ORA 8,X
        STA 15,U
HI1     LDA #1
HIR     RTS
; bala enemiga contra los dos. El original suma luego $40 a <15: a P2 se le suma aqui
ENBUL   JSR $D674
        BNE EBR
        TST <TWO
        BEQ EBR
        JSR C2_D674
        BEQ EBR
        LDA <C15
        ADDA #$40
        STA <C15
        LDA <$15
        SUBA #$40
        STA <$15
        LDA #1
EBR     RTS
GREN1   JSR $D768
        BNE EBR
        TST <TWO
        BEQ EBR
        JMP C2_D768
GREN2   JSR $D852
        TST <TWO
        BEQ EBR
        JMP C2_D852
; puntos: a quien le dio
PTS2    LDU #$145E
        PSHS A
        LDA <TWO
        BEQ PT9
        LDA 15,X
        ANDA #1
        BEQ PT9
        LDU #$16FA
PT9     PULS A,PC
;@CLON C2_962A 962A 97D0
;@CLON C2_97D0 97D0 9814
;@CLON C2_D674 D674 D69F
;@CLON C2_D768 D768 D852
;@CLON C2_D852 D852 D93C
FIN2

; ================= ganchos =================
        ORG $84DB       ;@ 3 80b1deca
        JSR CREA
        ORG $87A2       ;@ 3 05e15bba
        JSR PLAY
        ORG $8931       ;@ 3 05e15bba
        JSR PLAY
        ORG $8936       ;@ 5 c57b7809
        JSR ALLD
        NOP
        NOP
        ORG $8343       ;@ 4 68038ac1
        JMP DIBU
        NOP
        ORG $8E6E       ;@ 4 9813d83f
        JMP CKR
        NOP
        ORG $8F96       ;@ 4 9813d83f
        JMP CKL
        NOP
        ORG $90EE       ;@ 4 9b970c51
        JMP CKU
        NOP
        ORG $B298       ;@ 3 ce67501b
        JSR NEAR2
        ORG $B60E       ;@ 3 bce0b541
        JSR SUBT2
        ORG $BCD7       ;@ 3 bce0b541
        JSR SUBT2
        ORG $BDB2       ;@ 3 bce0b541
        JSR SUBT2
        ORG $C0F1       ;@ 3 bce0b541
        JSR SUBT2
        ORG $CDA7       ;@ 3 bce0b541
        JSR SUBT2
        ORG $CDC4       ;@ 3 bce0b541
        JSR SUBT2
        ORG $CAC2       ;@ 3 1dabb738
        LDU <TG2
        NOP
        ORG $CBB2       ;@ 3 8a147a58
        JSR CONT2
        ORG $A2D2       ;@ 4 9e6611d9
        JSR DUENO
        NOP
        ORG $A642       ;@ 4 9e6611d9
        JSR DUENO
        NOP
        ORG $D214       ;@ 2 c00fd981
        FDB BULW
        ORG $D249       ;@ 3 8515581d
        JSR HIT2
        ORG $D2A1       ;@ 3 8515581d
        JSR HIT2
        ORG $D2FF       ;@ 3 8515581d
        JSR HIT2
        ORG $D349       ;@ 3 8515581d
        JSR HIT2
        ORG $D399       ;@ 3 b2cd63ed
        JSR ENBUL
        ORG $D3D7       ;@ 3 b2cd63ed
        JSR ENBUL
        ORG $D576       ;@ 3 bfd70ee3
        JSR GREN1
        ORG $D633       ;@ 3 fe43cb9e
        JSR GREN2
        ORG $C32C       ;@ 3 c60dc9fe
        JSR PTS2
        ORG $9E1E       ;@ 3 4838d4d6
        JMP PUERTA
        ORG $8173       ;@ 4 47d50a05
        JSR EN2
        NOP
        ORG $8191       ;@ 3 cc0a23c4
        JSR ACK2
        ORG $81A9       ;@ 3 cc0a23c4
        JSR ACK2
        ORG $B205       ;@ 6 f541ecb4
        JMP CREAR
        NOP
        NOP
        NOP
        ORG $B1FB       ;@ 3 c6ac80bf
        JSR LIM
