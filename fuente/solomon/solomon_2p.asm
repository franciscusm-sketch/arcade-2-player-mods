; Solomon's Key (set solomon, US) a 2 jugadores simultaneos
; @patch dir | instrucciones originales      -> parche en su sitio (el montador comprueba el original)
; @fix nombre                                -> rutina nueva en huecos de la ROM
;
; Contexto: las rutinas del jugador trabajan con punteros (PDANA, PSTAR...) en vez de direcciones fijas. CW = jugador cargado.
; El bucle principal tiene su jugador (WHO); la NMI pasa a los dos y al salir deja los punteros como estaban.
; Lo que solo toca el bucle principal (puntos, vidas, hechizos) se intercambia con XSW al cambiar WHO.

; ---- RAM nueva (CA80-CF7F: nadie la toca en las 52 salas)
TWOP  equ $cb00        ; 1 = partida a dos
WHO   equ $cb01        ; jugador cargado en el bucle principal
RUN   equ $cb02        ; 1 = sala en marcha
HUDF  equ $cb03        ; hay que repintar el marcador
PST   equ $cb04        ; estado de P1 y P2: 0 fuera, 1 vivo, 2 muriendo, 4 tocado
PST1  equ $cb05
INV   equ $cb06        ; inmunidad de P1 y P2 (fotogramas)
INV1  equ $cb07
DT    equ $cb08        ; tiempo de la muerte de P1 y P2
DT1   equ $cb09
SLOT  equ $cb0a        ; hueco de la cola de la tarea en curso
CUROWN equ $cb0c       ; a quien persigue el enemigo en curso
SIGNC equ $cb0d
QPAL  equ $cb0e        ; paleta de sprites que tiene ahora los colores de P2 (0 = ninguna)
NPAL  equ $cb0f
FRC   equ $cb10        ; fotogramas (NMI)
FRL   equ $cb11
PALB  equ $cb16
FRZ   equ $cb19
FRZD  equ $cb1a        ; estado de Dana 2 y de su fuego antes de la pausa
FRZF  equ $cb1b
STK   equ $cb17        ; fotogramas metido en la piedra, P1 y P2
AMT   equ $cb12        ; premio de fin de sala (3 bytes)
CHOS  equ $cb15
PDANA equ $cb20        ; punteros del jugador cargado (14 bytes, copia de CTXT)
PSTAR equ $cb22
PFIRE equ $cb24
PFV   equ $cb26
PTMR  equ $cb28
PPKQ  equ $cb2a
CW    equ $cb2c
QTMR  equ $cb30
QPK   equ $cb32        ; 6 bytes
QFV   equ $cb40        ; 16 bytes
XSW   equ $cb50        ; 17 bytes: puntos, vidas, hechizos del que no esta cargado
OWN   equ $cb64        ; 18 bytes: objetivo de cada enemigo
QBUF  equ $cb78        ; 12 bytes: sprites de P2
QS    equ $cba0        ; objetos de P2: estrella, bola de fuego y Dana (48 bytes cada uno)
QF    equ $cbd0
QD    equ $cc00
TPL   equ $cc30        ; plantilla de Dana recien colocado

LIVES equ $c237
TILE2P equ $39cb

; =============================================================== parches: NMI
@patch 28e9 | ld a,04 / ld (c044),a
  call INIT
@patch 00c4 | call 01d5
  call NMI0
@patch 0133 | call 05b3
  call NMI1
@patch 0117 | call 1288
  call PASS2
@patch 027c | ld a,(c4ce)
  call GF0
@patch 02b4 | ld a,(c4dc)
  call GF14
@patch 02d4 | ld a,(c4e3)
  call GF21
@patch 02f8 | ld (c4ce),a
  call SF0
@patch 030b | ld a,(c82e)
  call GDHIT
@patch 0316 | ld hl,c46e
  ld hl,(PSTAR)
@patch 031e | ld a,(c84b)
  call GD29
@patch 0328 | ld a,(c84c)
  call GD30
@patch 0330 | ld a,(c83c)
  call GD14
@patch 0336 | ld a,(c843)
  call GD21
; mas rapido (vale tambien a un jugador, con el mismo resultado)
@patch 0353 | and 03 / jp nz,03e2
  jp QHIT
@patch 06a7 | inc hl / ld a,(hl) / inc hl
  jp PHYS
@patch 06eb | ld a,(hl) / inc hl / ld e,(hl)
  jp PHYSX
@patch 2f16 | call 05b5
  call SPRB
@patch 05b3 | ld c,00 / ld ix,c46e
  jp SPRB
@patch 03b3 | ld hl,c82f
  call HD1
@patch 03b9 | call 05b3
  call DEATHH
@patch 03c1 | ld hl,c82e
  ld hl,(PDANA)
@patch 03fb | ld ix,c82e
  ld ix,(PDANA)
@patch 0426 | ld (c46e),a
  call SS0
@patch 042f | ld ix,c82e
  ld ix,(PDANA)
@patch 0442 | ld hl,c299
  ld hl,(PFV)
@patch 0460 | ld (c46e),a
  call SS0
@patch 048f | ld (c463),a
  call STM
@patch 0493 | ld hl,c04e
  call TAG
@patch 04ac | ld ix,c82e
  ld ix,(PDANA)
@patch 04b6 | ld hl,c82f
  call HD1
@patch 04b9 | ld a,(c83a)
  call GD12
@patch 0ce6 | ld ix,c4ce
  ld ix,(PFIRE)
@patch 0cea | ld iy,c299
  ld iy,(PFV)
@patch 1288 | ld ix,c82e
  ld ix,(PDANA)
@patch 12bf | ld hl,c05b
  ld hl,(PPKQ)
@patch 1332 | ld hl,c82e
  ld hl,(PDANA)

; --------------------------------------------------------------- bucle principal
@patch 3af3 | ld a,(c04f)
  call DISP
@patch 3b02 | ld b,a / ld de,3af3
  call DSP1
@patch 12d6 | ld hl,c05b
  ld hl,(PPKQ)
@patch 457b | ld iy,c82e
  ld iy,(PDANA)
@patch 48d1 | ld iy,c82e
  ld iy,(PDANA)
@patch 48fd | ld ix,c46e
  ld ix,(PSTAR)
@patch 49bf | ld ix,c4ce
  ld ix,(PFIRE)
@patch 49fa | ld e,c / ld d,00
  call OTHERD
@patch 4ae2 | call 2457
  call WAITT
@patch 4b84 | ld a,(c463)
  call GTM
@patch 4b8d | ld ix,c46e
  ld ix,(PSTAR)
@patch 4bc6 | ld a,(c463)
  call GTM
@patch 4bcf | ld ix,c82e
  ld ix,(PDANA)
@patch 4c05 | ld a,(c46e)
  call GS0
@patch 4c0a | ld (c46e),a
  call SS0
@patch 4c30 | ld a,(c463)
  call GTM
@patch 4c3b | ld (c46e),a
  call SS0
@patch 4c9a | ld a,(c045)
  call GC45
@patch 4d0f | ld a,(c045)
  call GC45
@patch 4cd7 | ld a,(c82e)
  call GD0
@patch 5c8e | ld iy,c4ce
  ld iy,(PFIRE)
@patch 5c92 | ld hl,c29a
  call HFV1
@patch 63a4 | ld a,(c82e)
  call GD0
@patch 63bc | ld (c299),a
  call SFV0
@patch 63c5 | ld ix,c4ce
  ld ix,(PFIRE)
@patch 63cf | ld hl,c29e
  call HFV5
@patch 63d4 | ld a,(c84c)
  call GD30
@patch 63d8 | ld a,(c83c)
  call GD14
@patch 63e0 | ld a,(c843)
  call GD21
@patch 63ef | ld ix,c4ce
  ld ix,(PFIRE)
@patch 640e | ld a,(c463)
  call GTM
@patch 641a | ld ix,c46e
  ld ix,(PSTAR)
@patch 6422 | ld (c4eb),a
  call SF29
; muerte del ultimo
@patch 6677 | ld a,(c46e)
  call GS0
@patch 6689 | ld hl,c82e
  ld hl,(PDANA)
@patch 668c | ld ix,c46e
  ld ix,(PSTAR)
@patch 66b5 | ld a,(c82f)
  call GD1
@patch 66d6 | ld hl,c48b
  call HS29
@patch 66ea | ld hl,c46e
  ld hl,(PSTAR)
@patch 66f4 | ld hl,c48b
  call HS29
@patch 66fe | ld (c46e),a
  call SS0
@patch 6702 | ld ix,c46e
  ld ix,(PSTAR)
@patch 6663 | ld hl,c237 / dec (hl)
  call LIFEA
@patch 6726 | ld hl,c237 / dec (hl)
  call LIFEA
; objetivo de los enemigos
@patch 4e55 | ld a,(ix+14)
  call TGTSEL
@patch 4ef8 | call 4f0f
  call AIONE
@patch 5dea | ld a,(c843)
  call GTX
@patch 5dfb | ld a,(c83c)
  call GTY
@patch 5910 | ld (c835),a
  call SPREV
@patch 6e4f | ld (c835),a
  call SPREV
@patch 72ee | ld (c835),a
  call SPREV
@patch 7231 | ld (c835),a
  call SPREV
@patch 4f8f | call 4fc5
  call ITEMIN
@patch 4fc2 | jp 80a5
  jp ITEMOUT
@patch 73cd | ld c,32 / rst 28
  call FAIRIN
@patch 7406 | jp 13fc
  jp FAIROUT
; marcador
@patch 31e9 | ld b,a / ld a,06
  call HLIV
@patch 349f | ld hl,df8e
  call HSCR
@patch 31ce | ld hl,31e1
  call HFAI
; sala: montar, empezar, salir, tiempo agotado
@patch 31b1 | ld (ix+04),01
  call P2SHOW
@patch 3737 | ld (ix+00),a0 / ld (ix+04),00
  call SHOW3
@patch 2e2a | ld (c82e),a
  call START2
@patch 41b7 | ld hl,c4ce
  call FREEZE
@patch 424d | ld hl,c4ce
  call THAW
@patch 40e1 | ld hl,c044
  call EXITR
@patch 40a8 | ld (c82e),a
  call GONE
@patch 3eff | ld hl,c82e
  call TOUT
@patch 64d7 | ld hl,c84b
  call SCARED
@patch 75cc | ld hl,c46e
  call CLRQ
@patch 3f9f | call 4c89
  call BON2
@patch 3dc6 | call 673f
  call ENDING
@patch 3db5 | ld a,(c463)
  call GTM
@patch 3cb9 | call 4c89
  call BON2
; partida
@patch 7c3a | ld (c045),a
  call START
@patch 2c34 | call 2d8a
  call INIT2
@patch 6445 | ld a,01 / and c
  call NOALT
@patch 674a | ld c,1d / rst 28
  call GOVER
@patch 6a44 | ld hl,c09b
  call SIGN7
@patch 692e | call 4398
  call SNAME
@patch 69eb | ld a,(c052)
  call CONTA
@patch 69fa | ld hl,c233
  call CONTB
@patch 6ae0 | ld a,(c243)
  call GEND

; =============================================================== rutinas
@fix CTXT
  dw $c82e,$c46e,$c4ce,$c299,$c463,$c05b
  db 0
CTX2:
  dw QD,QS,QF,QFV,QTMR,QPK
  db 1

@fix INIT
  ld a,4
  ld ($c044),a
LDP0:
  ld hl,CTXT
  jr LDPX
LDP1:
  ld hl,CTX2
LDPX:
  ld de,PDANA
  ld bc,13
  ldir
  ret
LDPW:
  ld a,(WHO)
  or a
  jr z,LDP0
  jr LDP1

; ---- lecturas: A = campo del objeto; no tocan nada mas
@fix GD0
  push hl
  ld hl,(PDANA)
  ld a,(hl)
  pop hl
  ret
@fix GDX
GD1:
  push de
  ld de,1
  jr GDE
GD12:
  push de
  ld de,12
  jr GDE
GD14:
  push de
  ld de,14
  jr GDE
GD21:
  push de
  ld de,21
  jr GDE
GD29:
  push de
  ld de,29
  jr GDE
GD30:
  push de
  ld de,30
GDE:
  push hl
  ld hl,(PDANA)
GDE2:
  add hl,de
  ld a,(hl)
  pop hl
  pop de
  ret
GF14:
  push de
  ld de,14
  jr GFE
GF21:
  push de
  ld de,21
GFE:
  push hl
  ld hl,(PFIRE)
  jr GDE2
@fix GF0
  push hl
  ld hl,(PFIRE)
  ld a,(hl)
  pop hl
  ret
@fix GS0
  push hl
  ld hl,(PSTAR)
  ld a,(hl)
  pop hl
  ret
@fix GTM
  push hl
  ld hl,(PTMR)
  ld a,(hl)
  pop hl
  ret
@fix SF0
  push hl
  ld hl,(PFIRE)
  ld (hl),a
  pop hl
  ret
@fix SF29
  push hl
  push de
  ld hl,(PFIRE)
  ld de,29
  add hl,de
  ld (hl),a
  pop de
  pop hl
  ret
@fix SS0
  push hl
  ld hl,(PSTAR)
  ld (hl),a
  pop hl
  ret
@fix STM
  push hl
  ld hl,(PTMR)
  ld (hl),a
  pop hl
  ret
@fix SFV0
  push hl
  ld hl,(PFV)
  ld (hl),a
  pop hl
  ret
@fix HD1
  ld hl,(PDANA)
  inc hl
  ret
@fix HFV1
  ld hl,(PFV)
  inc hl
  ret
@fix HFV5
  push de
  ld de,5
  ld hl,(PFV)
  add hl,de
  pop de
  ret
@fix HS29
  push de
  ld de,29
  ld hl,(PSTAR)
  add hl,de
  pop de
  ret
; el choque con enemigos no cuenta mientras dura la inmunidad
@fix GDHIT
  push hl
  ld a,(CW)
  ld hl,INV
  or a
  jr z,.a
  inc hl
.a:
  ld a,(hl)
  or a
  jr nz,.i
  ld hl,(PDANA)
  ld a,(hl)
  pop hl
  ret
.i:
  xor a
  pop hl
  ret
@fix GC45
  push hl
  ld hl,CW
  ld a,($c045)
  or (hl)
  pop hl
  ret
@fix SPREV
  ld ($c835),a
  ld (QD+7),a
  ret

; ---- cola de tareas: las de P2 llevan el bit 7
@fix TAG
  ld hl,(TWOP)
  dec l
  jr nz,.n
  ld l,a
  ld a,(CW)
  or a
  ld a,l
  jr z,.k
  cp 1
  jr z,.t
  cp 5
  jr z,.t
  cp $0d
  jr z,.t
  cp $0e
  jr z,.t
  cp $10
  jr z,.t
  cp $13
  jr z,.t
  cp $22
  jr nz,.k
.t:
  or $80
.k:
  ld d,a                 ; busca hueco como 0496, pero sin usar nunca el de la tarea que esta corriendo:
.l:                      ; al cerrarse queda libre un momento y POST lo marcaria como de P2
  ld hl,$c04e
  ld a,$3f
  and (hl)
  inc (hl)
  ld hl,SLOT
  cp (hl)
  jr z,.l
  ld l,a
  ld h,$c0
  ld a,(hl)
  or a
  jr nz,.l
  ld (hl),d
  ex de,hl               ; mismas salidas que el original: A = tarea, DE = hueco, HL = C04E
  ld a,h
  ld hl,$c04e
  inc sp
  inc sp
  ret
.n:
  ld hl,$c04e
  ret

@fix DSP1
  ld b,a
  ld a,l
  ld (SLOT),a
  ld de,$3af3
  bit 7,b
  ret z
  res 7,b
  ld a,b
  cp $0d                 ; vigilar el fuego de P2: nada que hacer si no hay
  jr nz,.g
  ld a,(QF)
  rlca
  jr c,.g
  ld b,0
  ret
.g:
  push hl
  push bc
  ld a,1
  call SETW
  pop bc
  pop hl
  ld de,POST
  ret
POST:
  xor a
  call SETW
  ld a,(SLOT)
  ld l,a
  ld h,$c0
  ld a,(hl)
  or a
  jr z,.f
  cp $16
  jr z,.f
  cp $17
  jr z,.f
  set 7,(hl)
.f:
  jp $3af3

; ---- SETW: A = jugador que carga el bucle principal. Estropea AF BC DE HL
@fix SETW
  ld hl,WHO
  cp (hl)
  ret z
  push af
  ld de,XSW
  ld hl,LIVES
  ld b,8
  call SWAPB
  ld hl,$c258
  ld b,6
  call SWAPB
  ld hl,$c1aa
  ld b,3
  call SWAPB
  pop af
  ld (WHO),a
  jp LDPW
SWAPB:
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc hl
  inc de
  djnz SWAPB
  ret

; ---- cada vuelta del bucle principal
@fix DISP
  ld a,(TWOP)
  or a
  jr nz,.two
  ld a,(RUN)             ; a uno: P2 puede entrar con START2
  or a
  jr z,.r
  ld a,($c052)
  and 2
  jr z,.r
  ld a,($c04c)
  or a
  jr z,.r
  ld a,($c045)
  and 6
  cp 2
  jr nz,.r
  ld a,($c82e)
  cp $c0
  jr c,.r
  call P2NEW
.r:
  ld a,($c04f)
  ret
.two:
  ld a,(HUDF)
  or a
  call nz,HUD
  ld a,(FRZ)             ; todo quieto mientras la llave vuela a la puerta
  or a
  jr nz,.r
  ld a,(RUN)
  or a
  jr z,.r
  ld a,(FRC)
  ld hl,FRL
  cp (hl)
  jr z,.r
  ld (hl),a
  ld a,(PST)
  cp 4
  ld a,0
  call z,HITP
  ld a,(PST1)
  cp 4
  ld a,1
  call z,HITP
  ld a,(RUN)
  or a
  jr z,.r
  xor a
  call DYING
  ld a,1
  call DYING
  xor a
  call STUCK
  ld a,1
  call STUCK
  ld a,($c04c)
  or a
  jr z,.r
  ld a,(PST)
  or a
  jr nz,.j1
  ld a,($c052)
  rrca
  ld a,0
  call c,JOIN
.j1:
  ld a,(PST1)
  or a
  jr nz,.r
  ld a,($c052)
  and 2
  ld a,1
  call nz,JOIN
  jr .r

; HL = PST del jugador A
@fix PSTA
  ld hl,PST
  or a
  ret z
  inc hl
  ret

; ---- a P2 le ha tocado entrar en una partida de uno
@fix P2NEW
  ld hl,QTMR
  ld de,QTMR+1
  ld bc,$ff
  ld (hl),0
  ldir                   ; CB30-CC2F
  ld hl,INV
  ld b,6
.c:
  ld (hl),0
  inc hl
  djnz .c
  ld a,1
  ld (PST),a
  xor a
  ld (PST1),a
  ld hl,$c045
  ld a,6
  or (hl)
  ld (hl),a
  ld a,1
  ld (TWOP),a
JOIN:
  push af
  ld hl,$c04c
  dec (hl)
  call SETW
  call FRESH
  ld hl,TILE2P
  ld de,$dc55
  call $6771
  call $4d05
  ld a,$8d
  call $6735
  jr z,.h
  ld a,(CW)
  or a
  ld a,$0d
  call nz,$0493
.h:
  xor a
  call SETW
  pop af
  jp RESP

; variables de partida nuevas para el jugador cargado
@fix FRESH
  ld a,($c04d)
FRESH2:
  ld (LIVES),a
  xor a
  ld b,5
  ld hl,$c238
  call FILL
  ld hl,$c1aa
  ld b,3
  call FILL
  ld hl,$3427
  ld de,$c258
  ld bc,6
  ldir
FRESH3:
  ld a,1
  ld (HUDF),a
  jp $342d
FILL:
  ld (hl),a
  inc hl
  djnz FILL
  ret

; ---- reaparece el jugador A junto al otro
@fix RESP
  push af
  call SETW
  ld hl,TPL+1
  ld de,(PDANA)
  push de
  inc de
  ld bc,47
  ldir
  ld a,(WHO)
  xor 1
  call PSTA
  ld a,(hl)
  dec a
  jr nz,.nm              ; sin companero: en la puerta de entrada
  ld a,(WHO)
  or a
  ld hl,$c82e
  jr nz,.a
  ld hl,QD
.a:
  pop de
  push de
  ld bc,13
  add hl,bc
  ex de,hl
  add hl,bc
  ex de,hl
  ldi
  ldi
  ld bc,5
  add hl,bc
  ex de,hl
  add hl,bc
  ex de,hl
  ldi
  ldi
.nm:
  xor a
  ld hl,(PSTAR)
  ld (hl),a
  ld hl,(PFV)
  ld (hl),a
  call STM
  ld a,(WHO)
  call PSTA
  ld (hl),1
  inc hl
  inc hl
  ld (hl),180
  pop hl
  ld (hl),$e0
  ld a,1
  ld (HUDF),a
  xor a
  call SETW
  pop af
  ret

; ---- han dado al jugador A
@fix HITP
  push af
  xor 1
  call PSTA
  ld a,(hl)
  dec a
  jr z,.one
  pop af                 ; no queda nadie en pie: muerte como en el original
  call SETW
  xor a
  ld (RUN),a
  ld hl,QD
  res 6,(hl)
  ld hl,QF
  res 6,(hl)
  ld hl,$c4ce
  res 6,(hl)
  ld a,(WHO)
  call PURGE
  ld d,0                 ; el bucle original solo carga E
  call $03bc
  xor a
  jp SETW
.one:
  pop af
  push af
  call SETW
  ld a,(WHO)
  call PURGE
  ld hl,(PDANA)
  push hl
  pop iy
  ld ix,(PSTAR)
  ld (ix+0),0
  ld a,(iy+14)
  ld (ix+14),a
  ld a,(iy+21)
  ld (ix+21),a
  xor a
  ld (ix+26),a
  ld (iy+0),a
  ld (ix+11),a
  ld (ix+12),a
  ld (ix+18),a
  ld (ix+19),a
  ld (ix+13),a
  ld (ix+20),a
  ld a,(iy+30)
  and 1
  or 2
  ld c,a
  ld b,8
  ld e,0
  ld a,$e2
  call $4af6
  ld hl,(PFV)
  ld (hl),0
  ld c,$0c
  rst $28
  pop af
  push af
  call PSTA
  ld (hl),2
  ld de,4
  add hl,de
  ld (hl),110
  xor a
  call SETW
  pop af
  ret

; ---- quita de la cola las tareas de estrella, fuego y objetos del jugador A
@fix PURGE
  or a
  jr z,.z
  ld a,$80
.z:
  ld c,a
  ld hl,$c000
  ld b,64
.l:
  ld a,(hl)
  xor c
  jr z,.n
  cp 5
  jr c,.k
  cp $0e
  jr z,.k
  cp $0f
  jr z,.k
  cp $10
  jr nz,.n
.k:
  ld (hl),0
.n:
  inc hl
  djnz .l
  ret

; ---- cuenta de la muerte del jugador A
@fix DYING
  ld c,a
  call PSTA
  ld a,(hl)
  cp 2
  ret nz
  ld de,4
  add hl,de
  dec (hl)
  jr z,.end
  ld a,(hl)
  cp 60
  ret nz
  ld a,c
  or a
  ld hl,$c46e+29
  jr z,.a
  ld hl,QS+29
.a:
  inc (hl)
  inc hl
  res 1,(hl)
  ld c,$0b
  rst $28
  ret
.end:
  ld a,c
  push af
  call SETW
  ld hl,(PSTAR)
  ld (hl),0
  call LIFE1
  xor a
  call SETW
  pop af
  ld c,a
  call PSTA
  ld a,(hl)
  or a
  ld a,c
  jp nz,RESP
  ret

; ---- red de seguridad: el jugador A lleva medio segundo metido en la piedra -> se reune con el otro sin perder vida
@fix STUCK
  ld c,a
  call PSTA
  ld a,(hl)
  dec a
  ret nz
  ld de,STK-PST
  add hl,de
  ex de,hl               ; DE = contador
  ld a,c
  or a
  ld hl,$c82e
  jr z,.a
  ld hl,QD
.a:
  ld a,(hl)
  cp $e0
  jr c,.ok
  push de
  ld de,14
  add hl,de
  ld a,(hl)
  cp $d9
  jr c,.in
  cp $f8
  jr c,.bad
.in:
  ld de,12
  add hl,de
  ld a,(hl)
  and 15
  cp 15
  jr z,.bad
  pop de
.ok:
  xor a
  ld (de),a
  ret
.bad:
  pop hl
  inc (hl)
  ld a,(hl)
  cp 30
  ret c
  ld (hl),0
  ld a,c
  jp RESP

; ---- una vida menos para el jugador cargado
@fix LIFE1
  ld a,(WHO)
  call PSTA
  ld a,(hl)
  or a
  ret z
  ld a,1
  ld (HUDF),a
  ex de,hl
  ld hl,LIVES
  dec (hl)
  ld a,1
  jr nz,.a
  xor a
.a:
  ld (de),a
  ret
; tras morir los dos (o acabarse el tiempo). Z = se acabo la partida
@fix LIFEA
  ld a,(TWOP)
  or a
  jr nz,.t
  ld hl,LIVES
  dec (hl)
  ret
.t:
  ld a,(WHO)
  push af
  xor a
  call SETW
  call LIFE1
  ld a,1
  call SETW
  call LIFE1
  pop af
  call SETW
  ld hl,(PST)
  ld a,h
  or l
  ret

; ---- NMI: principio
@fix NMI0
  ld a,(TWOP)
  or a
  jr z,.x
  ld hl,FRC
  inc (hl)
  ld hl,QBUF
  ld de,$e000
  ld bc,12
  ldir
  call PALSW
  call LDP0              ; siempre: el bucle principal puede estar a mitad de SETW
.x:
  jp $01d5

; ---- NMI: pasada de P2, justo despues de la de P1 y antes de mover los objetos
@fix PASS2
  call $1288
  ld a,(TWOP)
  or a
  ret z
  call LDP1
  ld a,($c051)
  ld ($c053),a
  ld hl,QS
  bit 5,a
  jr z,.f
  ld a,$c1
  and (hl)
  call z,$03fb
  jr .c
.f:
  and $10
  jr z,.r
  ld a,$c1
  and (hl)
  call z,$042f
  jr .c
.r:
  res 0,(hl)
.c:
  call $027c
  call $04ac
  call $0ce6
  call $1288
  jp LDP0

; ---- NMI: final. Objetos y sprites de P2
@fix NMI1
  call $05b3
  ld a,(TWOP)
  or a
  ret z
  ld hl,QS
  call OBJ1
  ld hl,QF
  call OBJ1
  ld hl,QD
  call OBJ1
  ld hl,QTMR
  inc (hl)
  ld hl,QFV+1
  inc (hl)
  ld hl,INV
  call DECI
  inc hl
  call DECI
  call SPR
  ld hl,$c050
  ld a,(WHO)
  or a
  jr z,.w
  inc hl
.w:
  ld a,(hl)
  ld ($c053),a
  ld a,(WHO)             ; PASS2 ha dejado los de P1
  or a
  ret z
  jp LDP1
OBJ1:
  ld a,(hl)
  rlca
  ret nc
  push hl
  pop ix
  jp $0602
DECI:
  ld a,(hl)
  or a
  ret z
  dec (hl)
  ret

; ---- 5B3 desenrollada: 24 objetos -> sprites
@fix SPRB
  ld a,($c045)
  and $20
  ld c,1
  jr z,.g
  ld c,$ff
.g:
  ld a,($c46e)
  add a,a
  jr nc,.z0
  add a,a
  jr nc,.e0
  ld hl,($c495)
  ld ($c8ee),hl
  ld a,($c47c)
  add a,c
  ld l,a
  ld a,($c483)
  ld h,a
  ld ($c8f0),hl
  jr .e0
.z0:
  ld hl,0
  ld ($c8ee),hl
  ld ($c8f0),hl
.e0:
  ld a,($c49e)
  add a,a
  jr nc,.z1
  add a,a
  jr nc,.e1
  ld hl,($c4c5)
  ld ($c8f2),hl
  ld a,($c4ac)
  add a,c
  ld l,a
  ld a,($c4b3)
  ld h,a
  ld ($c8f4),hl
  jr .e1
.z1:
  ld hl,0
  ld ($c8f2),hl
  ld ($c8f4),hl
.e1:
  ld a,($c4ce)
  add a,a
  jr nc,.z2
  add a,a
  jr nc,.e2
  ld hl,($c4f5)
  ld ($c8f6),hl
  ld a,($c4dc)
  add a,c
  ld l,a
  ld a,($c4e3)
  ld h,a
  ld ($c8f8),hl
  jr .e2
.z2:
  ld hl,0
  ld ($c8f6),hl
  ld ($c8f8),hl
.e2:
  ld a,($c4fe)
  add a,a
  jr nc,.z3
  add a,a
  jr nc,.e3
  ld hl,($c525)
  ld ($c8fa),hl
  ld a,($c50c)
  add a,c
  ld l,a
  ld a,($c513)
  ld h,a
  ld ($c8fc),hl
  jr .e3
.z3:
  ld hl,0
  ld ($c8fa),hl
  ld ($c8fc),hl
.e3:
  ld a,($c52e)
  add a,a
  jr nc,.z4
  add a,a
  jr nc,.e4
  ld hl,($c555)
  ld ($c8fe),hl
  ld a,($c53c)
  add a,c
  ld l,a
  ld a,($c543)
  ld h,a
  ld ($c900),hl
  jr .e4
.z4:
  ld hl,0
  ld ($c8fe),hl
  ld ($c900),hl
.e4:
  ld a,($c55e)
  add a,a
  jr nc,.z5
  add a,a
  jr nc,.e5
  ld hl,($c585)
  ld ($c902),hl
  ld a,($c56c)
  add a,c
  ld l,a
  ld a,($c573)
  ld h,a
  ld ($c904),hl
  jr .e5
.z5:
  ld hl,0
  ld ($c902),hl
  ld ($c904),hl
.e5:
  ld a,($c58e)
  add a,a
  jr nc,.z6
  add a,a
  jr nc,.e6
  ld hl,($c5b5)
  ld ($c906),hl
  ld a,($c59c)
  add a,c
  ld l,a
  ld a,($c5a3)
  ld h,a
  ld ($c908),hl
  jr .e6
.z6:
  ld hl,0
  ld ($c906),hl
  ld ($c908),hl
.e6:
  ld a,($c5be)
  add a,a
  jr nc,.z7
  add a,a
  jr nc,.e7
  ld hl,($c5e5)
  ld ($c90a),hl
  ld a,($c5cc)
  add a,c
  ld l,a
  ld a,($c5d3)
  ld h,a
  ld ($c90c),hl
  jr .e7
.z7:
  ld hl,0
  ld ($c90a),hl
  ld ($c90c),hl
.e7:
  ld a,($c5ee)
  add a,a
  jr nc,.z8
  add a,a
  jr nc,.e8
  ld hl,($c615)
  ld ($c90e),hl
  ld a,($c5fc)
  add a,c
  ld l,a
  ld a,($c603)
  ld h,a
  ld ($c910),hl
  jr .e8
.z8:
  ld hl,0
  ld ($c90e),hl
  ld ($c910),hl
.e8:
  ld a,($c61e)
  add a,a
  jr nc,.z9
  add a,a
  jr nc,.e9
  ld hl,($c645)
  ld ($c912),hl
  ld a,($c62c)
  add a,c
  ld l,a
  ld a,($c633)
  ld h,a
  ld ($c914),hl
  jr .e9
.z9:
  ld hl,0
  ld ($c912),hl
  ld ($c914),hl
.e9:
  ld a,($c64e)
  add a,a
  jr nc,.z10
  add a,a
  jr nc,.e10
  ld hl,($c675)
  ld ($c916),hl
  ld a,($c65c)
  add a,c
  ld l,a
  ld a,($c663)
  ld h,a
  ld ($c918),hl
  jr .e10
.z10:
  ld hl,0
  ld ($c916),hl
  ld ($c918),hl
.e10:
  ld a,($c67e)
  add a,a
  jr nc,.z11
  add a,a
  jr nc,.e11
  ld hl,($c6a5)
  ld ($c91a),hl
  ld a,($c68c)
  add a,c
  ld l,a
  ld a,($c693)
  ld h,a
  ld ($c91c),hl
  jr .e11
.z11:
  ld hl,0
  ld ($c91a),hl
  ld ($c91c),hl
.e11:
  ld a,($c6ae)
  add a,a
  jr nc,.z12
  add a,a
  jr nc,.e12
  ld hl,($c6d5)
  ld ($c91e),hl
  ld a,($c6bc)
  add a,c
  ld l,a
  ld a,($c6c3)
  ld h,a
  ld ($c920),hl
  jr .e12
.z12:
  ld hl,0
  ld ($c91e),hl
  ld ($c920),hl
.e12:
  ld a,($c6de)
  add a,a
  jr nc,.z13
  add a,a
  jr nc,.e13
  ld hl,($c705)
  ld ($c922),hl
  ld a,($c6ec)
  add a,c
  ld l,a
  ld a,($c6f3)
  ld h,a
  ld ($c924),hl
  jr .e13
.z13:
  ld hl,0
  ld ($c922),hl
  ld ($c924),hl
.e13:
  ld a,($c70e)
  add a,a
  jr nc,.z14
  add a,a
  jr nc,.e14
  ld hl,($c735)
  ld ($c926),hl
  ld a,($c71c)
  add a,c
  ld l,a
  ld a,($c723)
  ld h,a
  ld ($c928),hl
  jr .e14
.z14:
  ld hl,0
  ld ($c926),hl
  ld ($c928),hl
.e14:
  ld a,($c73e)
  add a,a
  jr nc,.z15
  add a,a
  jr nc,.e15
  ld hl,($c765)
  ld ($c92a),hl
  ld a,($c74c)
  add a,c
  ld l,a
  ld a,($c753)
  ld h,a
  ld ($c92c),hl
  jr .e15
.z15:
  ld hl,0
  ld ($c92a),hl
  ld ($c92c),hl
.e15:
  ld a,($c76e)
  add a,a
  jr nc,.z16
  add a,a
  jr nc,.e16
  ld hl,($c795)
  ld ($c92e),hl
  ld a,($c77c)
  add a,c
  ld l,a
  ld a,($c783)
  ld h,a
  ld ($c930),hl
  jr .e16
.z16:
  ld hl,0
  ld ($c92e),hl
  ld ($c930),hl
.e16:
  ld a,($c79e)
  add a,a
  jr nc,.z17
  add a,a
  jr nc,.e17
  ld hl,($c7c5)
  ld ($c932),hl
  ld a,($c7ac)
  add a,c
  ld l,a
  ld a,($c7b3)
  ld h,a
  ld ($c934),hl
  jr .e17
.z17:
  ld hl,0
  ld ($c932),hl
  ld ($c934),hl
.e17:
  ld a,($c7ce)
  add a,a
  jr nc,.z18
  add a,a
  jr nc,.e18
  ld hl,($c7f5)
  ld ($c936),hl
  ld a,($c7dc)
  add a,c
  ld l,a
  ld a,($c7e3)
  ld h,a
  ld ($c938),hl
  jr .e18
.z18:
  ld hl,0
  ld ($c936),hl
  ld ($c938),hl
.e18:
  ld a,($c7fe)
  add a,a
  jr nc,.z19
  add a,a
  jr nc,.e19
  ld hl,($c825)
  ld ($c93a),hl
  ld a,($c80c)
  add a,c
  ld l,a
  ld a,($c813)
  ld h,a
  ld ($c93c),hl
  jr .e19
.z19:
  ld hl,0
  ld ($c93a),hl
  ld ($c93c),hl
.e19:
  ld a,($c82e)
  add a,a
  jr nc,.z20
  add a,a
  jr nc,.e20
  ld hl,($c855)
  ld ($c93e),hl
  ld a,($c83c)
  add a,c
  ld l,a
  ld a,($c843)
  ld h,a
  ld ($c940),hl
  jr .e20
.z20:
  ld hl,0
  ld ($c93e),hl
  ld ($c940),hl
.e20:
  ld a,($c85e)
  add a,a
  jr nc,.z21
  add a,a
  jr nc,.e21
  ld hl,($c885)
  ld ($c942),hl
  ld a,($c86c)
  add a,c
  ld l,a
  ld a,($c873)
  ld h,a
  ld ($c944),hl
  jr .e21
.z21:
  ld hl,0
  ld ($c942),hl
  ld ($c944),hl
.e21:
  ld a,($c88e)
  add a,a
  jr nc,.z22
  add a,a
  jr nc,.e22
  ld hl,($c8b5)
  ld ($c946),hl
  ld a,($c89c)
  add a,c
  ld l,a
  ld a,($c8a3)
  ld h,a
  ld ($c948),hl
  jr .e22
.z22:
  ld hl,0
  ld ($c946),hl
  ld ($c948),hl
.e22:
  ld a,($c8be)
  add a,a
  jr nc,.z23
  add a,a
  jr nc,.e23
  ld hl,($c8e5)
  ld ($c94a),hl
  ld a,($c8cc)
  add a,c
  ld l,a
  ld a,($c8d3)
  ld h,a
  ld ($c94c),hl
  jr .e23
.z23:
  ld hl,0
  ld ($c94a),hl
  ld ($c94c),hl
.e23:
  ld de,48               ; 03D1 cuenta con D = 0
  ret

; ---- 30B: descarta pronto los enemigos lejanos (D,E = centro del jugador). Las cajas llegan a 16+16
@fix QHIT
  and 3
  jp nz,$03e2
  ld a,(ix+14)
  sub d
  add a,48
  cp 96
  jp nc,$03e2
  ld a,(ix+21)
  sub e
  add a,48
  cp 96
  jp nc,$03e2
  jp $0358

; ---- 602: sin aceleracion la velocidad no cambia; solo se suma a la posicion
@fix PHYS
  inc hl
  ld a,(hl)
  or a
  jr z,.f
  inc hl
  jp $06aa
.f:
  inc hl
  inc hl
  inc hl
  ld c,(hl)
  inc hl
  ld b,(hl)
  inc hl
  ld a,(hl)
  add a,c
  ld (hl),a
  inc hl
  ld a,(hl)
  adc a,b
  ld (hl),a
  inc hl
PHYSX:
  ld a,(hl)
  or a
  jr z,.f
  inc hl
  ld e,(hl)
  jp $06ee
.f:
  inc hl
  inc hl
  inc hl
  ld c,(hl)
  inc hl
  ld b,(hl)
  inc hl
  ld a,(hl)
  add a,c
  ld (hl),a
  inc hl
  ld a,(hl)
  adc a,b
  ld (hl),a
  inc hl
  jp $072b

; ---- sprites de P2 y eleccion de paleta
@fix SPR
  ld a,(QS)              ; sin nada que pintar, las paletas originales
  ld hl,QD
  or (hl)
  ld a,0
  jr z,.p
  ; paletas ocupadas este fotograma por los enemigos: C bit 0 = la 4, bit 1 = la 1
  ld a,(FRC)             ; un cuarto de los sprites cada fotograma
  and 3
  ld hl,PALB
  jr nz,.q1
  ld (hl),a
.q1:
  ld c,(hl)
  ld b,a
  add a,a
  add a,b
  add a,a
  add a,a
  add a,a
  add a,$ef
  ld l,a
  ld h,$c8
  jr nc,.q2
  inc h
.q2:
  ld b,6
.l:
  ld a,(hl)
  and $0e
  cp 8
  jr nz,.n4
  inc hl
  ld a,(hl)
  dec hl
  or a
  jr z,.n1
  set 0,c
.n4:
  cp 2
  jr nz,.n1
  set 1,c
.n1:
  inc hl
  inc hl
  inc hl
  inc hl
  djnz .l
  ld a,c
  ld (PALB),a
  ld a,(FRC)
  and 3
  cp 3
  ld a,(NPAL)
  jr z,.dec
  or a
  jr nz,.p
.dec:
  ld a,4
  bit 0,c
  jr z,.p
  ld a,1
  bit 1,c
  jr z,.p
  ld a,5
.p:
  ld (NPAL),a
  add a,a
  ld c,a
  ld hl,QBUF
  ld ix,QS
  call .one
  ld ix,QF
  call .one
  ld ix,QD
  ld a,(INV1)
  and 4
  jr nz,.hide
  call .one
.blk:
  ld a,(INV)             ; P1 tambien parpadea
  and 4
  ret z
  ld hl,$c8ee+80
.hide0:
  xor a
  ld (hl),a
  inc hl
  ld (hl),a
  inc hl
  ld (hl),a
  inc hl
  ld (hl),a
  ret
.hide:
  call .hide0
  jr .blk
.one:
  ld a,(ix+0)
  rla
  jr nc,.zero
  rla
  jr nc,.skip
  ld a,(ix+39)
  ld (hl),a
  inc hl
  ld a,(ix+40)
  ld b,a
  and $0e
  cp $0c
  ld a,b
  jr nz,.q
  and $f1
  or c
.q:
  ld (hl),a
  inc hl
  ld a,(ix+14)
  inc a
  ld (hl),a
  inc hl
  ld a,(ix+21)
  ld (hl),a
  inc hl
  ret
.zero:
  call .hide0
  inc hl
  ret
.skip:
  ld a,(hl)              ; parado: conserva el sprite, pero con la paleta de ahora
  inc hl
  or (hl)
  jr z,.s2
  ld a,(hl)
  and $0e
  cp 8
  jr z,.s1
  cp 2
  jr z,.s1
  cp 10
  jr nz,.s2
.s1:
  ld a,(hl)
  and $f1
  or c
  ld (hl),a
.s2:
  inc hl
  inc hl
  inc hl
  ret

@fix PALSW
  ld a,(NPAL)
  ld hl,QPAL
  cp (hl)
  ret z
  ld b,(hl)
  ld (hl),a
  push af
  ld a,b
  call PALR
  pop af
  cp 5
  ret z
  or a
  ret z
  call PALA
  ld de,$e400
  add hl,de
  ex de,hl
  ld hl,P2PAL
  jr PALC
PALR:
  cp 5                   ; devuelve los colores originales de la paleta A
  ret z
  or a
  ret z
  call PALA
  push hl
  ld de,$e400
  add hl,de
  ex de,hl
  pop hl
  ld bc,$80d3
  add hl,bc
PALC:
  ld bc,32
  ldir
  ret
PALA:
  rrca
  rrca
  rrca
  ld l,a
  ld h,0
  ret
P2PAL:                   ; tunica morada y capa amarilla
  dw $000,$ff0,$000,$707,$a0a,$f8f,$fcf,$0cf,$fb0,$abf,$069,$0df,$06d,$809,$e4e,$fff

; ---- choque de un jugador (NMI)
@fix DEATHH
  ld a,(TWOP)
  or a
  jr nz,.t
  ld (RUN),a
  jp $05b3
.t:
  pop hl                 ; no se sigue por el camino original: lo resuelve el bucle principal
  ld a,(CW)
  call PSTA
  ld a,(hl)
  dec a
  ret nz
  ld (hl),4
  ld hl,(PDANA)
  res 6,(hl)
  ld a,(CW)              ; quieto: sin C0 no se mueve ni le vuelven a dar
  ret

; ---- hechizo encima de un Dana que no sea el que lo lanza (IY). HL = posicion de la casilla, C = casilla
@fix OTHERD
  ld a,(TWOP)
  or a
  jr z,.n
  ld ix,QF               ; tampoco encima de la bola de fuego del otro (49C4 solo mira la propia)
  ld a,iyh
  cp hi(QD)
  jr nz,.f
  ld ix,$c4ce
.f:
  bit 7,(ix+0)
  jr z,.d
  call $4b20
  jr nc,.d
  pop hl
  jp $4a1d
.d:
  ld ix,QD
  ld a,iyh
  cp hi(QD)
  call nz,.chk
  jr c,.y
  ld ix,$c82e
  ld a,iyh
  cp $c8
  call nz,.chk
  jr c,.y
.n:
  ld e,c
  ld d,0
  ret
.y:
  pop hl
  jp $4a38
.chk:
  xor a
  bit 7,(ix+0)
  ret z
  ld a,(ix+14)           ; mas estricto que 4B20: un Dana lanzando no se puede apartar y quedaria dentro
  sub h
  add a,13
  cp 27
  ret nc
  ld a,(ix+21)
  sub l
  add a,13
  cp 27
  ret
; espera a que la NMI pinte la casilla anterior
@fix WAITT
  ld a,(TWOP)
  or a
  jr z,.g
.w:
  ld a,($c078)
  or a
  jr nz,.w
.g:
  jp $2457

; ---- objetivo de cada enemigo: el mas cercano. B = enemigo (17..1), IX = objeto. Sale D,E = x,y y A = (ix+14)
@fix TGTSEL
  ld a,(TWOP)
  or a
  jr z,.x
  push hl
  push bc
  ld hl,(PST)
  ld a,h
  cp 1
  jr nz,.p1
  ld a,l
  cp 1
  jr nz,.p2
  ld hl,$c83c
  call .dist
  ld c,a
  ld hl,QD+14
  call .dist
  cp c
  jr nc,.p1
.p2:
  ld a,(QD+14)
  ld e,a
  ld a,(QD+21)
  ld d,a
  ld c,1
  jr .s
.p1:
  ld a,($c83c)
  ld e,a
  ld a,($c843)
  ld d,a
  ld c,0
.s:
  ld a,b
  add a,lo(OWN)
  ld l,a
  ld h,hi(OWN)
  ld (hl),c
  pop bc
  pop hl
.x:
  ld a,(ix+14)
  ret
.dist:
  ld a,(ix+14)
  sub (hl)
  jr nc,.d1
  neg
.d1:
  srl a
  ld e,a
  ld a,l
  add a,7
  ld l,a
  ld a,(ix+21)
  sub (hl)
  jr nc,.d2
  neg
.d2:
  srl a
  add a,e
  ret
@fix AIONE
  ld a,(TWOP)
  or a
  jr z,.x
  ld a,b
  add a,lo(OWN)
  ld l,a
  ld h,hi(OWN)
  ld a,(hl)
.x:
  ld (CUROWN),a
  jp $4f0f
@fix GTX
  ld a,(CUROWN)
  or a
  ld a,($c843)
  ret z
  ld a,(QD+21)
  ret
@fix GTY
  ld a,(CUROWN)
  or a
  ld a,($c83c)
  ret z
  ld a,(QD+14)
  ret
; premios que recoge tocando: para quien los toca
@fix ITEMIN
  call OWNIN
  jp $4fc5
OWNIN:
  ld a,(CUROWN)
  or a
  ret z
  push hl
  push de
  push bc
  call SETW
  pop bc
  pop de
  pop hl
  ret
@fix ITEMOUT
  call OWNOUT
  jp $80a5
OWNOUT:
  ld a,(CUROWN)
  or a
  ret z
  push hl
  push de
  push bc
  xor a
  call SETW
  pop bc
  pop de
  pop hl
  ret
@fix FAIRIN
  call OWNIN
  ld c,$32
  rst $28
  ret
@fix FAIROUT
  call $13fc
  jp OWNOUT

; ---- marcador a dos: solo se apunta; lo pinta DISP
@fix HLIV
  ld b,a
  ld a,(TWOP)
  or a
  jr nz,HUDM
  ld a,6
  ret
@fix HUDM
  ld a,1
  ld (HUDF),a
  pop hl
  ret
@fix HSCR
  ld a,(TWOP)
  or a
  jr nz,HUDM
  ld hl,$df8e
  ret
@fix HFAI
  ld a,(TWOP)
  or a
  jr nz,HUDM
  ld hl,$31e1
  ret
@fix HUD
  xor a
  ld (HUDF),a
  ld a,(WHO)
  push af
  ld hl,$df80
  ld b,64
.c:
  xor a
  ld (hl),a
  res 2,h
  ld (hl),a
  set 2,h
  inc hl
  djnz .c
  ld hl,$d7a0            ; y la fila del letrero
  ld b,32
  call FILL
  xor a
  call SETW
  ld a,(PST)
  or a
  jr z,.g1
  ld hl,$df80
  call .icon
  ld hl,$dfa1
  call .liv
  ld hl,$dfa3
  call .fai
  ld l,$8e
  call $34ad
  jr .p2
.g1:
  ld de,$d7a2
  call .over
.p2:
  ld a,1
  call SETW
  ld a,(PST1)
  or a
  jr z,.g2
  ld hl,$df9f
  call .icon
  ld hl,$dfbe
  call .liv
  ld hl,$dfbb
  call .fai
  ld l,$9a
  call $34ad
  jr .e
.g2:
  ld de,$d7b5
  call .over
.e:
  pop af
  jp SETW
.icon:
  ld (hl),$80
  ld de,32
  push hl
  add hl,de
  ld (hl),$81
  res 2,h
  ld (hl),$60
  pop hl
  res 2,h
  ld (hl),$60
  ret
.liv:
  ld a,(LIVES)
  dec a
.dig:
  cp 10
  jr c,.d
  ld a,9
.d:
  add a,$30
.put:
  ld (hl),a
  res 2,h
  ld (hl),$70
  set 2,h
  ret
.fai:
  ld a,$d0
  call .put
  inc hl
  ld a,($c238)
  jr .dig
.over:
  ld hl,OVERT
  jp $6771
OVERT:
  db $70,'G','A','M','E',0,'O','V','E','R',$ff

; ---- sala lista: aparece tambien P2
@fix P2SHOW
  ld (ix+4),1
  ld a,(TWOP)
  or a
  ret z
  push hl
  ld hl,$c82e
  ld de,QD
  ld bc,48
  ldir
  ld a,(PST)
  or a
  jr nz,.a
  ld ($c82e),a
  ld a,(PST1)
  or a
  jr .z
.a:
  ld a,(PST1)
  or a
  jr nz,.b
  ld (QD),a
  jr .z
.b:                      ; los dos: P2 en la casilla de al lado si hay sitio y suelo
  ld a,($c83c)
  add a,8
  ld h,a
  ld a,($c843)
  add a,8
  ld l,a
  call $36f0
  ld c,16
  inc hl
  call .ok
  jr z,.m
  ld c,$f0
  dec hl
  dec hl
  call .ok
  jr nz,.z
.m:
  ld a,(QD+21)
  add a,c
  ld (QD+21),a
.z:
  pop hl
  ret
.ok:
  ld a,(hl)
  cp $37
  ret nz
  push hl
  ld de,16
  add hl,de
  ld a,(hl)
  cpl
  and $80
  pop hl
  ret

@fix SHOW3
  push af
  ld (ix+4),0
  ld a,(TWOP)
  or a
  jr z,.u
  ld a,(PST1)
  or a
  jr z,.p
  ld a,$a0
  ld (QD),a
  xor a
  ld (QD+4),a
.p:
  ld a,(PST)
  or a
  jr z,.n
.u:
  ld (ix+0),$a0
.n:
  pop af
  ret

; ---- empieza a correr la sala (A = E0)
@fix START2
  push bc
  ld ($c82e),a
  ld hl,$c82e
  ld de,TPL
  ld bc,48
  ldir
  ld a,(TWOP)
  or a
  jr z,.x
  ld hl,(PST)
  ld a,l
  or a
  jr nz,.a
  ld ($c82e),a
.a:
  ld a,h
  or a
  jr z,.b
  push hl
  ld a,(QD+21)           ; P2 = plantilla de Dana en su casilla
  push af
  ld hl,TPL+1
  ld de,QD+1
  ld bc,47
  ldir
  pop af
  ld (QD+21),a
  pop hl
  ld a,$e0
.b:
  ld (QD),a
  ld a,1
  call SETW
  ld a,$0d
  call $0493
  xor a
  call SETW
  ld hl,0
  ld (INV),hl
.x:
  ld a,1
  ld (RUN),a
  pop bc
  ret

; ---- la llave: pausa tambien para P2
@fix FREEZE
  ld hl,QD
  ld a,(hl)
  ld (FRZD),a
  res 6,(hl)
  ld hl,QF
  ld a,(hl)
  ld (FRZF),a
  res 6,(hl)
  ld a,1
  ld (FRZ),a
  ld hl,$c4ce
  ret
@fix THAW
  ld a,(FRZ)
  or a
  jr z,.x
  ld a,(FRZD)
  ld (QD),a
  ld a,(FRZF)
  ld (QF),a
  xor a
  ld (FRZ),a
.x:
  ld hl,$c4ce
  ret

; ---- alguien ha salido por la puerta
@fix EXITR
  xor a
  ld (RUN),a
  ld a,(TWOP)
  or a
  jr z,.x
  push de
  push bc
  ld hl,$c000
  ld b,64
.l:
  bit 7,(hl)
  jr z,.n
  ld (hl),0
.n:
  inc hl
  djnz .l
  xor a
  ld (QS),a
  ld (QF),a
  ld hl,QD
  res 6,(hl)
  ld a,(PST)
  sub 2
  jr c,.b
  xor a                  ; si estaba muriendo, pierde la vida ahora
  ld ($c46e),a
  call LIFE1
.b:
  ld a,(PST1)
  sub 2
  jr c,.c
  ld a,1
  call SETW
  call LIFE1
  xor a
  call SETW
.c:
  pop bc
  pop de
.x:
  ld hl,$c044
  ret
@fix GONE
  ld ($c82e),a
  ld (QD),a
  ret
; tiempo agotado
@fix TOUT
  push af
  ld hl,$c82e
  ld a,(TWOP)
  or a
  jr z,.x
  ld a,(PST)
  sub 2
  jr c,.a
  xor a                  ; el que estaba muriendo ya no se ve
  ld ($c46e),a
  ld (hl),a
.a:
  ld a,(PST1)
  sub 2
  jr c,.b
  xor a
  ld (QS),a
  ld (QD),a
.b:
  ld a,(QD)
  and $bf
  ld (QD),a
.x:
  xor a
  ld (RUN),a
  pop af
  ret
@fix SCARED
  ld hl,QD
  ld a,(hl)
  or a
  jr z,.x
  ld a,(TWOP)
  or a
  jr z,.x
  set 6,(hl)
  ld a,9
  ld (QD+29),a
  ld hl,QD+30
  res 1,(hl)
.x:
  ld hl,$c84b
  ret
@fix CLRQ
  xor a
  ld (FRZ),a
  ld hl,QTMR
  ld b,$20
  call FILL
  ld hl,QS
  ld b,144
  call FILL
  ld (RUN),a
  ld hl,$c46e
  ret

; ---- final del juego: P2 tambien se queda quieto
@fix ENDING
  xor a
  ld (RUN),a
  ld a,(TWOP)
  or a
  jr z,.x
  ld hl,QD
  res 6,(hl)
  xor a
  ld (QS),a
  ld (QF),a
.x:
  jp $673f

; ---- premio de fin de sala, a cada uno que siga en juego
@fix BON2
  ld a,(TWOP)
  or a
  jp z,$4c89
  ld hl,($c1aa)
  ld (AMT),hl
  ld a,($c1ac)
  ld (AMT+2),a
  xor a
  call .one
  ld a,1
  call .one
  xor a
  call SETW
  ld hl,(AMT)
  ld a,(AMT+2)
  ld e,a
  ld d,0
  jp $4d37
.one:
  call SETW
  ld hl,(AMT)
  ld ($c1aa),hl
  ld a,(AMT+2)
  ld ($c1ac),a
  ld a,(WHO)
  call PSTA
  ld a,(hl)
  or a
  jr z,.no
  call $4c89
  jp $4d05
.no:
  ld hl,0
  ld ($c1aa),hl
  ld ($c1ac),a
  ret

; ---- comienzo de partida
@fix START
  ld ($c045),a
  ld hl,$cb02
  ld b,$1c
  push af
  xor a
  call FILL
  pop af
  sub 6
  ret nz
  inc a
  ld (TWOP),a
  ld (PST),a
  ld (PST1),a
  ret
@fix INIT2
  ld a,(TWOP)
  or a
  jr z,.x
  ld hl,LIVES
  ld de,XSW
  ld bc,8
  ldir
  ld hl,$c258
  ld c,6
  ldir
  xor a
  ld (de),a
  inc de
  ld (de),a
  inc de
  ld (de),a
.x:
  jp $2d8a
@fix NOALT
  ld a,(TWOP)
  or a
  jr nz,.t
  ld a,1
  and c
  ret
.t:
  pop hl
  jp $6458

; ---- fin de partida: firman los dos y sigue el que pulse
@fix GOVER
  xor a
  ld (SIGNC),a
  ld (RUN),a
  ld a,(TWOP)
  or a
  ld a,0
  call nz,SETW
  ld c,$1d
  rst $28
  ret
@fix SIGN7
  ld a,(TWOP)
  or a
  jr z,.x
  ld a,(SIGNC)
  or a
  jr nz,.x
  inc a
  ld (SIGNC),a
  call SETW
  pop hl
  pop hl
  ld (hl),4
  pop hl
  ret
.x:
  ld hl,$c09b
  ret
@fix SNAME
  call $4398
  ld a,(TWOP)
  or a
  ret z
  ld de,$d76b
  ld hl,.t
  call $6771
  ld a,(WHO)
  add a,$31
  ld ($d772),a
  ret
.t:
  db $50,'P','L','A','Y','E','R',0,'1',$ff
@fix CONTA
  ld a,(TWOP)
  or a
  ld a,($c052)
  ret z
  and 3
  ret z
  bit 0,a
  ld a,0
  jr nz,.a
  inc a
.a:
  ld (CHOS),a
  ld a,1
  ret
@fix CONTB
  ld hl,$c233
  ld a,(TWOP)
  or a
  ret z
  inc (hl)
  pop hl
  ld hl,0
  ld (PST),hl
  ld a,(CHOS)
  xor 1
  call SETW
  xor a
  ld b,6
  ld hl,LIVES
  call FILL
  call $4d05
  ld a,(CHOS)
  call SETW
  ld a,($c04d)
  ld (LIVES),a
  xor a
  ld hl,$c238
  ld b,5
  call FILL
  call FRESH3
  call $4d05
  ld a,(WHO)
  call PSTA
  ld (hl),1
  xor a
  call SETW
  xor a
  ld ($c19d),a
  call $75aa
  pop hl
  ld (hl),$17
  ret
@fix GEND
  ld a,(TWOP)
  or a
  jr z,.x
  push bc
  xor a
  call SETW
  xor a
  ld (TWOP),a
  ld hl,$e000
  ld b,12
  call FILL
  ld a,(QPAL)
  call PALR
  xor a
  ld (QPAL),a
  ld (NPAL),a
  ld hl,$c045
  res 2,(hl)
  xor a                  ; borra los letreros y el marcador de P2
  ld hl,$d7a0
  ld b,32
  call FILL
  ld hl,$d458
  ld b,8
  call FILL
  ld hl,$dc55
  ld b,3
  call FILL
  pop bc
.x:
  ld a,($c243)
  ret
