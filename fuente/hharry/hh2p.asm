; ============================================================================
; Hammerin' Harry (hharry, Irem M81, V30) - 2 jugadores simultaneos
; Ensamblar con build.py (nasm). Codigo nuevo en 3D9A:0000 (hueco de la ROM).
; Metodo: "intercambio de contexto". El codigo original siempre trabaja con el
; jugador de A000:0BE0; aqui se carga y se guarda el bloque de cada jugador.
; ============================================================================
cpu 186
bits 16
MYSEG   equ 0x3d9a
RETF0   equ 0x357          ; retf en el segmento 0
RET0    equ 0x55           ; ret  en el segmento 0
RETF1   equ 0x5197         ; retf que ponemos en el segmento 1000

; --- variables originales
OBJ     equ 0xbe0
X       equ 0xbf0
Y       equ 0xbf2
FLG     equ 0xc08
JOY     equ 0xc0a
BLK1    equ 0xa44
BLK2    equ 0xa54
NODES   equ 0xcc0

; --- variables nuevas que el juego borra al cargar cada tramo (<3F00)
B1      equ 0x3400         ; copia del jugador 1  (BSZ bytes)
BSZ     equ 0x90
B2      equ B1+BSZ
 bHURT  equ 0x6c           ; 2CC4 dentro del bloque
 bATK   equ 0x78           ; 2CD0
 bADE   equ 0x86
N2      equ 0x3520         ; nodo de dibujo del cuerpo de P2
TAG     equ 0x3580         ; 128: b0-1 dueno (o a quien sigue, si b4), b2-3 ultimo que le pego, b5 "ya golpeado" de P2
PX      equ 0x3600
PY      equ 0x3604
VX      equ 0x3608
VY      equ 0x360a
VON     equ 0x360c
STALL   equ 0x360e         ; b: 0 nada, 1/2 = rezagado que frena la camara
MPG     equ 0x360f         ; b: 1 = partida a dos en marcha (hay dos bloques)
STCN     equ 0x3610
OUTC    equ 0x3612         ; b x2
RINV    equ 0x3614         ; b x2 inmunidad
RESP    equ 0x3616         ; b x2 cuenta para reaparecer
STA      equ 0x3618         ; b x2 0 fuera, 1 vivo, 2 muriendo, 3 espera
CUR     equ 0x361a         ; b jugador cargado en 0BE0 (0/1)
QOWN    equ 0x361b         ; b autor del temblor
RID     equ 0x3650         ; 16 bytes x2: plataforma en la que va montado cada uno
SHP     equ 0x361c         ; b quien tiene el martillo levantado como tejadillo
INPH    equ 0x362c         ; b dentro de la fase de un jugador
CLR     equ 0x362d         ; b fase superada
FADED   equ 0x362e
SCN     equ 0x362f
PEND    equ 0x3630         ; b x2 limpiar jugador
TMPF    equ 0x3632         ; w x2 fotograma guardado (parpadeo)
SAVX    equ 0x3636
SAVY    equ 0x3638
CRU     equ 0x363a
SPLT     equ 0x363b         ; b 0 juntos, 1 separados en x, 2 en y
LOWP    equ 0x363c         ; b quien esta al lado de las coordenadas menores
MID     equ 0x363e
ATKF    equ 0x3641         ; b 0 = nadie golpea en este fotograma (solo a dos)
TVX     equ 0x364a         ; umbral que ha usado la camara este fotograma (0 = ninguno)
TVY     equ 0x364c
OPX     equ 0x3660+0x14      ; w x2 posicion de cada uno tras la camara anterior
MX      equ 0x3678         ; w x2 lo que se ha movido cada uno por su pie
XLEAD   equ 0x3647         ; b 1/2 = a este hay que llevarle la camara (quiere subir o bajar y no hay guion)
WANT    equ 0x364e         ; b quien pide movimiento vertical este fotograma (0 nadie)
WALK    equ 0x3648         ; b x2 tiempo que lleva cada uno yendo a posar
VLD     equ 0x3646         ; b en vertical manda: 0 nadie, 1 el de arriba, 2 el de abajo
CHF     equ 0x3644         ; b 1 = los objetos pasan por CHOOSE (a dos y fuera de la fase de jugador)
ECT     equ 0x3645         ; b 11h/12h = objetivo cargado y vivo; 0FFh si no vale
LITE    equ 0x3642         ; b 1 = cambio ligero en marcha
ECUR    equ 0x3643         ; b jugador que ven los objetos
HURTM   equ 0x3640         ; b 1 = se busca dano (la inmunidad cuenta)
; --- persistentes (3F00-3F3F: ni el juego ni la pila los tocan)
MP      equ 0x3f00         ; b partida a dos
INN     equ 0x3f01         ; b x2 el jugador tiene vidas
LASTST  equ 0x3f03         ; b ultimo START pulsado (1/2)
MAGIC   equ 0x3f04

; gestor de bloques rompibles: un objeto que hace de muchos y guarda el mismo la
; marca "ya golpeado" de cada uno; los dos jugadores la comparten
BLOQ    equ 0x74c8
P2PAL   equ 0xbe
RESPT   equ 40
INVT    equ 165            ; 3 s

%macro CALL0 1
        push cs
        push word %%r
        push word RETF0
        jmp 0:%1
%%r:
%endmacro
%macro CALL1 1
        push cs
        push word %%r
        push word RETF1
        jmp 0x1000:%1
%%r:
%endmacro
%macro CALLBP 0            ; call word [bp] en el segmento 0
        push cs
        push word %%r
        push word RETF0
        push word 0
        push word [bp]
        retf
%%r:
%endmacro
%macro RNEAR0 0            ; ret cercano de una rutina del segmento 0
        jmp 0:RET0
%endmacro

section .text vstart=0
        db "HH2P"
; ----------------------------------------------------------------------------
; setctx: al = jugador (0/1) que debe quedar en 0BE0. Conserva todo.
; ----------------------------------------------------------------------------
setctx: cmp byte [ss:LITE],0
        je .nl
        push bx
        call lite
        pop bx
.nl:    cmp al,[ss:CUR]
        jne .go
        ret
.go:    pusha
        push ds
        push es
        cld
        mov bl,al
        mov cx,ss
        mov ds,cx
        mov es,cx
        mov di,B1
        cmp byte [CUR],0
        je .s1
        mov di,B2
.s1:    mov si,OBJ
        mov cx,48
        rep movsw
        mov si,0x3260
        mov cx,4
        rep movsw
        mov si,0x2cc0
        mov cx,15
        rep movsw
        mov ax,[0xade]
        stosw
        mov [CUR],bl
        mov si,B1
        test bl,bl
        jz .s2
        mov si,B2
.s2:    mov dx,[OBJ+8]          ; los enlaces de dibujo no viajan
        mov bp,[OBJ+0xa]
        mov di,OBJ
        mov cx,48
        rep movsw
        mov [OBJ+8],dx
        mov [OBJ+0xa],bp
        mov di,0x3260
        mov cx,4
        rep movsw
        mov dx,[0x2cc2]
        mov di,0x2cc0
        mov cx,15
        rep movsw
        mov [0x2cc2],dx
        lodsw
        mov [0xade],ax
        mov [ECUR],bl
        call setect
        pop es
        pop ds
        popa
        ret

; cambio ligero, para los objetos: solo lo que miran del jugador (posicion,
; sentido y estado). setctx lo deshace siempre. Estropea bx y si.
lite:   push ax
        mov bx,B1
        cmp byte [ss:CUR],0
        jne .b
        mov bx,B2
.b:     mov ax,[ss:X]
        xchg ax,[ss:bx+0x10]
        mov [ss:X],ax
        mov ax,[ss:Y]
        xchg ax,[ss:bx+0x12]
        mov [ss:Y],ax
        mov ax,[ss:OBJ+2]
        xchg ax,[ss:bx+2]
        mov [ss:OBJ+2],ax
        mov ax,[ss:FLG]
        xchg ax,[ss:bx+0x28]
        mov [ss:FLG],ax
        xor byte [ss:LITE],1
        xor byte [ss:ECUR],1
        call setect
        pop ax
        ret

; ECT al dia tras cambiar de contexto o de estado
setect: push ax
        push bx
        mov bl,[ss:ECUR]
        sub bh,bh
        mov al,0xff
        cmp byte [ss:STA+bx],1
        jne .s
        mov al,0x11
        add al,bl
.s:     mov [ss:ECT],al
        pop bx
        pop ax
        ret

; otherbuf: bx = bloque guardado del jugador que NO esta cargado; al = su numero
other:  mov al,[ss:CUR]
        xor al,1
        mov bx,B1
        jz .r
        mov bx,B2
.r:     ret

; curbx: bx = numero del jugador cargado
curbx:  mov bl,[ss:CUR]
        sub bh,bh
        ret

; tagidx: bx = &TAG del objeto bp (CF=1 si bp no es un objeto normal)
tagidx: mov bx,bp
        sub bx,NODES
        jb .r
        shr bx,6
        add bx,TAG
        clc
.r:     ret

; elige contexto de reposo: el primero vivo
rest:   push ax
        mov al,0
        cmp byte [ss:STA],1
        je .s
        inc al
        cmp byte [ss:STA+1],1
        je .s
        mov al,0
        cmp byte [ss:STA],2
        je .s
        inc al
        cmp byte [ss:STA+1],2
        je .s
        mov al,[ss:CUR]
.s:     call setctx
        pop ax
        ret

; ----------------------------------------------------------------------------
; 0:0244  fase de los jugadores + camara
; ----------------------------------------------------------------------------
H244:   cmp byte [ss:MPG],0
        jne .mp
        call join1
        jnz .mp
        mov bp,OBJ
        mov ax,0x1520
        jmp 0:0x24a
        ; (CHF=0 mientras corren los objetos de los jugadores)
.mp:    mov byte [ss:CHF],0
        call tick
        mov byte [ss:STALL],0
        mov al,0
        call phase
        mov al,1
        call phase
        call camera
        mov al,[ss:CUR]
        push ax
        call kids
        pop ax
        xor al,1
        call kids
        call split
        call atk
        call rest
        call setect
        mov byte [ss:CHF],1
        RNEAR0

setseg: mov ax,0x1520
        mov ds,ax
        mov ax,0x13d0
        mov es,ax
        ret

; al = jugador
phase:  mov bl,al
        sub bh,bh
        mov ah,[ss:STA+bx]
        dec ah
        cmp ah,1
        jbe .on
        ret
.on:    call setctx
        ; mando propio
        mov cx,[ss:8]
        mov dx,[ss:0xa]
        test bl,bl
        jz .p1
        xchg ch,cl
        xchg dh,dl
.p1:    mov ch,dl
        mov [ss:JOY],cx
        cmp byte [ss:RINV+bx],0
        je .noi
        dec byte [ss:RINV+bx]
        and word [ss:FLG],0xfdfe
.noi:   mov word [ss:0x2cc0],0x2cd0
        mov word [ss:0xade],0
        mov al,[ss:FLG]
        and al,1
        mov [ss:CRU],al
        mov byte [ss:INPH],1
        call setseg
        mov bp,OBJ
        cmp byte [ss:CLR],0
        je .cb
        call victory            ; CF=1: ya se ha movido el (o esta esperando)
        jc .cd
.cb:    CALLBP
.cd:    mov bp,OBJ
        CALL0 0x763
        mov byte [ss:INPH],0
        call curbx
        call takerid
    ; aplastado por la camara: con companero vivo, se reune con el
        test byte [ss:FLG],1
        jz .ok
        cmp byte [ss:CRU],0
        jne .ok
        cmp byte [ss:STA+bx],1
        jne .ok
        xor bl,1
        cmp byte [ss:STA+bx],1
        jne .ok
        and word [ss:FLG],0xfffe
        mov al,[ss:CUR]
        call reunite
.ok:    ret

; fase superada, a dos: 1DC1 cae, 1DF5 anda al centro, 1E38 pose, 1E79 fin.
; Cada uno va a su lado del centro mirando el suelo DONDE ESTA, la pose empieza
; a la vez y, si uno no llega en unos 3 s, se le pone junto al otro.
victory:cmp byte [ss:MPG],0
        je .no
        mov ax,[bp]
        cmp ax,0x1dc1
        jb .no
        cmp ax,0x1e4b
        ja .no
        je .wait
        call curbx
        inc byte [ss:WALK+bx]
        cmp byte [ss:WALK+bx],170
        jae .late
        cmp ax,0x1df5
        jne .no
        CALL0 0x862             ; animacion de andar
        and byte [bp+3],0xf7
        mov dx,0xf900           ; destino: P1 -28 px, P2 +28 px, solo: centro
        cmp byte [ss:CUR],0
        je .t
        neg dx
.t:     cmp word [ss:INN],0x0101
        je .t2
        sub dx,dx
.t2:    sub dx,[bp+0x10]        ; lo que falta
        mov ax,0x8b
        test dx,dx
        jns .d
        or byte [bp+3],8
        neg ax
        cmp dx,ax
        jge .near
        jmp .go
.d:     cmp dx,ax
        jle .near
.go:    call other              ; el otro ya posa y le alcanzo: me quedo a su lado
        mov bx,[ss:bx+0x10]
        sub bx,[bp+0x10]
        mov ax,0x8b
        test byte [bp+3],8
        jz .g0
        neg ax
        neg bx                  ; bx = distancia por delante
.g0:    cmp bx,0x700
        jl .g1
        sub bx,0x8b
        cmp bx,0x700
        jge .g1
        call other
        cmp word [ss:bx],0x1e4b
        je .pose
.g1:    mov [bp+0x14],ax
        add [bp+0x10],ax
        CALL0 0x266f
        test ax,0x8000
        jnz .g
        mov word [bp],0x1dd8    ; sin suelo: cae
        jmp .yes
.g:     test ax,0x3000
        jz .yes
        jmp .pose               ; pared
.near:  add [bp+0x10],dx
.pose:  call other              ; no posar justo encima del otro
        cmp word [ss:bx],0x1e4b
        jne .p9
        mov ax,[ss:bx+0x10]
        sub ax,[bp+0x10]        ; ax = el otro - yo
        mov cx,ax
        add cx,0x5ff
        cmp cx,0xbfe
        ja .p9                  ; a 24 px o mas: bien
        test ax,ax
        mov ax,0xf900           ; me aparto hacia el lado contrario al otro
        jns .p1
        neg ax
.p1:    push ax
        add [bp+0x10],ax
        CALL0 0x266f
        pop cx
        test ax,0x8000
        jz .p2
        test ax,0x3000
        jz .p9
.p2:    sub [bp+0x10],cx
.p9:    CALL0 0x1e38
.yes:   stc
        ret
.wait:  cmp byte [bp+0x20],0x1b ; recien llegado: espera al otro
        jne .no
        call other
        push bx
        mov bl,al
        sub bh,bh
        cmp byte [ss:STA+bx],1
        pop bx
        jne .no
        mov ax,[ss:bx]
        cmp ax,0x1dc1
        jb .no
        cmp ax,0x1e4b
        jb .yes
.no:    clc
        ret
.late:  call other              ; atascado: junto al otro si este ya ha llegado
        push bx
        mov bl,al
        sub bh,bh
        cmp byte [ss:STA+bx],1
        pop bx
        jne .pose
        cmp word [ss:bx],0x1e4b
        jne .pose
        mov ax,[ss:bx+0x10]
        mov dx,0x700
        test ax,ax
        js .l2
        neg dx
.l2:    add ax,dx
        mov [bp+0x10],ax
        mov ax,[ss:bx+0x12]
        mov [bp+0x12],ax
        mov al,[ss:bx+3]
        and al,2
        and byte [bp+3],0xfd
        or [bp+3],al
        jmp .pose

; saca de la tabla de montados (3074) la entrada del jugador y la guarda en RID+16*n
takerid:push bx
        mov si,bx
        shl si,4
        add si,RID
        mov word [ss:si],0
        mov di,0x3074
.l:     cmp word [ss:di],0
        je .r
        cmp word [ss:di],OBJ
        je .f
        add di,0x10
        jmp .l
.f:     mov cx,8
.c:     mov ax,[ss:di]
        mov [ss:si],ax
        add di,2
        add si,2
        loop .c
        mov word [ss:di-0x10],0xfffd
        mov word [ss:di-0x0e],0xffff
.r:     pop bx
        ret

; objetos propios de cada jugador (golpes, cascos...)
kids:   mov bl,al
        sub bh,bh
        mov ah,[ss:STA+bx]
        dec ah
        cmp ah,1
        ja .r
        call setctx
        mov byte [ss:INPH],1
        call setseg
        mov bp,OBJ
        CALL0 0x2ac
        mov byte [ss:INPH],0
        mov di,[ss:0x2cc0]
        mov word [ss:di],0
        call curbx
        cmp byte [ss:PEND+bx],0
        je .r
        mov byte [ss:PEND+bx],0
        ; ---- el jugador ya ha terminado de morir: se retira
        mov bp,OBJ
        CALL0 0x187
        call unlink
        sub ax,ax
        mov [ss:0x2cc4],ax
        mov [ss:0x2cd0],ax
        mov [ss:0xade],ax
        mov [ss:FLG],ax
        mov word [ss:OBJ],RET0
.r:     ret

; quita de la lista de dibujo el cuerpo del jugador cargado
unlink: mov bp,OBJ
        cmp byte [ss:CUR],0
        je .u
        mov bp,N2
.u:     CALL0 0x39c
        mov bp,OBJ
        ret

; ----------------------------------------------------------------------------
; camara: el codigo original persigue a 0BF0/0BF2; le damos el punto medio
; ----------------------------------------------------------------------------
; a dos, separados y con uno empujando en su borde: la camara va con el. CF=1 si
; decide (ax=x, dx=y). En vertical manda el de abajo si esta a punto de salirse.
; foco sin saltos: cuando los dos caben, se sigue a uno estable; cuando no, la
; camara se queda quieta y solo se mueve lo que sobresale el que manda.
absbx:  test bx,bx
        jns .r
        neg bx
.r:     ret
focus:  mov byte [ss:WANT],0
        mov di,PY
        mov si,PY+2
        mov cl,1                ; cl = indice+1 del de arriba, ch = del de abajo
        mov ch,2
        mov ax,[ss:di]
        cmp ax,[ss:si]
        jle .y1
        xchg di,si
        xchg cl,ch
.y1:    mov bx,[ss:di]          ; bx = el de arriba, dx = el de abajo
        mov dx,[ss:si]
        mov ax,dx
        sub ax,bx
        cmp ax,0x1c00
        jg .y2
        mov byte [ss:VLD],0     ; juntos: manda el de abajo, como el original
        cmp dx,0x1e00
        jg .yw
        test dx,dx
        jns .hx
.yw:    mov [ss:WANT],ch
        jmp .hx
.y2:    cmp ax,0x2a00
        jg .y3
        cmp bx,0xf200           ; caben los dos: solo si alguno se sale del margen
        jl .y5                  ; (trepar exige y >= EE00: 0:1BF8)
        cmp dx,0x1c00
        jle .yq
        jmp .y6
.y3:    cmp bx,0xf200           ; no caben: manda el ultimo que tiro hacia fuera
        jge .y4
        mov di,cx
        and di,3
        test byte [ss:di+7],8   ; [8]=mando de P1, [9]=mando de P2
        jz .y4
        mov byte [ss:VLD],1
.y4:    cmp dx,0x1e80           ; ...y si el de abajo se cae, el
        jg .y6
        cmp byte [ss:VLD],1
        jne .y6
.y5:    mov byte [ss:VLD],1
        mov ax,bx
        sub ax,0xf200
        jge .yq
        mov [ss:WANT],cl
        add ax,[ss:VY]
        cmp ax,bx               ; sin pasarse del que manda
        jge .y7
        mov ax,bx
.y7:    mov dx,ax
        jmp .hx
.y6:    mov byte [ss:VLD],2
        mov ax,dx
        sub ax,0x1c00
        jle .yq
        mov [ss:WANT],ch
        add ax,[ss:VY]
        cmp ax,dx
        jge .hx
        mov dx,ax
        jmp .hx
.yq:    mov dx,[ss:VY]
; horizontal: manda quien empuja hacia fuera; si nadie, quieta
.hx:    mov di,0
        mov si,2
        mov ax,[ss:PX]
        cmp ax,[ss:PX+2]
        jge .o
        xchg di,si
.o:     mov ax,[ss:PX+di]       ; ax/di/bh = el de la derecha, cx/si/bl = el de la izquierda
        mov cx,[ss:PX+si]
        push di
        push si
        shr di,1
        shr si,1
        mov bh,[ss:di+8]
        mov bl,[ss:si+8]
        pop si
        pop di
        cmp cx,0xfc00
        jge .ok                 ; el rezagado no estorba: se sigue al primero
        cmp ax,0x400
        jg .two
        mov ax,cx
.ok:    stc
        ret
.two:   and bh,1
        and bl,2
        jz .nl
        test bh,bh
        jnz .h0                 ; cada uno tira para su lado
        mov bx,[ss:VX]          ; hacia la izquierda, a su paso y un poco mas
        test bx,bx
        jle .t1
        sub bx,bx
.t1:    add bx,[ss:MX+si]
        sub bx,0x80
        cmp bx,cx
        jge .t2
        mov bx,cx
.t2:    mov ax,bx
        stc
        ret
.nl:    test bh,bh
        jz .h0
        mov bx,[ss:VX]          ; hacia la derecha
        test bx,bx
        jge .t3
        sub bx,bx
.t3:    add bx,[ss:MX+di]
        add bx,0x80
        cmp bx,ax
        jle .t2
        stc
        ret
.h0:    mov bl,[ss:XLEAD]       ; nadie manda: quieta, salvo que alguien no pueda trepar
        sub bh,bh
        test bl,bl
        jz .h1
        dec bx
        shl bx,1
        mov ax,[ss:PX+bx]
        stc
        ret
.h1:    mov ax,[ss:VX]
        stc
        ret

; lee posiciones de los dos en PX/PY
getpos: call other              ; al=el otro, bx=su bloque
        mov si,[ss:X]
        mov di,[ss:Y]
        mov cx,[ss:bx+0x10]
        mov dx,[ss:bx+0x12]
        test al,al
        jnz .a
        xchg si,cx
        xchg di,dx
.a:     mov [ss:PX],si
        mov [ss:PY],di
        mov [ss:PX+2],cx
        mov [ss:PY+2],dx
        ret

camera: call curbx              ; vale el que este cargado, si esta vivo
        cmp byte [ss:STA+bx],1
        je .viv
        call rest
.viv:
        mov cx,[ss:PX]
        mov [ss:OPX],cx
        mov cx,[ss:PX+2]
        mov [ss:OPX+2],cx
        call getpos
        mov cx,[ss:PX]
        sub cx,[ss:OPX]
        mov [ss:MX],cx
        mov cx,[ss:PX+2]
        sub cx,[ss:OPX+2]
        mov [ss:MX+2],cx
        mov ax,[ss:PX]
        mov dx,[ss:PY]
        cmp word [ss:STA],0x0101
        jne .one
        call focus
        jmp .v
.one:   mov ax,[ss:X]           ; el contexto de reposo es el que manda
        mov dx,[ss:Y]
.v:     cmp byte [ss:VON],0
        je .exa
        cmp word [ss:STA],0x0101
        je .dos
        cmp byte [ss:VON],2     ; ya le ha alcanzado: exacto, como el original
        je .set
        push ax
        push dx
        mov bx,0x140            ; transicion suave hacia el que queda
        call .dosv
        pop bx
        pop cx
        cmp ax,cx
        jne .set
        cmp dx,bx
        jne .set
.exa:   mov byte [ss:VON],2
        cmp word [ss:STA],0x0101
        jne .set
        mov byte [ss:VON],1
        jmp .set
.dos:   mov byte [ss:VON],1
        mov bx,[ss:MX]          ; paso: 4 px, o mas si van montados en algo rapido
        call absbx
        mov cx,bx
        mov bx,[ss:MX+2]
        call absbx
        cmp bx,cx
        jge .d1
        mov bx,cx
.d1:    add bx,0x80
        cmp bx,0x100
        jge .d2
        mov bx,0x100
.d2:    cmp bx,0x1c0
        jle .d3
        mov bx,0x1c0
.d3:
        call .dosv
        jmp .set
.dosv:  mov cx,[ss:VX]
        push bx
        call ease
        pop bx
        add bx,0xc0
        push ax
        mov ax,dx
        mov cx,[ss:VY]
        call ease
        mov dx,ax
        pop ax
        ret
.set:
        push word [ss:X]
        push word [ss:Y]
        mov [ss:X],ax
        mov [ss:Y],dx
        push ax
        push dx
        push word [ss:OBJ+2]
        cmp byte [ss:CUR],0     ; el plano (delante/detras) lo marca P1
        je .pl
        cmp byte [ss:STA],1
        jne .pl
        mov al,[ss:B1+3]
        and al,2
        and byte [ss:OBJ+3],0xfd
        or [ss:OBJ+3],al
.pl:    call setseg
        mov bp,OBJ
        mov word [ss:TVX],0
        mov word [ss:TVY],0
        CALL0 0x35e9
        CALL0 0x36b3
        pop word [ss:OBJ+2]
        mov ax,[ss:X]
        mov dx,[ss:Y]
        mov cx,[ss:TVX]         ; a dos: el foco no pasa del umbral aunque la camara
        jcxz .n1                ; no haya podido moverse (si no, luego da un tiron)
        xchg ax,cx
.n1:    mov [ss:VX],ax
        jcxz .n2
        xchg ax,cx
.n2:    mov cx,[ss:TVY]
        jcxz .n3
        xchg dx,cx
.n3:    mov [ss:VY],dx
        jcxz .n4
        xchg dx,cx
.n4:    mov ch,[ss:WANT]        ; pide subir/bajar y el guion de camara no atiende la vertical
        cmp word [ss:TVY],0
        je .n5
        mov ch,0
.n5:    mov [ss:XLEAD],ch
        pop cx
        sub dx,cx               ; dx = lo que se ha movido en vertical
        pop cx
        sub ax,cx
        pop cx
        add cx,dx
        mov [ss:Y],cx
        pop cx
        add cx,ax
        mov [ss:X],cx
        push ax                 ; other devuelve en AL: se guarda lo movido
        call other
        pop ax
        add [ss:bx+0x10],ax
        add [ss:bx+0x12],dx
        call getpos
; ----------------------------------------------------------------------------
; rezagado: si frena la camara 1,5 s o queda fuera 1 s, se reune con el otro
; ----------------------------------------------------------------------------
        cmp word [ss:STA],0x0101
        jne .z
        mov al,[ss:STALL]
        test al,al
        jz .ns
        inc word [ss:STCN]
        cmp word [ss:STCN],35
        jb .o
        dec al
        call reunite
        jmp .z
.ns:    mov word [ss:STCN],0
.o:     sub bx,bx
        call .out
        mov bx,1
.out:   mov si,bx
        add si,si
        mov ax,[ss:PX+si]
        cmp ax,0xd200
        jl .fu
        cmp ax,0x2e00
        jg .fu
        mov ax,[ss:PY+si]
        cmp ax,0xe000
        jl .fu
        cmp ax,0x2200
        jg .fu
        mov byte [ss:OUTC+bx],0
        ret
.fu:    inc byte [ss:OUTC+bx]
        cmp byte [ss:OUTC+bx],55
        jb .r
        mov byte [ss:OUTC+bx],0
        mov al,bl
        jmp reunite
.z:     mov word [ss:STCN],0
        mov word [ss:OUTC],0
.r:     ret

; acerca ax a cx: ax = cx +- bx como mucho
ease:   sub ax,cx
        jo .big
        cmp ax,bx
        jg .p
        neg bx
        cmp ax,bx
        jl .p
        add ax,cx
        ret
.big:   test ax,ax              ; desbordo: el signo esta al reves
        js .p
        neg bx
.p:     mov ax,bx
        add ax,cx
        ret

; al = jugador que se teletransporta junto al otro. Conserva el contexto.
reunite:cmp byte [ss:CLR],0      ; celebrando: no se toca a nadie
        jne .no
        pusha
        mov ah,[ss:CUR]
        push ax
        mov bl,al
        sub bh,bh
        mov byte [ss:RINV+bx],80
        mov byte [ss:OUTC+bx],0
        mov word [ss:STCN],0
        call setctx
        call other
        mov ax,[ss:bx+0x10]
        mov [ss:X],ax
        mov ax,[ss:bx+0x12]
        mov [ss:Y],ax
        mov al,[ss:bx+3]
        and al,2
        and byte [ss:OBJ+3],0xfd
        or [ss:OBJ+3],al
        and word [ss:FLG],0xfff6
        mov word [ss:OBJ],0x1cdd
        sub ax,ax
        mov [ss:OBJ+0x14],ax
        mov [ss:OBJ+0x16],ax
        mov [ss:OBJ+0x3a],ax
        mov [ss:OBJ+0xf],al
        mov word [ss:OBJ+0x3c],0xbd00
        mov word [ss:OBJ+0x3e],0xe
        pop ax
        mov al,ah
        call setctx
        popa
.no:    ret

; 0:3E8A  avance de camara hacia + (derecha / abajo): ax; [si] = 0BF0 o 0BF2
H3E8A:  cmp ax,0x1c0
        jle .a
        mov ax,0x1c0
.a:     cmp byte [ss:MPG],0
        je .x
        test ax,ax
        jle .x
        cmp word [ss:STA],0x0101
        jne .x
        push cx
        push di
        push bx
        call thrp
        mov bx,[si]
        mov di,PX
        mov cx,0xd400
        cmp bx,X
        je .h
        mov di,PY
        mov cx,0xe500
.h:     mov bx,[ss:di]
        cmp bx,[ss:di+2]        ; el que va detras
        mov bl,1
        jle .q
        mov bl,2
        mov di,[ss:di+2]
        jmp .w
.q:     mov di,[ss:di]
.w:     sub di,cx               ; margen que le queda
        jns .k
        sub di,di
.k:     cmp ax,di
        jle .y
        mov ax,di
        sub dx,dx
        mov [ss:STALL],bl
.y:     pop bx
        pop di
        pop cx
.x:     retf

; apunta el umbral del guion: [si+2] hacia -, y hacia + [si+4] si es de dos sentidos
thrn:   mov bx,[si+2]
        jmp thrs
thrp:   mov bx,[si+2]
        cmp word [si],X
        jne .y
        test bx,bx
        jns thrs
        jmp .d
.y:     cmp bx,0x1000
        jge thrs
.d:     mov bx,[si+4]
thrs:   cmp word [si],X
        jne .y
        mov [ss:TVX],bx
        ret
.y:     mov [ss:TVY],bx
        ret

; 0:3ECE  avance de camara hacia - (izquierda / arriba)
H3ECE:  cmp ax,0xfe40
        jge .a
        mov ax,0xfe40
.a:     cmp byte [ss:MPG],0
        je .x
        test ax,ax
        jge .x
        cmp word [ss:STA],0x0101
        jne .x
        push cx
        push di
        push bx
        call thrn
        mov bx,[si]
        mov di,PX
        mov cx,0x2c00
        cmp bx,X
        je .h
        mov di,PY
        mov cx,0x1e00
.h:     mov bx,[ss:di]
        cmp bx,[ss:di+2]
        mov bl,1
        jge .q
        mov bl,2
        mov di,[ss:di+2]
        jmp .w
.q:     mov di,[ss:di]
.w:     sub di,cx
        jle .k
        sub di,di
.k:     cmp ax,di
        jge .y
        mov ax,di
        mov [ss:STALL],bl
.y:     pop bx
        pop di
        pop cx
.x:     retf

; ----------------------------------------------------------------------------
; relojes: reaparecer, entrar a mitad de partida
; ----------------------------------------------------------------------------
; gasta un credito; ZF=1 si no hay
credit: cmp word [ss:0x20],0
        jne .c
        or al,1                 ; juego libre
        ret
.c:     mov al,[ss:0x29]
        test al,al
        jz .r
        sub al,1
        das
        mov [ss:0x29],al
        or al,1
.r:     ret

; condiciones comunes para entrar: ZF=0 si se puede
canjoin:test byte [ss:0xa6b],1
        jnz .no
        test word [ss:0x99c],0x3c
        jnz .no
        cmp byte [ss:CLR],0
        jne .no
        cmp word [ss:0xf0],4
        jne .no
        or al,1
        ret
.no:    cmp al,al
        ret

; partida de uno: P2 pulsa START. ZF=0 si ha entrado
join1:  test byte [ss:0x10],2
        jnz .t
        ret
.t:     push ax
        call canjoin
        jz .n
        mov ax,[ss:OBJ]         ; P1 muriendo o celebrando: no
        cmp ax,0x1dc1
        jb .g
        cmp ax,0x1fc3
        jb .n1
.g:     test word [ss:0xae],0x10
        jnz .n1
        call credit
        jz .n
        sub ax,ax
        mov [ss:CUR],al
        mov [ss:ECUR],al
        mov [ss:LITE],al
        mov [ss:RID],ax
        mov [ss:RID+16],ax
        mov [ss:VON],al
        mov word [ss:STA],1
        mov byte [ss:MP],1
        mov word [ss:INN],1
        mov byte [ss:MPG],1
        call initb2
        mov bx,1
        call enter_
        pop ax
        or al,1
        ret
.n1:    cmp al,al
.n:     pop ax
        ret

; bx = jugador que entra (ya ha pagado)
enter_: pusha
        mov byte [ss:INN+bx],1
        mov byte [ss:STA+bx],3
        mov byte [ss:RESP+bx],1
        call newblk
        or word [ss:0xae],0xf
        mov al,1
        CALL0 0xa55
        popa
        ret

; bx = jugador: puntos a 0 y vidas segun DIP (rutina original 1000:0503)
newblk: pusha
        push ds
        mov ax,ss
        mov ds,ax
        push word [0x99c]
        and word [0x99c],0xfffd
        test bx,bx
        jz .a
        or word [0x99c],2
.a:     CALL1 0x503
        pop word [0x99c]
        test bx,bx
        jz .b
        mov byte [BLK2+0xa],0
        mov word [BLK2+8],0
.b:     pop ds
        popa
        ret

; bloque de P2 vacio, con los valores de arranque
initb2: mov word [ss:TAG-2],0xffff
        pusha
        push es
        mov ax,ss
        mov es,ax
        cld
        sub ax,ax
        mov di,B2
        mov cx,BSZ/2
        rep stosw
        mov di,N2
        mov cx,0x18
        rep stosw
        mov di,TAG
        mov cx,64
        rep stosw
        mov word [ss:B2],RET0
        mov word [ss:B2+4],OBJ
        mov word [ss:B2+6],OBJ
        mov word [ss:B2+0x68],0x2cd0
        mov word [ss:B2+0x60],0x2800
        mov word [ss:B2+0x62],0x0136
        mov word [ss:B2+0x64],0xec00
        mov word [ss:B2+0x66],0x031b
        pop es
        popa
        ret

tick:   sub bx,bx               ; el que esta fuera entra con su START
.j:     cmp byte [ss:STA+bx],0
        jne .j2
        mov cl,bl
        inc cl
        test [ss:0x10],cl
        jz .j2
        mov si,bx
        xor si,1
        cmp byte [ss:STA+si],1   ; hace falta un companero vivo
        jne .j2
        call canjoin
        jz .j2
        call credit
        jz .j2
        call enter_
.j2:    inc bx
        cmp bx,2
        jb .j
        cmp byte [ss:CLR],0
        jne .x
        mov al,0                ; reapariciones
        call .re
        mov al,1
        call .re
        ; alterna GAME OVER / PUSH START
        test byte [ss:0xf4],0x3f
        jnz .x
        cmp word [ss:INN],0x0101
        je .x
        or word [ss:0xae],0xf
.x:     ret
.re:    mov bl,al
        sub bh,bh
        cmp byte [ss:STA+bx],3
        jne .r
        mov si,bx
        xor si,1
        cmp byte [ss:STA+si],1
        jne .r
        dec byte [ss:RESP+bx]
        jz respawn
.r:     ret

; al = jugador que (re)aparece junto al otro, con inmunidad
respawn:pusha
        push es
        mov ah,[ss:CUR]
        push ax
        call setctx
        mov cx,ss
        mov es,cx
        cld
        sub ax,ax
        mov di,OBJ
        mov cx,4
        rep stosw
        mov di,OBJ+0xc
        mov cx,42
        rep stosw
        mov word [ss:OBJ],0x1740
        mov word [ss:OBJ+4],OBJ
        mov word [ss:OBJ+6],OBJ
        mov word [ss:0x2cc0],0x2cd0
        mov [ss:0x2cc4],ax
        mov [ss:0x2cd0],ax
        mov [ss:0xade],ax
        call other
        mov ax,[ss:bx+0x10]
        mov [ss:X],ax
        mov ax,[ss:bx+0x12]
        mov [ss:Y],ax
        mov al,[ss:bx+3]
        and al,0xa
        mov [ss:OBJ+3],al
        call curbx
        mov byte [ss:STA+bx],1
        mov byte [ss:RINV+bx],INVT
        mov byte [ss:OUTC+bx],0
        or word [ss:0xae],1
        pop ax
        mov al,ah
        call setctx
        pop es
        popa
        ret

; ----------------------------------------------------------------------------
; 0:02C9 / 0:029E  antes de ejecutar cada objeto (el "call [bp]" de los bucles
; originales pasa por un trozo cercano, 0:2DB7, que acaba en "jmp [bp]")
; ----------------------------------------------------------------------------
; contexto para el objeto bp: su dueno, o el jugador vivo mas cercano
CHOOSE: mov bx,bp
        sub bx,NODES
        jb .r
        shr bx,6
        mov al,[ss:TAG+bx]
        mov ah,al
        and al,3
        jz .near
        dec al                  ; dueno, u objetivo guardado (bit 4)
        test ah,0x10
        jz .due
        mov ah,[ss:0xf4]        ; el objetivo se revisa cada 8 fotogramas
        add ah,bl
        and ah,7
        jz .near
        cmp al,[ss:ECUR]
        jne .dis
        test al,al
        jnz .d2
        cmp byte [ss:STA],1
        jne .near
        retf
.d2:    cmp byte [ss:STA+1],1
        jne .near
        retf
.dis:   test al,al
        jnz .d3
        cmp byte [ss:STA],1
        jne .near
        call lite
        retf
.d3:    cmp byte [ss:STA+1],1
        jne .near
        call lite
        retf
.due:   mov si,ax
        and si,1
        mov ah,[ss:STA+si]
        dec ah
        cmp ah,1
        ja .near
        call setctx             ; el dueno necesita el bloque entero
        retf
.near:  cmp word [ss:STA],0x0101
        jne .one
        mov si,[bp]             ; zonas que danan por posicion:
        cmp si,0xb691           ; un fotograma cada jugador
        je .par
        cmp si,0xb69c
        je .par
        cmp byte [ss:SPLT],1
        jb .tog                 ; estan juntos: da igual
        mov ax,[bp+0x10]
        je .c
        mov ax,[bp+0x12]
.c:     sub ax,[ss:MID]
        cmp ax,0x180
        jge .hi
        cmp ax,-0x180
        jg .r                   ; en medio: se queda el que este cargado
.one:   mov al,[ss:LOWP]
.set:   mov ah,[ss:TAG+bx]
        and ah,0xec
        inc al
        or ah,al
        or ah,0x10
        mov [ss:TAG+bx],ah
        dec al
.set2:  cmp al,[ss:ECUR]
        je .r
        call lite
.r:     retf
.hi:    mov al,[ss:LOWP]
        xor al,1
        jmp .set
.tog:   mov al,[ss:ECUR]
        jmp .set
.par:   mov al,[ss:0xf4]
        and al,1
        jmp .set2

; alguien golpea? (y al acabar el golpe de P2 se borran sus marcas)
atk:    mov bx,B2
        mov di,1
        cmp byte [ss:CUR],0
        je .c
        mov bx,B1
        dec di
.c:     mov ax,[ss:0x2cd0]      ; ax = golpe del cargado, cx = del otro
        or ax,[ss:0xade]
        mov cx,[ss:bx+bATK]
        or cx,[ss:bx+bADE]
        test di,di
        jnz .o
        xchg ax,cx              ; ax = P1, cx = P2
.o:     mov dh,[ss:ATKF]
        sub dl,dl
        test ax,ax
        jz .a1
        mov dl,5
.a1:    test cx,cx
        jz .a2
        or dl,3
.a2:    mov [ss:ATKF],dl
        mov ah,dh
        test dl,2
        jnz .r
.no:    test ah,2
        jz .r
        mov si,TAG
        mov cx,64
.l:     and word [ss:si],0xdfdf
        add si,2
        loop .l
.r:     ret

; prepara el reparto de objetos: eje en el que mas se separan y punto medio
split:  mov byte [ss:SPLT],0
        mov cx,[ss:STA]
        cmp cx,0x0101
        je .two
        mov al,0                ; solo uno: ese
        cmp cl,1
        je .o
        inc al
        cmp ch,1
        je .o
        mov al,0
        cmp cl,2
        je .o
        inc al
.o:     mov [ss:LOWP],al
        ret
.two:   mov ax,[ss:PX]
        sub ax,[ss:PX+2]
        mov dx,ax
        jns .a
        neg ax
.a:     mov cx,[ss:PY]
        sub cx,[ss:PY+2]
        mov bx,cx
        jns .b
        neg cx
.b:     cmp ax,cx
        jb .v
        cmp ax,0x600
        jb .r
        mov byte [ss:SPLT],1
        mov ax,[ss:PX]
        mov cx,[ss:PX+2]
        jmp .m
.v:     cmp cx,0x600
        jb .r
        mov byte [ss:SPLT],2
        mov dx,bx
        mov ax,[ss:PY]
        mov cx,[ss:PY+2]
.m:     sar ax,1
        sar cx,1
        add ax,cx
        mov [ss:MID],ax
        mov al,0
        test dx,dx
        js .o                   ; P1 es el de la izquierda / arriba
        inc al
        jmp .o
.r:     ret

; ----------------------------------------------------------------------------
; colisiones con el jugador
; %1 = caja (4 palabras a partir de +4)   %2 = 1 si resta 1 al borde de arriba
; ----------------------------------------------------------------------------
%macro SCAN 2
%%l:    mov dl,[bp+3]
        test dl,8
        jnz %%a
        mov bx,[bp+0x10]
        add bx,[di]
        mov ax,bx
        add ax,[di+4]
        jmp %%b
%%a:    mov ax,[bp+0x10]
        sub ax,[di]
        mov bx,ax
        sub bx,[di+4]
%%b:    test dl,4
        jnz %%c
        mov dx,[bp+0x12]
        add dx,[di+2]
        mov cx,dx
        add cx,[di+6]
        jmp %%d
%%c:    mov cx,[bp+0x12]
        sub cx,[di+2]
        mov dx,cx
        sub dx,[di+6]
%%d:
%if %2
        dec dx
%endif
        cmp word [ss:%1],0
        je %%n
        cmp [ss:%1+6],bx
        jle %%n
        cmp [ss:%1+4],ax
        jge %%n
        cmp [ss:%1+0xa],dx
        jle %%n
        cmp [ss:%1+8],cx
        jge %%n
        stc
        ret
%%n:    add di,8
        cmp [di],si
        jne %%l
        clc
        ret
%endmacro
scanH:  SCAN 0x2cc4,1
scanA:  SCAN 0x2cd0,0
scanA1: SCAN B1+bATK,0
scanA2: SCAN B2+bATK,0

%macro CAJA 2              ; %1 caja, %2 destino si choca
        cmp word [ss:%1],0
        je %%n
        cmp [ss:%1+6],bx
        jle %%n
        cmp [ss:%1+4],ax
        jge %%n
        cmp [ss:%1+0xa],dx
        jle %%n
        cmp [ss:%1+8],cx
        jge %%n
        jmp %2
%%n:
%endmacro
; los dos a la vez. CF=1 si toca a uno, y lo deja cargado
; al entrar ah: bit0 = P1 vale, bit1 = P2 vale
%macro SCAN2 1             ; %1 = bloque del que no esta cargado
.l:     mov dl,[bp+3]
        test dl,8
        jnz .a
        mov bx,[bp+0x10]
        add bx,[di]
        mov ax,bx
        add ax,[di+4]
        jmp .b
.a:     mov ax,[bp+0x10]
        sub ax,[di]
        mov bx,ax
        sub bx,[di+4]
.b:     test dl,4
        jnz .c
        mov dx,[bp+0x12]
        add dx,[di+2]
        mov cx,dx
        add cx,[di+6]
        jmp .d
.c:     mov cx,[bp+0x12]
        sub cx,[di+2]
        mov dx,cx
        sub dx,[di+6]
.d:     dec dx
        CAJA 0x2cc4,.h1
        CAJA %1+bHURT,.h2
        add di,8
        cmp [di],si
        jne .l
        clc
        ret
.h1:    call .ok                ; vale el cargado?
        jb .r1
        CAJA %1+bHURT,.h2
.n2:    add di,8
        cmp [di],si
        jne .l
        clc
.r:     ret
.r1:    mov al,[ss:CUR]
        call setctx
        stc
        ret
.h2:    push word [ss:CUR]
        xor byte [ss:CUR],1
        call .ok
        pop word [ss:CUR]
        jnb .n2
        mov al,[ss:CUR]
        xor al,1
        call setctx
        stc
        ret
; CF=1 si CUR esta vivo (y sin inmunidad, si HURTM=1)
.ok:    push bx
        mov bl,[ss:CUR]
        sub bh,bh
        cmp byte [ss:STA+bx],1
        jne .no
        cmp byte [ss:HURTM],0
        je .si
        cmp byte [ss:RINV+bx],0
        jne .no
.si:    pop bx
        stc
        ret
.no:    pop bx
        clc
        ret
%endmacro
both:   cmp byte [ss:CUR],0
        jne both1
both0:  SCAN2 B2
both1:  SCAN2 B1

; descarte rapido: CF=1 si el objeto esta a mas de 192 puntos de los dos
%macro LEJOS 0
        mov ax,[bp+0x10]
        mov cx,ax
        sub ax,[ss:PX]
        add ax,0x3000
        cmp ax,0x6000
        jb %%c
        sub cx,[ss:PX+2]
        add cx,0x3000
        cmp cx,0x6000
        jnb .miss
%%c:
%endmacro
; 0:2CF2 (di = lista de cajas): dano al jugador
H2CF2:  mov si,0x8000
        cmp byte [ss:MPG],0
        jne .mp
        call scanH
        jb .hit
.miss:  clc
        RNEAR0
.mp:    LEJOS
        mov byte [ss:HURTM],1
        call both
        jnb .miss
.hit:   CALL0 0xb34
        mov ax,1
        jge .h2
        or ax,0x200
.h2:    or [ss:FLG],ax
        stc
        RNEAR0

; 0:2D7F  contacto sin dano (objetos, salidas)
H2D7F:  mov si,0x8000
        cmp byte [ss:MPG],0
        jne .mp
        call scanH
        RNEAR0
.mp:    LEJOS
        mov byte [ss:HURTM],0
        call both
        jnb .miss
        call mark
        stc
        RNEAR0
.miss:  clc
        RNEAR0

; anota que el jugador cargado es el ultimo que ha tocado al objeto bp
mark:   push ax
        push bx
        call tagidx
        jb .r
        mov al,[ss:CUR]
        inc al
        shl al,2
        and byte [ss:bx],0xf3
        or [ss:bx],al
.r:     pop bx
        pop ax
        ret

; objeto que se queda con quien lo coge
own:    push ax
        push bx
        call tagidx
        jb .r
        mov al,[ss:CUR]
        inc al
        and byte [ss:bx],0xec
        or [ss:bx],al
.r:     pop bx
        pop ax
        ret

; 0:2E05  golpes del jugador a un objeto (di = cajas)
H2E05:  cmp byte [ss:MPG],0
        jne .mp
        mov dx,[bp+0x24]
        push dx
        mov word [ss:0x3070],0xfffe
        jmp 0:0x2e10
.mp:    test byte [ss:ATKF],4   ; golpea P1?
        jnz .g1
        cmp word [bp],BLOQ
        je .n1
        and byte [bp+3],0xdf    ; no: puede volver a darle
        jmp .n1
.g1:    mov ax,[bp+0x10]
        sub ax,[ss:PX]
        add ax,0x2400
        cmp ax,0x4800
        jae .n1
        mov al,0
        call .try
        jb .done
.n1:    test byte [ss:ATKF],2   ; golpea P2?
        jz .n2
        mov ax,[bp+0x10]
        sub ax,[ss:PX+2]
        add ax,0x2400
        cmp ax,0x4800
        jae .n2
        mov al,1
        call .try
        jb .done
.n2:    mov dx,[bp+0x24]
        mov ax,dx
        test sp,sp              ; CF=0, ZF=0 como el shr original
.done:  RNEAR0

; al = jugador: si su golpe alcanza y no estaba contado, se procesa. CF=1 hecho
.try:   mov bl,al
        sub bh,bh
        cmp byte [ss:STA+bx],1
        jne .no
        push di
        push ax
        mov si,0x8000
        cmp al,[ss:CUR]
        jne .t1
        call scanA
        jmp .t3
.t1:    test al,al
        jnz .t2
        call scanA1
        jmp .t3
.t2:    call scanA2
.t3:    pop ax
        pop di
        jnb .no
        test al,al
        jz .p1
        cmp word [bp],BLOQ
        jne .p2
.p1:    test byte [bp+3],0x20
        jnz .no
        call setctx
        call mark
        jmp .orig
.p2:    call tagidx
        jb .no
        test byte [ss:bx],0x20
        jnz .no
        call setctx
        call mark
        mov ch,[bp+3]           ; el bit de P1 se guarda aparte
        push cx
        and byte [bp+3],0xdf
        call .orig
        pop cx
        pushf
        push ax
        call tagidx
        and byte [ss:bx],0xdf
        mov al,[bp+3]
        and al,0x20
        or [ss:bx],al
        and byte [bp+3],0xdf
        and ch,0x20
        or [bp+3],ch
        pop ax
        popf                    ; CF=1, y ZF=1 si ha muerto, como el original
        ret
.no:    clc
        ret
; prologo original de 2E05 (vuelve a .bk)
.orig:  push cs
        push word .bk
        push word RETF0
        mov dx,[bp+0x24]
        push dx
        mov word [ss:0x3070],0xfffe
        jmp 0:0x2e10
.bk:    ret

; ----------------------------------------------------------------------------
; 0:0200  alta de objeto (bx = nuevo, bp = padre, ax = rutina; pila: bl=paleta)
; ----------------------------------------------------------------------------
H1E3:   mov [ss:bx],ax
        cmp byte [ss:MPG],0
        je .x
        push cx
        push si
        mov si,bx
        sub si,NODES
        shr si,6
        add si,TAG
        mov cl,[ss:CUR]
        inc cl
        cmp ax,0x34d6           ; destello del golpe: es de quien ha pegado
        je .own
        cmp byte [ss:INPH],0
        jne .own
        sub cl,cl
        cmp bp,NODES
        jb .w
        push bx                 ; hereda del padre
        mov bx,bp
        sub bx,NODES
        shr bx,6
        mov cl,[ss:TAG+bx]
        pop bx
        test cl,0x10
        jz .h
        and cl,0xfc
.h:     and cl,0x0f
        jmp .w
.own:   mov ch,cl
        shl ch,2
        or cl,ch
.w:     mov [ss:si],cl
        test cl,2               ; objeto de P2 con la paleta de Harry
        jz .np
        cmp byte [ss:CUR],1
        jne .np
        mov si,sp
        cmp byte [ss:si+8],0x10 ; pila: si cx ip cs [bx guardado]
        jne .np
        mov byte [ss:si+8],P2PAL
.np:    pop si
        pop cx
.x:     mov ax,[bp+2]
        retf

; ----------------------------------------------------------------------------
; paletas de P2
; ----------------------------------------------------------------------------
; 0:047A  al = hueco, ah = paleta
H47A:   cmp byte [ss:MPG],0
        je .x
        cmp al,0x10
        jne .x
        cmp byte [ss:CUR],0
        je .x
        mov al,[ss:N2+0xe]
        and al,0x0f
        or al,0x10
        call palmap
.x:     sub bx,bx
        mov bl,al
        mov [ss:bx+0x224],ah
        jmp 0:0x483
palmap: cmp ah,0x10
        je .a
        cmp ah,0x0d
        je .b
        cmp ah,0x0c
        je .c
        cmp ah,0x3b
        je .d
        ret
.a:     mov ah,P2PAL
        ret
.b:     mov ah,P2PAL+1
        ret
.c:     mov ah,P2PAL+2
        ret
.d:     mov ah,P2PAL+3
        ret

; 0:1744  el jugador entra en la lista de dibujo y coge paleta
H1744:  mov cx,4
        cmp byte [ss:MPG],0
        je .o
        cmp byte [ss:CUR],0
        je .o
        mov bp,N2
        mov al,P2PAL
        CALL0 0x358
        mov bp,OBJ
        mov al,[ss:N2+0xe]
        mov [bp+0xe],al
        jmp .c
.o:     mov al,0x10
        CALL0 0x358
.c:     CALL0 0x264a
        retf
; 0:176B  bl = paleta del jugador
H176B:  cmp byte [ss:MPG],0
        je .o
        cmp byte [ss:CUR],0
        je .o
        mov bl,[ss:N2+0xe]
        and bx,0xf
        mov bl,[ss:bx+0x234]
        retf
.o:     mov bl,[ss:0x234]
        retf
; 0:1FE3  el cuerpo deja de dibujarse
H1FE3:  call unlink
        retf

; 0:6D7B  objeto recogido: se queda con quien lo coge
H6D7B:  cmp byte [ss:MPG],0
        je .o
        call own
.o:     mov bx,[bp+0x18]
        dec bx
        add bx,bx
        retf
; 0:8C21
H8C21:  or word [ss:FLG],0x10
        cmp byte [ss:MPG],0
        je .o
        call own
.o:     retf

; ----------------------------------------------------------------------------
; puntos, temblor
; ----------------------------------------------------------------------------
; 0:06C6  si = bloque que recibe los puntos (ax = puntos, bp = objeto)
H6C6:   cmp byte [ss:MP],0
        jne .mp
        CALL0 0x60e
        retf
.mp:    cmp byte [ss:MPG],0
        je .sc
        call .ob
        retf
; si = bloque del ultimo que ha tocado al objeto bp
.ob:    call tagidx
        jb .cur
        mov bl,[ss:bx]
        test bl,0x0c
        jz .cur
        mov si,BLK1
        test bl,8
        jz .r
        mov si,BLK2
.r:     ret
.cur:   mov si,BLK1
        cmp byte [ss:ECUR],0
        je .r
        mov si,BLK2
        ret
; pantallas de fin de fase: el premio de tiempo es para los dos
.sc:    cmp byte [ss:SCN],0
        jne .p2
        cmp byte [ss:INN],0
        je .p2
        cmp byte [ss:INN+1],0
        je .p1
        push ax
        mov byte [ss:SCN],1
        CALL0 0x6bb
        mov byte [ss:SCN],0
        pop ax
.p1:    mov si,BLK1
        retf
.p2:    mov si,BLK2
        retf

; 0:3309  un objeto choca con otro (bp con el de [si]): si a uno lo ha lanzado un
; jugador de un golpe, lo que mate es de ese jugador
H3309:  mov di,[ss:si]
        cmp byte [ss:MPG],0
        je .o
        push ax
        push bx
        push di
        call tagidx
        jb .r
        sub di,NODES
        jb .r
        shr di,6
        mov ah,[ss:bx]
        mov al,[ss:TAG+di]
        and ax,0x0c0c
        test ah,ah
        jnz .b
        or [ss:bx],al           ; bp no tenia autor: hereda
        jmp .r
.b:     test al,al
        jnz .r
        or [ss:TAG+di],ah
.r:     pop di
        pop bx
        pop ax
.o:     CALL0 0x335f
        retf

; 0:6EBA  vida extra recogida
H6EBA:  mov si,BLK1
        cmp byte [ss:MPG],0
        je .o
        call H6C6.ob
.o:     inc byte [ss:si+3]
        retf

; 0:098D y 0:09B2  dano por temblor de martillazo
H98D:   cmp byte [ss:MPG],0
        je .x
        cmp word [ss:0xba8],0
        je .x
        push ax
        push bx
        call tagidx
        jb .r
        mov al,[ss:QOWN]
        shl al,2
        and byte [ss:bx],0xf3
        or [ss:bx],al
.r:     pop bx
        pop ax
.x:     cmp word [ss:0xba8],0
        retf
; 0:2313
H2313:  mov al,[ss:CUR]
        inc al
        mov [ss:QOWN],al
        mov bp,0xc40
        mov ax,0x23f6
        retf

; ----------------------------------------------------------------------------
; muerte
; ----------------------------------------------------------------------------
; CF=1 si el companero sigue vivo (partida a dos)
mate:   cmp byte [ss:MPG],0
        je .n
        push bx
        call curbx
        xor bl,1
        cmp byte [ss:STA+bx],1
        pop bx
        jne .n
        stc
        ret
.n:     clc
        ret
; 0:21BE  empieza a morir: el reloj solo se para si no queda nadie
H21BE:  cmp byte [ss:MPG],0
        je .o
        push bx
        call curbx
        mov byte [ss:STA+bx],2
        mov byte [ss:RINV+bx],0
        pop bx
        call mate
        jb .r
.o:     or word [ss:0xae],0x10
.r:     retf
; 0:1E94  musica de muerte -> con companero, solo un grito
H1E94:  call mate
        mov al,0xd
        jnb .m
        mov al,0x55
.m:     CALL0 0xa3b
        retf
; 0:2034  musica del angel y silencio
H2034:  call mate
        jb .m
        mov al,2
        CALL0 0xa55
        retf
.m:     mov bx,sp
        add word [ss:bx],7      ; se salta el "or [99A],40"
        retf
; 0:1F3A  fin de la animacion de muerte. Vuelve con las banderas del cmp original
H1F3A:  cmp byte [ss:MPG],0
        jne .mp
        CALL0 0x60e
        cmp byte [ss:si+3],1
        retf
.mp:    call curbx
        mov si,BLK1
        test bl,bl
        jz .a
        mov si,BLK2
.a:     dec byte [ss:si+3]
        jnz .b
        mov byte [ss:INN+bx],0
.b:     or word [ss:0xae],0xf
        mov byte [ss:PEND+bx],1
        mov byte [ss:STA+bx],3
        mov byte [ss:RESP+bx],RESPT
        cmp byte [ss:INN+bx],0
        jne .c
        mov byte [ss:STA+bx],0
.c:     xor bl,1
        cmp byte [ss:STA+bx],1
        je .skip
        cmp byte [ss:STA+bx],2
        je .skip
        ; no queda nadie: como el original
        xor bl,1
        mov byte [ss:PEND+bx],0
        mov byte [ss:STA+bx],2   ; sigue activo para ver el final
        mov al,[ss:INN]
        or al,[ss:INN+1]
        inc al
        cmp al,1                ; >1: se repite el tramo;  1: GAME OVER
        retf
.skip:  or byte [bp+3],0x80
        mov bx,sp
        mov word [ss:bx],0x1f58
        retf

; 0:F672 y 0:F690  escena de tiempo agotado: queda alguien con vidas?
HVID:   cmp byte [ss:MP],0
        jne .mp
        CALL0 0x60e
        cmp byte [ss:si+3],1
        retf
.mp:    mov al,[ss:INN]
        or al,[ss:INN+1]
        inc al
        cmp al,1
        retf

; 0:0624  fase superada: los vivos van al centro
H624:   cmp byte [ss:MPG],0
        je .o
        push bx
        push ax                 ; el original no toca ningun registro
        mov word [ss:WALK],0
        cmp byte [ss:STA],1
        jne .a
        mov al,0
        call .set
.a:     cmp byte [ss:STA+1],1
        jne .b
        mov al,1
        call .set
.b:     mov byte [ss:CLR],1
        pop ax
        pop bx
        retf
.o:     mov word [ss:OBJ],0x1dc1
        retf
.set:   mov bx,OBJ
        cmp al,[ss:CUR]
        je .s
        mov bx,B1
        test al,al
        jz .s
        mov bx,B2
.s:     mov word [ss:bx],0x1dc1
        ret
; fundido de fin de fase, una sola vez
H4D0:   cmp byte [ss:MPG],0
        je .o
        cmp byte [ss:FADED],0
        jne .r
        mov byte [ss:FADED],1
.o:     CALL0 0x4d0
.r:     retf

; ----------------------------------------------------------------------------
; 0:2B3C y 0:2AFF  fin de la lista de solidos (di). Ademas del 0 pone una caja que
; choca con todo: asi el bucle de 0:2FAE solo mira el final cuando algo choca.
; ----------------------------------------------------------------------------
SENT2:  mov al,[ss:CUR]
        mov [ss:SHP],al
SENT:   mov [ss:0x2cc2],di
        mov word [ss:di],0
        mov word [ss:di+4],0x8000
        mov word [ss:di+6],0x7fff
        mov word [ss:di+8],0x8000
        mov word [ss:di+0xa],0x7fff
        retf

; ----------------------------------------------------------------------------
; 0:2B0A  plataformas que arrastran a los jugadores
; ----------------------------------------------------------------------------
H2B0A:  mov di,0x2d26
        mov dx,0x10
        cmp byte [ss:MPG],0
        jne .mp
        jmp 0:0x2b10
.mp:    mov al,[ss:SHP]         ; lo que va encima de un martillo levantado se
        call setctx             ; mueve con su dueno
        CALL0 0x2b10
        sub bx,bx
        call .uno
        mov bx,1
        call .uno
        call rest
        RNEAR0
.uno:   mov si,bx
        shl si,4
        cmp word [ss:si+RID],0
        je .r
        add si,RID
        push si
        mov di,0x3074
.l:     cmp word [ss:di],0
        je .e
        add di,0x10
        jmp .l
.e:     push di
        mov cx,8
.c:     mov ax,[ss:si]
        mov [ss:di],ax
        add si,2
        add di,2
        loop .c
        mov word [ss:di],0
        mov word [ss:di-0x0e],0
        mov al,bl
        call setctx
        CALL0 0x2b46
        pop di
        mov word [ss:di],0xfffd
        pop si
        mov word [ss:si],0
.r:     ret

; ----------------------------------------------------------------------------
; dibujo (sustituye a la llamada lejana a 2E00:0341)
; ----------------------------------------------------------------------------
HDRAW:  cmp byte [ss:MP],0
        jne .mp
        jmp 0x2e00:0x341
.mp:    cmp byte [ss:MPG],0
        je .scene
        mov al,0
        call setctx
        mov si,B2               ; el cuerpo de P2 pasa a su nodo
        mov di,N2
        mov ax,[ss:si+2]
        mov [ss:di+2],ax
        mov ax,[ss:si+0xc]
        mov [ss:di+0xc],ax
        mov ax,[ss:si+0x10]
        mov [ss:di+0x10],ax
        mov ax,[ss:si+0x12]
        mov [ss:di+0x12],ax
        mov ax,[ss:OBJ+0xc]
        mov [ss:TMPF],ax
        test byte [ss:RINV],4   ; parpadeo de inmunidad
        jz .a
        mov word [ss:OBJ+0xc],0x8150
.a:     test byte [ss:RINV+1],4
        jz .b
        mov word [ss:N2+0xc],0x8150
.b:     call 0x2e00:0x341
        mov ax,[ss:TMPF]
        mov [ss:OBJ+0xc],ax
        call rest
        retf
; escenas: copia de Harry con la paleta de P2
.scene: call 0x2e00:0x341
        push ds
        push es
        mov cx,ss
        mov es,cx
        cld
        cmp byte [ss:INN+1],0
        jne .s1
        test word [ss:0x99c],2  ; P2 firmando su record
        jz .sx
.s1:    mov al,0x10             ; hueco de la paleta de Harry
        mov di,0x234
        mov cx,16
        repne scasb
        jne .sx
        sub di,0x235
        mov bx,di               ; bl = hueco de P1
        mov al,P2PAL
        mov di,0x234
        mov cx,16
        repne scasb
        je .s2
        push bx
        mov bp,N2
        mov al,P2PAL
        CALL0 0x3f5
        mov al,[ss:N2+0xe]
        sub ah,ah
        pop bx
        jmp .s3
.sx:    pop es
        pop ds
        retf
.s2:    sub di,0x235
        mov ax,di
.s3:    mov bh,al               ; bh = hueco de P2
        mov cx,0xc000
        mov ds,cx
        mov es,cx
        sub si,si
        mov di,[ss:0x1c]
        mov dx,di
        cmp byte [ss:INN],0
        je .rec
.cl:    cmp si,dx
        jae .ce
        cmp di,0x3e8
        jae .ce
        mov ax,[si+4]
        mov cx,ax
        and cx,0xf
        cmp cl,bl
        jne .cn
        and al,0xf0
        or al,bh
        mov [di+4],ax
        mov ax,[si]
        mov [di],ax
        mov ax,[si+2]
        mov [di+2],ax
        mov ax,[si+6]
        sub ax,26
        mov [di+6],ax
        add di,8
        test word [si+4],0x4000
        jz .cn
        add di,8
.cn:    test word [si+4],0x4000
        jz .c1
        add si,8
.c1:    add si,8
        jmp .cl
.ce:    mov [ss:0x1c],di
        jmp .sx
.rec:   cmp si,dx               ; solo sigue P2: Harry sale con sus colores
        jae .sx
        mov ax,[si+4]
        mov cx,ax
        and cx,0xf
        cmp cl,bl
        jne .rn
        and al,0xf0
        or al,bh
        mov [si+4],ax
.rn:    test ax,0x4000
        jz .r1
        add si,8
.r1:    add si,8
        jmp .rec

; ----------------------------------------------------------------------------
; bucle principal (segmento 1000)
; ----------------------------------------------------------------------------
; 1000:01A0  presentacion: nada de P2
HATT:   mov byte [ss:0xa6b],0
        mov byte [ss:MP],0
        mov byte [ss:MPG],0
        mov word [ss:INN],0
        mov byte [ss:LASTST],0
        retf
; 1000:04DB  empieza la partida
HSTART: mov byte [ss:MP],0
        mov byte [ss:MPG],0
        mov word [ss:INN],1
        test word [ss:0x99c],1
        jz .o
        mov byte [ss:MP],1
        mov word [ss:INN],0x0101
        mov bx,1
        call newblk
        and word [ss:0x99c],0xfffc
.o:     sub ax,ax               ; ZF=1: sigue por el camino de un jugador
        retf
; 1000:07DA  jugador colocado en su sitio al cargar el tramo
HINIT:  mov byte [ss:ATKF],1
        mov byte [ss:CHF],0
        mov al,[ss:MP]
        mov [ss:MPG],al
        test al,al
        jz .o
        push bx
        call initb2
        mov byte [ss:CUR],0
        mov word [ss:LITE],0
        mov word [ss:RID],0
        mov word [ss:RID+16],0
        mov ax,[ss:INN]
        mov [ss:STA],ax
        test ah,ah
        jz .n2
        mov word [ss:B2],0x1740
        mov ax,[ss:BLK2+8]
        and ax,0x1e0
        mov [ss:B2+0x28],ax
        mov ax,[ss:OBJ+2]
        mov [ss:B2+2],ax
        mov ax,[ss:X]
        cmp byte [ss:INN],0
        je .same
        sub ax,0x600
        cmp ax,0xd400
        jge .same
        add ax,0xc00
.same:  mov [ss:B2+0x10],ax
        mov ax,[ss:Y]
        mov [ss:B2+0x12],ax
.n2:    cmp byte [ss:INN],0
        jne .n1
        mov word [ss:OBJ],RET0
.n1:    pop bx
.o:     mov bp,0xc40
        mov ax,0x400a
        retf
; 1000:0349  guarda los poderes de cada uno al pasar de tramo
HSAVE:  cmp byte [ss:MP],0
        jne .mp
        mov ax,[ss:FLG]
        mov [ss:si+8],ax
        retf
.mp:    mov ax,[ss:FLG]
        mov dx,[ss:B1+0x28]
        cmp byte [ss:CUR],0
        je .c0
        mov [ss:si+8],dx
        mov [ss:BLK2+8],ax
        retf
.c0:    mov [ss:si+8],ax
        mov ax,[ss:B2+0x28]
        mov [ss:BLK2+8],ax
        retf
; 1000:03D6 y 1000:042A  poderes a cero
HZERO:  mov word [ss:si+8],0
        cmp byte [ss:MP],0
        je .o
        mov word [ss:BLK2+8],0
.o:     retf
; 1000:0440  vida perdida: vuelve a 04C5 si queda alguien
H440:   cmp byte [ss:MP],0
        jne .mp
        dec byte [ss:si+3]
        jnz .go
        retf
.mp:    cmp word [ss:INN],0
        jne .go
        mov byte [ss:MPG],0
        retf
.go:    mov bx,sp
        mov word [ss:bx],0x4c5
        retf
; records: firma cada uno (llamada cercana desviada)
HNAME:  cmp byte [ss:MP],0
        jne .mp
        CALL1 0x23d4
        retf
.mp:    CALL1 0x23d4
        push word [ss:0x2a]
        or byte [ss:0x2a],1
        and byte [ss:0x2a],0xfd
        or word [ss:0x99c],2
        CALL1 0x23d4
        and word [ss:0x99c],0xfffd
        pop word [ss:0x2a]
        retf
; continue: sigue quien pulsa su START
HCONT:  cmp byte [ss:LASTST],2
        jne .p1
        mov byte [ss:MP],1
        mov word [ss:INN],0x0100
        mov bx,1
        call newblk
        retf
.p1:    mov word [ss:INN],0x0001
        CALL1 0x503
        retf
; 1000:04C5  CF=1 si se acabo la partida
H526:   cmp byte [ss:MP],0
        jne .mp
        CALL1 0x526
        retf
.mp:    cmp word [ss:INN],1     ; CF=1 si no queda nadie
        retf
; saltar escenas: el boton de P2 vale igual que el de P1 (partida a dos)
skb:    mov al,[ss:0xc0b]
        cmp byte [ss:MP],0
        je .r
        or al,[ss:0xa]
        or al,[ss:0xb]
.r:     ret
HSK1:   call skb                ; 0:EAEF
        test al,0xc0
        retf
HSK2:   call skb                ; 0:F2DB
        test al,0xf0
        retf
HSK3:   call skb                ; 1000:24E1
        test al,0xe0
        retf

; 0:05E6  mandos (tambien en menus): recuerda el ultimo START
H5E6:   mov bx,[ss:0x10]
        and bl,3
        jz .o
        mov [ss:LASTST],bl
.o:     mov bx,[ss:8]
        retf

; ----------------------------------------------------------------------------
; marcador a dos: [1P puntos] [vidas cara cara vidas] [2P puntos] [TIME]
; 1000:2256, es=D000 ds=A000
; ----------------------------------------------------------------------------
HHUD:   cmp byte [ss:MP],0
        je .o
        test word [ss:0xae],7
        jz .o
        pusha
        mov si,56
        mov al,[ss:BLK1+3]
        mov bl,[ss:INN]
        call life
        mov ax,0x2015
        call put
        mov ax,0x2016
        call put
        mov ax,0x2015
        call put
        mov ax,0x2016
        call put
        mov al,[ss:BLK2+3]
        mov bl,[ss:INN+1]
        call life
        mov si,88
        mov ax,0x223a
        call put
        mov ax,0x2012
        call put
        mov ax,0x2013
        call put
        mov si,100
        mov di,BLK2
        sub cl,cl
        mov al,[ss:di+2]
        call bcd
        mov al,[ss:di+1]
        call bcd
        mov al,[ss:di]
        call bcd
        mov ax,0x2230
        call put
        mov si,8
        mov bl,[ss:INN]
        call out_
        mov si,88
        mov bl,[ss:INN+1]
        call out_
        popa
.o:     test word [ss:0xae],8
        retf
; al = vidas, bl = juega
life:   test bl,bl
        jz .z
        dec al
        jns .p
.z:     sub al,al
.p:     and ax,0xf
        add ax,0x2130
; escribe ax en la columna si (bytes) del marcador
put:    push si
        add si,[ss:0xb0]
        mov [es:si],ax
        mov word [es:si+2],0x8f
        pop si
        add si,4
        ret
bcd:    push ax
        shr al,4
        call .d
        pop ax
        and al,0xf
.d:     test al,al
        jnz .n
        test cl,cl
        jnz .n
        mov ax,0x2010           ; hueco del marcador
        jmp put
.n:     mov cl,0xff
        and ax,0xf
        add ax,0x2230
        jmp put
; jugador fuera: alterna puntos / GAME OVER / PUSH START
out_:   test bl,bl
        jnz .r
        mov al,[ss:0xf4]
        and al,0xc0
        jz .r
        mov di,txtgo
        cmp al,0x80
        je .t
        mov di,txtps
        cmp byte [ss:0x29],0
        jne .t
        cmp word [ss:0x20],0
        je .t
        mov di,txtgo
.t:     mov cx,10
.l:     mov al,[cs:di]
        mov ah,0x20
        inc di
        call put
        loop .l
.r:     ret
txtgo:  db "GAME OVER "
txtps:  db "PUSH START"
        db "FIN "

; ============================================================================
; parches: direccion lineal, bytes originales (hex), bytes nuevos
; ============================================================================
section .patch vstart=0 align=1
%macro PTCH 5              ; %1 dir  %2 "hex original"  %3 destino  %4 nops  %5 opcode
        dd %1
        db %%e-%%h
%%h:    db %2
%%e:    db 5+%4
        db %5
        dw %3
        dw MYSEG
        times %4 db 0x90
%endmacro
%define PFAR(a,h,d,n) PTCH a,h,d,n,0x9a
%define PJMP(a,h,d,n) PTCH a,h,d,n,0xea
; segmento 0
PJMP(0x0244,"bde00bb82015",H244,1)
PFAR(0x0200,"3689078b4602",H1E3,1)
PJMP(0x047a,"2bdb8ad83688a72402",H47A,4)
PFAR(0x05e6,"368b1e0800",H5E6,0)
PFAR(0xeaef,"36a00b0ca8c0",HSK1,1)
PFAR(0xf2db,"36a00b0ca8f0",HSK2,1)
PFAR(0x124e1,"36a00b0ca8e0",HSK3,1)
PFAR(0x0624,"36c706e00bc11d",H624,2)
PFAR(0x06c6,"e845ff83c600",H6C6,1)
PFAR(0x098d,"36833ea80b00",H98D,1)
PFAR(0x09b2,"36833ea80b00",H98D,1)
PFAR(0x1744,"b90400b010e80cece8fb0e",H1744,6)
PFAR(0x176b,"368a1e3402",H176B,0)
PFAR(0x1e94,"b00de8a2eb",H1E94,0)
PFAR(0x1f3a,"e8d1e636807c0301",H1F3A,3)
PFAR(0x1fe3,"bde00be8b3e3",H1FE3,1)
PFAR(0x2034,"b002e81cea",H2034,0)
PFAR(0x21be,"36810eae001000",H21BE,2)
PFAR(0x2313,"bd400cb8f623",H2313,1)
PJMP(0x2b0a,"bf262dba1000",H2B0A,1)
PJMP(0x2cf2,"be00808a5603",H2CF2,1)
PJMP(0x2d7f,"be00808a5603",H2D7F,1)
PFAR(0x3e8a,"3dc0017e03b8c001",H3E8A,3)
PFAR(0x3ece,"3d40fe7d03b840fe",H3ECE,3)
PFAR(0x3309,"368b3ce85000",H3309,1)
PFAR(0x6d7b,"8b5e184b03db",H6D7B,1)
PFAR(0x6eba,"e8519736fe4403",H6EBA,2)
PFAR(0xf672,"e8990f36807c0301",HVID,3)
PFAR(0xf690,"e87b0f36807c0301",HVID,3)
PFAR(0x8c21,"36810e080c1000",H8C21,2)
; fundido: la llamada cercana 1E8B->04D0 pasa por el hueco del final del segmento 0
%macro RAW 2+
        dd %1
        db %%e-%%h
%%h:    db %2
%%e:
%endmacro
RAW 0xffe8,"000000000000"
        db 6,0x9a
        dw H4D0,MYSEG
        db 0xc3
RAW 0x1e8b,"e842e6"
        db 3,0xe8
        dw (0xffe8-0x1e8e) & 0xffff
;  0:2CF8 (hueco que deja la rutina 2CF2, reescrita): objeto -> contexto -> [bp]
        dd 0x2db7
        db 100
        db "028bd12b55064a36833ec42c00741e36391eca2c7e17363906c82c7d10363916ce2c7e0936390ecc2c7d02f9c383c7083935"
        db 50
        db 0x36,0x80,0x3e
        dw CHF
        db 0                    ; cmp byte [ss:CHF],0
        db 0x74,31              ; je go
        db 0x8b,0xdd            ; mov bx,bp
        db 0xc1,0xeb,6          ; shr bx,6
        db 0x36,0x8a,0x87
        dw TAG-0x33             ; mov al,[ss:bx+TAG-33h]
        db 0x24,0x13            ; and al,13h
        db 0x36,0x3a,6
        dw ECT                  ; cmp al,[ss:ECT]
        db 0x75,15              ; jne slow
        db 0x36,0x8a,0x26,0xf4,0 ; mov ah,[ss:0F4h]
        db 0x02,0xe3            ; add ah,bl
        db 0x80,0xe4,7          ; and ah,7
        db 0x74,3               ; je slow
        db 0xff,0x66,0          ; go: jmp [bp]
        db 0x9a                 ; slow:
        dw CHOOSE,MYSEG
        db 0xff,0x66,0          ; jmp [bp]
RAW 0x2e05,"8b56245236c7067030feff"
        db 11
        db 0x36,0x80,0x3e
        dw ATKF
        db 0                    ; cmp byte [ss:ATKF],0
        db 0x74,0x2d90-0x2e0d   ; je corto
        db 0xe9
        dw (0x2d9c-0x2e10) & 0xffff
        dd 0x2d90               ; hueco que deja 2D7F, reescrita
        db 78
        db "c3034504eb0a8b46102b058bd82b5d04f6c204750d8b56120355028bca034d06eb0b8b4e122b4d"
        db 39
        db 0x80,0x66,3,0xdf     ; corto: and byte [bp+3],0DFh
        db 0x8b,0x56,0x24       ;        mov dx,[bp+24h]
        db 0x8b,0xc2            ;        mov ax,dx
        db 0x85,0xe4            ;        test sp,sp  (CF=0 ZF=0)
        db 0xc3
        db 0x36,0x80,0x3e       ; 2D9C: a uno, como el original
        dw MPG
        db 0
        db 0x75,14
        db 0x8b,0x56,0x24
        db 0x52
        db 0x36,0xc7,0x06,0x70,0x30,0xfe,0xff
        db 0xe9
        dw 0x2e10-0x2db2
        db 0xea
        dw H2E05,MYSEG
RAW 0x029e,"ff5600"
        db 3,0xe8
        dw 0x2db7-0x2a1
RAW 0x02c9,"ff5600"
        db 3,0xe8
        dw 0x2db7-0x2cc
; bucle de choques con solidos, mas rapido (mismo resultado)
PFAR(0x2b3c,"36893ec22c36c7050000",SENT,5)
PFAR(0x2aff,"36893ec22c36c7050000",SENT2,5)
RAW 0x2fae,"41be262d36833c007425"
        db 10,0xe9
        dw (0x2d10-0x2fb1) & 0xffff
        times 7 db 0x90
RAW 0x2d10,"2b5d04f6c204750d8b56120355028bca034d06eb0b8b4e122b4d028bd12b55064a36833ec42c00742e36391eca2c7e27363906c82c7d20363916"
        db 58
        db 0x41                 ; inc cx
        db 0x36,0x83,0x3e,0x26,0x2d,0   ; lista vacia?
        db 0x74,46              ; je fin
        db 0xbe,0x1a,0x2d       ; mov si,2D1Ah
        db 0x83,0xc6,0x0c       ; n: add si,0Ch
        db 0x36,0x39,0x5c,6,0x7c,-9
        db 0x36,0x39,0x44,4,0x7f,-15
        db 0x36,0x39,0x54,0xa,0x7e,-21
        db 0x36,0x39,0x4c,8,0x7d,-27
        db 0x36,0x39,0x2c,0x74,-32
        db 0x36,0x83,0x3c,0,0x74,5
        db 0xe8                 ; call 3118h
        dw 0x3118-0x2d45
        db 0xeb,-43
        db 0xe9                 ; fin: jmp 2FDDh
        dw 0x2fdd-0x2d4a
; dibujo
RAW 0x0136,"9a4103002e"
        db 5,0x9a
        dw HDRAW,MYSEG
RAW 0x0162,"9a4103002e"
        db 5,0x9a
        dw HDRAW,MYSEG
; segmento 1000
PFAR(0x101a0,"36c6066b0a00",HATT,1)
PFAR(0x10349,"36a1080c36894408",HSAVE,3)
PFAR(0x103d6,"36c744080000",HZERO,1)
PFAR(0x1042a,"36c744080000",HZERO,1)
PFAR(0x10440,"36fe4c03757f",H440,1)
PFAR(0x104db,"36f7069c090100",HSTART,2)
PFAR(0x107da,"bd400cb80a40",HINIT,1)
PFAR(0x12256,"36f706ae000800",HHUD,2)
; desvios de llamadas cercanas -> hueco 1000:5197
RAW 0x15197,"00000000000000000000000000000000000000"
        db 19,0xcb
        db 0x9a
        dw HNAME,MYSEG
        db 0xc3,0x9a
        dw HCONT,MYSEG
        db 0xc3,0x9a
        dw H526,MYSEG
        db 0xc3
RAW 0x10472,"e85f1f"
        db 3,0xe8
        dw 0x5198-0x475
RAW 0x104a2,"e85e00"
        db 3,0xe8
        dw 0x519e-0x4a5
RAW 0x104c5,"e85e00"
        db 3,0xe8
        dw 0x51a4-0x4c8
; paletas de P2: normal, sin casco, y las dos del martillo cargado
        dd 0x25000+P2PAL*0x30
        db 0,192
        db 16,16,16, 0,0,0, 26,18,15, 31,24,20, 31,28,24, 2,9,3,  0,14,5,  9,25,11,  25,26,27, 18,19,21, 31,28,22, 30,27,12, 21,17,0, 23,15,11, 18,14,10, 31,31,31
        db 16,16,16, 0,0,0, 24,14,14, 28,17,17, 31,22,21, 2,9,3,  0,14,5,  9,25,11,  25,26,27, 18,19,21, 31,25,23, 30,27,12, 21,17,0, 20,12,11, 15,9,8, 31,31,31
        db 16,16,16, 0,0,0, 24,14,14, 28,17,17, 31,22,21, 9,3,13, 16,4,22, 25,12,30, 25,26,27, 18,19,21, 31,25,23, 31,27,8, 28,19,7, 20,12,11, 15,9,8, 31,31,31
        db 16,16,16, 0,0,0, 26,18,15, 31,24,20, 31,28,24, 9,3,13, 16,4,22, 25,12,30, 25,26,27, 18,19,21, 31,28,22, 31,27,8, 28,19,7, 23,15,11, 18,14,10, 31,31,31
        dd 0xffffffff
