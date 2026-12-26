; ---- Variables del hack (pagina directa: $56xx en la CPU1, $16xx en la CPU2) ----
; contexto de P2 (se intercambia con el de P1 mientras corre la rutina del jugador)
C0A     EQU $96         ; mando: <0A <0B
C0C     EQU $98         ;        <0C <0D
C14     EQU $9A         ; dano pendiente <14 <15
C15     EQU $9B
C84     EQU $9C         ; fracciones de camara <84 <86
C86     EQU $9E
CCA     EQU $D3         ; balas <CA/CB
CCC     EQU $D5         ; balas de ametralladora <CC/CD
CCE     EQU $D7         ; arma <CE
CC1     EQU $DC         ; energia <C1
CD0     EQU $DD         ; vidas extra ya dadas <D0
NP      EQU $DE         ; firma: 0 = P1, 1 = P2
NSOLO   EQU $DF         ; continua solo P2
BLK     EQU $B5         ; 1 = este fotograma alguien empujo y la camara no pudo
BLKP    EQU $B6         ; quien empujaba (0/1)
STK     EQU $B7         ; fotogramas seguidos bloqueado
OFF1    EQU $B8         ; fotogramas fuera de pantalla
OFF2    EQU $B9
BUYC    EQU $BA         ; creditos antes de comprar
SINX    EQU $BB         ; fila de marcador que toca
TMPX    EQU $BC         ; 2
EA1     EQU $BE         ; 1 = esta interrupcion ya se reconocio al entrar (CPU1)
EA2     EQU $BF         ; idem CPU2
TWO     EQU $EA         ; 1 = partida a dos (desde que entra P2 hasta que acaba)
ST1     EQU $EB         ; 0 fuera, 1 jugando, 2 esperando para volver
ST2     EQU $EC
TM1     EQU $ED         ; espera para volver
TM2     EQU $EE
IN1     EQU $EF         ; inmunidad
IN2     EQU $F0
TG1     EQU $F1         ; 2: a quien mira el enemigo en curso (CPU1)
TG2     EQU $F3         ; 2: idem (CPU2)
CURP    EQU $F5         ; jugador en curso
OTH     EQU $F6         ; 2: ficha del otro, 0 si no esta
PE1     EQU $F8         ; 2: puntos de P2 pendientes (CPU1)
PE2     EQU $FA         ; 2: idem (CPU2)
HUDD    EQU $FC         ; repintar marcador
BUYT    EQU $FE         ; comprando credito
BUYP    EQU $FF
P2COL   EQU $24         ; paleta de P2 (18): camisa azul
INMU    EQU 180         ; 3 s de inmunidad (60 vueltas/s)
ESPERA  EQU 60          ; 1 s antes de volver
