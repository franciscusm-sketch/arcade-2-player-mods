; ============================================================================
; R-TYPE (rtype, World, Irem M72) - 2 jugadores simultaneos
; Codigo nuevo. Lo monta build.py (parches, copia del codigo del jugador, sumas).
;  - CERCA: rutinas del segmento 0040 (hueco 0040:FC56)
;  - LEJOS: segmento S2, justo detras de la copia del codigo del jugador (1BCC-4FD1)
;    recolocada para P2, que vive en S2 con los MISMOS desplazamientos.
; ============================================================================
        cpu 186
        bits 16
        [map symbols rt2p.map]
S2      equ 0x2935
D       equ 0x3100              ; bloque de P2 = bloque de P1 + D  (10..51F)
; --- RAM nueva (3110-37FF; el juego no usa nada de 3098 a la pila) ---
MP      equ 0x3700              ; 1 = partida a dos
P2RUN   equ 0x3701              ; 1 = correr los objetos de P2
WHO     equ 0x3702              ; ultimo que toco un objeto o pego a algo
CTN     equ 0x3704              ; viene de CONTINUE
DOOM    equ 0x3705              ; los dos caidos: no hay reapariciones
DEADP   equ 0x3706              ; [2] caido y vida ya descontada
TMR     equ 0x3708              ; [2] palabra: espera para reaparecer
INV     equ 0x370c              ; [2] palabra: inmunidad
IM1     equ 0x3710              ; inmune este fotograma, P1 / P2
IM2     equ 0x3711
FC3P2   equ 0x3712              ; copia de 2FC3 para P2
TMODE   equ 0x3713              ; 1 = elegir objetivo en cada objeto
TG      equ 0x3714              ; "jugador objetivo": TG+4 = x, TG+8 = y
IN2     equ 0x3721              ; 3721-3726 = 2F21-2F26 de P2
RANK2   equ 0x372e
AUT     equ 0x3740              ; [96] autor del ultimo golpe a cada objeto (FF = nadie)
ENSBP   equ 0x3826
OBJT    equ 0x3830              ; [96] a quien mira cada objeto; se revisa cada 8 fotogramas
REJ     equ 0x3804              ; rejilla de lo que choca: 16 columnas de 32 puntos, un bit por cada 16 de alto
THI2    equ 0xef60              ; tablas en 1000:EF60: bits 0..n, y bits n..15
TLO2    equ 0xef80
TB2     equ 0xefa0              ; bits n y n+1
SLIST   equ 0x37a0              ; disparos vivos de los dos (hasta 48 palabras y un 0)
; --- RAM original ---
LIV1    equ 0x2f32
LIV2    equ 0x2f3a
ALIVE   equ 0x2027              ; estado "volando" de la nave
RESPT   equ 90
INVT    equ 180

; ============================================================================
section CERCA start=0 align=1 vstart=0xfc56
; bucle de objetos (0040:0263)
nLOOP:  cmp word [MP],0
        jne .m
        mov ax,[0x24]
        mov [TG+4],ax
        mov ax,[0x28]
        mov [TG+8],ax
        mov bp,0x540
.a:     push bp
        call word [bp]
        pop bp
        mov ax,[bp+0x1c]
        cmp ax,-1
        je .e
        mov bp,ax
        jmp .a
.e:     cmp byte [P2RUN],0
        je .f
        call S2:H_SPR
        jnc .f
        jmp 0x27a
.f:     jmp 0x277
.m:     call S2:POST
        mov bp,0x540
        jmp .a

; objetivo del objeto bp: a dos, el mas cercano. Solo se calcula cuando alguien lo pregunta
nENS:   cmp byte [TMODE],0
        jne .m
.z:     ret
.m:     cmp bp,[ENSBP]          ; ya calculado para este objeto
        je .z
        mov [ENSBP],bp
        call S2:H_ENS
        ret
%macro ST 2+                    ; sustituye en los enemigos a las lecturas de [24] y [28]
%1:     call nENS
        %2
        ret
%endmacro
ST sMX, mov ax,[TG+4]
ST sMY, mov ax,[TG+8]
ST sCX, cmp ax,[TG+4]
ST sCY, cmp ax,[TG+8]
ST sSX, sub ax,[TG+4]
ST sSY, sub ax,[TG+8]
ST sAX, add ax,[TG+4]
ST sAY, add ax,[TG+8]
ST sKX, mov cx,[TG+4]
ST sKY, mov cx,[TG+8]
ST sBX, mov bx,TG

; --- choques: primero contra lo de P1 y, a dos, contra lo de P2 -------------
n485:   mov si,0x56             ; la nave
        call 0xf488
        jc nret
        cmp byte [MP],0
        je nret
        mov si,D+0x56
        jmp 0xf488
nret:   ret
nretf:  retf
nPRIV:  mov si,0x56             ; force de P1 contra nave de P1
        jmp 0xf488
n76:    mov si,0x76             ; force
        call 0xf578
        jc nret
        cmp byte [MP],0
        je nret
        mov si,D+0x76
        jmp 0xf578
%macro CHK 3                    ; nombre, si, continuacion del original
n%1:    mov si,%2
        call %3
        jc nhit0
        cmp byte [MP],0
        je nret
        call p%1
        jc nhit1
        ret
%endmacro
CHK 493,0x76,0xf496
CHK 49b,0x136,0xf49e
nhit0:  cmp byte [MP],0
        je .x
        push ax
        mov al,0
        jmp nhit
.x:     stc
        ret
nhit1:  push ax
        mov al,1
nhit:   push bx
        mov [WHO],al
        mov bx,bp
        sub bx,0x540
        shr bx,6
        mov [bx+AUT],al
        pop bx
        pop ax
        stc
        ret
CHK 4aa,0xf6,0xf4ad
CHK 4bf,0xb6,0xf4c2
CHK 525,0xb6,0xf528
CHK 548,0x4d6,0xf54b
; ax = borde derecho y cx = izquierdo del objeto bp con la caja es:[bx]
nXX:    mov cx,[bp+4]
        mov ax,[es:bx+2]
        or ax,ax
        jns .a
        xor ax,ax
.a:     add ax,cx
        cmp word [es:bx],0
        jg .b
        add cx,[es:bx]
.b:     ret
; filtro previo de los choques de un enemigo (F694, F6DA, F75F, F7E4, F7F1): si no
; hay nada de los jugadores en su zona, CF=0 y se salta todas las comprobaciones
nQ:     cmp word [bp+4],0x2b4
        jae .r
        cmp byte [MP],0
        je .s
        call S2:H_Q
        ret
.s:     stc
.r:     ret
; disparos: a dos se usa la lista de los que estan vivos (la hace POST)
n560:   mov si,0x176
        cmp byte [MP],0
        jne .m
        jmp 0xf563
.m:     call nXX
        push di
        mov di,SLIST
.l:     mov si,[di]
        inc di
        inc di
        or si,si
        jz .n
        cmp ax,[si+2]           ; descarte por x: casi todos se van aqui
        jb .l
        cmp cx,[si+4]
        jae .l
        test byte [si+1],0xff
        jz .l
        push ax
        call 0xf578
        pop ax
        jnc .l
        pop di
        cmp si,D
        jb nhit0
        jmp nhit1
.n:     pop di
        ret
p493:   mov si,D+0x76
        call 0xf578
        jc pret
p49b:   mov si,D+0x136
        call 0xf578
        jc pret
        mov si,D+0x156
        jmp 0xf578
p4aa:   mov si,D+0xf6
        call 0xf578
        jc pret
        mov si,D+0x116
        jmp 0xf578
pret:   ret
p525:   mov si,D+0xb6
        jmp 0xf528
p548:   mov si,D+0x4d6
        jmp 0xf54b
p4bf:   mov si,D+0xb6           ; misiles de P2: golpe y busqueda de blanco
        call 0xf528             ; (pone a 0 el golpe y vuelve con CF=1)
        jc pret
        mov si,D+0xa8
        cmp word [si+0xc],0
        jne .b
        cmp [D+0xd4],bp
        je .n
        call 0xf578
        jc .l
.b:     add si,0x20
        cmp word [si+0xc],0
        jne .n
        cmp [D+0xb4],bp
        je .n
        call 0xf578
        jc .l
.n:     clc
        ret
.l:     mov [si+0xc],bp
        clc
        ret
n50c:   mov si,0xb4             ; el enemigo muere: sueltan el blanco los 4 misiles
        call .q
        cmp byte [MP],0
        je nret
        mov si,D+0xb4
.q:     cmp [si],bp
        jne .r
        mov word [si],0
.r:     cmp [si+0x20],bp
        jne .s
        mov word [si+0x20],0
.s:     ret
; encolar tarea: si son puntos, apunta de quien
n384:   cmp cx,0xe8bd
        je .s
.o:     mov ax,[0x2eda]
        jmp 0x387
.s:     cmp byte [MP],0
        je .o
        push bx
        call naut
        call .o
        pop bx
        ret
naut:   mov bx,bp               ; bx = autor (0/1) segun el objeto bp
        sub bx,0x540
        shr bx,6
        mov bl,[bx+AUT]
        cmp bl,0xff
        jne .k
        mov bl,[WHO]
.k:     xor bh,bh
        ret
n3ec:   mov si,bp               ; borrar objeto: olvida el autor
        sub si,0x540
        shr si,6
        mov byte [si+AUT],0xff
        mov byte [si+OBJT],0xff
        mov si,[bp+0x1a]
        jmp 0x3ef
nGX:    push bx                 ; posicion del dueno del objeto
        call nown
        mov ax,[bx+0x24]
        pop bx
        ret
nGY:    push bx
        call nown
        mov ax,[bx+0x28]
        pop bx
        ret
nown:   call naut
        dec bx
        jz .p2
        xor bx,bx
        ret
.p2:    mov bx,D
        ret
nGAU:   cmp byte [MP],0         ; barra BEAM (0040:4FD2)
        jne .m
        push ds
        mov bx,0xd000
        jmp 0x4fd6
.m:     call S2:H_GAU
        ret
s27cc:  call S2:f27cc           ; objetos sueltos creados por P2
        ret
s30b6:  call S2:f30b6
        ret
s4eaf:  call S2:f4eaf
        ret
; balas y demas cajas pequenas contra las naves: descarte por distancia
n485b:  cmp byte [MP],0
        jne .m
        jmp n485
.m:     mov cx,0x30
        mov dx,0x60
        mov si,0x24
        call .q
        jc .r
        mov si,D+0x24
.q:     mov ax,[bp+4]
        sub ax,[si]
        add ax,0x30
        cmp ax,0x60
        ja .n
        mov ax,[bp+8]
        sub ax,[si+4]
        add ax,0x30
        cmp ax,0x60
        ja .n
        add si,0x32
        jmp 0xf488
.n:     clc
.r:     ret
nEND:
; 0040:10FA, la partida (10FC-1124 era codigo muerto)
section PLAY follows=CERCA align=1 vstart=0x10fa
        call S2:H_PLAY
        jc .m
        jmp 0x1125
.m:     test al,al
        jz .r
        jmp 0x1191
.r:     ret
; pedir paleta (0040:51EE): busqueda rapida de una ya en uso
n51ee:  mov bx,0x2132
        mov cx,16
.l:     cmp al,[bx]
        je .s
        dec bx
        dec bx
        loop .l
        mov bx,0x2132
        jmp 0x51f1
.s:     jmp 0x521b
PLAYE:

; fundidos de paleta (0040:5360 y 540E): mismo resultado, la mitad de ciclos
section FUND follows=PLAY align=1 vstart=0x5360
        xor cx,cx
FK:      push es
        mov dx,0x3b00
        mov es,dx
        mov dx,[0x2eb6]
        and dx,[bp+8]
        jne FOUT
        mov ah,0
        shl ax,4
        mov si,ax
        add ax,ax
        add si,ax
        add si,cx
        mov ax,dx               ; 0
        mov di,[bp+0xa]
        mov cx,16
FC:     es lodsb
        cmp ax,[bx]
        jne X1
R1:    es lodsb
        cmp ax,[bx+0x200]
        jne X2
R2:     es lodsb
        cmp ax,[bx+0x400]
        jne X3
R3:     inc bx
        inc bx
        loop FC
        mov [bp+2],dx
        mov word [bp+6],1
        dec word [bp+0xa]
        jne FOUT
        inc word [bp+0xa]
        or dx,dx
        jne FOUT
        and word [bp],0xff
FOUT:   pop es
        ret
FUNDE:
section FUN2 follows=FUND align=1 vstart=0x540e
        mov cx,0x2400
        jmp 0x5362
X1:    jb .d1
        sub ax,[bx]
        cmp ax,di
        jb R1
        inc word [bx]
        inc dx
        jmp R1
.d1:    dec word [bx]
        inc dx
        jmp R1
X2:     jb .d2
        sub ax,[bx+0x200]
        cmp ax,di
        jb .q2
        inc word [bx+0x200]
        inc dx
.q2:    jmp R2
.d2:    dec word [bx+0x200]
        inc dx
        jmp .q2
X3:     jb .d3
        sub ax,[bx+0x400]
        cmp ax,di
        jb .q3
        inc word [bx+0x400]
        inc dx
.q3:    jmp R3
.d3:    dec word [bx+0x400]
        inc dx
        jmp .q3
FUN2E:

; decorado bajo un punto (0040:1EB5), sin llamadas ni pila: mismo resultado.
; Va en el hueco de 0040:50CA (rutina de depuracion que nadie llama). La copia de P2 usa la de S2
%macro DECOR 0
        push ds
        mov bx,[0x2ec1]
        mov ax,bx
        and ax,7
        add ax,[bp+4]
        sub ax,0x140
        shr ax,1
        and al,0xfc
        shr bx,1
        and bx,0xfc
        add bx,ax
        add bx,0x1020
        and bx,0x10ff
        mov ax,0x17f
        sub ax,[bp+8]
        jae %%a
        xor ax,ax
%%a:    and al,0xf8
        shl ax,5
        add bx,ax
        and bx,0x3fff
        mov di,[0x2ec9]
        mov ax,di
        and ax,7
        add ax,[bp+4]
        sub ax,0x140
        shr ax,1
        and al,0xfc
        shr di,1
        and di,0xfc
        add di,ax
        add di,0x1020
        and di,0x10ff
        mov ax,[0x2ecd]
        mov cx,ax
        and ax,7
        add ax,0x17f
        sub ax,[bp+8]
        jae %%b
        xor ax,ax
%%b:    and al,0xf8
        shl ax,5
        add di,ax
        shl cx,5
        and cx,0x3f00
        add di,cx
        and di,0x3fff
        mov ax,0xd800
        mov ds,ax
        mov cx,[di]
        and cx,0xfff
        mov ax,0xd000
        mov ds,ax
        mov ax,[bx]
        and ax,0xfff
        pop ds
        ret
%endmacro
section DECO follows=FUN2 align=1 vstart=0x50ca
nDEC:   DECOR
DECOE:

; ============================================================================
section LEJOS follows=DECO align=1 vstart=0x4fd2
%macro CALL0 1                  ; llamada cercana a una rutina del segmento 40
        push cs
        push word %%r
        push word nretf
        jmp 0x40:%1
%%r:
%endmacro
; puentes para la copia del jugador
%macro TH 1
t%1:    CALL0 0x%1
        ret
%endmacro
TH 303
TH 3a6
TH 3ec
TH 51ee
TH 523e
TH ede9
t672:   test ax,0x8000
        jne .n
        add [bp+3],ax
        jnc .r
        inc byte [bp+5]
.r:     ret
.n:     add [bp+3],ax
        jc .r
        dec byte [bp+5]
        ret
t689:   test ax,0x8000
        jne .n
        add [bp+7],ax
        jnc .r
        inc byte [bp+9]
.r:     ret
.n:     add [bp+7],ax
        jc .r
        dec byte [bp+9]
        ret
tf485:  mov si,D+0x56           ; force de P2 contra nave de P2
        test byte [si+1],0xff
        jne .c
        CALL0 0xf578
        ret
.c:     clc
        ret
f27cc:  call 0x27cc
        retf
f30b6:  call 0x30b6
        retf
f4eaf:  call 0x4eaf
        retf

tDEC:   DECOR
; paleta de la force y los bits de P2: la suya si sobran huecos; si no, la comun
tFOR:   push si
        push cx
        mov si,0x2114
        mov cx,16
        xor bl,bl
.l:     mov ah,[si]
        cmp ah,0x6d
        je .si
        cmp ah,0xff
        jne .n
        inc bx
.n:     inc si
        inc si
        loop .l
        cmp bl,3
        jb .no
.si:    mov al,0x6d
.no:    pop cx
        pop si
        jmp t51ee
%macro RETA 1                   ; volver a otra direccion del segmento 40
        add sp,2
        push word %1
        retf
%endmacro

; ---- arranque: el programa de sonido ocupa solo hasta 2AF02; el resto era FF
H_BOOT: mov cx,0x5781
.a:     movsb
        inc si
        loop .a
        push ax
        mov al,0xff
        mov cx,0x8000-0x5781
        rep stosb
        pop ax
        retf

; ---- mando de P2 (0040:01BC). Conserva ax
H_IN:   cmp byte [P2RUN],0
        je .r
        push ax
        mov al,ah
        mov [IN2],al
        mov bl,al
        mov ah,[IN2+1]
        xor ah,al
        mov al,ah
        and ah,[IN2+1]
        mov [IN2+3],ah
        and al,[IN2]
        mov [IN2+2],al
        mov [IN2+1],bl
        mov byte [IN2+5],0
        mov al,[IN2+4]
        mov ah,[IN2]
        and ah,0xf
        cmp al,ah
        je .q
        mov [IN2+4],ah
        mov [IN2+5],ah
.q:     pop ax
.r:     retf

; ---- antes de los objetos fijos (0040:0251)
H_PRE:  mov al,[0x2fc6]
        mov [IM1],al
        cmp byte [P2RUN],0
        je .f
        mov [IM2],al
        cmp byte [MP],0
        je .f
        cmp word [INV],0
        je .b
        dec word [INV]
        mov byte [IM1],0xff
.b:     cmp word [INV+2],0
        je .f
        dec word [INV+2]
        mov byte [IM2],0xff
.f:     mov bp,0x20
        mov cx,0x28
        retf

; ---- despues de los de P1: los de P2, dificultad y objetivo
POST:   cmp byte [P2RUN],0
        je .t
        mov bp,D+0x20
        mov cx,0x28
.l:     push cx
        push bp
        call word [bp]
        pop bp
        pop cx
        add bp,0x20
        loop .l
        cmp word [D+0x20],ALIVE
        jne .t
        mov al,[RANK2]
        cmp word [0x20],ALIVE
        jne .k
        cmp al,[0x2f2e]
        jbe .t
.k:     mov [0x2f2e],al
.t:     mov byte [TMODE],0
        cmp byte [MP],0
        je .p1
        cmp word [D+0x20],ALIVE
        jne .no2
        cmp word [0x20],ALIVE
        jne .p2
        mov byte [TMODE],1
        mov word [ENSBP],0
.p1:    mov ax,[0x24]
        mov dx,[0x28]
        jmp .s
.no2:   cmp byte [0x10],0       ; nadie mas: el que este explotando, o el ultimo sitio
        jne .p1
        cmp byte [D+0x10],0
        je .s2
.p2:    mov ax,[D+0x24]
        mov dx,[D+0x28]
.s:     mov [TG+4],ax
        mov [TG+8],dx
.s2:    cmp byte [MP],0
        je .fin
        push es
        mov ax,ds
        mov es,ax
        cld
        xor ax,ax
        mov di,REJ
        mov cx,16
        rep stosw
        pop es
        mov cx,NFIJ             ; naves, force, bits, rayo, misiles
        xor di,di
.x:     mov si,[cs:di+FIJOS]
        inc di
        inc di
        push cx
        push di
        call .z
        add si,D
        call .z
        pop di
        pop cx
        loop .x
        mov si,0xa8             ; zona de busqueda de los misiles sin blanco
        call .h
        mov si,0xc8
        call .h
        mov si,D+0xa8
        call .h
        mov si,D+0xc8
        call .h
        mov di,SLIST
        mov si,0x176
        call .q
        mov si,D+0x176
        call .q
        mov word [di],0
.fin:   retf
.q:     mov cx,24
.a:     cmp byte [si+1],0
        jne .v
.c:     add si,0x20
        loop .a
        ret
.v:     mov [di],si
        inc di
        inc di
        mov bx,[si+2]
        mov ax,[si+4]
        sub ax,bx
        cmp ax,0x20
        ja .g                   ; caja grande
        sub bx,0x100
        cmp bx,0x1ff
        ja .g
        mov bp,[si+6]
        mov ax,[si+8]
        sub ax,bp
        cmp ax,0x10
        ja .g
        sub bp,0x80
        cmp bp,0xff
        ja .g
        shr bx,4
        and bl,0x1e
        shr bp,3
        and bp,0x1e
        mov ax,[es:bp+TB2]
        or [bx+REJ],ax
        or [bx+REJ+2],ax
        jmp .c
.g:     push cx
        push di
        call .z
        pop di
        pop cx
        jmp .c
.h:     cmp word [si+0xc],0
        jne .y
; marca en la rejilla la caja [si+2..si+8]
.z:     mov ax,[si+4]
        sub ax,0x100
        js .y                   ; fuera, o en reposo
        mov cx,[si+2]
        mov dx,[si+8]
        mov bx,[si+6]
        call CELDA
        jc .y
.m:     or [bx],dx
        inc bx
        inc bx
        cmp bx,ax
        jbe .m
.y:     ret
; ax = x derecha-100h, cx = x izquierda, dx = y alta, bx = y baja (es = 1000)
; -> dx = bits de alto, bx..ax = columnas de la rejilla. CF=1 si esta fuera
CELDA:  cmp ax,0x1ff
        jbe .a
        mov ax,0x1ff
.a:     sub cx,0x100
        jns .b
        xor cx,cx
.b:     cmp cx,0x1ff
        ja .no
        sub dx,0x80
        js .no
        cmp dx,0xff
        jbe .c
        mov dx,0xff
.c:     sub bx,0x80
        jns .d
        xor bx,bx
.d:     cmp bx,0xff
        ja .no
        shr bx,3
        and bx,0x1e
        shr dx,3
        and dx,0x1e
        xchg bx,dx
        mov bx,[es:bx+THI2]
        xchg bx,dx
        and dx,[es:bx+TLO2]
        shr ax,4
        and ax,0x1e
        add ax,REJ
        shr cx,4
        and cx,0x1e
        mov bx,cx
        add bx,REJ
        clc
        ret
.no:    stc
        ret
; objetivo del objeto bp: el mas cercano
H_ENS:  push ax
        push bx
        mov bx,bp
        sub bx,0x540
        shr bx,6
        mov ax,[0x2eb6]
        add ax,bx
        test al,7
        jz .n
        mov al,[bx+OBJT]
        cmp al,1
        ja .n
        jmp .s
.n:     push dx
        push cx
        mov ax,[0x24]
        sub ax,[bp+4]
        cwd
        xor ax,dx
        mov cx,ax
        mov ax,[0x28]
        sub ax,[bp+8]
        cwd
        xor ax,dx
        add cx,ax
        mov ax,[D+0x24]
        sub ax,[bp+4]
        cwd
        xor ax,dx
        sub cx,ax
        mov ax,[D+0x28]
        sub ax,[bp+8]
        cwd
        xor ax,dx
        cmp cx,ax
        mov al,0
        jle .k
        inc ax
.k:     mov [bx+OBJT],al
        pop cx
        pop dx
.s:     cmp al,0
        jne .p2
        mov ax,[0x24]
        mov bx,[0x28]
        jmp .c
.p2:    mov ax,[D+0x24]
        mov bx,[D+0x28]
.c:     mov [TG+4],ax
        mov [TG+8],bx
        pop bx
        pop ax
        retf
; hay algo cerca del enemigo bp, con caja es:[di]? CF=1 si puede haberlo
H_Q:    mov cx,[bp+4]
        mov ax,[es:di+2]
        or ax,ax
        jns .a
        xor ax,ax
.a:     add ax,cx
        sub ax,0x100
        js .n
        cmp word [es:di],0
        jg .b
        add cx,[es:di]
.b:     mov bx,[bp+8]
        mov dx,[es:di+6]
        or dx,dx
        jns .c
        xor dx,dx
.c:     add dx,bx
        cmp word [es:di+4],0
        jg .d
        add bx,[es:di+4]
.d:     call CELDA
        jc .n
.l:     test [bx],dx
        jnz .s
        inc bx
        inc bx
        cmp bx,ax
        jbe .l
.n:     clc
        retf
.s:     stc
        retf
FIJOS   dw 0x56,0x76,0x136,0x156,0xf6,0x116,0xb6,0xd6,0x4d6,0x4f6,0x516
NFIJ    equ ($-FIJOS)/2

; vuelta de la force libre (0040:2AC2): 9 lecturas seguidas del decorado. Mismo
; resultado que el original, avanzando columna a columna
H_2AB:  add word [bp+4],8
        call 0x1eb5
        mov si,9
        cmp word [bp+4],0x148
        jb .len
        push ds
        mov dx,0xd800
        mov ds,dx
.l:     cmp ax,0xdfc
        jb .a
        cmp cx,0x7d0
        jb .b
        mov ax,[es:bx+0x100]
        and ax,0xfff
        cmp ax,0xdfc
        jb .a
        mov ax,[es:bx-0x100]
        and ax,0xfff
        cmp ax,0xdfc
        jb .a
        dec si
        jz .e
        add bl,4
        mov dx,di
        add dl,4
        mov di,dx
        mov ax,[es:bx]
        and ax,0xfff
        mov cx,[di]
        and cx,0xfff
        jmp .l
.a:     pop ds
.a2:    RETA 0x2b01
.b:     pop ds
.b2:    RETA 0x2bef
.e:     pop ds
.e2:    RETA 0x2afa
.len:   cmp ax,0xdfc
        jb .a2
        cmp cx,0x7d0
        jb .b2
        mov ax,[es:bx+0x100]
        and ax,0xfff
        cmp ax,0xdfc
        jb .a2
        mov ax,[es:bx-0x100]
        and ax,0xfff
        cmp ax,0xdfc
        jb .a2
        dec si
        jz .e2
        add word [bp+4],8
        push si
        call 0x1eb5
        pop si
        jmp .len

; ---- sprites de P2: se montan en C0000-3F y, si caben, se suben delante de los
;      enemigos (380-3BF). CF=1 si ya se ha limpiado el resto de la lista
H_SPR:  mov ax,[0x2efc]
        cmp ax,0x380
        ja .no
        push ds
        push es
        mov cx,0xc000
        mov ds,cx
        mov es,cx
        cld
        mov di,ax
        mov cx,0x380
        sub cx,ax
        shr cx,1
        xor ax,ax
        rep stosw
        xor si,si
        mov cx,0x20
        rep movsw
        xor di,di
        mov cx,0x20
        rep stosw
        pop es
        pop ds
        stc
        retf
.no:    clc
        retf

; ============================================================================
; partida
; ============================================================================
FLG     dw 0x10,D+0x10
LIV     dw LIV1,LIV2
SCO     dw 0x2f34,0x2f3c
EXT     dw 0x2f46,0x2f48
STS     dw 0x2fd8,0x3018

HUDQ:   mov cx,0xec7b           ; encolar repintado del marcador
        CALL0 0x384
        ret

; empieza el modo a dos
NEWMP:  push ax
        push cx
        push di
        push es
        mov ax,ds
        mov es,ax
        cld
        cmp word [D+0x20],0
        jne .y
        mov di,D+0x20           ; primera vez: rutinas de los 28h objetos fijos
        push si
        mov si,0x81a
        mov cx,0x28
        push ds
        mov ax,0x1000
        mov ds,ax
.l:     lodsw
        mov [ss:di],ax
        add di,0x20
        loop .l
        pop ds
        pop si
.y:     mov di,AUT
        mov cx,48
        mov ax,0xffff
        rep stosw
        xor ax,ax
        mov [D+0x10],ax
        mov [CTN],ax            ; y DOOM
        mov [DEADP],ax
        mov [INV],ax
        mov [INV+2],ax
        mov [FC3P2],al
        mov word [LIV2],ax
        mov ax,0x0101
        mov [MP],ax             ; MP y P2RUN
        pop es
        pop di
        pop cx
        pop ax
        ret

H_ST1:  mov byte [0x2f1f],0     ; START 1 en el titulo
        mov byte [MP],0
        mov byte [DOOM],0
        cmp byte [P2RUN],0
        je .r
        mov byte [P2RUN],0
        mov word [D+0x10],0
        push es
        push ax
        push cx
        push di
        mov ax,0xc000
        mov es,ax
        xor ax,ax
        xor di,di
        mov cx,0x20
        cld
        rep stosw
        pop di
        pop cx
        pop ax
        pop es
.r:     retf
H_ST2:  mov byte [0x2f1f],0     ; START 2 en el titulo: los dos
        call NEWMP
        retf
H_TIT:  xor al,al               ; vuelta al titulo
        mov [0x2f1f],al
        mov [MP],al
        mov [D+0x10],al
        mov [DOOM],al
        retf

; entra el jugador si (0/1), con un credito
JOIN:   mov al,[0x2f06]
        sub al,1
        das
        mov [0x2f06],al
        mov bx,si
        add bx,bx
        mov di,[cs:bx+LIV]
        mov ax,[0x2f14]
        mov [di],ax
        mov di,[cs:bx+SCO]
        xor ax,ax
        mov [di],ax
        mov [di+2],ax
        mov ax,0x86cf
        test word [0x2f2b],8
        je .e
        mov ax,0x86b7
.e:     mov di,[cs:bx+EXT]
        mov [di],ax
        push es
        mov ax,ds
        mov es,ax
        cld
        mov di,[cs:bx+STS]
        mov cx,0x20
        xor ax,ax
        rep stosw
        pop es
        mov al,[0x2fcd]
        mov [si+0x2fce],al
; reaparece (o aparece) el jugador si
RESP:   mov di,[cs:bx+FLG]
        mov byte [di],1
        mov byte [si+DEADP],0
        mov word [bx+INV],INVT
        jmp HUDQ

; se puede entrar ahora? CF=1 si no
CANJ:   cmp byte [0x2f06],0
        je CANN
CANR:   mov al,[0x2fc1]
        or al,[0x2fc2]
        or al,[DOOM]
        jnz CANN
        clc
        ret
CANN:   stc
        ret

; cada fotograma de partida. CF=0: uno solo, seguir como el original
; CF=1: a dos; al=1 si no queda nadie en pie
H_PLAY: cmp byte [MP],0
        jne .mp
        test byte [0x2052],2
        je .no
        cmp byte [0x10],0
        je .no
        cmp word [0x20],ALIVE
        jne .no
        call CANJ
        jc .no
        call NEWMP
        mov si,1
        call JOIN
.no:    clc
        retf
.mp:    xor si,si
        call .p
        mov si,1
        call .p
        mov al,[0x10]
        or al,[D+0x10]
        mov al,1
        jz .z
        mov al,0
.z:     stc
        retf
.p:     mov bx,si
        add bx,bx
        mov di,[cs:bx+FLG]
        test byte [di],0xff
        jz .d
        ret
.d:     mov di,[cs:bx+LIV]
        cmp byte [si+DEADP],0
        jne .w
        mov byte [si+DEADP],1   ; acaba de caer: una vida menos
        mov word [bx+TMR],RESPT
        cmp word [di],0
        je .h
        dec word [di]
.h:     push bx
        push di
        push si
        call HUDQ
        pop si
        pop di
        pop bx
.w:     cmp word [di],0
        jne .r
        test byte [0x2eb6],0x1f ; sin vidas: letrero y espera su START
        jne .g
        call MSG
.g:     mov cx,si
        mov al,1
        shl al,cl
        test [0x2052],al
        je .x
        call CANJ
        jc .x
        jmp JOIN
.r:     call CANR
        jc .x
        mov ax,bx               ; hay companero volando?
        xor ax,2
        xchg ax,bx
        mov bx,[cs:bx+FLG]
        cmp word [bx+0x10],ALIVE
        mov bx,ax
        jne .x
        dec word [bx+TMR]
        jnz .x
        jmp RESP
.x:     ret

; empieza el turno (0040:1056): naves de los que tengan vidas
H_BEG:  mov word [bp],0x10fa
        cmp byte [MP],0
        je .r
        mov al,[0x10]
        mov ah,al
        cmp word [LIV1],0
        jne .a
        mov al,0
.a:     cmp word [LIV2],0
        jne .b
        mov ah,0
.b:     mov [0x10],al
        mov [D+0x10],ah
        xor ax,ax
        mov [DOOM],al
        mov [DEADP],ax
        mov [INV],ax
        mov [INV+2],ax
        mov [FC3P2],al
.r:     retf

; espera larga si se acaba la partida (0040:11A5)
H_LV2:  mov ax,[LIV1]
        cmp byte [MP],0
        je .r
        or ax,[LIV2]
        mov ax,1
        jz .r
        inc ax
.r:     mov byte [FC3P2],0
        retf

; siguiente turno (0040:122B)
H_NEXT: cmp byte [MP],0
        jne .m
        test byte [0x2f20],0xff
        retf
.m:     cmp byte [CTN],0
        je .n
        mov byte [CTN],0
        mov bl,[0x2f20]
        xor bh,bh
        add bx,bx
        mov bx,[cs:bx+LIV]
        dec word [bx]
.n:     mov byte [0x2f20],0
        mov ax,[LIV1]
        or ax,[LIV2]
        jz .o
        mov word [bp],0xf03
        RETA nret
.o:     RETA 0x1244

; tras firmar (0040:12A7): primero P1, luego P2, luego CONTINUE
H_CONT: cmp byte [MP],0
        je .s
        xor byte [0x2f20],1
        je .s
        mov word [bp],0x1446
        RETA nret
.s:     mov byte [0x2fc4],0xff
        retf

; CONTINUE: sigue el que pulsa (0040:1399)
H_CTN:  cmp byte [MP],0
        je .s
        mov al,[0x2042]
        and al,1
        xor al,1
        mov [0x2f20],al
        mov byte [CTN],1
.s:     mov al,[0x2f06]
        sub al,1
        retf

; ============================================================================
; la nave (bp = 20 para P1, D+20 para P2)
; ============================================================================
; bx = objeto nave del otro; ZF=1 si el otro esta volando (y es partida a dos)
OTHER:  mov bx,D+0x20
        cmp bp,0x20
        je .a
        mov bx,0x20
.a:     cmp byte [MP],1
        jne .r
        cmp word [bx],ALIVE
.r:     ret

H_DIE1: call OTHER              ; 2291: cortar la musica, solo si no queda nadie
        je .r
        xor cl,cl
        CALL0 0x303
.r:     retf
H_SCR:  call OTHER              ; 22AA: parar el avance, igual
        je .no
        mov byte [DOOM],1
        xor ax,ax
        mov [0x2eec],ax
        retf
.no:    RETA 0x22c4
; 22E7: ax=1 si sale el GAME OVER grande
H_LV:   mov ax,[LIV1]
        cmp byte [MP],0
        je .r
        mov dx,[LIV2]
        mov cl,[DEADP+1]
        cmp bp,0x20
        je .a
        xchg ax,dx
        mov cl,[DEADP]
.a:     cmp byte [DOOM],0       ; ax = mis vidas, dx = las del otro
        je .no
        cmp ax,1
        ja .no
        or dx,dx
        jz .si
        cmp cl,0
        jne .no
        dec dx
        jnz .no
.si:    mov ax,1
.r:     retf
.no:    mov ax,2
        retf
; bandera "en pie" del otro. ZF=1 si esta fuera o no hay partida a dos
OFLAG:  cmp byte [MP],0
        je .r
        call OTHER
        cmp byte [bx-0x10],0
.r:     ret
H_FRZ:  call OFLAG              ; 2305 y 2333: congelar, solo el ultimo
        jne .r
        mov byte [0x2fc0],0xff
.r:     retf
H_END:  call OFLAG              ; 2350
        jne .r
        CALL0 0xf3ff
.r:     mov bl,[bp+6]
        retf
H_FADE: call OFLAG              ; 2359
        jne .r
        mov dx,0
        CALL0 0x5579
.r:     retf
; 2022: empieza a volar
H_SPAWN:mov word [bp],ALIVE
        cmp byte [MP],0
        je .r
        call OTHER
        je .j
        mov ax,0x110
        cmp bp,0x20
        je .y
        mov ax,0xf0
.y:     mov [bp+8],ax
.r:     retf
.j:     mov ax,[bx+4]           ; junto al companero, sin meterse en un muro
        mov [bp+4],ax
        mov ax,[bx+8]
        sub ax,0x20
        call .t
        jnc .r
        mov ax,[bx+8]
        add ax,0x20
        call .t
        jnc .r
        mov ax,[bx+8]
        mov [bp+8],ax
        retf
.t:     mov [bp+8],ax
        cmp ax,0xa0
        jb .m
        cmp ax,0x170
        cmc
        jb .m
        push bx
        call 0x1eb5
        pop bx
        cmp ax,0xdfc
        jb .m
        cmp cx,0x7d0
.m:     ret

; ============================================================================
; objetos recogidos
; ============================================================================
H_ITEM: mov al,0                ; 5947, si = caja de la nave que lo toca
        cmp si,D
        jb .a
        inc ax
.a:     mov [WHO],al
        mov bx,bp
        sub bx,0x540
        shr bx,6
        mov [bx+AUT],al
        mov cl,0x3a
        CALL0 0x303
        retf
OWNB:   xor bx,bx
        cmp byte [WHO],0
        je .r
        mov bx,D
.r:     ret
H_IT2:  call OWNB
        inc byte [bx+0x37]
        mov [bx+0x3c],al
        retf
H_IT3:  call OWNB
        inc byte [bx+si]
        cmp si,0x36
        retf
H_NOF:  mov word [0x3e],0       ; el jefe final quita las force
        mov word [D+0x3e],0
        retf
H_CLR:  cmp word [0x20],ALIVE   ; f130: queda alguien volando?
        je .r
        cmp byte [MP],1
        jne .r
        cmp word [D+0x20],ALIVE
.r:     retf
H_END2: mov word [bx],1         ; final de la segunda vuelta
        inc byte [si]
        cmp byte [MP],0
        je .r
        push ax
        mov ax,1
        cmp [LIV1],ax
        jbe .a
        mov [LIV1],ax
.a:     cmp [LIV2],ax
        jbe .b
        mov [LIV2],ax
.b:     pop ax
.r:     retf
H_FC3:  mov byte [0x2fc3],1     ; 1196
        cmp byte [P2RUN],0
        je .r
        mov byte [FC3P2],1
.r:     retf

; ============================================================================
; marcador a dos.  Fila 0: vidas barra BEAM barra vidas.  Fila 1: puntos
; ============================================================================
%define COL(f,c) (0x20+(f)*0x100+(c)*4)
VLV     dw COL(0,0),COL(0,44)
VGA     dw COL(0,4),COL(0,27)
VLB     dw COL(1,1),COL(1,35)
VSC     dw COL(1,5),COL(1,39)
T1P     db 0x61,0x62,0x63,0x64
T2P     db 0x65,0x66,0x63,0x64
THI     db 0x67,0x68,0x69,0x64
TBEAM   db 0x5b,0x5c,0x5d,0x5e,0x5f,0x60
MGO     db "    GAME OVER    "
MP1     db "  PUSH 1P START  "
MP2     db "  PUSH 2P START  "

PUTN:   mov al,[cs:si]          ; cs:si -> es:di, cx letras
        inc si
        cmp al,' '
        jne PUT1
        mov al,0x19
        call PUTC
        loop PUTN
        ret
PUT1:   call PUTC
        loop PUTN
        ret
PUTC:   xor ah,ah
PUTW:   stosw
        mov ax,0x8f
        stosw
        ret

; letrero en la barra del que esta fuera (si = jugador). Conserva si,bx,di
MSG:    push si
        push bx
        push di
        push es
        mov ax,0xd000
        mov es,ax
        cld
        mov di,[cs:bx+VGA]
        mov ax,MGO
        cmp byte [0x2f06],0
        je .p
        test byte [0x2eb6],0x40
        je .p
        mov ax,MP1
        test si,si
        jz .p
        mov ax,MP2
.p:     mov si,ax
        mov cx,17
        call PUTN
        pop es
        pop di
        pop bx
        pop si
        ret

H_GAU:  xor bx,bx
        call GAU
        retf
t4fd2:  mov bx,2
; barra de carga: ax = 0..80h, bx = jugador*2
GAU:    push es
        push di
        mov di,[cs:bx+VGA]
        mov dx,ax
        cmp ax,4
        ja .a
        mov bx,ax               ; casi vacia
        add bx,bx
        mov ax,[es:bx+0x2740]
        mov cx,0xd000
        mov es,cx
        cld
        call PUTW
        mov cx,15
.v:     mov ax,0x6ae
        call PUTW
        loop .v
.fin:   mov ax,0x6bf
        call PUTW
        pop di
        pop es
        ret
.a:     cmp ax,0x7c
        jae .full
        sub dx,4
        mov bx,dx
        and bx,7
        add bx,bx
        mov si,[es:bx+0x272e]
        shr dx,3
        mov cx,0xd000
        mov es,cx
        cld
        mov ax,0x6b2
        call PUTW
        mov cx,dx
        jcxz .m
.l:     mov ax,0x6ba
        call PUTW
        loop .l
.m:     mov ax,si
        call PUTW
        mov cx,14
        sub cx,dx
        jz .fin
        jmp .v
.full:  mov bx,ax
        sub bx,0x7c
        add bx,bx
        mov si,[es:bx+0x274a]
        mov cx,0xd000
        mov es,cx
        cld
        mov ax,0x6b2
        call PUTW
        mov cx,15
.f:     mov ax,0x6ba
        call PUTW
        loop .f
        mov ax,si
        call PUTW
        pop di
        pop es
        ret

; 7 cifras BCD de ds:si+3..si en es:di
NUM:    mov cx,7
        mov dl,0                ; ya ha salido una cifra?
        add si,3
.l:     mov al,[si]
        test cl,1
        jnz .lo
        shr al,4
        jmp .d
.lo:    dec si
.d:     and al,0xf
        jnz .s
        test dl,dl
        jnz .s
        cmp cl,1
        je .s
        mov al,0x19
        jmp .w
.s:     mov dl,1
        add al,0x30
.w:     call PUTC
        loop .l
        ret
BLNK:   mov al,0x19             ; cx huecos
        call PUTC
        loop BLNK
        ret

H_HUD:  cmp byte [MP],0         ; ec7b (bucle principal)
        jne .m
        mov bx,0x20
        mov cx,0x30
        retf
.m:     call HUD2
        RETA nret
HUD2:   push es
        push bp
        mov ax,0xd000
        mov es,ax
        cld
        mov di,COL(1,0)
        mov cx,1
        call BLNK
        mov di,COL(1,12)
        mov cx,7
        call BLNK
        mov di,COL(1,30)
        mov cx,5
        call BLNK
        mov di,COL(1,46)
        mov cx,2
        call BLNK
        mov si,TBEAM
        mov di,COL(0,21)
        mov cx,6
        call PUTN
        mov si,T1P
        mov di,COL(1,1)
        mov cx,4
        call PUTN
        mov si,T2P
        mov di,COL(1,35)
        mov cx,4
        call PUTN
        mov si,THI
        mov di,COL(1,19)
        mov cx,4
        call PUTN
        mov si,0x2f34
        mov di,COL(1,5)
        call NUM
        mov si,0x2f4d
        mov di,COL(1,23)
        call NUM
        mov si,0x2f3c
        mov di,COL(1,39)
        call NUM
        xor bp,bp
.p:     mov bx,bp               ; vidas de reserva
        shr bx,1
        mov dl,[bx+DEADP]
        mov bx,bp
        mov di,[cs:bx+LIV]
        mov si,[di]
        or si,si
        jz .z
        cmp dl,0
        jne .z
        dec si
.z:     mov di,[cs:bx+VLV]
        mov cx,4
        cmp si,4
        jbe .i
        mov al,0x6a
        call PUTC
        mov ax,si
        cmp ax,9
        jbe .n
        mov ax,9
.n:     add al,0x30
        call PUTC
        mov cx,2
        call BLNK
        jmp .g
.i:     mov al,0x19
        dec si
        js .k
        mov al,0x6a
.k:     call PUTC
        loop .i
.g:     mov bx,bp               ; barra o letrero
        mov di,[cs:bx+LIV]
        cmp word [di],0
        jne .b
        mov bx,bp
        mov di,[cs:bx+FLG]
        test byte [di],0xff
        jnz .b
        mov si,bp
        shr si,1
        mov bx,bp
        call MSG
        jmp .q
.b:     mov bx,bp
        mov di,[cs:bx+FLG]
        mov al,[di+0x2d]
        xor ah,ah
        push es
        mov dx,0x1000
        mov es,dx
        call GAU
        pop es
.q:     add bp,2
        cmp bp,4
        jb .p
        pop bp
        pop es
        ret

; "FASE SUPERADA": linea con los puntos de fase de P2 (0040:F203)
LETRA:  db "STAGE SCORE"
H_TAL:  cmp byte [MP],0
        je .r
        push es
        push bp
        mov ax,0xd000
        mov es,ax
        cld
        mov di,0x1d50
        mov al,'1'
        call .p
        mov al,'P'
        call .p
        mov di,0x1f50
        mov al,'2'
        call .p
        mov al,'P'
        call .p
        add di,4
        mov si,LETRA
        mov cx,11
.a:     mov al,[cs:si]
        inc si
        cmp al,' '
        jne .b
        mov al,0x3c
.b:     call .p
        loop .a
        mov bl,[0x2fcd]
        dec bl
        and bx,0xf
        shl bx,2
        lea si,[bx+0x3018+3]
        mov di,0x1f90
        mov cx,7
        mov dl,0
.c:     mov al,[si]
        test cl,1
        jnz .lo
        shr al,4
        jmp .d
.lo:    dec si
.d:     and al,0xf
        jnz .s
        cmp cl,1
        je .s
        test dl,dl
        jnz .s
        add di,4
        jmp .f
.s:     mov dl,1
        add al,0x30
        call .p
.f:     loop .c
        pop bp
        pop es
.r:     mov bx,5
        mov cx,0x10
        retf
.p:     xor ah,ah
        add ax,0xdf0
        stosw
        mov ax,5
        stosw
        ret
; al firmar el record, de quien es la firma (0040:1609)
H_LBL:  mov word [bp],0x160f
        cmp byte [MP],0
        je .r
        push es
        mov ax,0xd000
        mov es,ax
        mov al,[0x2f20]
        add al,'1'
        xor ah,ah
        mov [es:0x2938],ax
        mov word [es:0x293a],6
        mov word [es:0x293c],'P'
        mov word [es:0x293e],6
        pop es
.r:     retf

; puntos (0040:E8BD, bucle principal): dx = autor, cx = cantidad (en 1000:)
H_SC:   cmp byte [MP],0
        jne .m
        mov bl,[0x2fcd]
        xor bh,bh
        retf
.m:     push bp
        push es
        and dx,1
        mov bp,dx
        add bp,bp
        mov di,[cs:bp+SCO]
        call ADDP
        mov di,[cs:bp+STS]
        mov al,[0x2fcd]
        dec al
        and ax,0xf
        shl ax,2
        add di,ax
        call ADDP
        mov ax,0x1000
        mov es,ax
        mov di,[cs:bp+EXT]      ; vida extra
        mov si,[di]
        mov bx,[cs:bp+SCO]
        add bx,3
        mov cx,4
.c:     mov al,[es:si]
        cmp al,[bx]
        jb .ex
        jne .no
        dec si
        dec bx
        loop .c
        jmp .no
.ex:    add word [di],4
        mov di,[cs:bp+LIV]
        cmp word [di],0
        je .no
        inc word [di]
        mov cl,0x38
        CALL0 0x303
.no:    mov bx,[cs:bp+SCO]      ; record
        add bx,3
        mov si,0x2f50
        mov cx,4
.d:     mov al,[si]
        cmp al,[bx]
        jb .hi
        jne .h
        dec si
        dec bx
        loop .d
        jmp .h
.hi:    mov bx,[cs:bp+SCO]
        mov ax,[bx]
        mov [0x2f4d],ax
        mov ax,[bx+2]
        mov [0x2f4f],ax
.h:     pop es
        pop bp
        call HUD2
        RETA nret
; ds:di += 1000:cx, 7 cifras, con tope
ADDP:   push cx
        push ds
        mov si,cx
        mov ax,ds
        mov es,ax
        mov ax,0x1000
        mov ds,ax
        mov cl,7
        db 0x0f,0x20            ; add4s
        pop ds
        pop cx
        test byte [di+3],0xf0
        je .r
        mov word [di],0x9999
        mov word [di+2],0x0999
.r:     ret
LFIN:
