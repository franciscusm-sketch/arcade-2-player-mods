; 1942 (Revision B) a 2 jugadores simultaneos
; @patch dir | instrucciones originales      -> parche en su sitio (se comprueba el original)
; @fix nombre                                -> rutina nueva en huecos de la ROM fija (0000-7FFF)
; @b0 nombre                                 -> rutina nueva en el banco 0 (srb-05, B500-BFFF: relleno que nadie lee); no vale para interrupciones
;
; Contexto simetrico: el jugador "cargado" vive en las variables originales; el otro, en XS/XSW/XSP. Cada fotograma se
; cambia una sola vez, asi que la tarea de enemigos ve a uno en los pares y al otro en los impares.

; ---- variables por jugador (van en el contexto)
PST   equ $e0b0        ; 0 fuera, 1 vivo, 2 explotando
DCNT  equ $e0b1
DP    equ $e0b2
INV   equ $e0b4        ; inmunidad (pasadas)
SIGN  equ $e0b5        ; tiene puntos por firmar
HADW  equ $e0b6        ; escoltas que vuelven en la fase siguiente
BULP  equ $e0b7        ; tabla de disparos: E260 (P1) o E180 (P2)
; ---- variables comunes
TWOP  equ $e0c8        ; 0 = un jugador (todo original), 8 = dos
PASS  equ $e0c9
FOLLOW equ $e0ca       ; despegue/aterrizaje: el otro es una copia desplazada del cargado
OHIT  equ $e0cb        ; han dado al jugador no cargado
AUTH  equ $e0cc        ; a quien van los puntos (0/1)
POLLK equ $e0cd
TGT   equ $e0ce        ; x,y del jugador al que apunta el enemigo en curso
HUDF  equ $e0d0
HTICK equ $e0d1
DXO   equ $e0d7        ; desplazamiento del otro (x, y)
DYO   equ $e0d8
DXL   equ $e0d9        ; desplazamiento del cargado (x, 0)
DYL   equ $e0da
ODX   equ $e0db
MID   equ $e0df        ; mitad entre los dos (0 = usar TL)
TL    equ $e0f2        ; x,y del de la izquierda
TR    equ $e0f4
VBC   equ $e0f6        ; fotogramas (interrupcion)
EVB   equ $e0f7        ; vueltas de la tarea de enemigos
SPSV  equ $e0dd
; ---- almacen del otro jugador
XS    equ $e720
XS5   equ XS+18        ; e0a5
XSPST equ XS+23
XSINV equ XS+27
XSSIG equ XS+28
XSHAD equ XS+29
XSBUL equ XS+30
XS100 equ XS+33
XSLIV equ XS+34
XSX   equ XS+37
XSY   equ XS+38
XSW   equ $ec68        ; e120-e13f
XSP   equ $e780        ; eb00-eb0f
WB2   equ $eb80        ; sprites virtuales de los disparos de las escoltas de P2

; =============================================================== parches
@patch 0416 | ld hl,e200 / ld (e222),hl / ld (e220),hl / ld de,e201
  ld hl,$e240
  ld ($e222),hl
  ld ($e220),hl
  ld de,$e241
@patch 00d5 | ld l,b / rst 28
  dw $ee48             ; la tarea 1 usa la pila de las 7 y 8, que nadie arranca: a dos le quedaban 2 bytes
@patch 0187 | and 1f
  and $5f
@patch 1185 | and 1f
  and $5f
@patch 01a1 | ld a,(ebc7)
  call OVL
@patch 12d6 | ld a,(e100)
  ld a,(AUTH)
@patch 12f2 | ld a,(e100)
  ld a,(AUTH)
@patch 1222 | ld hl,d440
  call HQ
@patch 126d | ld hl,d440
  call HQ
@patch 1867 | ld hl,d3a0
  call HR
@patch 14ab | ld (e180),a
  call HOLD
@patch 14e8 | ld a,01 / ld (e0a6),a
  call STARTH
@patch 14ff | ld (ebc7),a
  call STG0
@patch 16b8 | ld ix,e260
  ld ix,(BULP)
@patch 170d | ld a,50 / ld (e0c1),a
  call STG1
@patch 17ea | call 2d2f
  call RDY
@patch 1940 | ld hl,e260
  ld hl,(BULP)
@patch 1bdc | xor a / ld (e0c5),a
  call GO2
@patch 1c9d | ld ix,e260
  ld ix,(BULP)
@patch 1cb4 | ld b,01 / rst 18 / jp 1bf7
  jp PEND
@patch 1d03 | ld (e260),a / ld (e270),a / ld (e280),a
  call KILB
@patch 1d1c | ld a,(e7b4) / or a / ret nz
  call K7
  ret nz
@patch 1fbe | bit 7,a / ret nz / set 7,a / ld (e0a9),a
  jp BOSSW
@patch 231b | call 12d1
  call BON1
@patch 2326 | ld a,(e09b)
  call BONR
@patch 234d | call 12d1
  call BON2
@patch 707d | call 12d1
  call BON1
@patch 2780 | ld (ix+13),12
  call WCOL
@patch 2948 | ld ix,e260
  ld ix,(BULP)
@patch 2d3c | ld a,(c003)
  ld a,(TWOP)
@patch 2d55 | ld a,(e000) / rlca / ret nc
  call H2D55
@patch 2dff | jp nz,2ef3
  jp nz,TGTH
@patch 2e8e | ld a,(e0a5)
  jp BCOL
@patch 2ebe | ld b,01 / rst 18 / jp 2df5
  jp EWAIT
@patch 3341 | ld a,01 / ld (e0a5),a
  jp HITL
@patch 3592 | call 12d1
  call PTSH
@patch 3396 | ld a,(e0a5)
  jp BODY
@patch 3425 | ld b,03 / ld iy,e260
  jp SHOTS
@patch 6483 | call 12d1
  call PTSF
@patch 6730 | ld a,01 / ld (e0a5),a
  call DEATH0
@patch 6795 | ld (e260),a / ld (e270),a / ld (e280),a
  call KILB
@patch 68fc | ld hl,e101 / ld a,(hl)
  call DEATH1
@patch 6948 | jr c,694c
@patch 694c | call 6955
  jp FINAL2
@patch 6908 | call 2ccc
  call FILLA
@patch 6f5a | call 2ccc
  call FILLA
@patch 701f | call 2ccc
  call FILLA
@patch 7051 | call 2ccc
  call FILLA
@patch 7001 | call 02a7
  call ENDG
@patch 6996 | call 1222
  call ENDG1
@patch 69dd | ld a,(e001) / and 03
  call FINAL
@patch 6a6a | jp 134b
  jp T134B
; --- los enemigos apuntan a TGT
@patch 3935 | ld hl,(e10e)
  ld hl,(TGT)
@patch 39ba | ld a,(e10f)
  ld a,(TGT+1)
@patch 39d1 | ld a,(e10e)
  ld a,(TGT)
@patch 39e1 | ld a,(e10f)
  ld a,(TGT+1)
@patch 3a48 | ld a,(e10e)
  ld a,(TGT)
@patch 3bf3 | ld a,(e10f)
  ld a,(TGT+1)
@patch 3c0a | ld a,(e10e)
  ld a,(TGT)
@patch 3c1d | ld a,(e10e)
  ld a,(TGT)
@patch 3e0f | ld a,(e10e)
  ld a,(TGT)
@patch 3f50 | ld a,(e10f)
  ld a,(TGT+1)
@patch 3f67 | ld a,(e10e)
  ld a,(TGT)
@patch 4526 | ld hl,(e10e)
  ld hl,(TGT)
@patch 4897 | ld a,(e10f)
  ld a,(TGT+1)
@patch 48a1 | ld a,(e10e)
  ld a,(TGT)
@patch 4924 | ld a,(e10f)
  ld a,(TGT+1)
@patch 492b | ld a,(e10e)
  ld a,(TGT)
@patch 4945 | ld a,(e10f)
  ld a,(TGT+1)
@patch 49c9 | ld a,(e10e)
  ld a,(TGT)
@patch 4a54 | ld a,(e10f)
  ld a,(TGT+1)
@patch 4a60 | ld a,(e10e)
  ld a,(TGT)
@patch 4afb | ld a,(e10f)
  ld a,(TGT+1)
@patch 4ba7 | ld a,(e10f)
  ld a,(TGT+1)
@patch 4bbe | ld a,(e10e)
  ld a,(TGT)
@patch 5141 | ld a,(e10e)
  ld a,(TGT)
@patch 5151 | ld a,(e10f)
  ld a,(TGT+1)
@patch 517b | ld a,(e10f)
  ld a,(TGT+1)
@patch 5720 | ld hl,(e10e)
  ld hl,(TGT)
@patch 5af1 | ld hl,(e10e)
  ld hl,(TGT)
@patch 5f57 | ld hl,(e10e)
  ld hl,(TGT)

; =============================================================== ROM fija
; ---- interrupcion: sprites de los dos jugadores sobre los huecos libres de este fotograma
@fix OVL
  ld a,(TWOP)
  or a
  jr z,.no
  ld hl,VBC
  inc (hl)
  ld (SPSV),sp
  ld sp,$e240
  call OV
  ld sp,(SPSV)
.no:
  ld a,($ebc7)
  ret
@fix OV
  exx
  push hl
  push de
  push bc
  ld bc,$eb12
  ld de,$eb42
  ld hl,$eb62
  exx
  ld a,(FOLLOW)
  or a
  ld a,($e100)
  jr nz,.fol
  rrca
  ld hl,XSP              ; P1 cargado: sus sprites ya estan puestos
  jr nc,.p2
  ld de,$cc00
  ld bc,$10
  ldir
  ld hl,$eb00
.p2:
  ld b,4
  call P2F
  ld hl,WB2+2            ; disparos de las escoltas de P2, si hay alguno
  ld a,(WB2+2)
  ld l,lo(WB2)+6
  or (hl)
  ld l,lo(WB2)+10
  or (hl)
  ld l,lo(WB2)+14
  or (hl)
  ld l,lo(WB2)+18
  or (hl)
  ld l,lo(WB2)+22
  or (hl)
  jr z,.w
  ld l,lo(WB2)
  ld b,6
  call P2F
  jr .w
.fol:
  ld hl,$eb00
  rrca
  jr c,.l2
  ld de,(DXL)
  call P1SET
  ld hl,$eb00
  ld de,(DXO)
  call P2SET
  jr .w
.l2:
  ld de,(DXO)
  call P1SET
  ld hl,$eb00
  ld de,(DXL)
  call P2SET
.w:
  exx
  pop bc
  pop de
  pop hl
  exx
  ret
@fix P2F                ; B sprites de P2 desde HL, sin desplazar
  inc l
  inc l
  ld a,(hl)
  or a
  jr z,.z
  push bc
  ld e,a
  dec l
  ld b,(hl)
  dec l
  ld c,(hl)
  inc l
  inc l
  inc l
  ld d,(hl)
  inc l
  call PUT
  pop bc
  djnz P2F
  ret
.z:
  inc l
  inc l
  djnz P2F
  ret
@fix P1SET
  ld (ODX),de
  xor a
.l:
  push af
  call GET
  pop af
  call WR
  add a,4
  cp $10
  jr nz,.l
  ret
@fix P2SET
  ld a,4
  ld (ODX),de
.l:
  push af
  call GET
  call nz,PUT
  pop af
  dec a
  jr nz,.l
  ret
@fix GET                ; C codigo, B atributo, E y D posicion; Z = oculto
  ld c,(hl)
  inc l
  ld b,(hl)
  inc l
  ld a,(hl)
  inc l
  or a
  jr z,.z
  push hl
  ld hl,(ODX)
  add a,l
  ld e,a
  ld a,h
  pop hl
  add a,(hl)
  ld d,a
  inc l
  ret
.z:
  ld e,a
  ld d,a
  inc l
  xor a
  ret
@fix PUT
  ld a,b
  and $0e
  cp $0e
  jr nz,.nc
  ld a,b
  xor 6                ; paletas E/F -> 8/9 (verde)
  ld b,a
.nc:
  bit 7,b              ; los de 64 puntos cruzan las dos mitades
  jr nz,.ge
  ld a,e
  cp $61
  jr c,.lo
  cp $81
  jr nc,.hi
.ge:
  call GEN
  jr nc,WR
  call LOW
  call nc,WR
  call HIGH
  ret c
  jr WR
.lo:
  call LOW
  jr .g
.hi:
  call HIGH
.g:
  call c,GEN
  ret c
WR:
  push hl
  ld h,$cc
  ld l,a
  ld (hl),c
  inc l
  ld (hl),b
  inc l
  ld (hl),e
  inc l
  ld (hl),d
  pop hl
  ret
@fix GEN
  exx
.g:
  ld a,c
  cp $40
  ccf
  jr c,.x
  ld a,(bc)
  inc c
  inc c
  inc c
  inc c
  or a
  jr nz,.g
  ld a,c
  sub 6
.x:
  exx
  ret
@fix LOW
  exx
.g:
  ld a,e
  cp $60
  ccf
  jr c,.x
  ld a,(de)
  inc e
  inc e
  inc e
  inc e
  or a
  jr nz,.g
  ld a,e
  sub 6
.x:
  exx
  ret
@fix HIGH
  exx
.g:
  ld a,l
  cp $80
  ccf
  jr c,.x
  ld a,(hl)
  inc l
  inc l
  inc l
  inc l
  or a
  jr nz,.g
  ld a,l
  sub 6
.x:
  exx
  ret

; ---- llama a HL y devuelve A con sus banderas
@fix FAR
  call .j
  or a
  ret
.j:
  jp (hl)

; ---- fin de la pasada del jugador
@fix PEND
  ld a,(TWOP)
  or a
  jr nz,.two
  ld b,1
  rst $18
  ld a,($e000)
  rlca
  jp nc,$1bf7
  ld a,($c000)
  cpl
  and 3
  ld hl,POLLK
  cp (hl)
  jr z,.go
  ld (hl),a
  ld hl,JOIN
  call FAR
.go:
  jp $1bf7
.two:
  ld hl,PASSE
  call FAR
  jr z,.go
  ld b,1
  rst $18
  ld hl,PASSB
  call FAR
  jr z,.go
  jr .two

@fix STARTH
  ld hl,START2
  jp FAR
@fix STG0
  xor a
  ld ($ebc7),a
  ld hl,STAGE
  jp FAR
@fix STG1
  ld a,$50
  ld ($e0c1),a
  ld a,(TWOP)
  or a
  ret z
  ld hl,HUD
  jp FAR
@fix GO2
  xor a
  ld ($e0c5),a
  ld a,(TWOP)
  or a
  ret z
  ld hl,GOB
  jp FAR
@fix DEATH0
  ld a,1
  ld ($e0a5),a
  ld a,(TWOP)
  or a
  ret z
  ld hl,DTH0
  jp FAR
@fix DEATH1
  ld a,(TWOP)
  or a
  ld hl,DTH1
  call nz,FAR
  ld hl,$e101
  ld a,(hl)
  ret
@fix FINAL
  ld a,(TWOP)
  or a
  jr z,.o
  ld a,(XSSIG)
  or a
  ret nz
  ld a,1
  ld ($e180),a
  xor a
  ret
.o:
  ld a,($e001)
  and 3
  ret
@fix FINAL2
  xor a
  ld (SIGN),a
  call SWAPC
  call CLRV             ; que no quede el cursor del anterior
  call $12f2             ; el record general, antes de comparar con el suyo
  jp $6996
@fix T134B
  xor a
  ld (TWOP),a
  ld (FOLLOW),a
  jp $134b
@fix HOLD               ; "mantener disparo" para continuar: tambien vale el de P2
  ld ($e180),a
  ld a,($e001)
  and 2
  ret z
  ld a,($e100)
  or c
  ld ($e100),a
  ret
@fix HQ
  ld a,(TWOP)
  or a
  jr nz,HQ2
  ld hl,$d440
  ret
HQ2:
  ld (HUDF),a
  pop hl
  ret
HR:
  ld a,(TWOP)
  or a
  jr nz,HQ2
  ld hl,$d3a0
  ret
@fix RDY
  ld a,(TWOP)
  or a
  jp z,$2d2f
  pop hl
  jp $17f8
@fix KILB
  ld hl,(BULP)
  ld de,$10
  xor a
  ld (hl),a
  add hl,de
  ld (hl),a
  add hl,de
  ld (hl),a
  call ISP2
  jr z,.e
  ld hl,WB2
  ld b,$18
  xor a
.l:
  ld (hl),a
  inc l
  djnz .l
.e:
  xor a
  ld h,a
  ld l,a
  ret
@fix K7
  ld a,($e7b4)
  or a
  ret nz
ISP2:                   ; NZ = el cargado es P2
  ld a,(TWOP)
  or a
  ret z
  ld a,($e100)
  and 1
  ret
@fix WCOL
  call ISP2
  ld a,$12
  jr z,.a
  ld a,$18
.a:
  ld (ix+13),a
  ret
@fix BOSSW
  bit 7,a
  ret nz
  set 7,a
  ld ($e0a9),a
  ld a,(TWOP)
  or a
  jp z,$1fc6
  ld hl,BOSSB
  jp FAR
@fix H2D55
  ld a,($e000)
  rlca
  jr nc,.x
  ld a,(TWOP)
  or a
  ret z
  ld a,(AUTH)
  ld hl,$e100
  xor (hl)
  rrca
  ret nc
.x:
  pop hl
  ret

; ---- tarea de enemigos
@fix TGTH               ; elige a quien apunta este enemigo: el que tiene mas cerca en horizontal
  ld a,(TWOP)
  or a
  jr z,.one
  ld hl,(TL)
  ld a,(MID)
  cp (ix+14)
  jr nc,.s
  ld hl,(TR)
.s:
  ld (TGT),hl
  jp $2ef3
.one:
  ld hl,($e10e)
  ld (TGT),hl
  jp $2ef3
@fix EWAIT              ; si la vuelta se paso del fotograma por poco, la siguiente empieza sin esperar otro entero
  ld a,(TWOP)
  or a
  jr z,.w
  ld hl,EVB
  inc (hl)
  ld a,(VBC)
  sub (hl)
  jr z,.w
  dec a
  jp z,$2df5
  ld a,(VBC)
  ld (hl),a
.w:
  ld b,1
  rst $18
  jp $2df5
@fix SHOTS
  ld b,3
  ld iy,(BULP)
  call $342b
  ret c
  ld a,(TWOP)
  or a
  ret z
  ld a,(XSPST)
  dec a
  ret nz
  ld iy,(XSBUL)
  ld b,3
  jp $342b
@fix OALIVE             ; Z = el otro esta vivo y es vulnerable
  ld a,(TWOP)
  or a
  jr z,.n
  ld a,(XSPST)
  dec a
  ret nz
  ld a,(XS5)
  or a
  ret
.n:
  inc a
  ret
@fix BCOL               ; bala enemiga contra los aviones
  ld a,($e0a5)
  or a
  jr nz,.oth
  call $3894
  jr c,.oth
  call HITL
  jp $2ea5
.oth:
  call OALIVE
  jp nz,$2eb0
  ld e,(ix+15)
  inc e
  ld hl,(XSX)
  call $389b
  jp c,$2eb0
  ld a,1
  ld (OHIT),a
  jp $2ea5
@fix BODY               ; enemigo contra los aviones
  call .o
  ret nc
  call OALIVE
  jr nz,.no
  ld a,(ix+0)
  and 6
  jr nz,.no
  ld hl,(XSX)
  ld a,l
  add a,$0c
  ld l,a
  ld a,h
  add a,5
  ld h,a
  add a,6
  cp b
  ret c
  ld a,c
  cp h
  ret c
  ld a,e
  cp l
  ret c
  ld a,l
  add a,6
  cp d
  ret c
  ld a,1
  ld (OHIT),a
  or a
  ret
.no:
  scf
  ret
.o:
  ld a,($e0a5)
  jp $3399
@fix HITL               ; han dado al cargado
  ld a,1
  ld ($e0a5),a
  ld a,(TWOP)
  or a
  jr z,.o
  ld a,(XSPST)
  dec a
  jr z,HIT1
.o:
  jp $3346
HIT1:                   ; explota sin parar la partida
  ld a,2
  ld (PST),a
  ld a,1
  ld (DCNT),a
  ld hl,$7884
  ld (DP),hl
  ld c,2
  jp $1178

; =============================================================== banco 0 (codigo de la tarea del jugador)
@b0 XCH                 ; intercambia B bytes entre (HL) y (DE)
  ld c,(hl)
  ld a,(de)
  ld (hl),a
  ld a,c
  ld (de),a
  inc hl
  inc e
  djnz XCH
  ret
SWAPC:                  ; desenrollado: es lo que mas se ejecuta
  ld de,XS
  ld hl,$e090
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$9b
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$a0
  ld e,lo(XS)+13
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$ad
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$b0
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld h,$e1
  ld l,$00
  ld e,lo(XS)+33
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$0c
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$18
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$1f
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$64
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld l,$7c
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld de,XSP
  ld hl,$eb00
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  inc l
  inc e
  ld a,(de)
  ld c,(hl)
  ld (hl),a
  ld a,c
  ld (de),a
  ld hl,$e120
  ld a,($e130)
  or (hl)
  ld de,XSW+16
  ex de,hl
  or (hl)
  ld l,lo(XSW)
  or (hl)
  ex de,hl
  ld b,$20
  call nz,XCH
AUTHL:
  ld a,($e100)
  and 1
  ld (AUTH),a
  ret
ZERO:                   ; pone a 0 B bytes desde HL
  xor a
.l:
  ld (hl),a
  inc hl
  djnz .l
  ret

PASSE:                  ; fin de pasada. Sale 0 = otra pasada ya, 1 = esperar fotograma
  call PASSE2
  or a
  ret z
TARGS:                  ; prepara a quien apuntan los enemigos
  ld hl,($e10e)
  ld a,(XSPST)
  dec a
  jr nz,.solo
  ld de,(XSX)
  ld a,(PST)
  dec a
  jr nz,.otro
  ld a,l
  cp e
  jr c,.ok
  ex de,hl
.ok:
  ld (TL),hl
  ld (TR),de
  ld a,l
  add a,e
  rra
  ld (MID),a
  ld a,1
  ret
.otro:
  ex de,hl
.solo:
  ld (TL),hl
  ld (TR),hl
  ld a,1
  ret
PASSE2:
  ld a,(FOLLOW)
  or a
  jr nz,.wait
  call FINP
  ld hl,PASS
  ld a,(hl)
  xor 1
  ld (hl),a
  jr z,.wait
  ld a,(XSPST)
  or a
  jr z,.one
  call SWAPC
  call BEGP
  or a
  ret z
.one:
  xor a
  ld (PASS),a
.wait:
  ld a,1
  ret

PASSB:                  ; empieza el fotograma. Sale 0 = pasada normal, 1 = saltarla
  ld a,(FOLLOW)
  or a
  jr nz,FOLST
  ld a,($e099)
  or a
  call nz,LANDST
  call HUDT
  ld a,(FOLLOW)
  or a
  jr nz,FOLST
  ld a,($c000)
  cpl
  and 3
  ld hl,POLLK
  cp (hl)
  jr z,.k
  ld (hl),a
  call JOIN
.k:
  ld a,(PST)
  or a
  jr nz,BEG2
  call SWAPC
BEGP:                   ; antes de la pasada del cargado
  ld hl,OHIT
  ld a,(hl)
  or a
  jr z,BEG2
  ld (hl),0
  ld a,(PST)
  dec a
  jr nz,BEG2
  ld a,($e0a5)
  or a
  jr nz,BEG2
  inc a
  ld ($e0a5),a
  ld a,(XSPST)
  dec a
  jr nz,BDEAD
  call HIT1
BEG2:
  ld a,(PST)
  cp 2
  jr z,DYP
  xor a
  ret
BDEAD:                  ; no queda nadie en pie: muerte original
  ld sp,$ef98
  ld hl,$6730
  jp (hl)

FOLST:                  ; despegue/aterrizaje en formacion
  ld hl,DXL
  call TGX
  neg
  call STEP
  call TGX
  ld hl,$e10e
  add a,(hl)
  ld hl,XSX
  call STEPU
  call STEPU
  ld hl,$e10e
  ld a,(XSX)
  sub (hl)
  ld (DXO),a
  inc l
  ld a,(hl)
  ld hl,XSY
  call STEPU
  call STEPU
  ld a,(hl)
  ld hl,$e10f
  sub (hl)
  ld (DYO),a
  call HUDT
  xor a
  ret
STEPU:                  ; (HL) se acerca 1 a A, sin signo
  cp (hl)
  ret z
  jr c,.d
  inc (hl)
  ret
.d:
  dec (hl)
  ret
TGX:                    ; A = desplazamiento que le toca al otro (+/-18)
  ld a,($e100)
  rrca
  ld a,18
  ret nc
  ld a,$ee
  ret
STEP:                   ; (HL) se acerca 1 a A
  ld c,a
  sub (hl)
  ld a,c
  ret z
  sub (hl)
  jp m,.d
  inc (hl)
  ld a,c
  ret
.d:
  dec (hl)
  ld a,c
  ret

DYP:                    ; explosion del cargado mientras el otro sigue. Sale A=1
  ld hl,DCNT
  dec (hl)
  jr nz,.r
  call KILB
  ld ($eb0a),a
  ld ($eb0e),a
  ld hl,(DP)
  ld a,(hl)
  or a
  jr z,.end
  ld ($eb00),a
  inc hl
  ld a,(hl)
  ld ($eb04),a
  inc hl
  ld a,(hl)
  ld (DCNT),a
  inc hl
  ld (DP),hl
  ld a,$46
  ld ($eb01),a
  ld ($eb05),a
  ld hl,($e10e)
  ld a,l
  ld ($eb02),a
  ld ($eb06),a
  ld a,h
  sub 8
  ld ($eb03),a
  add a,$10
  ld ($eb07),a
.r:
  ld a,1
  ret
.end:
  ld hl,$eb00
  ld b,$10
  call ZERO
  call WKILL
  ld a,1
  ld (HUDF),a
  ld hl,$e101
  dec (hl)
  call nz,RESP
  ld a,($e101)
  or a
  jr nz,.r
  ld (PST),a
  jr .r

FINP:                   ; tras la pasada del cargado
  ld a,(PST)
  dec a
  ret nz
  ld hl,INV
  ld a,(hl)
  or a
  jr z,.b
  dec (hl)
  jr nz,.bl
  ld hl,$e0a5
  res 2,(hl)
  jr .b
.bl:
  and 4
  jr z,.b
  xor a
  ld ($eb02),a
  ld a,($e093)
  or a
  jr z,.b
  xor a
  ld ($eb06),a
.b:
  jp $2d55              ; vida extra del cargado

WKILL:                  ; quita las escoltas del cargado y libera sus sprites
  ld ix,$e120
  call .w
  ld ix,$e130
.w:
  ld a,(ix+0)
  and $83
  jr z,.z
  rlca
  jr nc,.f
  ld a,1
  ld (HADW),a
.f:
  ld a,(ix+11)
  or 2
  ld l,a
  ld h,$eb
  ld (hl),0
  call $6705
.z:
  xor a
  ld (ix+0),a
  ld ($e118),a
  inc a
  ld (ix+6),a
  ret
ARRW:                   ; hace volver a las escoltas
  ld hl,HADW
  ld a,(hl)
  or a
  ret z
  xor a
  ld (hl),a
  ld ($e120),a
  ld a,$40
  ld ($e130),a
  ld a,3
  ld ($e118),a
  ld hl,$e11f
  set 0,(hl)
  ret

BINIT:                  ; tabla de disparos del cargado
  ld ix,(BULP)
  ld c,0
.l:
  push ix
  pop hl
  ld b,$10
  call ZERO
  ld a,c
  add a,4
  ld (ix+11),a
  add a,a
  add a,$50
  ld (ix+8),a
  ld de,$10
  add ix,de
  ld a,c
  add a,4
  ld c,a
  cp $24
  jr nz,.l
BSLOT:                  ; huecos de sprite de los disparos de escolta
  ld ix,(BULP)
  ld de,$30
  add ix,de
  ld e,$10
  call ISP2
  ld hl,$6848
  jr z,.a
  ld hl,$8080
.a:
  ld b,6
.m:
  ld (ix+4),l
  ld (ix+5),h
  ld a,l
  add a,4
  ld l,a
  ld a,h
  add a,4
  ld h,a
  add ix,de
  djnz .m
  ret

LOOPS:                  ; rizos con que se empieza
  ld a,($e103)
  cp $20
  ld a,3
  ret c
  inc a
  ret
MOT0:                   ; movimiento y disparo a cero, avion recto
  ld hl,$e090
  ld b,8
  call ZERO
  ld hl,$e0a0
  ld b,6
  call ZERO
  ld ($e0a7),a
  ld (OHIT),a
  ld (INV),a
  ld hl,$e17c
  ld b,4
  call ZERO
  ld hl,$4e80
  ld ($e10c),hl
  ld hl,$2802
  ld a,l
  ld ($e0ad),a
  ld a,h
  ld ($e0ae),a
  call LOOPS
  ld ($e09b),a
  ld a,1
  ld (PST),a
  jp BINIT

RESP:                   ; reaparece junto al companero, con inmunidad
  call MOT0
  xor a
  ld (HADW),a
  ld ($e11f),a
  ld ($e164),a
  ld a,180
  ld (INV),a
  ld a,4
  ld ($e0a5),a
  ld hl,(XSX)
  ld a,h                ; el otro puede estar girando muy abajo
  cp $30
  jr nc,.y
  ld h,$30
.y:
  ld a,l
  cp $70
  ld b,$28
  jr c,.r
  ld b,$d8
.r:
  add a,b
  ld l,a
  ld ($e10e),hl
  jp $293a

NEWP:                   ; C = jugador (0/1): estado inicial en el cargado
  ld a,c
  ld ($e100),a
  ld hl,$e260
  ld de,$e048
  or a
  jr z,.a
  ld hl,$e180
  ld e,$50
.a:
  ld (BULP),hl
  inc a
  ld ($e0a6),a
  ex de,hl
  ld b,8
  call ZERO
  ld ($e120),a
  ld ($e130),a
  ld ($e118),a
  ld ($e11f),a
  ld ($e164),a
  ld (HADW),a
  ld (INV),a
  inc a
  ld (PST),a
  ld (SIGN),a
  ld a,($c003)
  ld c,a
  rlca
  rlca
  and 3
  ld e,a
  ld d,0
  ld hl,$7880
  add hl,de
  ld a,(hl)
  ld ($e101),a
  ld hl,$0800
  bit 4,c
  jr nz,.b
  ld hl,1
.b:
  ld ($e110),hl
  ret

START2:                 ; comienzo de partida
  ld a,1
  ld ($e0a6),a
  ld (PST),a
  ld (SIGN),a
  xor a
  ld (TWOP),a
  ld (XSPST),a
  ld (HADW),a
  ld (INV),a
  ld (POLLK),a
  ld hl,$e260
  ld (BULP),hl
  ld hl,$e001
  bit 1,(hl)
  ret z
  ld (hl),$81
  ld a,8
  ld (TWOP),a
  call SWAPC
  ld c,1
  call NEWP
  jp SWAPC

CVW:                    ; al empezar fase: escoltas en espera de volver
  ld hl,$e120
  ld a,($e130)
  or (hl)
  rlca
  jr nc,.n
  ld a,1
  ld (HADW),a
.n:
  xor a
  ld (hl),a
  ld ($e130),a
  ld ($e118),a
  ld (INV),a
  ret

STAGE:                  ; comienzo de fase o de tramo
  xor a
  ld (PASS),a
  ld (OHIT),a
  ld (FOLLOW),a
  ld h,a
  ld l,a
  ld (DXL),hl
  ld (DXO),hl
  call AUTHL
  ld a,(TWOP)
  or a
  jr nz,.t
  ld hl,$e260
  ld (BULP),hl
  ret
.t:
  call CLRV
  call CVW
  ld a,($e100)
  and $20
  ld b,a
  ld hl,XS100
  ld a,(hl)
  and $df
  or b
  ld (hl),a
  call SWAPC
  call CVW
  call SWAPC
  ld a,(XSPST)
  or a
  ret z
  call LOOPS
  ld (XS+8),a
  ld a,1
  ld (FOLLOW),a
  call TGX
  ld (DXO),a
  neg
  ld (DXL),a
  ret
CLRV:                   ; sprites del otro y de escoltas de P2 fuera
  ld hl,XSP
  ld b,$10
  call ZERO
  ld hl,WB2
  ld b,$18
  jp ZERO

GOB:                    ; acaba el despegue: cada uno con su mando
  call BSLOT
  call ARRW
  ld a,(FOLLOW)
  or a
  ret z
  ld hl,($e10e)
  ld a,(DXO)
  add a,l
  ld e,a
  ld d,h
  push hl
  push de
  call SWAPC
  call MOT0
  pop de
  ld ($e10e),de
  call ARRW
  call $293a
  call SWAPC
  pop hl
  ld a,(DXL)
  add a,l
  ld ($e10e),a
  xor a
  ld (FOLLOW),a
  ld (DXL),a
  inc a
  ld (HUDF),a
  jp $293a

LANDST:                 ; empieza el aterrizaje: guia el cargado, el otro va en formacion
  ld a,(PST)
  dec a
  call nz,SWAPC
  xor a
  ld (INV),a
  ld (PASS),a
  ld (OHIT),a
  ld hl,$e0a5
  res 2,(hl)
  ld a,(XSPST)
  or a
  ret z
  cp 2
  jr nz,.v
  ld hl,XSLIV
  dec (hl)
  jr nz,.v
  xor a
  ld (XSPST),a
  ld hl,XSP
  ld b,$10
  call ZERO
  ld (HTICK),a
  ld a,1
  ld (HUDF),a
  ret
.v:
  ld a,1
  ld (XSPST),a
  ld (HUDF),a
  call SWAPC
  call WKILL
  ld a,($e09b)
  push af
  call MOT0
  pop af
  ld ($e09b),a
  call SWAPC
  call CLRV
  ld hl,($e10e)
  ld de,(XSX)
  ld a,e
  sub l
  ld (DXO),a
  ld a,d
  sub h
  ld (DYO),a
  ld a,1
  ld (FOLLOW),a
  ret

BOSSB:                  ; jefe grande: se retiran las escoltas de los dos
  call WKILL
  call SWAPC
  call WKILL
  call SWAPC
  ld a,2
  ld ($e9a6),a
  ret

DTH0:                   ; han caido los dos (o el unico que quedaba)
  xor a
  ld (FOLLOW),a
  ld (PASS),a
  ld (OHIT),a
  ld (DXL),a
  ld ($e093),a
  call SWAPC
  call WKILL
  call SWAPC
  call CLRV
  ld a,$46
  ld ($e10d),a
  ld a,(XSPST)          ; fuera el GAME OVER lateral: ahora va el grande
  or a
  ret nz
  ld a,($e100)
  rrca
  ld hl,$d040
  jr c,.s
  ld hl,$d2a0
.s:
  ld de,$20
  ld b,9
.b:
  ld (hl),$30
  add hl,de
  djnz .b
  ret
DTH1:                   ; reparto de vidas tras la explosion
  xor a
  ld (XS+42),a
  ld (XS+43),a
  ld (XSHAD),a
  ld (HADW),a
  ld hl,XSPST
  ld a,(hl)
  or a
  jr z,.l
  ld (hl),1
  ld a,(XSLIV)
  dec a
  ld (XSLIV),a
  jr nz,.l
  ld (hl),a
.l:
  ld a,($e101)
  dec a
  ret nz
  ld a,(XSPST)
  or a
  ret z
  xor a
  ld (PST),a
  ld ($e101),a
  call SWAPC
  ld hl,$e100
  res 5,(hl)
  inc l
  inc (hl)
  ret

JOIN:                   ; A = START recien pulsados. Entra el que falta si hay credito
  ld c,0
  rrca
  jr c,.k
  rrca
  ret nc
  inc c
.k:
  ld a,($e100)
  and 1
  cp c
  ret z
  ld a,(TWOP)
  or a
  jr z,.f
  ld a,(XSPST)
  or a
  ret nz
.f:
  ld a,($e099)
  ld hl,$e098
  or (hl)
  ret nz
  ld a,(PST)
  dec a
  ret nz
  ld a,($e0a5)
  rrca
  ret c
  ld hl,($e010)
  ld a,l
  or h
  ret z
  push bc
  ld hl,$78c4
  call $1216
  ld a,(TWOP)
  or a
  call z,CLRV
  ld a,8
  ld (TWOP),a
  ld hl,$e001
  set 7,(hl)
  call SWAPC
  pop bc
  call NEWP
  call RESP
  ld c,$0a
  ld a,($e100)
  or a
  jr z,.s
  ld c,$0f
.s:
  call $1314
  call SWAPC
  ld a,1
  ld (HUDF),a
  ld c,8
  call $1178
  xor a
  ret

; ---- marcador inferior a dos: icono, vidas y rizos de cada uno
HUDT:
  ld hl,HUDF
  ld a,(hl)
  or a
  jr nz,HUD
  ld a,(XSPST)
  or a
  ret nz
  ld hl,HTICK
  inc (hl)
  ld a,(hl)
  and $1f
  ret nz
HUD:
  xor a
  ld (HUDF),a
  ld hl,$d49f            ; 1UP y 2UP resaltados
  call .hl
  ld hl,$d73f
  call .hl
  ld a,($e100)
  rrca
  ld hl,XS+8
  ld de,$e09b
  jr c,.x
  ex de,hl
.x:                     ; HL = rizos de P1, DE = de P2 (en el almacen todo esta a distancias distintas)
  push de
  ld de,$d040
  ld bc,$0020
  call .side
  pop hl
  ld de,$d3a0
  ld bc,$ffe0
.side:
  ld a,(hl)             ; rizos
  push af
  ld a,h
  cp $e0
  ld a,(PST)
  ld hl,($e100)
  jr z,.v
  ld a,(XSPST)
  ld hl,(XS100)
.v:                     ; A = estado, H = vidas
  or a
  jr z,.out
  ld a,h
  dec a
  cp 10
  jr c,.v9
  ld a,9
.v9:
  ld h,a
  bit 7,b
  jr nz,.r
  ld a,$40
  ld l,$32
  call .c
  ld a,h
  ld l,$32
  call .c
  jr .rr
.r:
  ld a,h
  ld l,$30
  call .c
  ld a,$40
  ld l,$30
  call .c
.rr:
  pop af
  ld h,a
  ld l,7
.rl:
  ld a,h
  or a
  ld a,$30
  jr z,.b
  dec h
  ld a,$68
.b:
  push hl
  ld l,5
  call .c
  pop hl
  dec l
  jr nz,.rl
  ld a,$30
  call .c
  jr .c
.c:                     ; A = letra, L = color en DE; avanza BC
  ex de,hl
  ld (hl),a
  set 2,h
  ld (hl),e
  res 2,h
  add hl,bc
  ex de,hl
  ret
.out:
  pop af
  ld hl,TGOV
  ld a,(HTICK)
  and $20
  jr z,.t
  ld a,($e010)
  push bc
  ld c,a
  ld a,($e011)
  or c
  pop bc
  jr z,.t
  ld hl,TPUS
.t:
  bit 7,b
  ld b,9
  jr z,.t1
  ld de,$d2a0
.t1:
  ld a,(hl)
  inc hl
  cp $ff
  jr nz,.t2
  ld a,d                ; numero del jugador segun el lado
  cp $d2
  ld a,1
  jr c,.t2
  inc a
.t2:
  push hl
  push bc
  ld bc,$0020
  ld l,0
  call .c
  pop bc
  pop hl
  djnz .t1
  ret
.hl:
  ld de,$20
  ld b,3
.h1:
  ld (hl),$19
  add hl,de
  djnz .h1
  ret
TGOV:
  db $10,$0a,$16,$0e,$30,$18,$1f,$0e,$1b
TPUS:
  db $19,$1e,$1c,$11,$30,$ff,$1e,$19,$30

BON1:                   ; premio de fin de fase para los dos
  push hl
  call $12d1
  pop hl
BONO:                   ; lo mismo para el otro, si juega
  ld a,(TWOP)
  or a
  ret z
  ld a,(XSPST)
  or a
  ret z
  ld a,($e100)
  cpl
  and 1
  ld (AUTH),a
  call $12d1
  jp AUTHL
BONR:                   ; rizos sobrantes: si el guia no tiene, los del otro
  ld a,($e09b)
  or a
  ret nz
  ld a,(TWOP)
  or a
  ret z
  ld a,(XS+8)
  ret
BON2:
  ld a,(TWOP)
  or a
  jp z,$12d1
  push hl
  ld a,($e09b)
  ld ($e76c),a
  or a
  call nz,$12d1
  pop hl
  ld a,(XS+8)
  ld ($e76c),a
  or a
  jr nz,BONO
  ret

FILLA:                  ; el letrero final repinta de rojo la esquina: icono y vidas de P2
  call $2ccc
  ld a,(TWOP)
  or a
  ret z
  ld a,$30
  ld ($d7a0),a
  ld ($d780),a
  ret
ENDG1:
  call ENDF
  jp $1222
ENDG:
  call ENDF
  jp $02a7
ENDF:                   ; pantallas finales: se acabo la formacion
  ld a,(TWOP)
  or a
  ret z
  xor a
  ld (FOLLOW),a
  ld (DXL),a
  jp CLRV

; ---- autor de cada baja. La tarea del jugador puede interrumpir a la de enemigos y cambiar el cargado, asi que el autor
;      sale de la bala (IY) y los puntos se dan con las interrupciones cerradas
PTSH:                   ; HL = puntos, IX = enemigo, IY = bala
  ld a,(TWOP)
  or a
  jp z,$12d1
  di
  push hl
  push iy
  pop de
  ld a,d
  cp $e3
  jr nc,.choque
  cp $e1
  jr z,.p2
  ld a,e
  cp $60
  jr c,.p2
  xor a
  jr .g
.p2:
  ld a,1
  jr .g
.choque:                ; murio al chocar: es de quien se ha llevado el golpe
  ld a,(OHIT)
  ld hl,$e100
  xor (hl)
  and 1
.g:
  call KADR
  ld (hl),a
PTSA:
  ld (AUTH),a
  pop hl
  call $12d1
  call AUTHL
  ei
  ret
PTSF:                   ; premio de la formacion: para quien derribo el ultimo
  ld a,(TWOP)
  or a
  jp z,$12d1
  di
  push hl
  call KADR
  ld a,(hl)
  jr PTSA
KADR:                   ; HL = casilla del enemigo IX en la tabla de autores (ED58-ED87, pila de la tarea 11, sin uso)
  push ix
  pop hl
  add hl,hl
  add hl,hl
  add hl,hl
  add hl,hl
  ld l,h
  ld h,a
  ld a,l
  add a,$18
  ld l,a
  ld a,h
  ld h,$ed
  ret
