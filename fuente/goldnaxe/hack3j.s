; =====================================================================
;  Golden Axe (goldnaxe1d) - hack 3 jugadores
;  Fase 1: lectura del mando de P3 y bloque de control propio.
;  Fase 2: COIN3/START3 y unirse a la partida.
;  Fase 3: personaje de P3 en el slot $C800, muerte, vidas, continuar,
;          reaparicion al empezar fase y game over con 3 jugadores.
;  Fase 4: marcador para 3 jugadores. Abajo, tres zonas de 13 columnas
;          (P1 0-12, P2 13-25, P3 26-38): barra de 5 bloques de 2 columnas,
;          vidas y retrato. Arriba, la caja de magia de P3 en la columna 31.
;  Fase 5: seleccion de personaje sin repetir. El carrusel de "SELECT PLAYER"
;          a mitad de partida (P1, P2 y ahora P3) solo ofrece personajes libres;
;          si solo queda uno, se asigna directamente.
;  Fase 6: los enemigos tienen en cuenta a P3: distancias y huecos de ataque,
;          eleccion de objetivo (38 copias, ver hack3j_enemigos.s), golpes,
;          deteccion de alcance y monturas. P3 pasa al slot 24 para quedar fuera
;          de los bucles de 'enemigos' (slots 8-23).
;  Correcciones tras probar en MAME: paleta propia del retrato de P3 (paleta de
;          texto 4), recoger pociones/comida, camara con los 3 jugadores y
;          marcador reordenado (vidas, retrato, barra).
;  Ensamblar: vasmm68k_mot -Fsrec -s28 -no-opt -o hack3j.srec hack3j.s
;  Aplicar:   python aplicar_parche.py
; =====================================================================

P3          equ $FFFFF900       ; bloque de control del jugador 3 ($80 bytes, RAM libre)
P1          equ $FFFFE000
P2          equ $FFFFE080
PUERTO_P3   equ $C41005         ; puerto "UNUSED" de la E/S estandar
HUD_P3      equ $001100D0       ; posicion del HUD en textram (provisional)
S3          equ $FFFFF980       ; estado de P3 (equivalente a $EC28 / $EC29)
TXT_P3      equ $00110CE5       ; textram fila 25, columna 26 (byte bajo): "PUSH 3P START"
ZONA_P1     equ $00110CB0       ; fila 25, columna 0  (marcador de P1)
ZONA_P2     equ $00110CCA       ; fila 25, columna 13 (marcador de P2)
ZONA_P3     equ $00110CE4       ; fila 25, columna 26 (marcador de P3)
MAGIA_P3    equ $0011006E       ; fila 0, columna 31 (caja de magia de P3)
SERVICE     equ $C41001         ; bit 6 = START3, bit 7 = COIN3 (como 'bullet')
OBJ_P3      equ $FFFFD200       ; slot 36 de la tabla de objetos (+ sombra/montura en $D280). Como P1 ($C000) y P2 ($C200),
                                ; su fuego de montura va en +$100 ($D300). Los repartidores de enemigos (@C2BE/@C348/@C3B0,
                                ; parejas 8-39) no usan 36-39 mientras P3 este en la partida
SEL_P3      equ $FFFFD300       ; slots 38-39: carrusel de seleccion de P3 (como P1 $C100 / P2 $C300)
SLOTS3      equ $FFFFF984       ; huecos de ataque de P3 (izquierda, derecha), como $ED5C/$ED5E
DIST3       equ $0C40           ; distancia a P3 = registro de objetivo ($ED60 + 10n) + DIST3 -> $F9A0+10n
SLOT_P3     equ $24
USADO3      equ $FFFFF98C       ; como $ECCE/$ECCF: P3 llego al final del juego (cuenta como jugador usado)
X_RES3      equ $1124           ; pantalla final: posicion del personaje de P3 (a la derecha de P2)
TXT_F3      equ $0011076F       ; pantalla final: rotulo GREAT!/WONDERFUL!/PERFECT! de P3
TXT_N3      equ $001106EF       ; pantalla final: "3P" y la fuerza de P3
GRP3        equ $FFFFC400       ; seleccion inicial: carrusel de P3 (3 objetos, $C400-$C500)
X_P1        equ $103C           ; centros de los tres carruseles de la seleccion inicial
X_P3        equ $10A5
X_P2        equ $110E
TXT_CONT3   equ $00110D65       ; textram fila 26, columna 26: "CONTINUE? n"
; estado S3 (como $EC28/$EC29): bit6 en la seleccion inicial, bit0 jugando, bit1 eligiendo, bit3 pedir continuar,
;                               bit4 cuenta atras de continuar, bit5 acaba de morir

LIBRE       equ $3C000          ; zona libre de la ROM ($399BC-$3FFFF = $FF)

; ---------------------------------------------------------------------
; Ganchos en el codigo original
; ---------------------------------------------------------------------
            org $1CC8           ; final de la rutina que reinicia los bloques de jugador
            jmp     p3_reset_bloque
            nop

            org $1D4C           ; final de la rutina que limpia entradas
            jmp     p3_reset_entradas

            org $1E50           ; guardado de las entradas de P1/P2 de este fotograma
            jsr     p3_leer
            nop

            org $1E7C           ; bucle "procesar entradas" por bloque
            jsr     p3_proceso

            org $1706           ; final de la gestion de P1/P2 (unirse/continuar) en el bucle de juego
            jsr     p3_juego    ; sustituye a: btst #7,$ec1b.w

            org $31B6           ; IRQ de VBlank: lectura de monedas
            jsr     p3_monedas  ; sustituye a: move.b $c41001.l,d0

            org $13AA           ; comprobacion de game over (P1 y P2 sin jugar)
            jsr     p3_vivos    ; sustituye a: move.b $ec29.w,d0 / andi.b #$1f,d0
            nop

            org $106E           ; inicio de fase: tras crear a P1/P2
            jsr     p3_inicio_fase  ; sustituye a: clr.b $e038.w / clr.b $e0b8.w
            nop

            org $19B6           ; otro inicio de fase (tras el mapa / bonus)
            jsr     p3_inicio_fase2 ; sustituye a: btst #1,$ec28.w

            org $C888           ; marcador de P1/P2 (abajo) y cajas de magia (arriba)
            jmp     p3_hud      ; sustituye a: lea $ec28.w,a0 / lea $c000.w,a6
            nop

; --- textos de P1/P2 recolocados a las nuevas zonas del marcador (y borrados de 13 columnas) ---
            org $13C6
            dc.l    ZONA_P1             ; borrar (era $110CB6)
            org $1440
            dc.l    ZONA_P1+1           ; PUSH 1P START / INSERT COIN (era $110CB7)
            org $1480
            dc.l    ZONA_P1             ; borrar al acabar la cuenta atras (era $110CB6)
            org $1484
            moveq   #$C,d0              ; 13 columnas (eran 16)
            org $1492
            dc.l    ZONA_P1+$80-1       ; "CONTINUE?" fila 26 (era $110D39, luego +2)
            org $1646
            dc.l    ZONA_P1+1           ; (era $110CB7)
            org $14DE
            dc.l    ZONA_P2             ; (era $110CE0)
            org $1554
            dc.l    ZONA_P2+1           ; (era $110CE1)
            org $1594
            dc.l    ZONA_P2             ; (era $110CDA)
            org $1598
            moveq   #$C,d0              ; 13 columnas (eran 16)
            org $15A8
            dc.l    ZONA_P2+$80+1       ; "CONTINUE?" fila 26 (era $110D61)
            org $16EA
            dc.l    ZONA_P2+1           ; (era $110CE1)
; --- "SELECT PLAYER" de la seleccion a mitad de partida: sin el espacio inicial y en su zona ---
            org $2670           ; carrusel de seleccion de P2 (a mitad de partida / inicio de fase)
            jmp     sel_p2      ; sustituye a: lea $110ce0.l,a0
            org $2688           ; carrusel de seleccion de P1
            jmp     sel_p1      ; sustituye a: lea $110cb2.l,a0
            org $2898           ; fin de la seleccion: crea al jugador elegido
            jsr     fin_seleccion   ; sustituye a: cmpa.w #$e000,a4 / bne $28ac
            org $26A2
            lea     ($2A93).w,a1        ; cadena sin el espacio inicial (era lea ($3ee,pc) -> $2A92)
            org $2794
            lea     ($2A93).w,a0        ; (era lea ($2fc,pc) -> $2A92)
            moveq   #$C,d0              ; 13 letras (eran 15)

; --- seleccion inicial con 3 jugadores (P1 izquierda, P3 centro, P2 derecha) ---
            org $2352
            move.w  #X_P1,d6            ; centro del grupo de P1 (era $1050)
            org $2364
            move.w  #X_P2,d6            ; centro del grupo de P2 (era $10E8)
            org $241A                   ; elegir personaje (sin repetir con ninguno de los otros dos)
            jmp     elige_sel
            org $240C                   ; final de la cuenta atras: P2 y P3 eligen a la fuerza
            jmp     fin_cuenta3
            org $2562                   ; todos los grupos activos han elegido?
            jsr     todos3
            bne.s   *+$18               ; -> $2580
            nop
            nop
            org $2648                   ; el carrusel no se para en un personaje ya elegido por otro
            jsr     ocupado3
            bne.s   *+$A                ; -> $2658
            bra.s   *+$16               ; -> $2666
            nop
            nop
            nop
            org $DC0                    ; al empezar la seleccion: grupo de P3 si pulso START3 en el titulo
            jsr     crea_grupo3
            org $E2C                    ; bucle de la seleccion: P3 puede unirse con START3
            jsr     union_sel3
            nop
            nop
            org $E72                    ; esperar a que acaben las animaciones (tambien las de P3)
            jsr     espera3
            org $EAC                    ; empieza la partida: P3 entra con el personaje elegido
            jsr     empieza3
            org $3227                   ; titulo: START1, START2 y START3 empiezan partida
            dc.b    $70
            org $329A
            jmp     titulo3
            nop

; --- puntuaciones: los enemigos que derriba P3 cuentan para P3 (no para P2) ---
            org $AAEE                   ; golpe/agarre del jugador: +$5E del enemigo = quien fue
            jsr     quien_a5
            org $AEA8
            jsr     quien_a5
            org $A9F2                   ; magia
            jsr     quien_magia
            org $19762                  ; sumar al registro de la fase del jugador +$5E (0 P1, 1 P2, 2 P3)
            jsr     cuenta3
            bra.s   *+8                 ; -> $19770
            nop
            nop
            nop
            org $19758                  ; punto para todos los que juegan
            jmp     todos_cuenta3
            org $A942                   ; "jugador usado" ($ECCE/$ECCF) tambien para P3
            jsr     usado3
            org $4F1E                   ; mejor marca por personaje: P3 con su personaje
            jsr     mejor3
            nop
            nop
            org $4AE2                   ; pantalla final: P3 con su espada en la tabla
            jsr     resultados3
            nop
            org $4CD4                   ; rotulo y espada de cada personaje
            jsr     etiqueta3
            org $4D88                   ; los personajes suben: tambien el de P3
            jsr     sube3
            nop

; --- los repartidores de huecos para enemigos no tocan los de P3 (slots 36-39) ---
            org $C2BE
            jsr     asigna3
            nop
            org $C348
            jsr     asigna3
            nop
            org $C3B0
            jsr     asigna3
            nop

; --- fase 6: enemigos contra P3 ---
            org $CB9E           ; registro de objetivo de cada enemigo (distancias)
            jmp     objetivo3   ; sustituye a: movea.w ($38,a6),a4 / clr.b ($1,a4)
            nop
            org $CC6C           ; reparto de huecos de ataque
            jmp     huecos3     ; sustituye a: move.w d2,$ed5e.w / rts
            org $AF22           ; golpe de enemigo contra jugadores: P2 (como el original) y P3
            jmp     golpe3      ; sustituye a: lea $ffffc200.l,a5 / tst.b (a5) / bpl $af3c
            org $AAAC           ; enemigo: jugador a su alcance
            jmp     alcance3    ; sustituye a: lea $ffffc200.l,a5 / ... / bra $abae
            org $CB0A           ; montura / agarre por objeto
            jmp     montar3     ; sustituye a: lea $c200.w,a5 / tst / ... (hasta $CB26)
            org $19530          ; caso especial: comprobar si el enemigo tiene hueco
            jmp     hueco_raro3 ; sustituye a: cmp.b $ed5f.w,d0 / beq $1953a (en $19536 sigue moveq #-1,d3 / rts)
            org $AE7A           ; ataque del jugador contra slots 8-39: no golpearse a si mismo
            jsr     salta_propio_ae
            org $AACA           ; agarre del jugador contra slots 8-39: idem
            jsr     salta_propio_aa
            org $AEB6           ; golpe entre jugadores (fuego amigo)
            jmp     pvp3
            org $1892           ; fin de fase: guardar la energia de los jugadores
            jsr     energia3    ; sustituye a: lea $c000,a0 / lea $c200,a1 / 2 x move.b ($70)
            nop
            nop
            nop
            nop
            nop
            nop
            nop

            org $11BA           ; colores de los retratos (cada fotograma): tras P1 y P2, P3
            jsr     p3_paleta   ; sustituye a: btst #6,$ec26.w
            org $180AA          ; objetos (pociones/comida): tras P1 y P2, P3
            jsr     recoger3    ; sustituye a: jsr $4702.l
            org $C0AE           ; camara horizontal: media de los jugadores
            jsr     camara_x    ; sustituye a: move.w $c02c/$c22c/$ed32 / bsr $c1c4
            nop
            nop
            nop
            nop
            nop
            org $C198           ; camara vertical
            jsr     camara_y    ; sustituye a: move.w $ed36,d2 / addi.w #$a0,d2 / bsr $c1c4
            nop
            nop
            nop

            org $753E           ; saltar el mapa / textos entre fases con un boton: tambien P3
            jmp     saltar3     ; sustituye a: btst #0,$ec29.w / beq / move.b $c41007.l,d0 ...

            include "hack3j_enemigos.s"

            org $321C           ; IRQ de VBlank: el bit 7 de SERVICE reiniciaba el juego.
            nop                 ; Ahora ese bit es COIN3 (sustituye a: btst #7,d0 / bne $333e)
            nop
            nop
            nop

; ---------------------------------------------------------------------
; Codigo nuevo
; ---------------------------------------------------------------------
            org LIBRE

; sustituye a: move.l #$1100ec,$e088.w / rts
p3_reset_bloque:
            move.l  #$1100ec,(P2+$08).w
            movem.l d0-d1/a0,-(sp)
            move.b  (P3+$18).w,-(sp)        ; conserva vidas/creditos, como hace el original
            lea     (P3).w,a0
            moveq   #0,d0
            moveq   #$1f,d1
.borra:     move.l  d0,(a0)+
            dbra    d1,.borra
            move.b  (sp)+,(P3+$18).w
            move.l  #HUD_P3,(P3+$08).w
            andi.b  #$40,(S3).w             ; conserva "START3 en el titulo"
            clr.b   (USADO3).w
            movem.l (sp)+,d0-d1/a0
            rts

; sustituye a: move.b d0,$e0ad.w / rts   (d0 = 0)
p3_reset_entradas:
            move.b  d0,(P2+$2D).w
            move.b  d0,(P3+$1E).w
            move.b  d0,(P3+$20).w
            move.b  d0,(P3+$1F).w
            move.b  d0,(P3+$2A).w
            move.b  d0,(P3+$2B).w
            move.b  d0,(P3+$2C).w
            move.b  d0,(P3+$2D).w
            rts

; sustituye a: move.b d0,$e01f.w / move.b d1,$e09f.w
; d0/d1 deben salir intactos (el original los sigue usando)
p3_leer:
            move.b  d0,(P1+$1F).w
            move.b  d1,(P2+$1F).w
            move.l  d2,-(sp)
            move.b  (P3+$1E).w,(P3+$20).w   ; historico, igual que @1D52
            move.b  (P3+$1F).w,(P3+$1E).w
            moveq   #0,d2
            btst    #0,$FFFFEC26.w          ; demo / entradas grabadas
            bne.s   .fin
            btst    #6,$FFFFEC26.w          ; secuencias automaticas (presentacion con Alex...):
            bne.s   .guion                  ; P3 hace lo mismo que P2
            tst.b   $FFFFECCC.w
            bne.s   .guion
            tst.b   $FFFFECCB.w
            bne.s   .guion
            move.b  PUERTO_P3,d2
            not.b   d2
            bra.s   .fin
.guion:     move.b  d1,d2                   ; la entrada de guion que el original da a P2 (@1DCC-@1E4C)
            move.b  (P2+$2D).w,(P3+$2D).w   ; y su "correr"
.fin:       move.b  d2,(P3+$1F).w
            andi.b  #6,d2                   ; salto+ataque a la vez -> magia/especial
            cmpi.b  #6,d2
            bne.s   .nada
            or.b    d2,(P3+$1E).w
.nada:      move.l  (sp)+,d2
            rts

; sustituye a: lea $e080.w,a0 / bsr $1e86
p3_proceso:
            lea     (P2).w,a0
            jsr     $1E86
            lea     (P3).w,a0
            jsr     $1E86
            rts

; ---------------------------------------------------------------------
; Fase 2
; ---------------------------------------------------------------------

; COIN3 cuenta como COIN1 (bit 0). d0 = puerto SERVICE, igual que el original.
p3_monedas:
            move.b  SERVICE,d0
            btst    #7,d0
            bne.s   .fin
            bclr    #0,d0
.fin:       rts

; Gestion de P3 en el bucle de juego (copia de lo que hace el original para P2 en @135C, @14CE y @1662).
; Al final repite la instruccion sustituida: btst #7,$ec1b.w (las banderas llegan al bne de $170C).
p3_juego:
            movem.l d0-d7/a0-a6,-(sp)
            btst    #0,$FFFFEC26.w          ; demo
            bne.w   .fin
            ; --- muerte (@135C) ---
            bclr    #5,(S3).w
            beq.s   .no_muere
            subq.b  #1,(P3+$18).w
            bne.s   .reaparece
            lea     (P3).w,a4
            jsr     $6BA0                   ; estadisticas de partida
            bclr    #0,(S3).w
            cmpi.b  #5,$FFFFED4A.w
            bcc.s   .no_muere
            bset    #3,(S3).w               ; pedir "continuar"
            bra.s   .no_muere
.reaparece: bsr.w   p3_aparecer
.no_muere:
            cmpi.b  #5,$FFFFED4A.w          ; en las ultimas fases no se puede entrar ni continuar
            bcc.w   .fin
            btst    #6,$FFFFEC26.w
            bne.w   .fin
            tst.b   $FFFFECCC.w
            bne.w   .fin
            ; --- empieza la cuenta atras de continuar (@14CE) ---
            bclr    #3,(S3).w
            beq.s   .sin_peticion
            bset    #4,(S3).w
            move.w  #$978,(P3+$2E).w        ; 9 segundos (+2F = fracciones)
            bsr.w   p3_borra_zona
.sin_peticion:
            btst    #4,(S3).w
            beq.w   .unirse
            ; --- cuenta atras (@14FA) ---
            jsr     $0EE0
            bcs.s   .cont_texto
            btst    #6,SERVICE              ; START3
            bne.s   .cont_texto
            move.b  d1,$FFFFEC00.w
            bsr.w   registra3               ; la partida anterior cuenta para la tabla (como @15EA)
            moveq   #0,d0                   ; y empieza un registro nuevo (como @15FC)
            move.l  d0,(P3+$3A).w
            move.l  d0,(P3+$3E).w
            move.w  d0,(P3+$42).w
            bsr.w   p3_iniciar_bloque
            tst.b   (P3+$30).w              ; conserva la magia, como P2 (@1526)
            bne.s   .con_magia
            move.b  #1,(P3+$30).w
.con_magia: move.b  #1,(S3).w
            bsr.w   p3_borra_zona
            bsr.w   p3_aparecer
            bra.w   .fin
.cont_texto:
            bsr.w   p3_rotulo_start
            subq.b  #1,(P3+$2F).w
            bcc.s   .digito
            move.b  #$78,(P3+$2F).w
            subq.b  #1,(P3+$2E).w
            bcc.s   .digito
            bclr    #4,(S3).w               ; se acabo el tiempo
            clr.b   (P3+$30).w              ; sin magia (como $E0B0 para P2)
            bsr.w   p3_borra_zona
            bra.w   .fin
.digito:    lea     txt_cont3(pc),a0
            lea     TXT_CONT3,a1
            moveq   #9,d0
            jsr     $3FEC
            move.b  (P3+$2E).w,d0
            addi.b  #$30,d0
            move.b  d0,(a1)
            bra.w   .fin
            ; --- unirse a mitad de partida (@1662) ---
.unirse:    move.b  (S3).w,d0
            andi.b  #$1F,d0
            bne.w   .fin                    ; P3 ya esta jugando
            jsr     $0EE0                   ; d1 = creditos - necesarios; C=1 si no llega
            bcs.s   .borra
            btst    #6,SERVICE              ; START3 (activo bajo)
            bne.s   .rotulo
            bsr.w   huecos_p3_libres        ; si un enemigo ocupa aun los slots de P3, esperar
            bne.s   .rotulo
            move.b  d1,$FFFFEC00.w          ; gasta el credito
            bsr.w   p3_iniciar_bloque
            moveq   #0,d0
            move.l  d0,(P3+$3A).w           ; puntuacion y datos de HUD
            move.l  d0,(P3+$3E).w
            move.w  d0,(P3+$42).w
            move.l  d0,(P3+$44).w
            move.l  d0,(P3+$48).w
            move.l  d0,(P3+$4C).w
            move.b  #1,(P3+$30).w           ; una vasija de magia
            clr.b   (USADO3).w
            bsr.w   p3_borra_zona
            bsr.w   p3_carrusel             ; elige personaje (o se le asigna si solo queda uno)
            move.w  #$41,d0
            jsr     $377E                   ; sonido de entrada (el mismo que P1/P2)
            bra.s   .fin
.rotulo:    bsr.w   p3_rotulo_start
            bra.s   .fin
.borra:     bsr.w   p3_borra_textos
.fin:       movem.l (sp)+,d0-d7/a0-a6
            btst    #7,$FFFFEC1B.w
            rts

; "PUSH 3P START" parpadeando
p3_rotulo_start:
            lea     TXT_P3,a1
            moveq   #12,d0
            btst    #0,$FFFFEC20.w
            beq.s   .apaga
            lea     txt_push3(pc),a0
            jmp     $3FEC
.apaga:     jmp     $3FF6

p3_borra_textos:
            lea     TXT_P3,a1
            moveq   #12,d0
            jsr     $3FF6
            lea     TXT_CONT3,a1
            moveq   #10,d0
            jmp     $3FF6

; ---------------------------------------------------------------------
; Fase 4: marcador para 3 jugadores (sustituye a @C888-@C8DC)
; ---------------------------------------------------------------------
p3_hud:
            lea     $FFFFEC28.w,a0
            lea     $FFFFC000.w,a6
            lea     (P1).w,a5
            lea     ZONA_P1,a2
            moveq   #0,d5                   ; paleta del retrato
            bsr.s   hud_jugador
            lea     $FFFFEC29.w,a0
            lea     $FFFFC200.w,a6
            lea     (P2).w,a5
            lea     ZONA_P2,a2
            move.w  #$200,d5                ; P2 usa otra paleta para el retrato, como el original
            bsr.s   hud_jugador
            lea     (S3).w,a0
            lea     (OBJ_P3).w,a6
            lea     (P3).w,a5
            lea     ZONA_P3,a2
            move.w  #-$200,d5               ; P3: paleta de texto 4 (la carga p3_paleta)
            bsr.s   hud_jugador
            ; cajas de magia (rutina original @C9D6: a5 = bloque, a0 = textram, a1 = tabla)
            lea     (P1).w,a5
            lea     $110044,a0
            lea     $CFA2,a1
            jsr     $C9D6
            lea     (P2).w,a5
            lea     $11005A,a0
            lea     $CFAE,a1
            jsr     $C9D6
            lea     (P3).w,a5
            lea     MAGIA_P3,a0
            lea     $CFAE,a1
            jmp     $C9D6

; a0 = byte de estado, a6 = objeto, a5 = bloque, a2 = fila 25 de su zona, d5 = suma de paleta del retrato
; Solo dibuja si el jugador esta jugando; si no, la zona es de los textos (PUSH START, CONTINUE...).
hud_jugador:
            btst    #0,(a0)
            bne.s   .dibuja
            rts
.dibuja:    moveq   #0,d2                   ; retrato 2x2 en las columnas 1-2 (tabla $CF4A)
            move.b  ($37,a5),d2
            lsl.w   #3,d2
            lea     $CF4A,a1
            adda.w  d2,a1
            move.w  (a1)+,d2
            add.w   d5,d2
            move.w  d2,2(a2)
            move.w  (a1)+,d2
            add.w   d5,d2
            move.w  d2,4(a2)
            move.w  (a1)+,d2
            add.w   d5,d2
            move.w  d2,$80+2(a2)
            move.w  (a1)+,d2
            add.w   d5,d2
            move.w  d2,$80+4(a2)
            moveq   #0,d2                   ; vidas en la columna 0 (tabla $CF62)
            move.b  ($18,a5),d2
            cmpi.b  #6,d2
            bcs.s   .v
            moveq   #6,d2
.v:         lsl.w   #2,d2
            lea     $CF62,a1
            adda.w  d2,a1
            move.w  (a1)+,(a2)
            move.w  (a1),$80(a2)
            addq.l  #6,a2                   ; la barra empieza en la columna 3
            lea     $CF32,a1                ; barra (parpadea al recibir golpes: +33)
            tst.b   ($33,a5)
            beq.s   .nb
            subq.b  #1,($33,a5)
            btst    #1,($33,a5)
            bne.s   .nb
            lea     $CF3E,a1
.nb:        moveq   #0,d1                   ; bloques = (energia + 15) / 16, maximo 5 (como @C978)
            move.b  ($70,a6),d1
            addi.w  #$F,d1
            andi.w  #$1F0,d1
            lsr.w   #4,d1
            cmpi.b  #6,d1
            bcs.s   .n
            moveq   #5,d1
.n:         moveq   #0,d4
.bloque:    cmp.w   d1,d4
            bcs.s   .lleno
            clr.l   (a2)
            clr.l   $80(a2)
            bra.s   .sig
.lleno:     move.w  (a1),(a2)               ; bloque de 2 columnas: extremo izquierdo + derecho
            move.w  4(a1),2(a2)
            move.w  6(a1),$80(a2)
            move.w  10(a1),$82(a2)
.sig:       addq.l  #4,a2
            addq.w  #1,d4
            cmpi.w  #5,d4
            bcs.s   .bloque
            rts

; como @0EFC para P2: vidas, activo y tiempo de juego
p3_iniciar_bloque:
            move.b  $FFFFEC19.w,(P3+$18).w
            move.b  #1,(P3+$1A).w
            clr.l   (P3+$10).w
            rts

; borra la zona de P3 en el marcador (13 columnas x filas 25 y 26), como @1432
p3_borra_zona:
            lea     ZONA_P3,a1
            moveq   #12,d0
            moveq   #0,d1
.b:         move.w  d1,$80(a1)
            move.w  d1,(a1)+
            dbra    d0,.b
            rts

; crea el personaje de P3 (copia de @A868 con los datos de P3) y salta al codigo comun @A89E
p3_aparecer:
            lea     (S3).w,a0
            lea     (OBJ_P3).w,a6
            move.b  #SLOT_P3,$FFFFED09.w
            lea     (P3).w,a5
            move.w  #$FFF0,d3               ; entrada andando desde la izquierda
            moveq   #$28,d7
            btst    #6,$FFFFEC26.w
            bne.s   .ir
            tst.b   $FFFFECC9.w
            bne.s   .ir
            move.w  #$90,d3
            moveq   #0,d7
            tst.b   $FFFFECC0.w
            beq.s   .ir
            move.w  #$B8,d3
.ir:        jmp     $A89E

; game over solo si tampoco juega P3. Las banderas de andi llegan al beq de $13B2
p3_vivos:
            move.b  $FFFFEC29.w,d0
            or.b    (S3).w,d0
            andi.b  #$1F,d0
            rts

; inicio de fase (@1052): P3 aparece si estaba jugando
p3_inicio_fase:
            clr.b   (P1+$38).w
            clr.b   (P2+$38).w
            movem.l d0-d7/a0-a6,-(sp)
            btst    #0,(S3).w
            beq.s   .sel
            bsr.w   p3_aparecer
.sel:       btst    #1,(S3).w               ; estaba eligiendo: vuelve a sacar el carrusel
            beq.s   .fin
            bsr.w   p3_carrusel
.fin:       movem.l (sp)+,d0-d7/a0-a6
            clr.b   (P3+$38).w
            rts

; inicio de fase (@199A): P3 aparece y la cuenta atras de continuar pasa a peticion, como @19E8
p3_inicio_fase2:
            movem.l d0-d7/a0-a6,-(sp)
            btst    #0,(S3).w
            beq.s   .sel
            bsr.w   p3_aparecer
.sel:       btst    #1,(S3).w
            beq.s   .cont
            bsr.w   p3_carrusel
.cont:      bclr    #4,(S3).w
            beq.s   .fin
            cmpi.b  #5,$FFFFED4A.w
            bcc.s   .fin
            bset    #3,(S3).w
.fin:       movem.l (sp)+,d0-d7/a0-a6
            btst    #1,$FFFFEC28.w
            rts

;---------------------------------------------------------------------
; Fase 5: seleccion de personaje sin repetir
;---------------------------------------------------------------------

; Personaje a excluir del carrusel segun quien este jugando.
; Entrada: a0/a1 = estado/bloque del otro jugador A, a2/a3 = del otro jugador B,
;          d6 = personaje por defecto (el que excluia el original).
; Salida:  d6 = personaje a excluir (carrusel), o el unico libre si d4 = 1.
libres:
            moveq   #0,d4
            btst    #0,(a0)
            beq.s   .solo_b
            btst    #0,(a2)
            beq.s   .solo_a
            moveq   #3,d6                   ; los dos ocupados: queda 3 - a - b
            sub.b   ($37,a1),d6
            sub.b   ($37,a3),d6
            moveq   #1,d4
            rts
.solo_a:    move.b  ($37,a1),d6
            rts
.solo_b:    btst    #0,(a2)
            beq.s   .nadie
            move.b  ($37,a3),d6
.nadie:     rts

; @2670: carrusel de P2 (excluye a P1 y a P3)
sel_p2:
            lea     $FFFFEC28.w,a0
            lea     (P1).w,a1
            lea     (S3).w,a2
            lea     (P3).w,a3
            move.b  (P1+$37).w,d6
            bsr.w   libres
            tst.b   d4
            bne.s   .directo
            lea     ZONA_P2,a0
            lea     $FFFFC300.w,a6
            lea     (P2).w,a4
            move.w  #$B8,d5
            jmp     $269E
.directo:   move.b  d6,(P2+$37).w
            move.b  #1,$FFFFEC29.w
            jmp     $A868

; @2688: carrusel de P1 (excluye a P2 y a P3)
sel_p1:
            lea     $FFFFEC29.w,a0
            lea     (P2).w,a1
            lea     (S3).w,a2
            lea     (P3).w,a3
            move.b  (P2+$37).w,d6
            bsr.w   libres
            tst.b   d4
            bne.s   .directo
            lea     ZONA_P1,a0
            lea     $FFFFC100.w,a6
            lea     (P1).w,a4
            move.w  #$88,d5
            jmp     $269E
.directo:   move.b  d6,(P1+$37).w
            move.b  #1,$FFFFEC28.w
            jmp     $A830

; carrusel de P3 (excluye a P1 y a P2). Si solo queda uno, P3 entra directamente con el.
p3_carrusel:
            lea     $FFFFEC28.w,a0
            lea     (P1).w,a1
            lea     $FFFFEC29.w,a2
            lea     (P2).w,a3
            move.b  (P1+$37).w,d6
            bsr.w   libres
            tst.b   d4
            bne.s   .directo
            move.b  #2,(S3).w               ; eligiendo
            lea     ZONA_P3,a0
            lea     (SEL_P3).w,a6
            lea     (P3).w,a4
            move.w  #$E8,d5
            jmp     $269E
.directo:   move.b  d6,(P3+$37).w
            move.b  #1,(S3).w
            bra.w   p3_aparecer

; @2898 (con jsr): fin del carrusel. P1 sigue en $289E, P2 en $28AC; P3 se crea aqui
; y se vuelve a $28B8 (movea.w (sp)+,a6 / rts), igual que el original.
fin_seleccion:
            cmpa.w  #$E000,a4
            beq.s   .p1
            cmpa.w  #$F900,a4
            beq.s   .p3
            move.l  #$28AC,(sp)
.p1:        rts
.p3:        move.b  #1,(S3).w
            bsr.w   p3_aparecer
            move.l  #$28B8,(sp)
            rts

;---------------------------------------------------------------------
; Fase 6: enemigos contra P3
;---------------------------------------------------------------------

; @CB9E: registro de objetivo del enemigo a6 (a4 = $ED60+10n): +1 jugador mas cercano
; (1 P1, 2 P2, 3 P3), +2/+6 distancia^2 a P1/P2, +DIST3 distancia^2 a P3 ($FFFFFFFF = no vale)
objetivo3:
            movea.w ($38,a6),a4
            clr.b   ($1,a4)
            moveq   #-1,d0
            move.l  d0,(DIST3,a4)
            tst.b   ($7B,a6)
            bmi.s   .fin
            tst.w   ($74,a6)
            bne.s   .fin
            lea     $FFFFC000.w,a5
            jsr     $CBDE
            move.l  d0,($2,a4)
            bmi.s   .p2
            move.b  #1,($1,a4)
.p2:        lea     $FFFFC200.w,a5
            jsr     $CBDE
            move.l  d0,($6,a4)
            bmi.s   .p3
            cmp.l   ($2,a4),d0
            bcc.s   .p3
            move.b  #2,($1,a4)
.p3:        btst    #0,(S3).w
            beq.s   .fin
            lea     (OBJ_P3).w,a5
            jsr     $CBDE
            move.l  d0,(DIST3,a4)
            bmi.s   .fin
            move.b  ($1,a4),d1
            beq.s   .es3
            cmpi.b  #1,d1
            bne.s   .c2
            cmp.l   ($2,a4),d0
            bcc.s   .fin
            bra.s   .es3
.c2:        cmp.l   ($6,a4),d0
            bcc.s   .fin
.es3:       move.b  #3,($1,a4)
.fin:       rts

; @CC6C: tras los huecos de P1/P2, los de P3 (enemigos cuyo mas cercano es P3)
huecos3:
            move.w  d2,$FFFFED5E.w
            clr.w   (SLOTS3).w
            btst    #0,(S3).w
            beq.s   .fin
            lea     (OBJ_P3).w,a3
            tst.b   (a3)
            bpl.s   .fin
            moveq   #3,d6
            move.w  #DIST3,d7
            jsr     $CC72
            move.w  d2,(SLOTS3).w
.fin:       rts

; prologo de los 38 bloques de enemigos: d0.b = id del enemigo, d7 = separacion lateral.
; Z=1 si el enemigo ya tiene hueco: a5 = jugador, d7 = -sep (izquierda) o +sep (derecha)
prologo3:
            move.w  d7,d1
            move.w  d7,d2
            neg.w   d2
            lea     $FFFFC000.w,a5
            move.w  d2,d7
            cmp.b   $FFFFED5C.w,d0
            beq.s   .si
            move.w  d1,d7
            cmp.b   $FFFFED5D.w,d0
            beq.s   .si
            lea     $FFFFC200.w,a5
            move.w  d2,d7
            cmp.b   $FFFFED5E.w,d0
            beq.s   .si
            move.w  d1,d7
            cmp.b   $FFFFED5F.w,d0
            beq.s   .si
            lea     (OBJ_P3).w,a5
            move.w  d2,d7
            cmp.b   (SLOTS3).w,d0
            beq.s   .si
            move.w  d1,d7
            cmp.b   (SLOTS3+1).w,d0
            beq.s   .si
            moveq   #0,d7
            moveq   #1,d1                   ; Z=0: sin hueco
.si:        rts

; eleccion de objetivo para un enemigo sin hueco (a4 = registro). Generaliza el original:
; prueba con los otros jugadores (el que tenga hueco libre; si los dos, el mas cercano).
; Salida como el original: a5/a0/d0 = candidato (objeto, huecos, desplazamiento de distancia),
; a3/d3 = el mas cercano (alternativa), d7 = 0.
elige3:
            movem.l d4-d6/a1-a2,-(sp)
            moveq   #0,d7
            moveq   #0,d1
            move.b  ($1,a4),d1
            subq.w  #1,d1
            bmi.s   .n0
            cmpi.w  #3,d1
            bcs.s   .n1
.n0:        moveq   #0,d1
.n1:        lea     cand3(pc),a1
            add.w   d1,d1
            moveq   #0,d4
            moveq   #0,d5
            move.b  0(a1,d1.w),d4           ; candidato 1
            move.b  1(a1,d1.w),d5           ; candidato 2
            lsr.w   #1,d1                   ; el mas cercano
            move.w  d4,d2
            bsr.s   .sirve
            move.b  d0,d6
            move.w  d5,d2
            bsr.s   .sirve
            tst.b   d6
            beq.s   .solo2
            tst.b   d0
            beq.s   .c1
            move.w  d4,d2                   ; los dos sirven: el mas cercano
            bsr.s   .dist
            move.l  d0,d6
            move.w  d5,d2
            bsr.s   .dist
            cmp.l   d6,d0
            bcs.s   .c2
            bra.s   .c1
.solo2:     tst.b   d0
            bne.s   .c2
.c1:        move.w  d4,d2
            bra.s   .pon
.c2:        move.w  d5,d2
.pon:       lea     jtab3(pc),a2
            mulu.w  #6,d2
            adda.w  d2,a2
            movea.w (a2),a5
            movea.w 2(a2),a0
            move.w  4(a2),d0
            lea     jtab3(pc),a2
            mulu.w  #6,d1
            adda.w  d1,a2
            movea.w (a2),a3
            move.w  4(a2),d3
            movem.l (sp)+,d4-d6/a1-a2
            rts
; d2 = jugador (0-2) -> d0.b = 1 si tiene distancia valida y algun hueco libre
.sirve:     lea     jtab3(pc),a2
            mulu.w  #6,d2
            adda.w  d2,a2
            moveq   #0,d0
            move.w  4(a2),d2
            tst.l   (a4,d2.w)
            bmi.s   .no
            movea.w 2(a2),a2
            tst.b   (a2)+
            beq.s   .vale
            tst.b   (a2)
            bne.s   .no
.vale:      moveq   #1,d0
.no:        rts
; d2 = jugador -> d0.l = distancia
.dist:      lea     jtab3(pc),a2
            mulu.w  #6,d2
            move.w  4(a2,d2.w),d2
            move.l  (a4,d2.w),d0
            rts

jtab3:      dc.w    $C000,$ED5C,2           ; P1: objeto, huecos, distancia en el registro
            dc.w    $C200,$ED5E,6           ; P2
            dc.w    OBJ_P3&$FFFF,$F984,DIST3 ; P3
cand3:      dc.b    1,2, 0,2, 0,1           ; otros jugadores para cada "mas cercano"

; @AF22: el ataque de un enemigo contra P2 (igual que el original) y ademas contra P3
golpe3:
            lea     $FFFFC200.w,a5
            tst.b   (a5)
            bpl.s   .p3
            move.w  #7,d2
            jsr     $AF40
            tst.w   d0
            beq.s   .p3
            addq.w  #1,d3
.p3:        btst    #0,(S3).w
            beq.s   .fin
            lea     (OBJ_P3).w,a5
            tst.b   (a5)
            bpl.s   .fin
            movea.l ($28,a6),a0
            jsr     $AD80                   ; caja del ataque recien calculada
            move.w  #7,d2
            jsr     $AF40
            tst.w   d0
            beq.s   .fin
            addq.w  #1,d3
.fin:       move.w  d3,d0
            rts

; @AAAC: jugador al alcance del enemigo: P2 y luego P3
alcance3:
            lea     $FFFFC200.w,a5
            tst.b   (a5)
            bpl.s   .p3
            moveq   #7,d2
            jsr     $ABAE
            tst.w   d3
            bpl.s   .fin
.p3:        btst    #0,(S3).w
            beq.s   .fin
            lea     (OBJ_P3).w,a5
            tst.b   (a5)
            bpl.s   .fin
            moveq   #7,d2
            jmp     $ABAE
.fin:       rts

; @CB0A: montura / agarre: P2 y luego P3 (condiciones como el original)
montar3:
            lea     $FFFFC200.w,a5
            bsr.s   .puede
            bne.s   .p3
            jsr     $CB26
            bcs.s   .si
.p3:        btst    #0,(S3).w
            beq.s   .no
            lea     (OBJ_P3).w,a5
            bsr.s   .puede
            bne.s   .no
            jmp     $CB26
.no:        move    #0,ccr
.si:        rts
.puede:     tst.b   (a5)
            bpl.s   .nop
            tst.b   ($1,a5)
            bne.s   .nop
            cmpi.b  #2,($22,a5)
            bcc.s   .nop
            move    #4,ccr                  ; Z=1: puede
            rts
.nop:       move    #0,ccr
            rts

; @19530: caso especial (comprobar si el enemigo tiene hueco con algun jugador)
hueco_raro3:
            cmp.b   $FFFFED5F.w,d0
            beq.s   .si
            cmp.b   (SLOTS3).w,d0
            beq.s   .si
            cmp.b   (SLOTS3+1).w,d0
            beq.s   .si
            jmp     $19536                  ; moveq #-1,d3 / rts del original
.si:        jmp     $1953A

; @AE7A / @AACA: en los bucles de slots 8-39 el jugador no se golpea/agarra a si mismo (P3)
salta_propio_ae:
            cmpa.l  a5,a6
            beq.s   .salta
            tst.b   (a5)
            bpl.s   .salta
            rts
.salta:     move.l  #$AEAE,(sp)
            rts
salta_propio_aa:
            cmpa.l  a5,a6
            beq.s   .salta
            tst.b   (a5)
            bpl.s   .salta
            rts
.salta:     move.l  #$AAF6,(sp)
            rts

; @AEB6: golpe entre jugadores. Como el original (P1 <-> P2) y ademas con P3
pvp3:
            lea     $FFFFC200.w,a5
            cmpi.b  #4,$FFFFED09.w
            bcs.s   .a
            lea     $FFFFC000.w,a5
.a:         tst.b   (a5)
            bpl.s   .extra
            move.w  #7,d2
            jsr     $AF40
            tst.w   d0
            beq.s   .extra
            addq.w  #1,d3
.extra:     btst    #0,(S3).w
            beq.s   .fin
            lea     (OBJ_P3).w,a5           ; P1/P2 atacan: P3 es el otro objetivo
            cmpa.l  a5,a6
            bne.s   .b
            lea     $FFFFC200.w,a5          ; P3 ataca: el original ya probo P1, ahora P2
.b:         tst.b   (a5)
            bpl.s   .fin
            movea.l ($28,a6),a0
            jsr     $AD80
            move.w  #7,d2
            jsr     $AF40
            tst.w   d0
            beq.s   .fin
            addq.w  #1,d3
.fin:       move.w  d3,d0
            rts

; @1892: guarda la energia al acabar la fase (se recupera al crear al jugador, +38)
energia3:
            lea     $FFFFC000.w,a0
            lea     $FFFFC200.w,a1
            move.b  ($70,a0),(P1+$38).w
            move.b  ($70,a1),(P2+$38).w
            clr.b   (P3+$38).w
            btst    #0,(S3).w
            beq.s   .fin
            move.b  (OBJ_P3+$70).w,(P3+$38).w
.fin:       rts

;---------------------------------------------------------------------
; Correcciones tras la prueba en MAME
;---------------------------------------------------------------------

; @11BA: colores del retrato de P3 en la paleta de texto 4 ($140040), como hace @1182 con P1 (5) y P2 (6)
p3_paleta:
            movem.l d0/a0-a1,-(sp)
            lea     $140040,a0
            lea     $2E3E,a1
            moveq   #0,d0
            move.b  (P3+$37).w,d0
            lsl.w   #4,d0
            adda.w  d0,a1
            move.l  (a1)+,(a0)+
            move.l  (a1)+,(a0)+
            move.l  (a1)+,(a0)+
            move.l  (a1)+,(a0)+
            movem.l (sp)+,d0/a0-a1
            btst    #6,$FFFFEC26.w
            rts

; @180AA: P3 tambien recoge pociones y comida (prueba de @180D4 como P1/P2)
recoger3:
            btst    #0,(S3).w
            beq.s   .nada
            lea     (OBJ_P3).w,a0
            tst.b   ($7B,a0)
            bmi.s   .nada
            jsr     $180D4
            bcc.s   .nada
            moveq   #-$5C,d0
            jsr     $377E                   ; sonido de recoger
            addq.l  #4,sp
            jmp     $1800E                  ; igual que P1/P2 (bra $1800e)
.nada:      jmp     $4702                   ; instruccion sustituida (vuelve a $180B0)

; camara: media de las posiciones de los jugadores en juego (original @C1C4, solo P1 y P2)
camara_x:
            move.w  $FFFFC02C.w,d0
            move.w  $FFFFC22C.w,d1
            move.w  $FFFFED32.w,d2
            movem.l d4-d5,-(sp)
            move.w  (OBJ_P3+$2C).w,d3
            bra.s   media3
camara_y:
            move.w  $FFFFED36.w,d2
            addi.w  #$A0,d2
            movem.l d4-d5,-(sp)
            move.w  (OBJ_P3+$30).w,d3       ; misma formula que @C174 para P1/P2
            subi.w  #$1000,d3
            move.w  d3,d4
            asr.w   #2,d4
            sub.w   d4,d3
            add.w   (OBJ_P3+$54).w,d3
media3:     btst    #0,(S3).w
            beq.s   .original
            tst.b   (OBJ_P3).w
            bpl.s   .original
            moveq   #0,d4                   ; suma
            moveq   #0,d5                   ; cuantos
            btst    #0,$FFFFEC28.w
            beq.s   .no1
            ext.l   d0
            add.l   d0,d4
            addq.w  #1,d5
.no1:       btst    #0,$FFFFEC29.w
            beq.s   .no2
            ext.l   d1
            add.l   d1,d4
            addq.w  #1,d5
.no2:       ext.l   d3
            add.l   d3,d4
            addq.w  #1,d5
            divs.w  d5,d4
            move.w  d4,d0
            movem.l (sp)+,d4-d5
            rts
.original:  movem.l (sp)+,d4-d5
            jmp     $C1C4                   ; sin P3: exactamente como el original

; @753E: P2 (como el original) y luego P3. Z=0 si alguien pulsa un boton.
saltar3:
            btst    #0,$FFFFEC29.w
            beq.s   .p3
            move.b  $C41007,d0
            not.b   d0
            andi.b  #7,d0
            bne.s   .fin
.p3:        btst    #0,(S3).w
            beq.s   .fin
            move.b  PUERTO_P3,d0
            not.b   d0
            andi.b  #7,d0
.fin:       rts

;---------------------------------------------------------------------
; Seleccion inicial con 3 jugadores
;---------------------------------------------------------------------
lideres:    dc.w    $C000,$C180,$C400   ; primer objeto de cada carrusel

; crea el carrusel de P3 (como @2346/@2358)
grupo_p3:
            lea     (GRP3).w,a0
            moveq   #0,d0
            moveq   #$5F,d1
.b:         move.l  d0,(a0)+
            dbra    d1,.b
            lea     (GRP3).w,a6
            moveq   #2,d1                   ; datos fijos del objeto (como @1CD2): +8 slot, +9 = 2, +D = 3
            moveq   #8,d0
.f:         move.b  d0,($8,a6)
            move.b  #2,($9,a6)
            move.b  #3,($D,a6)
            lea     ($80,a6),a6
            addq.b  #1,d0
            dbra    d1,.f
            lea     (GRP3).w,a6
            move.b  #1,($C6,a6)
            move.b  #2,($146,a6)
            lea     (P3).w,a5
            lea     $FFFFC000.w,a4
            move.w  #X_P3,d6
            jmp     $2368

; @DC0: si P3 empezo la partida desde el titulo, su carrusel aparece con los demas
crea_grupo3:
            btst    #6,(S3).w
            beq.s   .f
            bsr.w   grupo_p3
.f:         move.b  #$15,$FFFFEC2C.w
            rts

; @E2C: entradas, P3 se une con START3 y espera al VBlank
union_sel3:
            jsr     $1D52
            btst    #6,(S3).w
            bne.s   .f
            btst    #6,SERVICE              ; START3 (activo bajo)
            bne.s   .f
            jsr     $0ED2                   ; gasta un credito (C=1 si no hay)
            bcs.s   .f
            bset    #6,(S3).w
            bsr.w   grupo_p3
.f:         jmp     $3E04

; Z=1 / Z=0 sin tocar registros
; @2648: a4 = primer objeto del carrusel que gira, d7 = personaje. NE si otro jugador ya lo eligio
ocupado3:
            movem.l d0/a0-a1,-(sp)
            lea     lideres(pc),a0
            moveq   #2,d0
.l:         movea.w (a0)+,a1
            cmpa.l  a1,a4
            beq.s   .s
            tst.w   (a1)
            bpl.s   .s
            tst.b   ($48,a1)
            bpl.s   .s
            movea.w ($38,a1),a1
            cmp.b   ($37,a1),d7
            beq.s   .si
.s:         dbra    d0,.l
            movem.l (sp)+,d0/a0-a1
            move    #4,ccr
            rts
.si:        movem.l (sp)+,d0/a0-a1
            move    #0,ccr
            rts

; @2562: NE si queda algun carrusel activo sin elegir
todos3:
            movem.l d0/a0-a1,-(sp)
            lea     lideres(pc),a0
            moveq   #2,d0
.l:         movea.w (a0)+,a1
            tst.w   (a1)
            bpl.s   .s
            tst.b   ($48,a1)
            bpl.s   .no
.s:         dbra    d0,.l
            movem.l (sp)+,d0/a0-a1
            move    #4,ccr
            rts
.no:        movem.l (sp)+,d0/a0-a1
            move    #0,ccr
            rts

; @241A: el carrusel a6 elige (generaliza el original a 3 carruseles)
elige_sel:
            tst.b   ($48,a6)
            bmi.w   .fin
            movem.l d3/d7/a0-a1,-(sp)
            movea.w ($38,a6),a5
            move.b  ($22,a6),d1
            movea.l a6,a4
            ; hay algun otro que ya haya elegido?
            lea     lideres(pc),a0
            moveq   #2,d3
.h:         movea.w (a0)+,a1
            cmpa.l  a1,a6
            beq.s   .hs
            tst.w   (a1)
            bpl.s   .hs
            tst.b   ($48,a1)
            bmi.s   .alguno
.hs:        dbra    d3,.h
            bra.s   .toma                   ; nadie: se queda con el que mira
.alguno:    moveq   #1,d2
            tst.w   ($44,a6)
            beq.s   .cmp
            bpl.s   .suma
            neg.b   d2
            bra.s   .suma
.cmp:       move.b  d1,d7
            bsr.w   ocupado3
            beq.s   .toma
.suma:      add.b   d2,d1
            bpl.s   .c3
            moveq   #2,d1
            bra.s   .cmp
.c3:        cmpi.b  #3,d1
            bcs.s   .cmp
            moveq   #0,d1
            bra.s   .cmp
.toma:      move.b  d1,($37,a5)
            move.b  #$FF,($48,a6)
            movea.l a6,a0                   ; su carrusel: 2 el elegido, 1 los demas
.m:         move.b  #1,($47,a0)
            cmp.b   ($46,a0),d1
            bne.s   .mn
            addq.b  #1,($47,a0)
.mn:        lea     ($80,a0),a0
            cmpi.b  #2,(-$3A,a0)
            bne.s   .m
            lea     lideres(pc),a1          ; en los que aun no han elegido, ese personaje se retira
            moveq   #2,d3
.o:         movea.w (a1)+,a0
            cmpa.l  a0,a6
            beq.s   .os
            tst.w   (a0)
            bpl.s   .os
            tst.b   ($48,a0)
            bmi.s   .os
.oo:        cmp.b   ($46,a0),d1
            bne.s   .on
            tst.b   ($47,a0)
            bne.s   .on
            move.b  #1,($47,a0)
.on:        lea     ($80,a0),a0
            cmpi.b  #2,(-$3A,a0)
            bne.s   .oo
.os:        dbra    d3,.o
            movem.l (sp)+,d3/d7/a0-a1
.fin:       rts

; @240C: fin de la cuenta atras, P2 y P3 eligen a la fuerza (P1 ya lo hizo en @23FE)
fin_cuenta3:
            btst    #0,$FFFFEC29.w
            beq.s   .p3
            lea     $FFFFC180.w,a6
            bsr.w   elige_sel
.p3:        btst    #6,(S3).w
            beq.s   .f
            lea     (GRP3).w,a6
            bsr.w   elige_sel
.f:         rts

; @E72: si el carrusel de P3 sigue animandose, esperar otro fotograma
espera3:
            btst    #6,(S3).w
            beq.s   .f
            tst.b   (GRP3+$4C).w
            bne.s   .espera
            tst.b   (GRP3+$CC).w
            bne.s   .espera
            tst.b   (GRP3+$14C).w
            bne.s   .espera
.f:         lea     $FFFFC04C.w,a0
            rts
.espera:    addq.l  #4,sp
            jmp     $0E64

; @EAC: empieza la partida
empieza3:
            btst    #6,(S3).w
            beq.s   .f
            bsr.w   p3_iniciar_bloque
            move.b  #1,(P3+$30).w           ; una vasija de magia, como @E98
            move.b  #1,(S3).w
.f:         bset    #6,$FFFFEC26.w
            rts

; @329A (IRQ, pantalla de titulo): START2 como el original; START3 empieza con P3 solo
titulo3:
            btst    #5,d0
            beq.s   .p3
            jmp     $32A2
.p3:        moveq   #0,d0
            move.b  d0,$FFFFEC28.w
            move.b  d0,$FFFFEC29.w
            move.b  d0,$FFFFE018.w
            move.b  d0,$FFFFE01A.w
            move.b  d0,$FFFFE098.w
            move.b  d0,$FFFFE09A.w
            move.b  #$40,(S3).w
            jmp     $32F4

;---------------------------------------------------------------------
; Puntuacion de P3 y pantalla final
;---------------------------------------------------------------------
; P3 o su fuego de montura: slots SLOT_P3 .. SLOT_P3+3
quien_a5:
            move.b  #1,($5E,a5)
            move.l  d0,-(sp)
            move.b  $FFFFED09.w,d0
            subi.b  #SLOT_P3,d0
            cmpi.b  #4,d0
            bcc.s   .f
            move.b  #2,($5E,a5)
.f:         move.l  (sp)+,d0
            rts

quien_magia:
            move.b  #1,($5E,a6)
            move.l  d0,-(sp)
            move.b  $FFFFECA1.w,d0
            subi.b  #SLOT_P3,d0
            cmpi.b  #4,d0
            bcc.s   .f
            move.b  #2,($5E,a6)
.f:         move.l  (sp)+,d0
            rts

; @19762: a0 = registro de fases del jugador que derribo al enemigo a6
cuenta3:
            lea     $FFFFE03A.w,a0
            tst.b   ($5E,a6)
            beq.s   .f
            lea     $FFFFE0BA.w,a0
            cmpi.b  #2,($5E,a6)
            bne.s   .f
            lea     (P3+$3A).w,a0
.f:         rts

; @19758: tras P1, P2 (como el original) y P3
todos_cuenta3:
            cmpi.b  #1,$FFFFEC29.w
            bne.s   .p3
            jsr     $19762
.p3:        cmpi.b  #1,(S3).w
            bne.s   .f
            move.b  #2,($5E,a6)
            jsr     $19762
.f:         rts

; @A942
usado3:
            cmpi.b  #1,(S3).w
            bne.s   .p2
            move.b  #1,(USADO3).w
.p2:        cmpi.b  #1,$FFFFEC29.w
            rts

; @4F1E: d5 = 1 P1, 2 P2, 3 P3
mejor3:
            cmpi.b  #1,d5
            beq.s   .f
            move.b  $FFFFE0B7.w,d1
            cmpi.b  #3,d5
            bne.s   .f
            move.b  (P3+$37).w,d1
.f:         rts

; fuerza de P3 sin dibujar nada (como @4F3C): d0 = fuerza x10 (con la base de 30.0), d3 < 0 si no jugo
fuerza3:
            lea     (P3+$3A).w,a5
            move.b  (USADO3).w,d1
            move.b  d1,d2                   ; nunca dividir por 0: sin muertes ni final, cuenta 1
            or.b    ($1,a5),d2
            or.b    ($3,a5),d2
            or.b    ($5,a5),d2
            or.b    ($7,a5),d2
            or.b    ($9,a5),d2
            bne.s   .ok
            moveq   #1,d1
.ok:        moveq   #0,d5
            jsr     $4F5A
            addi.w  #300,d0                 ; la base de 30.0 que suma @5064 al dibujarla
            rts

; al continuar P3 (como @15EA para P1): su partida cuenta para la tabla
registra3:
            movem.l d0-d7/a0-a6,-(sp)
            bsr.s   fuerza3
            tst.w   d3
            bmi.s   .f
            moveq   #3,d5
            jsr     $4E46
.f:         movem.l (sp)+,d0-d7/a0-a6
            rts

; @4AE2: tras P1 y P2, P3 (personaje a la derecha de P2, con su espada en la fila de su clase)
resultados3:
            bsr.s   fuerza3
            tst.w   d3
            bmi.w   .fin
            move.w  d0,-(sp)
            lea     $FFFFC280.w,a6
            move.w  d0,($46,a6)
            move.l  #TXT_F3,($42,a6)
            moveq   #3,d5
            jsr     $4E46                   ; cuenta en la tabla; d2 = fila
            lea     (P3).w,a1
            move.w  d2,($40,a6)
            move.w  #X_RES3,d0
            move.b  #$80,($C,a6)
            jsr     $4C70
            addq.l  #2,sp
.fin:       lea     $FFFFFC00.w,a5
            lea     $52EC,a2
            rts

; @4CD4: el personaje ya esta en su sitio: rotulo (GREAT!...) y espada; para P3 ademas "3P" y su fuerza
etiqueta3:
            jsr     $4C4A
            cmpa.w  #$C280,a6
            bne.s   .f
            movem.l d0-d6/a1,-(sp)
            moveq   #0,d0
            move.b  (P3+$37).w,d0           ; con el color de su personaje (como @516E)
            add.b   d0,d0
            lsl.w   #8,d0
            ori.w   #$20,d0
            lea     TXT_N3-1,a1
            moveq   #7,d1
.b:         move.w  d0,(a1)+
            dbra    d1,.b
            lea     TXT_N3,a1
            move.b  #'3',(a1)
            move.b  #'P',(2,a1)
            addq.l  #6,a1
            moveq   #0,d6
            move.w  ($46,a6),d6
            moveq   #1,d4
            moveq   #3,d5
            jsr     $506E
            movem.l (sp)+,d0-d6/a1
.f:         jmp     $4CEC

; @4D88
sube3:
            sub.w   d0,$FFFFC0B4.w
            sub.w   d0,$FFFFC1B4.w
            sub.w   d0,$FFFFC2B4.w
            rts

; @C2BE/@C348/@C3B0: buscar pareja libre entre $C400 y $D380 (16 parejas). Con P3 en la partida
; (jugando, eligiendo o con la cuenta de continuar) solo 14: las dos ultimas son de P3.
asigna3:
            lea     $FFFFC400.w,a6
            moveq   #$F,d0
            move.l  d1,-(sp)
            move.b  (S3).w,d1
            andi.b  #$5F,d1
            bne.s   .reserva
            tst.b   (OBJ_P3).w
            bmi.s   .reserva
            tst.b   (SEL_P3).w
            bpl.s   .f
.reserva:   moveq   #$D,d0
.f:         move.l  (sp)+,d1
            rts

; Z=1 si los slots de P3 (36-39) estan libres
huecos_p3_libres:
            tst.b   (SEL_P3).w
            bmi.s   .no
            tst.b   (SEL_P3+$80).w
            bmi.s   .no
            tst.b   (OBJ_P3).w
            bmi.s   .no
            tst.b   (OBJ_P3+$80).w
            bmi.s   .no
            move    #4,ccr
            rts
.no:        move    #0,ccr
            rts

txt_cont3:  dc.b    "CONTINUE? "
txt_push3:  dc.b    "PUSH 3P START"
            even
