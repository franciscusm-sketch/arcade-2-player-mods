; ===========================================================================
;  Shinobi (System 16A, set 'shinobi') - hack de 2 jugadores simultáneos
;  Ensamblar:  python asm68k.py hack2j.s hack2j.srec hack2j.lst
;  (sintaxis compatible con vasm: vasmm68k_mot -Fsrec -s28 -no-opt)
;
;  Idea: P2 es una segunda copia del objeto jugador (Joe Musashi). Cada fotograma,
;  después de mover a P1, se intercambian los $C0 bytes del objeto de P2 con $C000
;  y sus variables propias con el bloque $D740, se ejecuta la misma rutina del
;  juego y se deshace el cambio ("cambio de contexto"). Así todo el código original
;  del ninja, que usa direcciones absolutas $C0xx y $D7xx, sirve tal cual para P2.
; ===========================================================================

; ---------------------------------------------------------------- juego
F026        equ $f026       ; b0 demo, b1 turno P2 (HUD a la derecha), b2 partida 2P, b3 vida perdida,
                            ; b4 jugador alcanzado (congela enemigos), b5 fase superada
CREDITOS    equ $f000
GRATIS      equ $f01a       ; 0 = juego libre
VIDAS_DSW   equ $f019
CAMX        equ $f080       ; cámara X (borde izquierdo en coordenadas de mundo)
JUG         equ $c000       ; objeto jugador (2 huecos de $60)
GLOB        equ $d740       ; bloque de variables del jugador actual ($60 bytes)
P2ALT       equ $d7a0       ; bloque del 2º jugador en el modo alterno original
SPR62       equ $f810+62*16 ; entradas de la tabla de sprites de P2 (índices 62 y 63)
SPR63       equ $f810+63*16
SPR3        equ $f810+3*16  ; entradas de sprite del hueco principal ($C000 y $C060)
SPR4        equ $f810+4*16

; ---------------------------------------------------------------- RAM del hack ($E800-$E9FF, libre)
P2OBJ       equ $e800       ; $C0 bytes: objeto de P2 (cuerpo + acompañante)
P2G         equ $e8c0       ; $60 bytes: variables propias de P2 (mismas posiciones que $D740)
p2_activo   equ $e920       ; 0 = P2 no juega, 1 = juega
en_p2       equ $e921       ; 1 mientras se ejecuta el contexto de P2
p2_golpe    equ $e922       ; bit 4 de F026 propio de P2 (alcanzado / muriendo)
p2_muerto   equ $e923       ; P2 terminó la animación de muerte (vida perdida)
f026_real   equ $e924
start_prev  equ $e925       ; SERVICE del fotograma anterior (activo alto)
cambiados   equ $e926
ini_quien   equ $e927       ; 0 = se está creando P1, 1 = P2
roles       equ $e928       ; 0 normal; 1 = relevo: P2 juega en el hueco principal y P1 es el "segundo"
rehen_p2    equ $e929       ; un rehén está dando su premio al segundo jugador       ; 1 = los campos de P1 y P2 están intercambiados (objeto que apunta a P2)
guardado    equ $e940       ; $40 bytes: estado común guardado durante la inicialización de P2
cam_lo      equ $e92a       ; cámara: mínimo para que se vea al de delante
cam_hi      equ $e92c       ; cámara: máximo para que no se salga el de detrás
cam_ok      equ $e92e       ; 1 = cam_lo/cam_hi válidos este fotograma
puerta_go   equ $e92f       ; aviso "GO" de la puerta (P1 o P2 cerca)
puerta_t20  equ $e930       ; copia del campo $20 de P2 mientras prueba la puerta
propietario equ $ea00       ; 64 bytes: por hueco, quién creó el objeto (1 = P1, 2 = P2, 0 = nadie)
cache0      equ $ea40       ; 32 bytes: última paleta origen recoloreada en la paleta 61
espera_salida equ $e931     ; fotogramas que aún se espera a P2 al salir de la fase
fin_p1      equ $e932       ; P1 terminó la animación de salida
fin_p2      equ $e933       ; P2 terminó la animación de salida
cache1      equ $ea60       ; 32 bytes: ídem para la paleta 62
P2B         equ $ea80       ; $120 bytes: las tres piezas de P2 en la fase de bonificación
salida0     equ $eba0       ; 32 bytes: la paleta 61 tal como la dejó recolorear (cache0 + $160)
salida1     equ $ebc0       ; 32 bytes: ídem para la paleta 62
fuente0     equ $ebe0       ; paleta de origen de la última recoloreada en la 61 (cache0 + $1a0)
fuente1     equ $ec00       ; ídem para la 62 (cache1 + $1a0)
inm_jug     equ $ec04       ; fotogramas de inmunidad al reaparecer: el jugador del hueco principal
inm_p2      equ $ec05       ; ... y el del segundo
copias_t    equ $ec06       ; fotogramas que quedan para buscar copias de la magia
lanzados    equ $ec02       ; 2 bytes (dirección par: se borra con clr.w): shurikens en vuelo de cada jugador en el bonus a dos (1 = P1, 2 = P2)
p2_bonus    equ $e934       ; 1 = P2 juega la fase de bonificación
bonus_c109  equ $e935       ; contadores compartidos del bonus (viven en el objeto $C0C0)
bonus_c110  equ $e936
bonus_c111  equ $e937
bonus_cnt1  equ $e938       ; ninjas derribados en el bonus (BCD) por el jugador principal
bonus_cnt2  equ $e939       ; ... y por el segundo
musica_parada equ $e93a     ; a dos: la muerte de un jugador paró la música de la fase
cam_y2      equ $e93c       ; (w) objetivo de la cámara vertical para el segundo jugador (como $F084)
en_recolor  equ $e93e       ; el bucle principal está recoloreando (la interrupción no lo hace)
ligero      equ $e93f       ; el objeto en curso es un arma/efecto de un jugador: intercambio ligero
golpeado    equ $e990       ; 64 bytes: por hueco de objeto, quién le dio el último golpe (1 = P1, 2 = P2)

; ===========================================================================
;  Parches en el código original
; ===========================================================================
            org $000aa8                 ; nueva partida (tras borrar los bloques de jugador)
            jsr     nueva_partida       ; era jsr $13900.l

            org $000c1c                 ; inicio/reinicio de fase: crear jugador
            jsr     hook_init           ; era jsr $3be4.l

            org $000c22                 ; primer paso de objetos tras crear al jugador
            jsr     hook_objetos        ; era jsr $34de.l

            org $000cde                 ; bucle principal: mover objetos
            jsr     hook_objetos        ; era jsr $34de.l

            org $000f2e                 ; tras perder una vida: no alternar jugadores
            bra.w   $000aba             ; era btst #2,$f026 / beq $aba / ... cambio de bloque

            org $00565a                 ; cámara: objetivo entre los dos jugadores
            jsr     hook_camara         ; era move.w ($c,a6),d0 / move.w #$80,d1
            nop

            org $00350a                 ; bucle de objetos: elegir a qué jugador apunta cada objeto
            jsr     ejecutar_objeto     ; era movea.l ($2,a6),a0 / jsr (a0)

            org $0031d4                 ; sumar puntos: al jugador que dio el golpe
            jmp     hook_puntos         ; era btst #0,$f026.w

            org $0032e0                 ; vidas de los dos jugadores en el marcador
            jmp     vidas_marcador      ; era lea $410136.l,a0

            org $00430a                 ; hueco libre para un arma: el segundo jugador usa los suyos
            jsr     huecos_arma         ; era lea $c0c0.w,a1 / moveq #0,d0

            org $00b290                 ; enemigo que esquiva shurikens: mira también los del segundo
            jsr     armas_vistas        ; era lea $c0c0.w,a5 / moveq #3,d0

            org $000d86                 ; premios de fin de fase (magia sin usar, sin shurikens): los dos
            jsr     premios_fase        ; era jsr $339e.l

            org $000de2                 ; puntos por tiempo sobrante: también para el segundo
            jsr     bonus_tiempo        ; era jsr $31d4.l

            org $00b258                 ; ¿enemigo al alcance del ataque cuerpo a cuerpo? de los dos
            jmp     melee_cerca

            org $004e70                 ; el jugador saca un arma (shuriken, espada...)
            jsr     hook_arma           ; era movea.l $d77c.w,a5 / tst.w ($0,a5)
            nop

            org $011fc0                 ; ataques enemigos contra el jugador: los dos jugadores
            jmp     colision_jugador    ; era lea $c000.w,a5 / moveq #0,d0 / bra $11fec
            org $011fc8
            jmp     colision_jugador
            org $011fd6                 ; ... y contra su acompañante ($C060)
            jmp     colision_acomp

            org $000d56                 ; P1 pierde una vida: si P2 juega, reaparece en el sitio
            jsr     hook_vida_p1        ; era bclr #3,$f026.w (sigue el bne $eda original)

            org $0036c6                 ; caché de paletas de sprites: 61 huecos en vez de 63,
            cmpi.w  #$3d, d1            ; el 61 y el 62 quedan para los colores de P2
            org $0036d0
            cmpi.w  #$3d, d1

            org $002870                 ; interrupción de VBLANK: colores del jugador de rojo
            jsr     irq_colores         ; era tst.b $f01e.w / bne $298a
            nop

            org $0056d4                 ; cámara vertical: que quepan los dos
            jsr     camara_vertical     ; era el cálculo de $F084/$F128 ($56D4-$5741)
            bra.w   $005796

            org $0056c0                 ; cámara: no empuja a nadie fuera de la pantalla
            jsr     camara_post         ; era move.w $f080.w,$f082.w / move.w d1,$f080.w
            nop
            nop

            org $0050c8                 ; la magia mata a los enemigos: puntos para quien la lanzó
            jsr     marcar_magia        ; era bset #2,($0,a5)

            org $00174e                 ; saltar la espera entre fases: con dos, vale cualquier mando
            jsr     salto_mando         ; era lea $c41003.l,a0 / btst #1,$f026.w (...) / move.b (a0),d0 / not.b d0
            bra.s   $00176e

            org $00120e                 ; mando del hueco principal (P2 tras un relevo)
            jsr     hook_mando          ; era lea $c41003.l,a0

            org $00b664                 ; rehén rescatado: el premio para quien lo toca
            jsr     hook_rehen          ; era bclr #0,($0,a6)

            org $0121ec                 ; fase de bonificación: crear las manos de P2
            jsr     bonus_ini           ; era jsr $34de.l
            org $01232e                 ; bucle del bonus: mover también las de P2
            jsr     bonus_bucle         ; era jsr $34de.l
            org $012844                 ; se lanza un shuriken en el bonus: recordar de quién es
            jsr     bonus_lanza         ; era moveq #-$60,d0 / jsr $2e1c.l
            nop
            org $012768                 ; bonus a dos: hasta 4 shurikens en vuelo por jugador (7 huecos)
            jsr     bonus_limite        ; era cmpi.b #5,$c110.w / beq $127a2 / lea $c120.w,a5 / moveq #4,d2
            bne.s   $0127a2
            nop
            nop
            nop

            org $012e44                 ; bonus a dos: los ninjas miran los 7 huecos de shurikens
            jsr     bonus_cuenta        ; era moveq #0,d2 / move.b $c110.w,d2 / bmi $12f00
            bmi.w   $012f00

            org $012f40                 ; un shuriken termina: uno menos en vuelo
            jsr     bonus_fin           ; era subq.b #1,$c110.w / clr.w ($0,a6)
            nop

            org $012e70                 ; un shuriken derriba a un ninja: puntos para su dueño
            jsr     bonus_golpe         ; era move.l a6,-(a7) / movea.l a5,a6 / move #0,ccr
            nop
            org $012452                 ; bonus superado: vida extra para los dos
            jsr     bonus_premio        ; era addq.b #1,$d750.w / jsr $32e0.l
            nop
            nop

            org $004010                 ; el jugador muere: no parar la música si el compañero sigue en pie
            jsr     sonido_muerte       ; era move.b #0,d0 / jsr $2e1c.l / move.b #$a4,d0 / jsr $2e1c.l
            bra.s   $004024
            nop
            nop
            nop
            nop
            nop
            nop

            org $01200e                 ; impacto registrado: recordar quién golpeó
            jsr     marcar_golpe        ; era bset #2,($0,a5)

; ===========================================================================
;  Código nuevo (espacio libre de la ROM)
; ===========================================================================
            org $039100

; ---------------------------------------------------------------- nueva partida
nueva_partida:
            jsr     $013900
            clr.b   p2_activo.w
            clr.b   en_p2.w
            clr.b   p2_golpe.w
            clr.b   p2_muerto.w
            clr.b   cambiados.w
            clr.b   roles.w
            clr.b   rehen_p2.w
            lea     propietario.w, a0
            moveq   #15, d0
.bp         clr.l   (a0)+
            dbra    d0, .bp
            lea     cache0.w, a0
            moveq   #15, d0
.bc         clr.l   (a0)+
            dbra    d0, .bc
            clr.b   cam_ok.w
            lea     golpeado.w, a0
            moveq   #15, d0
.bg         clr.l   (a0)+
            dbra    d0, .bg
            rts

; ---------------------------------------------------------------- creación de jugadores al empezar fase
hook_init:
            clr.b   p2_bonus.w
            clr.b   musica_parada.w     ; la fase empieza con su música
            clr.w   cam_y2.w
            bsr     borrar_caches
            jsr     $003be4             ; P1 (original)
            btst    #0, F026.w          ; demo: nunca hay P2
            beq.s   .juego
            clr.b   p2_activo.w
            clr.b   roles.w
            rts
.juego      tst.b   p2_activo.w
            bne.s   .crear
            btst    #2, F026.w          ; partida empezada con START2 (2 jugadores)
            beq.s   .fin
            tst.b   P2ALT+$10.w         ; vidas de P2 en el bloque alterno
            beq.s   .fin
            lea     P2ALT.w, a0         ; el bloque de P2 pasa a ser el de P2 simultáneo
            lea     P2G.w, a1
            moveq   #$17, d0
.cp         move.l  (a0)+, (a1)+
            dbra    d0, .cp
            clr.b   P2ALT+$10.w         ; sin vidas en el modo alterno: nunca se alterna
            move.b  #1, p2_activo.w
.crear      bsr     p2_iniciar
.fin        rts

; ---------------------------------------------------------------- cada fotograma
hook_objetos:
            tst.b   p2_bonus.w          ; ya fuera del bonus: colores normales
            beq.s   .nb
            clr.b   p2_bonus.w
            bsr     borrar_caches
.nb         tst.b   inm_jug.w           ; inmunidad tras reaparecer
            beq.s   .i1
            subq.b  #1, inm_jug.w
.i1         tst.b   inm_p2.w
            beq.s   .i2
            subq.b  #1, inm_p2.w
.i2         jsr     $0034de             ; objetos del juego (P1 incluido)
            bsr     comprobar_start2
            tst.b   p2_activo.w
            beq     .fin
            btst    #4, F026.w          ; salida de la fase: P2 hace también la animación
            beq.s   .jugar
            bsr     p2_caido  
            bne.s   .jugar
            move.b  #1, p2_golpe.w      ; (bit 4 de F026 dentro de su contexto)
            move.b  JUG+$20.w, P2OBJ+$20.w  ; mismo tipo de salida
.jugar      bsr     p2_frame
            bsr     camara_p1_caido
            tst.b   p2_muerto.w
            beq.s   .vivo
            bsr     p2_vida_perdida
.vivo       btst    #4, F026.w          ; animación de salida de la fase
            beq.s   .noexit
            btst    #5, F026.w          ; P1 terminó su animación: se anota y se espera a P2
            beq.s   .s1
            st      fin_p1.w
            bclr    #5, F026.w
.s1         tst.b   fin_p1.w
            beq.s   .fin
            tst.b   fin_p2.w            ; P2 terminó la suya...
            bne.s   .acaba
            move.b  P2OBJ.w, d0         ; ... o ya no se ve...
            or.b    P2OBJ+$60.w, d0
            btst    #3, d0
            beq.s   .acaba
            subq.b  #1, espera_salida.w ; ... o pasaron 2 segundos
            bcc.s   .fin
.acaba      bset    #5, F026.w
            bra.s   .fin
.noexit     move.b  #120, espera_salida.w
            clr.b   fin_p1.w
            clr.b   fin_p2.w
            bsr     limitar_pantalla
.fin        rts

; ---------------------------------------------------------------- copias del jugador rojo
; Objetos creados por el código del jugador de traje rojo (las copias de la magia y otros efectos)
; que usan la misma paleta que su cuerpo: a la paleta roja (61/62, ya preparada por recolorear).
recolorear_copias:
            moveq   #2, d3              ; el de traje rojo: el segundo, o el principal tras un relevo
            tst.b   roles.w
            beq.s   .r
            moveq   #1, d3
.r          lea     JUG+$c0.w, a0       ; huecos 2-21
            lea     propietario+2.w, a1
            moveq   #19, d4
.l          tst.b   (a0)
            bpl.s   .sig
            cmp.b   (a1), d3
            bne.s   .sig
            move.l  2(a0), d0           ; solo las copias de Joe de la magia ($4F4E, $55AE);
            cmpi.l  #$004f4e, d0        ; rayos, símbolos y demás efectos conservan su color
            beq.s   .copia0
            cmpi.l  #$0055ae, d0
            bne.s   .sig
.copia0     moveq   #0, d0
            move.b  8(a0), d0           ; entrada de la tabla de sprites
            lsl.w   #4, d0
            lea     $f810.w, a2
            adda.w  d0, a2
            moveq   #0, d0
            move.b  8(a2), d0           ; su paleta
            cmpi.b  #61, d0
            bcc.s   .sig
            lsl.w   #5, d0
            movea.l #$840800, a3
            adda.w  d0, a3
            lea     cache0.w, a4
            moveq   #61, d5
            bsr.s   .igual
            beq.s   .pon
            lea     cache1.w, a4
            moveq   #62, d5
            bsr.s   .igual
            beq.s   .pon
            lea     SPR62+16.w, a3      ; otra paleta: a la 62 si el acompañante no la usa
            cmpi.b  #2, d3
            beq.s   .ac
            lea     SPR3+16.w, a3
.ac         cmpi.b  #62, 8(a3)
            beq.s   .sig
            movem.l d3-d4/a0-a1, -(sp)
            moveq   #62, d7
            lea     cache1.w, a3
            bsr     recolorear
            movem.l (sp)+, d3-d4/a0-a1
            bra.s   .sig
.pon        move.b  d5, 8(a2)
.sig        lea     $60(a0), a0
            addq.l  #1, a1
            dbra    d4, .l
            rts
.igual      movea.l a3, a5              ; Z=1 si la paleta (a3) es la de la caché (a4)
            moveq   #7, d1
.c          cmpm.l  (a4)+, (a5)+
            dbne    d1, .c
            rts

; ---------------------------------------------------------------- START2 a mitad de partida
comprobar_start2:
            move.b  $c41001, d0
            not.b   d0
            move.b  start_prev.w, d1
            move.b  d0, start_prev.w
            not.b   d1
            and.b   d1, d0              ; recién pulsados
            moveq   #5, d1              ; START2 (o START1 tras un relevo)
            sub.b   roles.w, d1
            btst    d1, d0
            beq.s   .no
            tst.b   p2_activo.w
            bne.s   .no
            btst    #0, F026.w          ; en la demo no
            bne.s   .no
            tst.b   GRATIS.w
            beq.s   .entra
            tst.b   CREDITOS.w
            beq.s   .no
            subq.b  #1, CREDITOS.w
.entra      lea     P2G.w, a0
            moveq   #$17, d0
.bo         clr.l   (a0)+
            dbra    d0, .bo
            move.b  VIDAS_DSW.w, P2G+$10.w
            move.b  #1, p2_activo.w
            bset    #2, F026.w          ; marcador con las dos puntuaciones
            bsr     p2_iniciar
            bsr     p2_marcador
.no         rts

; ---------------------------------------------------------------- un fotograma de P2
; Z=0 si el que no está en $C000 tiene la magia activa y el de $C000 no ($D78E congela a los
; enemigos; con esto también al otro jugador, que si no seguiría moviéndose)
magia_del_otro:
            tst.b   $d78e.w
            beq.s   .no
            tst.b   JUG+$bd.w
            bne.s   .no
            tst.b   P2OBJ+$bd.w
            beq.s   .no
            andi    #$fb, ccr
            rts
.no         ori     #4, ccr
            rts

p2_frame:
            tst.b   $d78e.w             ; magia del principal: el segundo, congelado
            beq.s   .mueve
            tst.b   P2OBJ+$bd.w
            bne.s   .mueve
            tst.b   JUG+$bd.w
            beq.s   .mueve
            rts
.mueve      move.b  P2G+$12.w, P2G+$13.w        ; mando anterior
            move.b  $c41007, d0                 ; mando de P2
            tst.b   roles.w
            beq.s   .m2
            move.b  $c41003, d0                 ; tras un relevo, el segundo es P1
.m2         not.b   d0
            move.b  d0, P2G+$12.w
            bsr     entrar_p2
            lea     JUG.w, a6
            tst.b   (a6)
            bpl.s   .s1
            movea.l 2(a6), a0
            jsr     (a0)
.s1         lea     JUG+$60.w, a6
            tst.b   (a6)
            bpl.s   .s2
            movea.l 2(a6), a0
            jsr     (a0)
.s2         bra     salir_p2            ; (los colores, en la interrupción: irq_colores)

; ---------------------------------------------------------------- cambio de contexto
entrar_p2:
            move.b  #1, en_p2.w
            bsr     cambiar_objeto
            bsr     cambiar_globales
            move.b  F026.w, d0
            move.b  d0, f026_real.w
            andi.b  #$e5, d0            ; sin vida perdida ni alcanzado (los del principal)
            ori.b   #$04, d0            ; partida 2P
            tst.b   roles.w
            bne.s   .izq
            bset    #1, d0              ; marcador del segundo jugador a la derecha (a la izquierda tras un relevo)
.izq
            tst.b   p2_golpe.w
            beq.s   .ng
            bset    #4, d0
.ng         move.b  d0, F026.w
            rts

salir_p2:
            move.b  F026.w, d0
            btst    #4, d0
            sne     p2_golpe.w
            btst    #3, d0
            beq.s   .nm
            st      p2_muerto.w
.nm         andi.b  #$20, d0            ; si P2 superó la fase, se respeta...
            btst    #4, f026_real.w
            beq.s   .b5
            tst.b   d0                  ; ... salvo en la animación de salida: se anota
            beq.s   .z5
            st      fin_p2.w
.z5         moveq   #0, d0
.b5         or.b    f026_real.w, d0
            move.b  d0, F026.w
            bsr     cambiar_globales
            bsr     cambiar_objeto
            clr.b   en_p2.w
            rts

cambiar_objeto:
            movem.l d2-d7/a2-a6, -(sp)
            lea     JUG.w, a0
            lea     P2OBJ.w, a1
            moveq   #7, d0              ; $C0 bytes en 8 bloques de 24
.l          movem.l (a0), d1-d6
            movem.l (a1), d7/a2-a5/a6
            movem.l d7/a2-a5/a6, (a0)
            movem.l d1-d6, (a1)
            lea     24(a0), a0
            lea     24(a1), a1
            dbra    d0, .l
            movem.l (sp)+, d2-d7/a2-a6
            rts

cambiar_globales:
            lea     tabla_globales(pc), a2
.l          move.w  (a2)+, d0
            bmi.s   .fin
            move.w  (a2)+, d2
            lea     GLOB.w, a0
            adda.w  d0, a0
            lea     P2G.w, a1
            adda.w  d0, a1
.b          move.w  (a0), d1
            move.w  (a1), (a0)+
            move.w  d1, (a1)+
            dbra    d2, .b
            bra.s   .l
.fin        rts

; desplazamiento dentro de $D740, nº de palabras - 1
tabla_globales:
            dc.w    $00, 1              ; D740 puntuación
            dc.w    $10, 1              ; D750 vidas, D751 vidas extra dadas, D752/D753 mando
            dc.w    $18, 0              ; D758-D759
            dc.w    $1c, 1              ; D75C puntuación de la fase
            dc.w    $34, 1              ; D774-D777 posición del acompañante
            dc.w    $38, 3              ; D778-D77F magia ninja y estado del ataque
            dc.w    $50, 4              ; D790-D799 arma
            dc.w    $5e, 0              ; D79E arma potenciada, D79F vida extra del rehén ya dada
            dc.w    -1

; ---------------------------------------------------------------- crear / reaparecer un jugador
; p2_iniciar: crea a P2 junto a P1.  p1_reaparecer: P1 vuelve junto a P2 (sin reiniciar la fase).
p2_iniciar:
            movem.l d0-d7/a0-a6, -(sp)
            moveq   #1, d7
            bra.s   iniciar_jugador
p1_reaparecer:
            movem.l d0-d7/a0-a6, -(sp)
            moveq   #0, d7
iniciar_jugador:
            move.b  d7, ini_quien.w
            lea     guardado.w, a1      ; estado común que toca la inicialización del jugador
            move.l  $d79a.w, (a1)+      ; tiempo
            move.b  $d788.w, (a1)+
            move.b  $d76d.w, (a1)+
            move.w  $ec32.w, (a1)+
            move.b  $f08e.w, (a1)+
            move.b  $d799.w, (a1)+
            lea     CAMX.w, a0          ; cámara $F080-$F08F
            moveq   #3, d0
.c1         move.l  (a0)+, (a1)+
            dbra    d0, .c1
            lea     $f120.w, a0         ; scroll $F120-$F12F
            moveq   #3, d0
.c2         move.l  (a0)+, (a1)+
            dbra    d0, .c2
            tst.b   ini_quien.w
            beq.s   .p1
            move.b  #62, P2OBJ+$08.w    ; índices de sprite libres para P2
            move.b  #63, P2OBJ+$68.w
            clr.w   cam_y2.w
            clr.b   p2_golpe.w
            clr.b   p2_muerto.w
            bsr     entrar_p2
            jsr     $003be4             ; misma inicialización que P1
            bsr     salir_p2
            bra.s   .rest
.p1         jsr     $003be4
.rest       lea     guardado.w, a1
            move.l  (a1)+, $d79a.w
            move.b  (a1)+, $d788.w
            move.b  (a1)+, $d76d.w
            move.w  (a1)+, $ec32.w
            move.b  (a1)+, $f08e.w
            move.b  (a1)+, $d799.w
            lea     CAMX.w, a0
            moveq   #3, d0
.r1         move.l  (a1)+, (a0)+
            dbra    d0, .r1
            lea     $f120.w, a0
            moveq   #3, d0
.r2         move.l  (a1)+, (a0)+
            dbra    d0, .r2
            jsr     $00337e             ; paleta del icono de magia (la de P1)
            ; aparece junto al otro jugador, en su mismo piso
            lea     P2OBJ.w, a2         ; a2 = el que aparece, a3 = el otro
            lea     JUG.w, a3
            tst.b   ini_quien.w
            bne.s   .pos
            exg     a2, a3
.pos        move.w  $0c(a3), d0
            addi.w  #$20, d0            ; delante del otro jugador...
            move.w  CAMX.w, d1
            addi.w  #$120, d1
            cmp.w   d1, d0
            ble.s   .delante
            move.w  $0c(a3), d0         ; ... o detrás si delante no cabe en pantalla
            subi.w  #$20, d0
.delante    move.w  CAMX.w, d1
            addi.w  #$18, d1
            cmp.w   d1, d0
            bge.s   .xok
            move.w  d1, d0
.xok        bsr.s   colocar             ; en su piso, sobre el suelo
            movem.l (sp)+, d0-d7/a0-a6
            rts

; Pone al jugador a2 en la X d0, en el piso del jugador a3 y sobre el suelo de ese piso (altura
; sacada de los datos de la fase, como hace la rutina original $1643E). No se copia la altura del
; compañero: puede estar saltando, cayendo o muriendo (la animación de muerte puede llevarle bajo el
; suelo). Si en esa X el suelo no está a la altura que bajo el compañero (borde, hueco, escalón
; grande), aparece justo donde está él.
colocar:
            move.w  d0, d6              ; d6 = X
            moveq   #0, d7
            move.b  $2e(a3), d7         ; d7 = piso del compañero
            move.w  $0c(a3), d1
            move.w  d7, d0
            bsr     suelo_y
            move.w  d2, d5              ; suelo bajo el compañero
            move.w  d6, d1
            move.w  d7, d0
            bsr     suelo_y
            sub.w   d2, d5
            bpl.s   .p
            neg.w   d5
.p          cmpi.w  #$20, d5
            bls.s   .vis
            move.w  $0c(a3), d6         ; ahí no sigue igual: donde está el compañero
            move.w  d6, d1
            move.w  d7, d0
            bsr     suelo_y
.vis        bsr     suelo_visible       ; ¿suelo de verdad (no un foso) y en pantalla?
            beq.s   .ok
            bsr     buscar_suelo        ; si no, el suelo visible más cercano
.ok         move.w  d6, $0c(a2)
            move.w  d6, $4e(a2)
            move.w  d6, $28(a2)
            move.w  d2, $10(a2)
            move.w  d2, $42(a2)
            move.w  d2, $2a(a2)
            clr.w   $1a(a2)
            move.b  d0, $2e(a2)
            move.b  d0, $2f(a2)
            movea.l a2, a6
            jmp     $01643e

; Z=1 si la altura d2 cae dentro de la pantalla (no es un foso)
suelo_visible:
            move.w  d2, d1
            sub.w   $f128.w, d1
            cmpi.w  #$20, d1
            blt.s   .no
            cmpi.w  #$f0, d1
            bgt.s   .no
            ori     #4, ccr
            rts
.no         andi    #$fb, ccr
            rts

; Busca suelo visible: primero en el piso d7 alrededor de la X del compañero (pasos de 8 píxeles,
; a los dos lados, dentro de la pantalla) y si no, en los demás pisos. d6 = X, d0 = piso, d2 = altura.
buscar_suelo:
            moveq   #0, d4              ; piso que se prueba (empieza por el del compañero)
            move.w  d7, d4
            moveq   #-1, d3             ; pisos ya probados: el del compañero y luego 0, 1, 2...
.piso       moveq   #0, d5              ; desplazamiento
.paso       move.w  $0c(a3), d6
            add.w   d5, d6
            bsr     .probar
            beq.s   .fin
            move.w  $0c(a3), d6
            sub.w   d5, d6
            bsr     .probar
            beq.s   .fin
            addq.w  #8, d5
            cmpi.w  #$120, d5
            bls.s   .paso
            addq.w  #1, d3              ; otro piso
            cmpi.w  #8, d3
            bcc.s   .nada
            move.w  d3, d4
            bra.s   .piso
.nada       move.w  $0c(a3), d6         ; nada: donde está el compañero, como estaba
            move.w  d6, d1
            move.w  d7, d0
            bra     suelo_y
.fin        rts
.probar     move.w  CAMX.w, d1          ; dentro de la pantalla
            addi.w  #$18, d1
            cmp.w   d1, d6
            blt.s   .mal
            addi.w  #$110, d1
            cmp.w   d1, d6
            bgt.s   .mal
            move.w  d6, d1
            move.w  d4, d0
            bsr     suelo_y
            cmp.w   d4, d0              ; ese piso no existe
            bne.s   .mal
            bra     suelo_visible
.mal        andi    #$fb, ccr
            rts

; d2 = altura del suelo del piso d0 en la X d1 (datos de la fase en $20140; misma búsqueda que
; $1643E). d0 sale limitado al número de pisos de la fase.
suelo_y:
            lea     $020140, a0
            moveq   #0, d2
            move.b  $d780.w, d2
            lsl.w   #3, d2
            add.b   $d781.w, d2
            add.w   d2, d2
            add.w   d2, d2
            movea.l (a0,d2.w), a0
            move.w  (a0)+, d2           ; nº de pisos
            andi.w  #$ff, d0
            cmp.w   d2, d0
            bcs.s   .piso
            move.w  d2, d0
            subq.w  #1, d0
.piso       move.w  d0, d2
            add.w   d2, d2
            move.w  d2, -(sp)
            add.w   d2, d2
            add.w   d2, d2
            add.w   (sp)+, d2           ; x10
            movea.l 4(a0,d2.w), a1      ; tramos del piso: (x, y, ...) de 6 bytes
.b          cmp.w   6(a1), d1
            blt.s   .c
            addq.l  #6, a1
            bra.s   .b
.c          cmp.w   (a1), d1
            bge.s   .d
            subq.l  #6, a1
            bra.s   .b
.d          move.w  2(a1), d2
            rts

; ---------------------------------------------------------------- P1 pierde una vida (bit 3 de F026)
; Z=1 al volver: no se reinicia la fase.  Z=0: flujo original ($EDA: vida perdida, reinicio)
hook_vida_p1:
            bclr    #3, F026.w
            beq.s   .no
            tst.b   p2_activo.w
            beq.s   .original
            cmpi.b  #1, GLOB+$10.w      ; última vida: relevo (el segundo pasa al hueco principal)
            bls.s   .relevo
            subq.b  #1, GLOB+$10.w
            bsr     p1_reaparecer
            move.b  #180, inm_jug.w     ; 3 segundos de inmunidad
            jsr     $0032e0             ; vidas en el marcador
            bsr     musica_fase
            move    #4, ccr
.no         rts
.original   move    #0, ccr
            rts
.relevo     clr.b   GLOB+$10.w          ; el principal se queda sin vidas
            bsr     cambiar_objeto      ; el segundo pasa a $C000 con todas sus variables
            bsr     cambiar_globales
            move.b  #3, JUG+$08.w       ; cada hueco conserva sus índices de sprite
            move.b  #4, JUG+$68.w
            move.b  #62, P2OBJ+$08.w
            move.b  #63, P2OBJ+$68.w
            eori.b  #1, roles.w
            bchg    #1, F026.w          ; el marcador del principal pasa al otro lado
            bsr     p2_fuera            ; el que se quedó sin vidas puede volver con su START
            jsr     $0032e0
            move    #4, ccr
            rts

; ---------------------------------------------------------------- un jugador muere
; Mientras se ejecuta su código, el otro jugador está siempre en P2OBJ (sea P1 o P2 el que muere).
; Si el otro sigue en pie, la música de la fase continúa y suena el golpe en vez de la melodía de muerte.
sonido_muerte:
            tst.b   p2_activo.w
            beq.s   .original
            cmpi.b  #$10, P2OBJ+$5d.w   ; ¿el compañero también está muriendo?
            beq.s   .para
            moveq   #$4c, d0            ; los sonidos de un golpe normal ($4030)
            jsr     $002e1c
            moveq   #-$5f, d0           ; $A1
            jmp     $002e1c
.para       move.b  #1, musica_parada.w ; ya no queda nadie en pie: como el original
.original   moveq   #0, d0
            jsr     $002e1c
            moveq   #-$5c, d0           ; $A4: melodía de muerte
            jmp     $002e1c

; ---------------------------------------------------------------- vuelve a sonar la música de la fase
; (solo si la muerte de un jugador la había parado)
musica_fase:
            tst.b   musica_parada.w
            bne.s   .si
            rts
.si         clr.b   musica_parada.w
            movem.l d0-d1/a0, -(sp)
            moveq   #0, d1
            move.b  $d781.w, d1
            cmpi.w  #4, d1
            bcc.s   .fin                ; jefe / fase de bonificación: no
            moveq   #0, d0
            move.b  $d780.w, d0
            add.w   d0, d0
            add.w   d0, d0
            add.w   d0, d1
            lea     $001ef4, a0
            move.b  (a0,d1.w), d0
            beq.s   .fin
            jsr     $002e1c
.fin        movem.l (sp)+, d0-d1/a0
            rts

; ---------------------------------------------------------------- P2 pierde una vida
p2_vida_perdida:
            clr.b   p2_muerto.w
            subq.b  #1, P2G+$10.w
            beq.s   .fuera
            bsr     p2_iniciar
            move.b  #180, inm_p2.w      ; 3 segundos de inmunidad
            jsr     $0032e0             ; vidas en el marcador
            bra     musica_fase
.fuera      bsr     musica_fase
p2_fuera    clr.b   p2_activo.w         ; sin vidas: puede volver con START2 y un crédito
            move.w  #$ffff, d0          ; quita sus sprites de la lista
            move.b  d0, $ef00+62.w
            move.b  d0, $ef40+62.w
            move.b  d0, $ef80+62.w
            move.b  d0, $efc0+62.w
            move.b  d0, $ef00+63.w
            move.b  d0, $ef40+63.w
            move.b  d0, $ef80+63.w
            move.b  d0, $efc0+63.w
            rts

; ---------------------------------------------------------------- marcador de P2
p2_marcador:
            lea     P2G.w, a0
            movea.l #$4100ec, a2        ; a la derecha (a la izquierda tras un relevo)
            tst.b   roles.w
            beq.s   .d
            movea.l #$4100b8, a2
.d          jmp     $0032a6

; ---------------------------------------------------------------- cámara
; Con el principal cayendo su código no mueve la cámara: se mueve aquí, con el segundo
camara_p1_caido:
            cmpi.b  #$10, JUG+$5d.w
            bne.s   .r
            bsr     p2_caido
            bne.s   .r
            movem.l d0-d7/a0-a6, -(sp)
            lea     JUG.w, a6
            jsr     $00565a
            movem.l (sp)+, d0-d7/a0-a6
.r          rts

hook_camara:
            move.w  $c(a6), d0
            move.w  #$80, d1
            tst.b   en_p2.w
            bne.s   .salir              ; P2 no mueve la cámara
            clr.b   cam_ok.w
            tst.b   p2_activo.w
            beq.s   .fin
            bsr     p2_caido            ; uno cayendo: la cámara se queda quieta mientras
            bne.s   .solo1              ; el otro no llegue al borde
            cmpi.b  #$10, JUG+$5d.w
            beq.s   .solo2
            move.w  JUG+$0c.w, d2
            move.w  P2OBJ+$0c.w, d0
            cmp.w   d2, d0
            bcc.s   .ord
            exg     d0, d2              ; d2 = el de detrás, d0 = el de delante
.ord        move.w  d0, d1
            subi.w  #$130, d1
            move.w  d1, cam_lo.w        ; el de delante, como mucho en el borde derecho
            move.w  d2, d1
            subi.w  #$10, d1
            move.w  d1, cam_hi.w        ; el de detrás, como mucho en el borde izquierdo
            move.b  #1, cam_ok.w
            add.w   d2, d0              ; objetivo: el punto medio, centrado
            lsr.w   #1, d0
            move.w  #$a0, d1
.fin        rts
.solo1      lea     JUG.w, a0
            bra.s   .solo
.solo2      lea     P2OBJ.w, a0
.solo       move.w  $0c(a0), d2
            move.w  d2, d1
            subi.w  #$a0, d1            ; el que queda mueve la cámara al salir de $30-$A0 en pantalla
            move.w  d1, cam_lo.w        ; (el código del jugador no le deja pasar de $B6)
            subi.w  #$30, d2
            move.w  d2, cam_hi.w
            move.b  #1, cam_ok.w
            move.w  CAMX.w, d0          ; objetivo: donde está
            move.w  #$80, d1
            add.w   d1, d0
            rts
.salir      addq.l  #4, sp              ; sale de la rutina de cámara
            rts

; ---------------------------------------------------------------- cámara vertical ($F084 / $F128)
; Como el original ($56D4): el objetivo es la altura del último suelo pisado menos $78 y la cámara
; se acerca 1 píxel por fotograma; luego se ajusta para que el jugador quede entre $40 y $D0 desde
; arriba. A dos: el objetivo es el punto medio y el ajuste busca que quepan los dos (si no caben,
; con márgenes más justos, $30-$E0; si ni así, manda el principal).
camara_vertical:
            move.w  $f084.w, d0
            btst    #4, $2c(a6)
            beq.s   .a
            move.w  $10(a6), d0
            subi.w  #$78, d0
            move.w  d0, $f084.w
.a          moveq   #0, d4              ; d4 = 1 si cuenta el segundo jugador
            tst.b   p2_activo.w
            beq.s   .paso
            move.w  cam_y2.w, d1
            bne.s   .y2
            move.w  d0, d1              ; aún sin suelo propio: el del principal
.y2         btst    #4, P2OBJ+$2c.w
            beq.s   .b
            move.w  P2OBJ+$10.w, d1
            subi.w  #$78, d1
            move.w  d1, cam_y2.w
.b          bsr     p2_caido
            bne.s   .paso               ; P2 cayendo: solo el principal
            cmpi.b  #$10, JUG+$5d.w
            bne.s   .media
            move.w  d1, d0              ; el principal cayendo: el objetivo del otro
            bra.s   .paso
.media      moveq   #1, d4
            add.w   d1, d0
            lsr.w   #1, d0
.paso       move.w  $f128.w, d1         ; 1 píxel hacia el objetivo
            cmp.w   d1, d0
            beq.s   .lim
            bcs.s   .sube
            addq.w  #1, d1
            cmp.w   d1, d0
            bcc.s   .lim
            move.w  d0, d1
            bra.s   .lim
.sube       subq.w  #1, d1
            cmp.w   d1, d0
            bcs.s   .lim
            move.w  d0, d1
.lim        move.w  $10(a6), d2         ; d2 = el más alto, d3 = el más bajo
            move.w  d2, d3
            tst.b   d4
            beq.s   .uno
            move.w  P2OBJ+$10.w, d0
            cmp.w   d2, d0
            bcc.s   .c
            move.w  d0, d2
.c          cmp.w   d3, d0
            bls.s   .d
            move.w  d0, d3
.d          move.w  #$40, d5            ; márgenes normales
            move.w  #$d0, d6
            bsr.s   .ventana
            beq.s   .ok
            move.w  #$38, d5            ; márgenes justos
            move.w  #$e0, d6
            bsr.s   .ventana
            beq.s   .ok
            move.w  $10(a6), d2         ; no caben: manda el principal
            move.w  d2, d3
.uno        move.w  #$40, d5
            move.w  #$d0, d6
            bsr.s   .ventana
.ok         cmpi.w  #$200, d1           ; límites de la fase (como el original)
            bge.s   .e
            move.w  #$200, d1
.e          cmpi.w  #$520, d1
            ble.s   .f
            move.w  #$520, d1
.f          move.w  d1, $f128.w
            move.w  d1, $f12c.w
            rts
; d1 entre (d3 - d6) y (d2 - d5), sin bajar de 0. Z=0 si no cabe (d1 sin tocar).
.ventana    move.w  d2, d0
            sub.w   d5, d0              ; tope: el más alto a d5 del borde de arriba
            bcc.s   .v1
            moveq   #0, d0
.v1         move.w  d3, d7
            sub.w   d6, d7              ; mínimo: el más bajo a d6 del borde de arriba
            bcc.s   .v2
            moveq   #0, d7
.v2         cmp.w   d0, d7
            bhi.s   .no
            cmp.w   d0, d1
            ble.s   .v3
            move.w  d0, d1
.v3         cmp.w   d7, d1
            bge.s   .v4
            move.w  d7, d1
.v4         ori     #4, ccr
            rts
.no         andi    #$fb, ccr
            rts

; después del paso normal de la cámara (d1 = nueva posición): que quepan los dos
camara_post:
            move.w  CAMX.w, $f082.w
            tst.b   cam_ok.w
            beq.s   .w
            btst    #5, $d788.w         ; jefe con la cámara fija: como el original
            bne.s   .w
            move.w  cam_lo.w, d0
            cmp.w   cam_hi.w, d0
            ble.s   .cabe
            move.w  $f082.w, d1         ; no caben los dos: la cámara no se mueve (nadie empuja al
            bra.s   .w                  ; otro; el de delante se queda en el borde)
.cabe
            cmp.w   d0, d1
            bge.s   .a
            move.w  d0, d1
.a          move.w  cam_hi.w, d0
            cmp.w   d0, d1
            ble.s   .b
            move.w  d0, d1
.b          tst.w   d1                  ; límites de la fase
            bpl.s   .c
            moveq   #0, d1
.c          move.w  $f088.w, d0
            subi.w  #$120, d0
            cmp.w   d0, d1
            ble.s   .d
            move.w  d0, d1
.d          move.w  d1, d0              ; como mucho 8 píxeles por fotograma
            sub.w   $f082.w, d0
            cmpi.w  #8, d0
            ble.s   .e
            move.w  $f082.w, d1
            addq.w  #8, d1
            bra.s   .w
.e          cmpi.w  #-8, d0
            bge.s   .w
            move.w  $f082.w, d1
            subq.w  #8, d1
.w          move.w  d1, CAMX.w
            rts

; ---------------------------------------------------------------- los dos dentro de la pantalla
limitar_pantalla:
            move.w  CAMX.w, d1
            addi.w  #$10, d1            ; mínimo
            move.w  d1, d2
            addi.w  #$120, d2           ; máximo (320-16)
            lea     JUG.w, a0
            bsr.s   .uno
            lea     P2OBJ.w, a0
.uno        move.w  $c(a0), d0
            cmp.w   d1, d0
            bge.s   .a
            move.w  d1, d0
.a          cmp.w   d2, d0
            ble.s   .b
            move.w  d2, d0
.b          cmp.w   $c(a0), d0
            beq.s   .c
            move.w  d0, $c(a0)
            move.w  d0, $4e(a0)
.c          rts

; ===========================================================================
;  Fase 2: enemigos, colisiones, puntos y vidas
; ===========================================================================

; ---------------------------------------------------------------- bucle de objetos
; Cada objeto (huecos 2-61) apunta al jugador más cercano (o a su dueño si es un arma).
; Si apunta a P2, mientras se ejecuta se intercambian los campos del jugador que lee
; el resto del código ($C000 <-> P2OBJ), así "ve" a P2 en $C000 sin tocar su código.
ejecutar_objeto:
            tst.b   p2_activo.w
            beq.s   .directo
            cmpi.b  #5, $d781.w         ; fase de bonificación: sin P2
            beq.s   .directo
            cmpi.b  #2, $f109.w
            bcc.s   .obj
            bsr     magia_del_otro      ; P1: congelado mientras dura la magia del segundo
            beq.s   .directo
            rts
.obj        move.l  2(a6), d0
            cmpi.l  #$011d1a, d0        ; puertas de salida de la fase
            beq     puerta
            cmpi.l  #$011dd2, d0
            beq     puerta
            bsr     elegir_objetivo
            beq.s   .directo
            bsr     intercambiar_campos
            move.b  #1, cambiados.w
            movea.l 2(a6), a0
            jsr     (a0)
            tst.b   rehen_p2.w
            beq.s   .nr
            clr.b   rehen_p2.w          ; el rehén ya dio su premio al segundo jugador
            clr.b   en_p2.w
            bchg    #1, F026.w
            bsr     cambiar_globales
.nr         clr.b   cambiados.w
            bra     intercambiar_campos
.directo    movea.l 2(a6), a0
            jmp     (a0)

; Z=1 -> P1, Z=0 -> P2
elegir_objetivo:
            movea.l a6, a0              ; armas y efectos de los jugadores: su dueño
            bsr     duenio_obj
            tst.b   d0
            beq.s   .enemigo
            move.b  #1, ligero.w
            cmpi.b  #2, d0
            bra.s   .igual
.enemigo    clr.b   ligero.w
            tst.b   p2_golpe.w          ; P2 cayendo: nadie le apunta
            bne.s   .p1
            cmpi.b  #$10, P2OBJ+$5d.w
            beq.s   .p1
            move.w  $c(a6), d1
            move.w  d1, d2
            sub.w   JUG+$0c.w, d1
            bpl.s   .a1
            neg.w   d1
.a1         sub.w   P2OBJ+$0c.w, d2
            bpl.s   .a2
            neg.w   d2
.a2         move.b  $2e(a6), d0
            cmp.b   JUG+$2e.w, d0
            seq     d3
            cmp.b   P2OBJ+$2e.w, d0
            seq     d4
            cmp.b   d3, d4
            bne.s   .piso
            cmp.w   d1, d2
            bcs.s   .p2
.p1         moveq   #0, d0
            rts
.p2         moveq   #1, d0
            rts
.piso       tst.b   d4                  ; solo uno está en su piso
            bne.s   .p2
            bra.s   .p1
.igual      seq     d0                  ; Z del cmpi: dueño = P2
            tst.b   d0                  ; Z=0 si el arma es de P2
            rts

; Solo los campos que leen o escriben los enemigos y los objetos que crea el jugador (medido en
; todas las fases con vigilancia de lecturas y escrituras): posición $0C-$13, $1A, $21 (animación),
; $28-$2F, $42, $49, $4E, $5D, la posición del acompañante $6C-$73 y $BD (magia activa).
; Las colisiones deshacen el cambio antes de comprobar (colision_dos).
intercambiar_campos:
            tst.b   ligero.w
            bne     intercambiar_ligero
            lea     JUG.w, a0
            lea     P2OBJ.w, a1
            move.l  d1, -(sp)
            movem.l $0c(a0), d0-d1      ; $0C-$13
            move.l  $0c(a1), $0c(a0)
            move.l  $10(a1), $10(a0)
            movem.l d0-d1, $0c(a1)
            move.l  $18(a0), d0
            move.l  $18(a1), $18(a0)
            move.l  d0, $18(a1)
            move.l  $20(a0), d0
            move.l  $20(a1), $20(a0)
            move.l  d0, $20(a1)
            movem.l $28(a0), d0-d1      ; $28-$2F
            move.l  $28(a1), $28(a0)
            move.l  $2c(a1), $2c(a0)
            movem.l d0-d1, $28(a1)
            move.l  $40(a0), d0
            move.l  $40(a1), $40(a0)
            move.l  d0, $40(a1)
            movem.l $48(a0), d0-d1      ; $48-$4F
            move.l  $48(a1), $48(a0)
            move.l  $4c(a1), $4c(a0)
            movem.l d0-d1, $48(a1)
            move.l  $5c(a0), d0
            move.l  $5c(a1), $5c(a0)
            move.l  d0, $5c(a1)
            movem.l $6c(a0), d0-d1      ; $6C-$73
            move.l  $6c(a1), $6c(a0)
            move.l  $70(a1), $70(a0)
            movem.l d0-d1, $6c(a1)
            move.l  $bc(a0), d0
            move.l  $bc(a1), $bc(a0)
            move.l  d0, $bc(a1)
            move.l  (sp)+, d1
            rts

; Armas y efectos creados por un jugador: solo leen $21, $2E, $42, $4E y $BD de su dueño
; (medido en todas las fases y con todas las magias).
intercambiar_ligero:
            lea     JUG.w, a0
            lea     P2OBJ.w, a1
            move.l  d1, -(sp)
            move.l  $20(a0), d0
            move.l  $20(a1), $20(a0)
            move.l  d0, $20(a1)
            move.l  $2c(a0), d0
            move.l  $2c(a1), $2c(a0)
            move.l  d0, $2c(a1)
            move.l  $40(a0), d0
            move.l  $40(a1), $40(a0)
            move.l  d0, $40(a1)
            move.l  $4c(a0), d0
            move.l  $4c(a1), $4c(a0)
            move.l  d0, $4c(a1)
            move.l  $bc(a0), d0
            move.l  $bc(a1), $bc(a0)
            move.l  d0, $bc(a1)
            move.l  (sp)+, d1
            rts

; ---------------------------------------------------------------- ataques contra el jugador
colision_jugador:
            lea     JUG.w, a5
            moveq   #0, d0
            moveq   #0, d1
            bra.s   colision_hay_p2
colision_acomp:
            lea     JUG+$60.w, a5
            moveq   #0, d0
            moveq   #$60, d1
colision_hay_p2:
            tst.b   p2_activo.w
            beq.s   .orig
            cmpi.b  #5, $d781.w
            bne.s   colision_dos
.orig       jmp     $011fec             ; sin P2: como el original
colision_dos:
            move.w  $0c(a6), d0         ; atacante lejos de los dos (más de lo que alcanza cualquier
            sub.w   JUG+$0c.w, d0       ; caja de colisión): nada que comprobar ni intercambiar
            bpl.s   .x1
            neg.w   d0
.x1         cmpi.w  #$100, d0
            bcs.s   .cerca
            move.w  $0c(a6), d0
            sub.w   P2OBJ+$0c.w, d0
            bpl.s   .x2
            neg.w   d0
.x2         cmpi.w  #$100, d0
            bcc.s   .lejos
.cerca      tst.b   cambiados.w         ; con campos intercambiados, deshacer mientras tanto
            beq.s   .s1
            movem.l d1/a0-a1, -(sp)
            bsr     intercambiar_campos
            movem.l (sp)+, d1/a0-a1
.s1         move.w  d1, -(sp)
            tst.b   inm_jug.w           ; recién reaparecido: inmune
            bne.s   .inm1
            moveq   #0, d0              ; un solo objetivo
            jsr     $011fec             ; P1 (o su acompañante)
.inm1       move.w  (sp)+, d1
            btst    #2, (a6)            ; el atacante ya golpeó: no sigue
            bne.s   .s2
            tst.b   p2_golpe.w          ; P2 cayendo
            bne.s   .s2
            tst.b   inm_p2.w            ; recién reaparecido: inmune
            bne.s   .s2
            cmpi.b  #$10, P2OBJ+$5d.w
            beq.s   .s2
            move.w  $0c(a6), d0         ; demasiado lejos en X para cualquier caja de colisión
            sub.w   P2OBJ+$0c.w, d0     ; (desplazamientos de un byte: como mucho $FE)
            bpl.s   .dx
            neg.w   d0
.dx         cmpi.w  #$100, d0
            bcc.s   .s2
            lea     P2OBJ.w, a5
            adda.w  d1, a5
            moveq   #0, d0
            jsr     $011fec             ; P2 (o su acompañante)
.s2         tst.b   cambiados.w
            beq.s   .s3
            movem.l a0-a1, -(sp)
            bsr     intercambiar_campos
            movem.l (sp)+, a0-a1
.s3
.lejos      rts

; ---------------------------------------------------------------- quién golpeó a quién
; d0 <- nº de hueco de la dirección a0 (objetos $C000 + n*$60)
hueco:
            moveq   #0, d0
            move.w  a0, d0
            subi.w  #$c000, d0
            divu    #$60, d0
            rts

marcar_golpe:
            bset    #2, (a5)
            movem.l d0-d2/a0-a1, -(sp)
            movea.l a5, a0              ; ¿A5 es de un jugador? entonces la víctima es A6
            bsr     duenio
            move.b  d0, d2
            movea.l a6, a0
            bne.s   .victima
            bsr     duenio              ; ¿A6 es de un jugador? la víctima es A5
            move.b  d0, d2
            beq.s   .fin
            movea.l a5, a0
.victima    bsr     hueco
            cmpi.w  #6, d0              ; solo enemigos y demás objetos (huecos 6-61)
            bcs.s   .fin
            cmpi.w  #62, d0
            bcc.s   .fin
            lea     golpeado.w, a0
            move.b  d2, (a0,d0.w)
.fin        movem.l (sp)+, d0-d2/a0-a1
            rts

; d0 <- 1 (P1), 2 (P2) o 0 según a quién pertenece el objeto a0 (Z=1 si de nadie)
duenio:
            moveq   #0, d0
            move.w  a0, d1
            cmpi.w  #P2OBJ, d1
            bcs.s   .noguard
            cmpi.w  #P2OBJ+$c0, d1
            bcc.s   .nada
            moveq   #2, d0              ; copia guardada: P2, o P1 dentro del contexto de P2
            sub.b   en_p2.w, d0
            rts
.noguard    cmpi.w  #$c000, d1
            bcs.s   .nada
            cmpi.w  #$c0c0, d1
            bcc.s   .arma
            moveq   #1, d0              ; $C000: P1, o P2 dentro de su contexto
            add.b   en_p2.w, d0
            rts
.arma       cmpi.w  #$d740, d1
            bcc.s   .nada
            bra     duenio_obj
.nada       moveq   #0, d0
            rts

hook_arma:
            movea.l $d77c.w, a5
            movem.l d0/a0, -(sp)
            movea.l a5, a0
            bsr     hueco
            cmpi.w  #64, d0
            bcc.s   .fin
            lea     propietario.w, a0
            move.b  en_p2.w, (a0,d0.w)
            addq.b  #1, (a0,d0.w)
.fin        movem.l (sp)+, d0/a0
            tst.w   (a5)
            rts

; Cada jugador tiene sus 4 huecos de armas: el principal los del original (2-5, $C0C0) y el
; segundo los 6-9 ($C240), que el juego solo usa para los efectos de la magia (que borran lo que
; haya en ellos al crearse). Antes los dos compartían los 4 y uno se quedaba sin disparar.
huecos_arma:
            moveq   #0, d0
            lea     $c0c0.w, a1
            tst.b   en_p2.w
            beq.s   .r
            lea     $c240.w, a1
.r          rts

; los huecos de armas que mira el enemigo que esquiva: a dos, los 8 (2-9)
armas_vistas:
            lea     $c0c0.w, a5
            moveq   #3, d0
            tst.b   p2_activo.w
            beq.s   .r
            moveq   #7, d0
.r          rts

; El enemigo (a6) mira si está dentro de la caja de ataque cuerpo a cuerpo del jugador ($D790-$D797,
; mismo piso) y lo cuenta en $D798, que el jugador mira para atacar de cerca en vez de lanzar. El
; original solo miraba a P1: ahora también la caja de P2 (P2G+$50) y su contador (P2G+$58).
melee_cerca:
            movem.l d0/a0-a2, -(sp)
            lea     $d790.w, a1
            lea     $d798.w, a2
            lea     JUG.w, a0
            tst.b   cambiados.w         ; con los campos cambiados, el piso de P1 está en P2OBJ
            beq.s   .p1
            lea     P2OBJ.w, a0
.p1         bsr.s   .prueba
            tst.b   p2_activo.w
            beq.s   .fin
            tst.b   en_p2.w
            bne.s   .fin
            lea     P2G+$50.w, a1
            lea     P2G+$58.w, a2
            lea     P2OBJ.w, a0
            tst.b   cambiados.w
            beq.s   .p2
            lea     JUG.w, a0
.p2         bsr.s   .prueba
.fin        movem.l (sp)+, d0/a0-a2
            rts
.prueba     move.b  $2e(a0), d0         ; como el original ($B258)
            cmp.b   $2e(a6), d0
            bne.s   .r
            move.w  6(a1), d0
            cmp.w   $3a(a6), d0
            bcs.s   .r
            move.w  $3c(a6), d0
            cmp.w   4(a1), d0
            bcs.s   .r
            move.w  2(a1), d0
            cmp.w   $36(a6), d0
            bcs.s   .r
            move.w  $38(a6), d0
            cmp.w   (a1), d0
            bcs.s   .r
            addq.b  #1, (a2)
.r          rts

; Premios de fin de fase ($339E, con su texto): 5000 si no usó la magia y 20000 si no se lanzó
; ningún shuriken ($F08E, común). El original solo para el principal; el segundo, según su magia.
premios_fase:
            move.b  p2_activo.w, -(sp)
            clr.b   p2_activo.w         ; los puntos del original, para el principal
            jsr     $00339e
            move.b  (sp)+, p2_activo.w
            beq.s   .r
            bsr     cambiar_globales
            bchg    #1, F026.w
            tst.b   $d778.w             ; (ahora la del segundo)
            beq.s   .m
            move.l  #$5000, $d744.w
            jsr     $0031de
.m          tst.b   $f08e.w
            bne.s   .s
            move.l  #$20000, $d744.w
            jsr     $0031de
.s          bchg    #1, F026.w
            bsr     cambiar_globales
.r          rts

; Puntos por el tiempo sobrante al terminar la fase: para los dos
bonus_tiempo:
            btst    #0, F026.w
            bne.s   .r
            jsr     $0031de             ; el principal (sin mirar quién dio el último golpe)
            tst.b   p2_activo.w
            beq.s   .r
            move.l  #$30, $d744.w
            bsr     cambiar_globales    ; y el segundo
            bchg    #1, F026.w
            jsr     $0031de
            bchg    #1, F026.w
            bsr     cambiar_globales
.r          rts

; ---------------------------------------------------------------- puntos
hook_puntos:
            btst    #0, F026.w          ; (instrucción original) en la demo no se puntúa
            beq.s   .juego
            rts
.juego      tst.b   p2_activo.w
            beq.s   .p1
            tst.b   en_p2.w
            bne.s   .p1                 ; ya estamos en el contexto de P2
            movem.l d0/a0, -(sp)
            movea.l a6, a0
            bsr     hueco
            lea     golpeado.w, a0
            cmpi.w  #64, d0
            bcc.s   .nop2
            cmpi.b  #2, (a0,d0.w)
            bne.s   .nop2
            movem.l (sp)+, d0/a0
            bsr     cambiar_globales    ; puntos para el segundo jugador
            bchg    #1, F026.w          ; su marcador está en el otro lado
            jsr     $0031de
            bchg    #1, F026.w
            bra     cambiar_globales
.nop2       movem.l (sp)+, d0/a0
.p1         jmp     $0031de

; ---------------------------------------------------------------- vidas en el marcador
vidas_marcador:
            moveq   #0, d1              ; d1 = vidas del principal, d2 = del segundo
            moveq   #0, d2
            move.b  GLOB+$10.w, d1
            move.b  P2G+$10.w, d2
            tst.b   en_p2.w
            beq.s   .ok
            exg     d1, d2
.ok         tst.b   p2_activo.w
            bne.s   .lados
            moveq   #1, d2              ; segundo sin jugar: ningún icono
            tst.b   roles.w
            bne.s   .lados
            move.b  P2ALT+$10.w, d2     ; partida de un jugador: como el original
            addq.b  #1, d2
.lados      tst.b   roles.w             ; izquierda P1, derecha P2
            beq.s   .pinta
            exg     d1, d2
.pinta      movea.l #$410136, a0
            jsr     $003314
            move.w  d1, d0
            subq.w  #2, d0
            bcs.s   .n1
            jsr     $00332a
.n1         movea.l #$41016a, a0
            jsr     $003314
            move.w  d2, d0
            subq.w  #2, d0
            bcs.s   .n2
            jmp     $00332a
.n2         rts

; ---------------------------------------------------------------- relevo: el principal es P2
; d0 = botones pulsados (activos a 1) para saltar la espera entre fases
salto_mando:
            movea.l #$c41003, a0        ; como el original ($174E)
            btst    #1, F026.w
            beq.s   .a
            btst    #0, $f01b.w
            beq.s   .a
            movea.l #$c41007, a0
.a          move.b  (a0), d0
            tst.b   p2_activo.w
            bne.s   .dos
            btst    #2, F026.w          ; primera presentación tras START2: P2 aún no está activo
            beq.s   .n
.dos        and.b   $c41003, d0         ; a dos: el botón de cualquiera de los dos
            and.b   $c41007, d0
.n          not.b   d0
            rts

hook_mando:
            movea.l #$c41003, a0
            tst.b   roles.w
            beq.s   .fin
            movea.l #$c41007, a0
.fin        rts

; Las entradas de sprite del de rojo (a2, a2+16) que usan la 61/62: si la paleta de origen
; cambió de contenido (el juego recarga las paletas al empezar una fase o el bonus) o alguien
; pisó la roja, vuelven a su paleta de origen para que recolorear la rehaga.
origen_dos:
            moveq   #0, d6              ; 0 = 61, 1 = 62
            bsr.s   .uno
            lea     16(a2), a2
            moveq   #1, d6
            bsr.s   .uno
            lea     -16(a2), a2
            rts
.uno        moveq   #61, d7
            add.b   d6, d7
            cmp.b   8(a2), d7
            bne.s   .r                  ; no usa la roja
            lea     fuente0.w, a0
            move.w  d6, d0
            lsl.w   #5, d0
            moveq   #0, d5
            move.b  (a0,d0.w), d5       ; d5 = su paleta de origen
            cmpi.b  #61, d5
            bcc.s   .r
            move.w  d6, d0
            lsl.w   #5, d0
            lea     cache0.w, a1
            adda.w  d0, a1              ; a1 = caché (origen visto la última vez)
            move.w  d5, d0
            lsl.w   #5, d0
            movea.l #$840800, a0
            adda.w  d0, a0
            moveq   #7, d1
.c1         cmpm.l  (a0)+, (a1)+
            dbne    d1, .c1
            bne.s   .rehacer
            moveq   #0, d0
            move.w  d7, d0
            lsl.w   #5, d0
            movea.l #$840800, a0
            adda.w  d0, a0
            move.w  d6, d0
            lsl.w   #5, d0
            lea     salida0.w, a1
            adda.w  d0, a1
            moveq   #7, d1
.c2         cmpm.l  (a0)+, (a1)+
            dbne    d1, .c2
            beq.s   .r                  ; todo en orden
.rehacer    move.b  d5, 8(a2)
.r          rts

; ---------------------------------------------------------------- rehenes
hook_rehen:
            bclr    #0, (a6)
            tst.b   cambiados.w         ; el rehén apunta al segundo jugador: premio para él
            beq.s   .fin
            tst.b   en_p2.w
            bne.s   .fin
            movem.l d0-d2/a0-a2, -(sp)
            bsr     cambiar_globales
            movem.l (sp)+, d0-d2/a0-a2
            move.b  #1, en_p2.w
            move.b  #1, rehen_p2.w
            bchg    #1, F026.w
.fin        rts

; ===========================================================================
;  Fase 3: puertas, dueños de los objetos, magia y colores de P2
; ===========================================================================

; d0 <- dueño (1 = P1, 2 = P2, 0 = nadie) del objeto a0 (huecos 2-61). Solo cuenta para los
; objetos que ejecutan código del jugador (armas, magia: rutinas $3B00-$5FFF).
duenio_obj:
            move.l  2(a0), d1
            cmpi.l  #$003b00, d1
            bcs.s   .nada
            cmpi.l  #$006000, d1
            bcc.s   .nada
            bsr     hueco
            cmpi.w  #64, d0
            bcc.s   .nada
            lea     propietario.w, a1
            move.b  (a1,d0.w), d0
            bne.s   .r
            moveq   #1, d0              ; sin registro: el que tenga la magia activa
            tst.b   en_p2.w
            bne.s   .r
            tst.b   cambiados.w
            bne.s   .r
            tst.b   JUG+$bd.w
            bne.s   .r
            tst.b   P2OBJ+$bd.w
            beq.s   .r
            moveq   #2, d0
.r          rts
.nada       moveq   #0, d0
            rts

; puerta de salida: se comprueba con P1 y, si no se abre, con P2
puerta:
            movea.l 2(a6), a0
            jsr     (a0)
            btst    #4, F026.w
            bne.s   .fin                ; la abrió P1
            move.b  $f095.w, puerta_go.w
            bsr     p2_caido  
            bne.s   .fin
            move.b  P2OBJ+$20.w, puerta_t20.w
            clr.b   ligero.w
            bsr     intercambiar_campos
            move.b  #1, cambiados.w
            movea.l 2(a6), a0
            jsr     (a0)
            clr.b   cambiados.w
            bsr     intercambiar_campos
            move.b  puerta_go.w, d0     ; "GO" si cualquiera de los dos está cerca
            or.b    d0, $f095.w
            btst    #4, F026.w
            beq.s   .fin
            move.b  P2OBJ+$20.w, JUG+$20.w  ; la abrió P2: tipo de salida para el principal
            move.b  puerta_t20.w, P2OBJ+$20.w
.fin        rts

; la magia derriba a un enemigo: los puntos para quien la lanzó
marcar_magia:
            bset    #2, (a5)
            movem.l d0/a0, -(sp)
            movea.l a5, a0
            bsr     hueco
            cmpi.w  #64, d0
            bcc.s   .f
            lea     golpeado.w, a0
            move.b  #1, (a0,d0.w)
            tst.b   cambiados.w
            bne.s   .p2
            tst.b   en_p2.w
            beq.s   .f
.p2         move.b  #2, (a0,d0.w)
.f          movem.l (sp)+, d0/a0
            rts

; ---------------------------------------------------------------- colores de P2
; a2 = primera de dos entradas de la tabla de sprites del jugador de rojo (cuerpo y acompañante).
; La paleta que use cada una (sea la que sea: andar, de frente, magia...) se copia recoloreada
; en la 61 o la 62 y el sprite pasa a usarla.
recolorear_dos:
            moveq   #61, d7
            lea     cache0.w, a3
            bsr.s   recolorear
            lea     16(a2), a2
            move.b  8(a2), d0           ; el acompañante con la misma paleta de origen que el
            cmpi.b  #61, d0             ; cuerpo: también la 61 (la 62 queda para las copias)
            bcc.s   .otra
            cmp.b   fuente0.w, d0
            bne.s   .otra
            move.b  #61, 8(a2)
            rts
.otra       moveq   #62, d7
            lea     cache1.w, a3

; a2 = entrada de sprite, d7 = paleta destino, a3 = caché (32 bytes)
recolorear:
            moveq   #0, d0
            move.b  8(a2), d0
            cmpi.b  #61, d0
            bcc.s   .fin                ; ya recoloreada (61/62) o sombra (63)
            move.b  d0, $1a0(a3)        ; fuente0 / fuente1
            lsl.w   #5, d0
            movea.l #$840800, a0        ; paletas de sprites
            adda.w  d0, a0
            movea.l a0, a4
            movea.l a3, a1
            moveq   #7, d1
.cmp        move.l  (a0)+, d2
            cmp.l   (a1)+, d2
            bne.s   .nueva
            dbra    d1, .cmp
            moveq   #0, d0              ; la misma que la última vez: ¿sigue intacta la roja?
            move.w  d7, d0              ; (al empezar una fase o el bonus el juego reescribe
            lsl.w   #5, d0              ;  todas las paletas)
            movea.l #$840800, a5
            adda.w  d0, a5
            lea     $160(a3), a1        ; salida0 / salida1
            moveq   #7, d1
.cmp2       cmpm.l  (a1)+, (a5)+
            dbne    d1, .cmp2
            beq.s   .poner              ; intacta
.nueva
            movea.l a4, a0
            movea.l a3, a1
            moveq   #0, d0
            move.w  d7, d0
            lsl.w   #5, d0
            movea.l #$840800, a5
            adda.w  d0, a5
            moveq   #15, d6
.col        move.w  (a0)+, d0
            move.w  d0, (a1)+
            bsr.s   color_p2
            move.w  d0, (a5)+
            dbra    d6, .col
            lea     -32(a5), a5         ; copia de la roja, para ver luego si alguien la pisa
            lea     $160(a3), a1
            moveq   #7, d6
.sal        move.l  (a5)+, (a1)+
            dbra    d6, .sal
.poner      move.b  d7, 8(a2)
.fin        rts

; d0 = color sBGR (formato System 16) -> traje de P2: grises a rojo, azules a rojo; el resto igual
color_p2:
            tst.w   d0
            beq     .r
            tst.b   p2_bonus.w
            bne     color_bonus
            move.w  d0, d5
            andi.w  #$8000, d5
            move.w  d0, d1              ; d1 = R (0-31)
            andi.w  #$f, d1
            add.w   d1, d1
            btst    #12, d0
            beq.s   .r1
            addq.w  #1, d1
.r1         move.w  d0, d2              ; d2 = G
            lsr.w   #3, d2
            andi.w  #$1e, d2
            btst    #13, d0
            beq.s   .g1
            addq.w  #1, d2
.g1         move.w  d0, d3              ; d3 = B
            lsr.w   #7, d3
            andi.w  #$1e, d3
            btst    #14, d0
            beq.s   .b1
            addq.w  #1, d3
.b1         move.w  d1, d4              ; ¿gris?
            sub.w   d2, d4
            bpl.s   .x1
            neg.w   d4
.x1         cmpi.w  #2, d4
            bgt.s   .nogris
            move.w  d2, d4
            sub.w   d3, d4
            bpl.s   .x2
            neg.w   d4
.x2         cmpi.w  #2, d4
            bgt.s   .nogris
            cmpi.w  #26, d1             ; gris casi blanco (brillos, filos): se queda
            bge     .r
            addi.w  #10, d1
            cmpi.w  #31, d1
            ble.s   .y1
            moveq   #31, d1
.y1         subq.w  #5, d2
            bpl.s   .y2
            moveq   #0, d2
.y2         subq.w  #5, d3
            bpl.s   .cod
            moveq   #0, d3
            bra.s   .cod
.nogris     cmp.w   d1, d3              ; ¿azul? (B mayor que R y que G)
            ble.s   .r
            cmp.w   d2, d3
            ble.s   .r
            exg     d1, d3
.cod        move.w  d5, d0
            lsr.w   #1, d1
            bcc.s   .c1
            bset    #12, d0
.c1         or.w    d1, d0
            lsr.w   #1, d2
            bcc.s   .c2
            bset    #13, d0
.c2         lsl.w   #4, d2
            or.w    d2, d0
            lsr.w   #1, d3
            bcc.s   .c3
            bset    #14, d0
.c3         lsl.w   #8, d3
            or.w    d3, d0
.r          rts

; ===========================================================================
;  Fase 4: la fase de bonificación a dos jugadores
; ===========================================================================
borrar_caches:
            lea     cache0.w, a0
            moveq   #15, d0
.b          clr.l   (a0)+
            dbra    d0, .b
            move.w  #$ffff, salida0.w   ; y las rojas guardadas ya no valen
            move.w  #$ffff, salida1.w
            rts

; tras crear las manos de P1: P1 a la izquierda y una copia para P2 a la derecha
bonus_ini:
            clr.b   p2_bonus.w
            tst.b   p2_activo.w
            beq.s   .orig
            btst    #0, F026.w          ; demo: como el original
            bne.s   .orig
            bsr     borrar_caches
            lea     JUG.w, a0
            moveq   #-$40, d2
            bsr.s   mover_manos
            lea     JUG.w, a0           ; copia de las tres piezas
            lea     P2B.w, a1
            moveq   #$47, d0
.c          move.l  (a0)+, (a1)+
            dbra    d0, .c
            lea     P2B.w, a0
            move.w  #$80, d2
            bsr.s   mover_manos
            move.b  #61, P2B+$08.w      ; índices de sprite para las piezas de P2
            move.b  #62, P2B+$68.w
            move.b  #63, P2B+$c8.w
            move.b  #$ff, P2G+$12.w     ; no dispara al empezar aunque tenga el botón pulsado
            clr.b   bonus_cnt1.w
            clr.b   bonus_cnt2.w
            clr.w   lanzados.w
            move.b  #1, p2_bonus.w
            bsr     bonus_marcador
            jsr     $0034de
            bra.s   bonus_p2
.orig       jmp     $0034de

; a0 = primera de las tres piezas, d2 = desplazamiento en X
mover_manos:
            moveq   #2, d1
.l          add.w   d2, $0c(a0)
            tst.w   $4e(a0)
            beq.s   .s
            add.w   d2, $4e(a0)
.s          lea     $60(a0), a0
            dbra    d1, .l
            rts

bonus_bucle:
            jsr     $0034de
            tst.b   p2_bonus.w
            bne.s   .dos
            rts
.dos        bsr     bonus_marcador
            bra     bonus_p2

; un fotograma de las manos de P2 (contexto: sus piezas en $C000-$C11F y sus variables)
bonus_p2:
            move.b  P2G+$12.w, P2G+$13.w
            move.b  $c41007, d0
            tst.b   roles.w
            beq.s   .m
            move.b  $c41003, d0
.m          not.b   d0
            move.b  d0, P2G+$12.w
            bsr     guardar_comunes
            bsr     cambiar_bonus
            bsr     poner_comunes
            bsr     cambiar_globales
            move.b  #1, en_p2.w
            move.b  F026.w, f026_real.w
            move.b  F026.w, d0
            bclr    #1, d0
            tst.b   roles.w
            bne.s   .lado
            bset    #1, d0              ; sus puntos a la derecha (a la izquierda tras un relevo)
.lado       move.b  d0, F026.w
            lea     JUG.w, a6
            bsr.s   .uno
            lea     JUG+$60.w, a6
            bsr.s   .uno
            lea     JUG+$c0.w, a6
            bsr.s   .uno
            move.b  f026_real.w, F026.w
            clr.b   en_p2.w
            bsr     cambiar_globales
            bsr     guardar_comunes
            bsr     cambiar_bonus
            bsr     poner_comunes
            ; la manga del jugador de rojo, con la paleta de origen de la otra manga (al empezar
            ; el bonus su entrada aún conserva la paleta roja de la fase y no se rehacía)
            moveq   #0, d0
            moveq   #0, d1
            move.b  P2B+$c8.w, d0
            move.b  JUG+$c8.w, d1
            tst.b   roles.w
            beq.s   .col
            exg     d0, d1
.col        lsl.w   #4, d0
            lsl.w   #4, d1
            movea.w #$f810, a2
            adda.w  d0, a2
            movea.w #$f810, a3
            move.b  8(a3,d1.w), d1
            cmpi.b  #61, d1
            bcc.s   .ya
            move.b  d1, 8(a2)
.ya         moveq   #61, d7
            lea     cache0.w, a3
            st      en_recolor.w
            bsr     recolorear
            clr.b   en_recolor.w
            rts

.uno        tst.b   (a6)
            bpl.s   .n
            movea.l 2(a6), a0
            jsr     (a0)
.n          rts

; Durante una magia, el sprite de sombra que oscurece la pantalla (61, lista 3) solo oscurece lo
; que se dibuja antes que él. Los sprites 62/63 del segundo jugador van detrás y no se oscurecían:
; mientras dura la magia pasan a la lista 2 (se dibuja antes que la 3) y al acabar vuelven.
; Inmunidad tras reaparecer: el jugador parpadea (fuera de las listas de sprites 4 de cada 8
; fotogramas; su código lo vuelve a poner en cada fotograma)
parpadeo:
            tst.b   en_p2.w
            bne.s   .r
            move.b  inm_jug.w, d0
            lea     JUG.w, a0
            bsr.s   .uno
            move.b  inm_p2.w, d0
            lea     P2OBJ.w, a0
.uno        btst    #2, d0
            beq.s   .r
            moveq   #0, d1
            move.b  $08(a0), d1         ; cuerpo
            bsr.s   .quita
            move.b  $68(a0), d1         ; acompañante
.quita      lea     $ef00.w, a1
            st      (a1,d1.w)
            st      $40(a1,d1.w)
            lea     $ef80.w, a1
            st      (a1,d1.w)
            st      $40(a1,d1.w)
.r          rts

lista_magia:
            lea     $efc0+62.w, a0      ; lista 3
            lea     $ef80+62.w, a1      ; lista 2
            moveq   #1, d1
            tst.b   $d78e.w
            bne.s   .va
            tst.b   $efc0+61.w          ; o el sprite de sombra en pantalla
            bmi.s   .vuelve
.va         tst.b   (a0)
            bmi.s   .v1
            move.b  (a0), (a1)
            st      (a0)
.v1         addq.l  #1, a0
            addq.l  #1, a1
            dbra    d1, .va
            rts
.vuelve     tst.b   (a1)
            bmi.s   .v2
            move.b  (a1), (a0)
            st      (a1)
.v2         addq.l  #1, a0
            addq.l  #1, a1
            dbra    d1, .vuelve
            rts

; Colores del jugador de rojo, en la interrupción de VBLANK justo antes de copiar los sprites:
; así salen bien en todos los fotogramas, también cuando el juego no mueve los objetos (pausa de
; inicio de fase, entrada del bonus) mientras carga las paletas.
irq_colores:
            tst.b   en_recolor.w
            bne     .fin
            tst.b   p2_bonus.w
            beq.s   .normal
            cmpi.b  #5, $d781.w
            beq.s   .bonus
            clr.b   p2_bonus.w          ; ya fuera del bonus
            bsr     borrar_caches
.normal     lea     SPR62.w, a2         ; el de rojo: el segundo...
            tst.b   roles.w
            beq.s   .p2
            lea     SPR3.w, a2          ; ... o el principal tras un relevo
            bra.s   .rec
.p2         tst.b   p2_activo.w
            beq     .fin
.rec        bsr     parpadeo
            bsr     lista_magia
            bsr     origen_dos
            bsr     recolorear_dos
            tst.b   $d78e.w             ; copias de la magia: durante ella y 4 s después
            beq.s   .ct
            move.b  #240, copias_t.w
.ct         tst.b   copias_t.w
            beq     .fin
            subq.b  #1, copias_t.w
            bsr     recolorear_copias
            bra.s   .fin
.bonus      tst.b   en_p2.w             ; a mitad de un intercambio: otro fotograma
            bne.s   .fin
            tst.b   en_recolor.w
            bne.s   .fin
            cmpi.b  #5, $d781.w
            bne.s   .fin
            moveq   #0, d0
            moveq   #0, d1
            move.b  P2B+$c8.w, d0       ; manga del de rojo y manga del otro
            move.b  JUG+$c8.w, d1
            tst.b   roles.w
            beq.s   .col
            exg     d0, d1
.col        lsl.w   #4, d0
            lsl.w   #4, d1
            movea.w #$f810, a2
            adda.w  d0, a2
            movea.w #$f810, a3
            move.b  8(a3,d1.w), d1
            cmpi.b  #61, d1
            bcc.s   .fin
            move.b  d1, 8(a2)
            moveq   #61, d7
            lea     cache0.w, a3
            bsr     recolorear
.fin        tst.b   $f01e.w             ; lo que sustituye el gancho
            bne.s   .salto
            rts
.salto      addq.l  #4, sp
            jmp     $00298a

guardar_comunes:
            move.b  $c109.w, bonus_c109.w
            move.b  $c110.w, bonus_c110.w
            move.b  $c111.w, bonus_c111.w
            rts
poner_comunes:
            move.b  bonus_c109.w, $c109.w
            move.b  bonus_c110.w, $c110.w
            move.b  bonus_c111.w, $c111.w
            rts

cambiar_bonus:
            lea     JUG.w, a0
            lea     P2B.w, a1
            moveq   #$47, d0            ; $120 bytes
.l          move.l  (a0), d1
            move.l  (a1), (a0)+
            move.l  d1, (a1)+
            dbra    d0, .l
            rts

; a5 = shuriken nuevo
bonus_lanza:
            movea.l a5, a0
            bsr     hueco
            cmpi.w  #64, d0
            bcc.s   .s
            lea     propietario.w, a0
            move.b  en_p2.w, (a0,d0.w)
            addq.b  #1, (a0,d0.w)
            moveq   #0, d1
            move.b  (a0,d0.w), d1
            lea     lanzados-1.w, a0
            addq.b  #1, (a0,d1.w)       ; uno más en vuelo de este jugador
.s          moveq   #-$60, d0
            jmp     $002e1c

; ¿puede lanzar otro? a5 = primer hueco, d2 = huecos - 1. Z=0 si no.
bonus_limite:
            lea     $c120.w, a5
            tst.b   p2_bonus.w
            bne.s   .dos
            moveq   #4, d2              ; un jugador: como el original (5 en total)
            cmpi.b  #5, $c110.w
            beq.s   .no
.si         ori     #4, ccr
            rts
.dos        moveq   #6, d2              ; dos: 7 huecos ($C120-$C360; del $C3C0 en adelante son
            moveq   #0, d0              ; los ninjas y los abanicos de PERFECT), 4 por jugador
            move.b  en_p2.w, d0
            lea     lanzados.w, a0
            cmpi.b  #4, (a0,d0.w)
            bcs.s   .si
.no         andi    #$fb, ccr
            rts

; cuántos huecos de shurikens miran los ninjas (d2 = huecos - 1, N=1 si ninguno)
bonus_cuenta:
            tst.b   p2_bonus.w
            bne.s   .dos
            moveq   #0, d2
            move.b  $c110.w, d2
            rts
.dos        moveq   #6, d2              ; los 7: con dos jugadores no tienen por qué estar seguidos
            rts

; a6 = shuriken que termina
bonus_fin:
            subq.b  #1, $c110.w
            tst.b   p2_bonus.w
            beq.s   .f
            movea.l a6, a0
            bsr     hueco
            cmpi.w  #64, d0
            bcc.s   .f
            lea     propietario.w, a0
            moveq   #0, d1
            move.b  (a0,d0.w), d1
            beq.s   .f
            lea     lanzados-1.w, a0
            tst.b   (a0,d1.w)
            beq.s   .f
            subq.b  #1, (a0,d1.w)
.f          clr.w   (a6)
            rts

; a6 = ninja, a5 = shuriken que le dio
bonus_golpe:
            movem.l d0-d2/a0, -(sp)
            movea.l a5, a0
            bsr     hueco
            moveq   #1, d1
            cmpi.w  #64, d0
            bcc.s   .v
            lea     propietario.w, a0
            move.b  (a0,d0.w), d1
            bne.s   .v
            moveq   #1, d1
.v          lea     bonus_cnt1-1.w, a0  ; un ninja más para el que lanzó el shuriken
            move.b  (a0,d1.w), d0
            moveq   #1, d2
            andi    #$ef, ccr           ; X=0 para la suma BCD
            abcd    d2, d0
            bcs.s   .tope
            move.b  d0, (a0,d1.w)
.tope       movea.l a6, a0
            bsr     hueco
            cmpi.w  #64, d0
            bcc.s   .f
            lea     golpeado.w, a0
            move.b  d1, (a0,d0.w)
.f          movem.l (sp)+, d0-d2/a0
            move.l  (sp), -(sp)         ; (instrucciones originales: guarda a6 en la pila)
            move.l  a6, 4(sp)
            movea.l a5, a6
            move    #0, ccr
            rts

; bonus superado: la vida extra para el que más ninjas derribó (para los dos si empatan)
bonus_premio:
            tst.b   p2_bonus.w
            bne.s   .dos
            addq.b  #1, GLOB+$10.w      ; un jugador: como el original
            jmp     $0032e0
.dos        move.b  bonus_cnt1.w, d0
            move.b  bonus_cnt2.w, d1
            cmp.b   d1, d0
            bcs.s   .p2                 ; el segundo derribó más
            addq.b  #1, GLOB+$10.w
            cmp.b   d1, d0
            bhi.s   .fin                ; el principal derribó más
.p2         addq.b  #1, P2G+$10.w
.fin        jmp     $0032e0

; contador de ninjas de cada jugador, debajo de sus vidas: "1P nn" a la izquierda, "2P nn" a la derecha
bonus_marcador:
            move.b  bonus_cnt1.w, d1    ; d1 = el de P1, d2 = el de P2
            move.b  bonus_cnt2.w, d2
            tst.b   roles.w
            beq.s   .ok
            exg     d1, d2              ; tras un relevo el principal es P2
.ok         movea.l #$4101b4, a0        ; fila 3, columna 2
            moveq   #'1', d0
            bsr.s   .uno
            movea.l #$4101e8, a0        ; fila 3, columna 28
            moveq   #'2', d0
            move.b  d2, d1
.uno        ori.w   #$9300, d0          ; mismo color que el rótulo 1P del marcador
            move.w  d0, (a0)+
            move.w  #$9300+'P', (a0)+
            move.w  #$0020, (a0)+
            move.b  d1, d0              ; decenas (en blanco, como las cifras de la puntuación)
            lsr.b   #4, d0
            andi.w  #$f, d0
            ori.w   #$0030, d0
            move.w  d0, (a0)+
            move.b  d1, d0              ; unidades
            andi.w  #$f, d0
            ori.w   #$0030, d0
            move.w  d0, (a0)+
            rts

; en el bonus: la manga amarilla pasa a roja; piel, metal y lo demás igual
color_bonus:
            move.w  d0, d1              ; R
            andi.w  #$f, d1
            add.w   d1, d1
            btst    #12, d0
            beq.s   .r1
            addq.w  #1, d1
.r1         move.w  d0, d2              ; G
            lsr.w   #3, d2
            andi.w  #$1e, d2
            btst    #13, d0
            beq.s   .g1
            addq.w  #1, d2
.g1         move.w  d0, d3              ; B
            lsr.w   #7, d3
            andi.w  #$1e, d3
            btst    #14, d0
            beq.s   .b1
            addq.w  #1, d3
.b1         cmpi.w  #4, d3              ; amarillo: poco azul, mucho rojo
            bgt.s   .r
            cmpi.w  #12, d1
            blt.s   .r
            lsr.w   #2, d2              ; verde a la cuarta parte
            move.w  d0, d5
            andi.w  #$8000, d5
            move.w  d5, d0
            lsr.w   #1, d1
            bcc.s   .c1
            bset    #12, d0
.c1         or.w    d1, d0
            lsr.w   #1, d2
            bcc.s   .c2
            bset    #13, d0
.c2         lsl.w   #4, d2
            or.w    d2, d0
            lsr.w   #1, d3
            bcc.s   .c3
            bset    #14, d0
.c3         lsl.w   #8, d3
            or.w    d3, d0
.r          rts

; Z=0 si P2 está fuera de combate (animación de muerte o secuencia especial), Z=1 si puede jugar
p2_caido:
            tst.b   p2_golpe.w
            bne.s   .si
            cmpi.b  #$10, P2OBJ+$5d.w   ; estado $10: muriendo
            bne.s   .no
.si         andi    #$fb, ccr
            rts
.no         ori     #$04, ccr
            rts
