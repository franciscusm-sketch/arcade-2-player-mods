| RAM y constantes del hack
        .equ GAMEF,   0x40042          | bit0 P1, bit1 P2, bit2 2+ jugadores, bit7 en partida
        .equ P3PORT,  0xa000c          | puerto nuevo del driver
        .equ P3COL,   0x2000           | paleta de sprites 4 (el juego no la usa)
        .equ HUDCOL,  0x1800
        .equ COINSND, 0
        .equ P3RAM,   0x44100
        .equ P3BLK,   0x44100
        .equ P3OBJ,   0x44100
        .equ P3CUR,   0x44134
        .equ P3BUL,   0x44168
        .equ P3GRE,   0x44204
        .equ P3ACT,   0x442a0
        .equ P3DEAD,  0x442a1          | = 41657
        .equ P3INV,   0x442a2          | = 41659
        .equ P3LIVES, 0x442a3          | = 4005f
        .equ P3NADES, 0x442a4          | = 40053
        .equ P3SCORE, 0x442a8          | = 40058
        .equ P3NEXT,  0x442ac          | = 40064
        .equ P3DX,    0x442b0          | = 4164e
        .equ P3DY,    0x442b4          | = 41652
        .equ P3STG,   0x442b8          | = 421d4
        .equ P3INP,   0x442bc
        .equ P3JOY,   0x442bc          | = 40020
        .equ P3BLKE,  0x442bc
        .equ P3B1,    0x442c0          | B1 B2 B3 START COIN mantenidos
        .equ P3E1,    0x442c6          | idem, recien pulsados
        .equ P3E2,    0x442c7
        .equ P3E3,    0x442c8
        .equ P3EST,   0x442c9
        .equ P3ECN,   0x442ca
        .equ SAVSC,   0x442d0
        .equ SAVST,   0x442d4
        .equ PASS,    0x442d6
        .equ P3END,   0x442e0
