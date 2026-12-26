* Kicker / Shao-lin's Road a 2 jugadores simultaneos - fuente del hack (6809)
* Se ensambla con tools/build.py sobre el programa original.
* Zona libre: $FC6B-$FFEF. Los cambios sobre codigo original van en bloques "ORG $xxxx ; GANCHO".
*
* Diseno (ver NOTAS_JUEGO.md):
*  - P2 usa los huecos de objeto 20/21 ($3380/$33A0) para cabeza/cuerpo y guarda sus partes 2/3
*    (pierna de la patada, estrella del golpe) en RAM (P2X). Cada fotograma, en "jugando", se ejecuta
*    la rutina del jugador ($6E7B + $761C) otra vez con el contexto de P2 intercambiado.
*  - Datos de P2 en el almacen del modo alterno ($2BC0 = vidas, $2BC5-$2BCC = vida extra y puntos).

* ---------------- rutinas y variables del juego ----------------
L6E7B   EQU    $6E7B           ; elige el mando del jugador actual -> $2A38
L761C   EQU    $761C           ; rutina del jugador
L8FC2   EQU    $8FC2           ; anade un hueco a la tabla de sprites (X = hueco+$10, U = tabla)
L8FA1   EQU    $8FA1
L8FB5   EQU    $8FB5
L68DF   EQU    $68DF
L90AF   EQU    $90AF           ; enemigos: contacto ($992B), especiales ($920F), bucle ($90BE)
L992B   EQU    $992B
L90BE   EQU    $90BE           ; camara (lleva $3104 hacia $D2 y desplaza los 24 huecos)           ; rellena el resto de la tabla de sprites y RTS

* ---------------- RAM del hack (comprobada libre) ----------------
P2X     EQU    $29C2           ; 64 bytes: huecos 2/3 de P2 (cuando no se ejecuta P2)
* pagina directa $2AD6-$2AEF
P2ACT   EQU    $D6             ; 1 = P2 jugando
P2PEND  EQU    $D7             ; 1 = P2 entra al empezar a jugar (START2 en el titulo)
TMPU    EQU    $D8             ; 2 bytes
P2V     EQU    $DA             ; 4 bytes: $38,$39 (mando), $C2 (muerto), $D2 (objetivo de camara) de P2
ITEMN   EQU    $DF             ; huecos de objetos recogibles: 4 (18-21) o 2 (18-19) con P2 jugando
TGT     EQU    $E0             ; 5 bytes: objetivo de cada pareja de enemigos (0 = P1, 1 = P2)
PASS    EQU    $E5             ; pasada de enemigos en curso (0 = P1, 1 = P2)
P2G     EQU    $E6             ; 2 bytes: $3031/$3032 de P2 (agarrado, etc.)
CNT     EQU    $E8             ; contador de SWAPW
TCNT    EQU    $E9             ; contador para recalcular objetivos cada 4 fotogramas
ODEAD   EQU    $EA             ; >0: el secundario esta muerto (cuenta atras hasta reaparecer)
OINV    EQU    $EB             ; >0: el secundario acaba de aparecer (invulnerable, parpadea)
TDEAD   EQU    190             ; fotogramas muerto: animacion de muerte y luego oculto
ANIMT   EQU    150             ; fotogramas de la animacion de muerte (como la original)
L6623   EQU    $6623           ; arranca una animacion (U = tabla, B = numero, X = hueco+$10)
L662A   EQU    $662A           ; avanza la animacion de un hueco
PARK    EQU    $EC             ; 1 = secundario aparcado en 15/16 durante el fin de fase
TINV    EQU    120             ; fotogramas invulnerable al aparecer
P2SC    EQU    $DE             ; 1 = la tarea de puntos en curso es de P2
ITEMN_  EQU    $DF             ; huecos de objetos recogibles: 4 (18-21) o 2 (18-19) con P2 jugando

P2COL   EQU    $04
P2FLASH EQU    $05             ; color de P2 cuando parpadea (P1 usa el 2)             ; color de P2 (P1 usa el 0; el 2, parpadeo, se deja igual)

* ================= ganchos en el codigo original =================

* Mando: elegir siempre segun el jugador actual ($2A1C), sin mirar el DIP de mandos ni la cabina.
        ORG    $6E87           ; GANCHO  (BNE $6E8D -> BRA $6E8D)
        BRA    $6E8D

* Camara con el tiempo agotandose ($3068): solo los huecos 22/23 quedan fijos (20/21 son de P2).
        ORG    $68FC           ; GANCHO
        LDX    #$33D0
        LDA    #$02

* Jugando: antes del jugador 1, ejecutar a P2.
        ORG    $6858           ; GANCHO  (JSR $6E7B)
        JSR    P2FRAME

* Jugando: tabla de sprites con las partes de P2 y su color.
        ORG    $686F           ; GANCHO  (JMP $8FA1)
        JMP    SPRTAB

* Objetos recogibles (huecos 18-21): con P2 jugando solo se procesan 18-19.
        ORG    $B033           ; GANCHO  (LDB #$04, recoger)
        LDB    <ITEMN
        ORG    $B1B0           ; GANCHO  (LDB #$04, mover)
        LDB    <ITEMN
        ORG    $B123           ; GANCHO  (LDB #$04, buscar hueco libre)
        LDB    <ITEMN

* Camara: con P2, seguir el punto medio de los dos y limitar a los dos a la pantalla.
        ORG    $6864           ; GANCHO  (JSR $68DF)
        JSR    CAM

* Inicio de partida: P2 no esta jugando (salvo que venga de START2 en el titulo).
        ORG    $670C           ; GANCHO  (JSR $6E19)
        JSR    GINIT

* Game over: solo "GAME OVER", sin "PLAYER ONE/TWO" debajo.
        ORG    $6BC9           ; GANCHO  (LDU #$BE0E ...)
        BRA    $6BDA

* Enemigos: segunda pasada con el contexto de P2 para los que van a por P2.
        ORG    $7616           ; GANCHO  (JSR $90AF)
        JSR    ENEMIES
        ORG    $90C9           ; GANCHO  (LDA -16,X / BEQ $9105): filtro por objetivo
        JSR    FILT1
        NOP
        ORG    $9940           ; GANCHO  (LDA -16,X / LBEQ $9A34): filtro por objetivo (contacto)
        JSR    FILT2
        NOP
        NOP
        NOP

* Arranque: sin la comprobacion de sumas de ROM (libera $B98F-$B9F0 y $B9FE-$BA1C para el hack).
        ORG    $B98D           ; GANCHO  (LDU #$FC63 ...)
        BRA    $B9F1
* Arranque: sin el chequeo de RAM (libera $B8D3-$B96C, $B7E1-$B852 y sus textos en $FC47).
        ORG    $B8D0           ; GANCHO  (CLRA / LDX #$33A0 ...)
        JMP    $B96D

* Muerte del principal: si el otro sigue vivo, se cambian los papeles en vez de reiniciar la fase.
        ORG    $9006           ; GANCHO  (JSR $68CE)
        JSR    MAINDIE

* Vidas en el marcador (tareas 9 y 11): las de P1 a la izquierda y las de P2 a la derecha.
        ORG    $72E1           ; GANCHO  (LDX #$3FA2 ...)
        JMP    LIVES

* Fin de fase (subestado 5, paso 1): el secundario tambien termina su accion y hace la animacion.
        ORG    $BDFC           ; GANCHO  (tabla de pasos del fin de fase: $6A66)
        FDB    STAGEEND

* Sin modo de servicio (quitado con permiso del usuario para hacer sitio): el DIP de servicio ya no
* lleva al estado 3. Libera $B453-$B7AE y sus datos $F8E5-$FC46.
        ORG    $BA24           ; GANCHO  (BEQ $BA28 -> BRA $BA28)
        BRA    $BA28

* Color de P2 en todas las tablas de sprites: $8FC2 (comun a todas) copia el atributo de cada hueco.
        ORG    $8FE2           ; GANCHO  (LDA -7,X / STA ,U+)
        JSR    ATTR
        NOP
        ORG    $8FCA           ; GANCHO  (LDA -7,X / EORA #$C0 / STA ,U+): pantalla volteada
        JSR    ATTRF
        NOP
        NOP
        NOP

* Fin de fase: tabla de sprites con los brazos del secundario aparcado
        ORG    $6A48           ; GANCHO  (JMP L8FA1)
        JMP    SPRTABE

* Indicadores DAMAGE: con dos jugadores, el de P1 sube a la fila 2 y el de P2 va debajo (fila 3,
* donde estaba); las cabezas de enemigos restantes suben a la fila 1. Solo, todo como el original.
        ORG    $724C           ; GANCHO  (LDX #$3D83: dibuja la fila DAMAGE)
        JMP    DRAWM
        ORG    $7721           ; GANCHO  (LDY #$3E23)
        JSR    METY
        NOP
        ORG    $7B7E           ; GANCHO  (LDY #$3E23)
        JSR    METY
        NOP
        ORG    $7BA6           ; GANCHO  (LDY #$3E23)
        JSR    METY
        NOP
        ORG    $773A           ; GANCHO  (LDA #1 / STA $39C3)
        JSR    OUTBX
        NOP
        NOP
        ORG    $6B57           ; GANCHO  (STA $39C3)
        JSR    OUTBX
        ORG    $6B83           ; GANCHO  (LDY #$3D83)
        JSR    METY2
        NOP
        ORG    $A5E8           ; GANCHO  (LDX #$3E62)
        JSR    HEADX

* Cola de tareas: la tarea 4 (sumar puntos) encolada en el contexto de P2 lleva el bit 7 en B.
        ORG    $65F2           ; GANCHO  (LDY <$12)
        JSR    QHOOK
* Tarea 4: sumar a P1 o a P2 segun ese bit.
        ORG    $6FD0           ; GANCHO  (ASLB / LDY #$BF83 / LDX #$2A85)
        JSR    TSCORE
        BRA    $6FD8
        ORG    $701C           ; GANCHO  (dibujo de los puntos en la posicion de P1 o P2)
        JMP    SCDISP

* Titulo: START2 empieza una partida de un jugador y P2 entra al empezar a jugar.
        ORG    $6393           ; GANCHO  (LDD #$0001)
        JSR    START2

* ================= codigo nuevo (lo coloca build.py en las zonas libres) =================
* --- START2 en el titulo: D = 0 (partida de 1 jugador, jugador actual 0) y P2 pendiente ---
START2  LDA    #$01
        STA    <P2PEND
        CLRA
        CLRB
        RTS

* --- cada fotograma en "jugando" ---
P2FRAME JSR    L6E7B           ; mando de P1 (original)
        PSHS   A               ; $761C usa A
        TST    <$1E            ; demo: P2 no juega (y se olvida la partida anterior)
        BNE    .partida
        CLR    <P2ACT
        CLR    <P2PEND
        BRA    .fin
.partida
        TST    <P2PEND
        BEQ    .nopend
        CLR    <P2PEND
        JSR    P2JOIN
.nopend LDA    <P2ACT
        BEQ    .nolbl
        JSR    SECLBL          ; rotulo fijo del secundario (el original solo hace parpadear el del principal)
        LDA    <P2ACT
.nolbl
        BNE    .act
        ; START del jugador que falta (START2, o START1 si sigue solo P2), con credito
        LDA    <$30            ; sistema (1 = pulsado)
        COMA
        ORA    <$33            ; ...y no lo estaba
        COMA
        LDB    #$10
        TST    <$1C
        BEQ    .b
        LDB    #$08
.b      PSHS   B
        ANDA   ,S+
        BEQ    .fin
        TST    <$41            ; juego libre
        BNE    .gratis
        TST    <$21            ; creditos
        BEQ    .fin
        DEC    <$21
.gratis JSR    P2JOIN
.act    LDA    <ODEAD          ; secundario muerto: cuenta atras
        BEQ    .nomuer
        CMPA   #TDEAD-ANIMT
        BLS    .dec
        LDX    #$3390          ; animacion de muerte
        JSR    L662A
        JSR    DBODY
.dec    DEC    <ODEAD
        BNE    .fin
        TST    $2BC0           ; sin vidas: queda fuera
        BEQ    .fuera
        JSR    P2SPAWN         ; reaparece junto al principal
        BRA    .fin
.nomuer LDA    $3380           ; huecos borrados (fase nueva): volver a colocar al secundario
        BNE    .vivo
        ORA    $33A0           ; ...cuando no haya un objeto en 20/21
        BNE    .fin
        TST    $2BC0
        BEQ    .fuera
        JSR    P2SPAWN
.vivo   TST    <OINV
        BEQ    .fin
        DEC    <OINV
        BRA    .fin
.fuera  CLR    <P2ACT
        CLR    $3380
        CLR    $33A0
        JSR    DRAWM           ; vuelve la disposicion de un jugador
        JSR    QLIVES
.fin    LDB    #4              ; huecos de objetos recogibles: 18-21, o 18-19 con P2
        TST    <P2ACT
        BEQ    .itn
        LDB    #2
.itn    STB    <ITEMN
        PULS   A,PC

* --- entra P2: vidas, puntos y vida extra como al empezar partida ---
P2JOIN  LDA    <$40            ; vidas iniciales (DIP)
        STA    $2BC0
        LDX    #$2BC5
        CLR    ,X+             ; $2BC5 = $7D
        LDD    <$49            ; umbral de vida extra
        STD    ,X++
        LDA    <$4B
        STA    ,X+
        CLRA
        CLRB
        STD    ,X++            ; puntos $2BC9-$2BCC
        STD    ,X
        LDA    #$01
        STA    <P2ACT
        JSR    QLIVES
        JSR    SECSC           ; sus puntos (0) en su lado del marcador
        ; sigue en P2SPAWN (mismo trozo)

* crea a P2 limpio en el suelo, a la altura horizontal de P1 (como $746B crea a P1) ---
P2SPAWN LDX    #$3380
        LDB    #64
.c1     CLR    ,X+
        DECB
        BNE    .c1
        LDX    #P2X
        LDB    #64
.c2     CLR    ,X+
        DECB
        BNE    .c2
        LDD    #$0000
        STD    <P2V
        STD    <P2V+2
        LDX    #$3390
        LDA    #$80
        STA    -16,X           ; activo (cabeza y cuerpo)
        STA    $33A0
        STA    -7,X            ; atributos
        STA    $33A9
        LDA    $3104           ; misma posicion horizontal que P1
        STA    -12,X
        STA    $33A4
        LDA    #$20            ; en el suelo
        STA    -10,X
        ADDA   #$10
        STA    $33A6
        LDD    #$0800          ; dibujos
        STA    -8,X
        STB    $33A8
        LDD    #$C1FF
        STD    -6,X
        CLR    <ODEAD
        CLR    <PARK
        CLR    <P2G            ; sin estados de golpe heredados
        CLR    <P2G+1
        CLR    <P2V+2
        LDA    #TINV
        STA    <OINV
        JMP    DRAWM           ; su indicador DAMAGE vacio (y la disposicion de dos)

* --- intercambia el contexto de P1 y P2 ---
SWAP    LDX    #$3100          ; huecos 0/1 <-> 20/21
        LDU    #$3380
        LDB    #64/8
        JSR    SWAPW
        LDX    #$3140          ; huecos 2/3 <-> P2X
        LDU    #P2X
        LDB    #64/8
        JSR    SWAPW
        LDX    #$2A7D          ; vida extra y puntos <-> almacen de P2
        LDU    #$2BC5
        LDB    #8/8
        JSR    SWAPW
        LDD    <$38            ; mando actual y anterior
        LDX    <P2V
        STD    <P2V
        STX    <$38
        LDA    <$78            ; vidas
        LDB    $2BC0
        STA    $2BC0
        STB    <$78
        LDA    <$C2            ; muerto
        LDB    <P2V+2
        STA    <P2V+2
        STB    <$C2
        LDA    <$D2            ; objetivo de camara
        LDB    <P2V+3
        STA    <P2V+3
        STB    <$D2
        LDD    $3031           ; agarrado, etc. (por jugador)
        LDX    <P2G
        STD    <P2G
        STX    $3031
        LDA    <$1C            ; jugador actual
        EORA   #$01
        STA    <$1C
        RTS

* intercambia B grupos de 8 bytes entre X y U
SWAPW   STB    <CNT
.l      LDD    ,X
        LDY    ,U
        STY    ,X++
        STD    ,U++
        LDD    ,X
        LDY    ,U
        STY    ,X++
        STD    ,U++
        LDD    ,X
        LDY    ,U
        STY    ,X++
        STD    ,U++
        LDD    ,X
        LDY    ,U
        STY    ,X++
        STD    ,U++
        DEC    <CNT
        BNE    .l
        RTS

* --- cola de tareas: marca la tarea de puntos de P2 ---
QHOOK   CMPA   #$04
        BNE    .r
        TST    <$1C
        BEQ    .r
        ORB    #$80
.r      LDY    <$12            ; instruccion original
        RTS

* --- dibujo de los puntos de quien los ha ganado ---
SCDISP  LDX    #$3F60          ; posicion en pantalla: la de P1 o la de P2
        TST    <P2SC
        BEQ    .x
        LDX    #$3CE0
.x      LDU    #$2A81          ; puntos: del principal o del secundario
        LDA    <P2SC
        EORA   <$1C
        BEQ    .d
        LDU    #$2BC9
.d      LDB    #$00
        JMP    $7031

* --- TGT[i] = jugador mas cercano a la pareja i (distancia horizontal + vertical). Se cambia de objetivo
* solo si el otro esta claramente mas cerca (16 pixeles), para que no tiemble.
TARGETS TST    <P2ACT
        BEQ    .borra
        TST    $3380           ; P2 en pantalla
        BEQ    .borra
        LDA    <ODEAD          ; muerto o recien aparecido: nadie va a por el
        ORA    <OINV
        BNE    .borra
        INC    <TCNT
        LDA    <TCNT
        ANDA   #$03
        BNE    .r4
        LDX    #$31B0
        LDU    #$2A00+TGT
        LDB    #5
.bucle  TST    -16,X           ; pareja activa
        BEQ    .sig
        PSHS   B
        LDA    -12,X
        SUBA   $3104
        JSR    ABSA
        STA    <TMPU
        LDA    -10,X
        SUBA   $3106
        JSR    ABSA
        ADDA   <TMPU
        BCC    .s1
        LDA    #$FF
.s1     STA    <TMPU           ; distancia a P1
        LDA    -12,X
        SUBA   $3384
        JSR    ABSA
        STA    <TMPU+1
        LDA    -10,X
        SUBA   $3386
        JSR    ABSA
        ADDA   <TMPU+1
        BCC    .s2
        LDA    #$FF
.s2     PULS   B               ; A = distancia a P2
        TST    ,U
        BNE    .ahora2
        ADDA   #16             ; va a por P1: cambia si P2 esta 16 mas cerca
        BCS    .sig
        CMPA   <TMPU
        BHS    .sig
        INC    ,U
        BRA    .sig
.ahora2 SUBA   #16             ; va a por P2: cambia si P1 esta 16 mas cerca
        BCS    .sig
        CMPA   <TMPU
        BLS    .sig
.p1     CLR    ,U
.sig    LEAX   $40,X
        LEAU   1,U
        DECB
        BNE    .bucle
.r4     RTS
.borra  LDD    #$0000
        STD    <TGT
        STD    <TGT+2
        STA    <TGT+4
        RTS

* valor absoluto de A
ABSA    BPL    .r
        NEGA
.r      RTS


* --- filtros de los bucles de enemigos: salta la pareja si no esta activa o no toca en esta pasada
FILT1   PSHS   D,U
        LDD    #$9105
        JMP    FILT
FILT2   PSHS   D,U
        LDD    #$9A34
FILT    STD    <TMPU
        LDA    -16,X
        BEQ    .salta
        TFR    X,D
        SUBD   #$31B0
        ASLB
        ROLA
        ASLB
        ROLA                   ; A = numero de pareja
        LDU    #$2A00+TGT
        LDA    A,U
        CMPA   <PASS
        BNE    .salta
        PULS   D,U,PC
.salta  PULS   D,U
        LEAS   2,S
        JMP    [$2A00+TMPU]


* --- tarea 4: B = puntos (bit 7 = de P2). Sale con B*2, Y=$BF83 y X = fin de los puntos ---
TSCORE  CLR    <P2SC           ; P2SC = de quien son los puntos (0 = P1, 1 = P2)
        TSTB
        BPL    .p1
        INC    <P2SC
        ANDB   #$7F
.p1     LDX    #$2A85          ; del principal...
        LDA    <P2SC
        EORA   <$1C
        BEQ    .pr
        LDX    #$2BCD          ; ...o del secundario
.pr     ASLB
        LDY    #$BF83
        RTS

* --- tabla de sprites (sustituye a $8FA1) con las partes y el color de P2 ---
SPRTAB  TST    <P2ACT
        BEQ    .tab
        LDA    P2X+4           ; la camara no mueve P2X: aplicar el desplazamiento del fotograma
        ADDA   <$D3
        STA    P2X+4
        LDA    P2X+$24
        ADDA   <$D3
        STA    P2X+$24
.tab    LDU    #$30A0
        LDX    #$33F0
        JSR    L8FC2           ; hueco 23
        LEAX   -$20,X
        JSR    L8FC2           ; hueco 22
        LEAX   -$20,X
        JSR    VISO            ; secundario visible? (muerto o recien aparecido: parpadea)
        BNE    .oculto
        JSR    L8FC2           ; hueco 21
        LEAX   -$20,X
        JSR    L8FC2           ; hueco 20
        LEAX   -$20,X
        BRA    .resto
.oculto LEAX   -$40,X
.resto  LDA    #20             ; huecos 19..0 como el original
        STA    <$50
.bucle  JSR    L8FC2
        LEAX   -$20,X
        DEC    <$50
        BNE    .bucle
        TST    <P2ACT          ; partes 2/3 del secundario, si queda sitio
        BEQ    .fin
        JSR    VISO
        BNE    .fin
        LDX    #P2X+$30
        BSR    .anade
        LDX    #P2X+$10
        BSR    .anade
.fin    JMP    L8FB5
.anade  CMPU   #$3100
        BHS    .r
        JMP    L8FC2
.r      RTS

* Z=1 si el secundario se ve en este fotograma (no muerto en la segunda mitad, parpadeo cada 4)
VISO    LDA    <ODEAD
        BEQ    .inv
        CMPA   #TDEAD-ANIMT
        BLS    .no
        CLRA                   ; animacion de muerte: visible
        RTS
.inv    LDA    <OINV
        BITA   #$04
        RTS
.no     LDA    #$01
        RTS

* --- camara con dos jugadores ---
* Lleva el punto medio de los dos al centro ($80), como mucho CAMV pixeles por fotograma, sin pasar
* de los limites de la fase (camara $2AD1 entre 0 y $70). Prepara $D3/$D5/$51 como $6936 y aplica el
* desplazamiento con la parte final de $68DF ($68E4: camara, scroll y los 24 huecos).
CAMV    EQU    3
CAMMAX  EQU    $70
CAM     TST    <P2ACT
        LBEQ   CAMORIG
        LDA    $3380
        LBEQ   CAMORIG
        LDA    $3104
        TST    <ODEAD          ; secundario muerto: solo el principal
        BNE    .solo
        ADDA   $3384
        RORA                   ; punto medio
.solo   SUBA   #$80            ; distancia al centro (con signo)
        BMI    .izq
        CMPA   #CAMV
        BLS    .d1
        LDA    #CAMV
.d1     STA    <$51
        LDB    #CAMMAX         ; lo que queda hasta el limite
        SUBB   <$D1
        CMPB   <$51
        BHS    .d2
        STB    <$51
.d2     LDA    <$51
        NEGA
        STA    <$D3
        CLR    <$D5
        BRA    .apl
.izq    NEGA
        CMPA   #CAMV
        BLS    .i1
        LDA    #CAMV
.i1     STA    <$51
        LDB    <$D1            ; lo que queda hasta 0
        CMPB   <$51
        BHS    .i2
        STB    <$51
.i2     LDA    <$51
        STA    <$D3
        LDA    #$01
        STA    <$D5
.apl    JSR    $68E4
        LDX    #$3104
        JSR    CLAMP
        LDX    #$3384
        JSR    CLAMP
        RTS
CLAMP   LDA    ,X              ; X = +4 de la cabeza; el cuerpo esta en +$20
        CMPA   #$14
        BHS    .hi
        LDA    #$14
        BRA    .st
.hi     CMPA   #$EC
        BLS    .r
        LDA    #$EC
.st     STA    ,X
        STA    $20,X
.r      RTS
CAMORIG JMP    L68DF

* --- enemigos: objetivo mas cercano y dos pasadas ---
ENEMIES JSR    TARGETS
        CLR    <PASS
        JSR    L90AF           ; principal: contacto, especiales y bucle de sus enemigos
        TST    <P2ACT          ; secundario en pantalla y vivo?
        BEQ    .r
        TST    $3380
        BEQ    .r
        TST    <ODEAD
        BNE    .r
        INC    <PASS
        JSR    SWAP            ; un solo intercambio por fotograma
        JSR    L6E7B           ; mando del secundario
        JSR    L761C           ; rutina del jugador para el secundario
        JSR    $900A           ; su vida extra por puntos
        JSR    PTIM            ; sus temporizadores (fin del golpe recibido, etc.)
        TST    <OINV           ; recien aparecido: los enemigos no le tocan
        BNE    .sw
        JSR    L992B           ; contacto de los enemigos con el secundario
        LDA    <TGT            ; alguno va a por el secundario?
        ORA    <TGT+1
        ORA    <TGT+2
        ORA    <TGT+3
        ORA    <TGT+4
        BEQ    .sw
        JSR    L90BE           ; bucle de los enemigos que van a por el secundario
.sw     JSR    SWAP
        CLR    <PASS
        TST    <P2V+2          ; ha muerto el secundario?
        LBNE   ODIE
.r      RTS

* muerte del secundario
ODIE    CLR    <P2V+2          ; muerte del secundario: pierde una vida y espera
        LDA    #TDEAD
        STA    <ODEAD
        CLR    P2X             ; sin pierna de patada ni estrella
        CLR    P2X+$20
        LDX    #$3390          ; animacion de muerte original (la n.7 de $C1E3, como $6B65)
        LDU    #$C1E3
        LDB    #$07
        JSR    L6623
        JSR    DBODY
        DEC    $2BC0
        JMP    QLIVES

* --- muere el principal ($9006): si el otro sigue, se cambian los papeles ---
MAINDIE LDD    <$85            ; tiempo agotado: muerte normal
        BEQ    .glob
        TST    <P2ACT
        BEQ    .glob
        TST    <ODEAD          ; el otro estaba esperando: reaparece ya
        BEQ    .cambia
        TST    $2BC0
        BEQ    .glob
        JSR    P2SPAWN
.cambia JSR    SWAP            ; el otro pasa a principal
        CLR    <OINV
        JMP    ODIE            ; y el que ha muerto pasa a secundario muerto
.glob   JMP    $68CE

* --- inicio de partida ---
GINIT   CLR    <P2ACT
        CLR    <PARK
        JMP    $6E19

* --- vidas de cada uno en su lado del marcador (sustituye a $72E1) ---
LIVES   PSHS   D,X,Y,U
        LDX    #$3FA2          ; P1 a la izquierda
        LDB    <$78
        TST    <$1C
        BEQ    .a
        LDB    $2BC0
.a      LDY    #$3F62
        BSR    DRAWL
        LDX    #$3D22          ; P2 a la derecha (si juega)
        CLRB
        TST    <$1C
        BEQ    .b
        LDB    <$78
        BRA    .c
.b      TST    <P2ACT
        BEQ    .c
        LDB    $2BC0
.c      LDY    #$3CE2
        BSR    DRAWL
        PULS   D,X,Y,U,PC
* X = posicion, B = vidas (contando la actual), Y = posicion del numero si son mas de 5
DRAWL   PSHS   B,X,Y
        LDA    #8
        PSHS   A
        LDD    #$1010
.cl     STD    ,X
        LEAX   -$20,X
        DEC    ,S
        BNE    .cl
        LEAS   1,S
        PULS   B,X,Y
        CMPB   #1
        BLS    .r
        DECB
        CMPB   #4
        BHI    .num
.ic     PSHS   B
        JSR    $732A           ; un icono
        PULS   B
        DECB
        BNE    .ic
.r      RTS
.num    PSHS   B,Y
        JSR    $732A
        PULS   B,Y
        LDA    <$61
        PSHS   A
        CLR    <$61
        TFR    Y,X
        CLRA
        JSR    $71BD           ; numero
        PULS   A
        STA    <$61
        RTS

* --- redibuja las vidas (encola la tarea 9) ---
QLIVES  PSHS   D,X,Y
        LDD    #$0900
        JSR    $65F2
        PULS   D,X,Y,PC

* --- fin de fase: el principal hace la pose "GUTS!" con el bocadillo en los huecos 20/21. El secundario
* se aparca en los huecos 15/16 (libres en ese momento) ya en la pose, con su color y en su suelo.
* Al empezar la fase siguiente se borran los huecos y P2FRAME lo vuelve a crear en 20/21.
STAGEEND
        TST    <P2ACT
        BEQ    .orig
        TST    <PARK
        BNE    .pose
        TST    <ODEAD
        BNE    .orig
        TST    $3380
        BEQ    .orig
        LDX    #$3380          ; copia cabeza y cuerpo a 15/16
        LDU    #$32E0
        LDB    #64
.cp     LDA    ,X
        CLR    ,X+
        STA    ,U+
        DECB
        BNE    .cp
        LDD    #$0F07          ; dibujos de la pose (como $7B56)
        STA    $32E8
        STB    $3308
        LDA    #$80
        STA    $32E9
        STA    $3309
        INC    <PARK
.pose   LDA    $3108           ; misma pose que el principal en cada fotograma
        STA    $32E8
        LDA    $3128
        STA    $3308
        LDA    $3109           ; mismo atributo (el color de P2 lo pone ATTR)
        STA    $32E9
        STA    $3309
        LDD    $3106           ; al lado del principal, en su piso y dentro de la pantalla
        STA    $32E6
        LDA    $3126
        STA    $3306
        LDA    $3104
        CMPA   #$80
        BHS    .izq
        ADDA   #$1C
        BRA    .x
.izq    SUBA   #$1C
.x      STA    $32E4
        STA    $3304
        SUBA   $3104           ; brazos (huecos 2/3 del principal) copiados en P2X con el mismo desplazamiento
        LDX    #$3140
        LDU    #P2X
        BSR    .brazo
        LDX    #$3160
        LDU    #P2X+$20
        BSR    .brazo
.orig   JMP    $6A66
.brazo  LDB    ,X
        STB    ,U
        PSHS   A
        ADDA   4,X
        STA    4,U
        PULS   A
        LDB    6,X
        STB    6,U
        LDB    8,X
        STB    8,U
        LDB    9,X
        STB    9,U
        RTS

* --- tabla de sprites del fin de fase: la original mas los brazos del aparcado ---
SPRTABE TST    <PARK
        BNE    .si
        JMP    L8FA1
.si     LDU    #$30A0
        LDA    #$18
        LDX    #$33F0
        STA    <$50
.b      JSR    L8FC2
        LEAX   -$20,X
        DEC    <$50
        BNE    .b
        LDX    #P2X+$30
        BSR    .an
        LDX    #P2X+$10
        BSR    .an
        JMP    L8FB5
.an     CMPU   #$3100
        BHS    .r
        JMP    L8FC2
.r      RTS

* --- atributo de un hueco para la tabla de sprites, con el color de P2 si el objeto es de P2 ---
* X = hueco+$10. Es de P2: huecos 0-3 si el principal es P2; huecos 20/21, partes P2X y (aparcado)
* huecos 15/16 si el secundario es P2. Color 0 -> P2COL, color 2 (parpadeo) -> P2FLASH.
ATTRF   LDA    -7,X
        EORA   #$C0
        BRA    ATTR1
ATTR    LDA    -7,X
ATTR1   BITA   #$0D            ; solo colores 0 y 2 (lo mas rapido primero)
        BNE    .st
        TST    <P2ACT
        BEQ    .st
        CMPX   #$3190          ; huecos 0-3: el principal
        BLO    .pri
        CMPX   #$32F0          ; huecos 4-14: enemigos
        BLO    .st
        CMPX   #$3390
        BEQ    .sec
        CMPX   #$33B0
        BEQ    .sec
        CMPX   #$3380          ; partes P2X ($29D2/$29F2) y aparcado (15/16)
        BHS    .st
        CMPX   #$3000
        BLO    .sec2           ; P2X
        TST    <PARK
        BEQ    .st
        CMPX   #$32F0
        BEQ    .sec2
        CMPX   #$3310
        BEQ    .sec2
.st     STA    ,U+
        RTS
.pri    TST    <$1C
        BNE    .col
        STA    ,U+
        RTS
.sec    TST    <PARK
        BNE    .st
.sec2   TST    <$1C
        BNE    .st
.col    BITA   #$02
        BEQ    .c0
        ANDA   #$F0
        ORA    #P2FLASH
        STA    ,U+
        RTS
.c0     ORA    #P2COL
        STA    ,U+
        RTS

* --- indicadores DAMAGE ---
* B = fila del indicador del jugador del contexto actual ($1C): 3 solo o P2, 2 para P1 con P2
MROW    LDB    #$03
        TST    <P2ACT
        BEQ    .r
        TST    <$1C
        BNE    .r
        DECB
.r      RTS
METY    PSHS   D
        BSR    MROW
        CLRA
        ADDD   #$3E20
        TFR    D,Y
        PULS   D,PC
METY2   PSHS   D
        BSR    MROW
        CLRA
        ADDD   #$3D80
        TFR    D,Y
        PULS   D,PC
OUTBX   PSHS   X,B
        BSR    MROW
        LDX    #$39C0
        ABX
        LDA    #$01
        STA    ,X
        PULS   X,B,PC
HEADX   LDX    #$3E62
        TST    <P2ACT
        BEQ    .r
        LEAX   -1,X
.r      RTS
* redibuja la zona central de las filas 1-3 segun haya uno o dos jugadores
DRAWM   PSHS   D,X,Y,U
        LDX    #$3D41          ; columnas 10..25, filas 1..3
        LDD    #$1000
.cl     STA    ,X
        STB    -$400,X
        STA    1,X
        STB    -$3FF,X
        STA    2,X
        STB    -$3FE,X
        LEAX   $20,X
        CMPX   #$3F41
        BLO    .cl
        LDX    #$3D83
        TST    <P2ACT
        BEQ    .uno
        LEAX   -1,X            ; P1 en la fila 2
        BSR    .fila
        LDD    #$0120          ; '1P' detras de OUT (columnas 11/10)
        STA    $3D62
        STB    $3D42
        LDX    #$3D83          ; P2 en la fila 3
        BSR    .fila
        LDD    #$0220          ; '2P'
        STA    $3D63
        STB    $3D43
        PULS   D,X,Y,U,PC
.uno    BSR    .fila
        PULS   D,X,Y,U,PC
.fila   LDY    #$C0C0          ; los 9 dibujos de 'OUT 123 DAMAGE' (como $724C)
        LDB    #9
.f      LDA    ,Y+
        STA    ,X
        CLR    -$400,X
        LEAX   $20,X
        DECB
        BNE    .f
        RTS

* cuerpo del secundario muerto tumbado junto a la cabeza (como $6B42)
DBODY   LDA    $3384
        ADDA   #$10
        STA    $33A4
        LDA    $3386
        STA    $33A6
        LDA    #$80
        STA    $3380
        STA    $33A0
        RTS

* --- temporizadores por jugador de $9042 (sin los de los huecos 22/23, que son comunes) ---
* El original solo los cuenta para el principal: sin esto, el secundario se queda con $3032
* (golpe en curso) puesto tras el primer golpe y los enemigos ya no le hacen nada.
PTIM    LDA    <$20
        ANDA   #$01
        BNE    .a
        LDA    $3102
        BEQ    .a
        DEC    $3102
        LDA    $3102
        CMPA   #$01
        BNE    .a
        LDA    #$03
        STA    $310F
.a      LDA    $3158
        BEQ    .b
        DEC    $3158
        BNE    .b
        CLR    $3032
.b      LDA    <$20
        ANDA   #$01
        BNE    .c
        LDA    $3159
        BEQ    .c
        DEC    $3159
.c      LDA    $3130
        BEQ    .d
        DEC    $3130
        BNE    .e
.d      CLR    $3131
.e      RTS

* --- marcador del secundario: rotulo y puntos (el original solo los pinta en partidas alternas) ---
SECLBL  TST    <$1C            ; identidad del secundario = la otra
        BNE    .p1
        LDD    #$0220          ; '2P' en $3D20/$3D00
        STA    $3D20
        STB    $3D00
        RTS
.p1     LDD    #$0120          ; '1P' en $3FA0/$3F80
        STA    $3FA0
        STB    $3F80
        RTS
SECSC   PSHS   D,X,U
        BSR    SECLBL
        LDU    #$2BC9          ; puntos del secundario
        LDX    #$3CE0
        TST    <$1C
        BEQ    .d
        LDX    #$3F60
.d      CLRB
        JSR    $7031
        PULS   D,X,U,PC
