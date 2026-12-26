# NOTAS_JUEGO — Ghouls'n Ghosts (`ghouls`, World), 2 jugadores simultáneos

## Ficha
- **Máquina:** CPS-1 (`src/mame/capcom/cps1.cpp`, `cps1_10MHz`). 68000 a 10 MHz, unos 167.700 ciclos por fotograma. Sonido Z80 (no tocado). Sin protección.
- **Programa:** `dme_29`/`dme_30` ($00000-$3FFFF, par/impar) y `dme_27`/`dme_28` ($40000-$7FFFF). `dm-17` ($80000) son datos.
- **RAM:** $FF0000-$FFFFFF; vídeo $900000. **A5 = $FF8000 siempre**: casi todo se accede como `d16(A5)`. Aquí las variables se escriben con los 16 bits bajos.
- **Entradas:** $800000 (P2 byte alto, P1 byte bajo), $800018 (monedas y START), $80001A-1E (DIP). Ya normalizadas en `[0676]` P1, `[0678]` P2, `[b63e]` START (bit 0 y 1, 1 = pulsado).
- **Autotest:** suma los bytes de cada chip; `build.py` compensa la suma con relleno, así que no salta.
- **Modo original:** alterno, vidas y continue. El manejo de P2 ya existía.

## Sistema
- Multitarea cooperativa: 16 tareas (`$634`); `$830` = esperar un fotograma, `$8b8` = esperar d0, `$696` crear tarea, `$6ba` matar.
- Bucle de partida: `$b33a` empezar, `$b342` empezar vida, `$b3a0` empezar fase, `$b3ac` bucle, `$b434` fin de partida, `$9c66` final del juego.
- Una vuelta de juego = `$396a`: tiempo, mando `$79b0`, generador `$18e34`, entorno `$1ae04`, jugador `$b574`, cámara `$39de`, fondo `$5486a`, posición `$29c2`, disparos `$df0e`, enemigos `$d96c`/`$d97c`, magia `$e138`, efectos `$de4a`, vida extra `$640be`, dibujo `$e5a2`.
- Orden de fases (`[+2e]`): 0, 1, 3, 5, 7, 9; `[+2f]` = segunda mitad. **2, 4, 6 y 8 no existen.**

## Jugador
Estructura de $60 bytes: P1 `$FF079A`, P2 `$FF07FA`; `[0868]` apunta al actual y `[06d0]` es su número.

| Campo | Qué es |
|---|---|
| +0, +4 | X, Y (16.16; la Y crece hacia arriba) |
| +8 | bit 0 en el aire, 1 disparando, 2 golpeado, 3 muriendo, 4 montado en plataforma, 7 capa |
| +10, +11, +12 | aguante, armadura, modelo (0 huesos, 1 calzones, 2 armadura, 3 oro) |
| +13 | vidas · +14/+16 velocidad · +2c arma (6 = la final) · +2e/+2f fase · +58 puntos BCD |

Variables sueltas del jugador: `[085a-0877]`, `[0930-095b]` (`[0931]` inmune, `[0932]` su duración, `[0952]` y `[0966]` rutinas en curso), `[095e-0963]`, `[0992-09a1]` disparos en vuelo por arma, `[c052-c058]` barra de carga, `[d0ac-d0e3]`, `[d120-d12b]`, `[d12c-d26f]` magia (solo se cambia si alguien lleva oro).
- **Globales aunque parezcan del jugador:** `[095c]`, `[095d]`, `[0964]` (tiempo parado), `[d106-d11d]` (**contador de esqueletos**), `[d586]`.
- `[092c]` fase terminada, `[092d]` ha muerto, `[c051]` tiempo agotado.

## Objetos
- Enemigos: 5 tablas seguidas desde `$FF1A72`, $80 bytes cada uno (266). Disparos `[0a08]` 18×$60, efectos `[c05e]` 9×$60, magia `[c434]` 6×$60.
- Los bucles cuentan los vivos en D7. **Los objetos con partes descuentan ellos las suyas** (las partes tienen estado 0): si se salta al padre hay que parar en el fin de la tabla.

## Diseño del hack (`fuente/gng2p.s`, 68 ganchos en `ganchos.py`)
- **Contexto simétrico:** `SETCTX(n)` guarda y carga el bloque del jugador. Unos 4 cambios por vuelta.
- **Dos pasadas de enemigos:** cada enemigo se ejecuta entero con el contexto de su objetivo (tabla `TGT`, el más cercano, revisado cada 16 fotogramas). El contacto (`$509c`) se comprueba además con el otro, con cambio ligero.
- **Autor de la baja:** tabla `HIT`, anotada al dar el disparo; `$5e08` suma a quien toca.
- **Plataformas y muros (`TWICE`):** la rutina original se llama otra vez con los datos del otro, con el estado "montado" guardado aparte (`DUOF`).
- **Lenguas de la fase 4** (objeto con rutina `$493a0`, gancho `$493d4`): cada jugador tiene su estado en cada lengua (bytes $41, $0f, $1f; los del otro en `DUOF/DUOG/DUOH`),
  su empuje `[094a]`, qué lengua lo lleva `[d6ea]` y si está agarrado `[d6eb]`. Mientras alguien use la lengua o esté agarrado (`[0966]=$b5e4`), el objeto no cambia de objetivo.
- **Trozos de armadura y doble de la daga** (efectos con rutina `$c8c6` y con cuadros `$20228`): `H_OBJ` en `$ed0c` los pinta con la paleta de su dueño (`OEFF`).
- **Escenas y mapa:** `H_ENT` en `$68252` (dibujante de figuras; a6 = figura, a4 = sprites) repite a Arthur 32 píxeles detrás (9 en el mapa) con la paleta $1A.
  Tipos en `$1f(a6)`: 0 caballo, 2 y 3 caballero, 5 mapa (solo a dos); $0d rey y $0f jinete de la presentación (siempre).
- **Saltar escenas:** `SKIP1` (`$8760`, escena inicial) y `SKIP2` (`$4326`, mapa) miran también los botones de P2. A dos hace falta pulsación nueva. `START` borra `+$38` de P2 (escena inicial pendiente).
- **Cámara:** jugador ficticio `FAKE` al que apunta `[0868]` solo durante `$39de`.
- **RAM propia:** $FFE000-$FFED5F. **ROM propia:** $71A00-$74001 (quedan 40.900 bytes hasta $7DFF0) y trampolines en $A0-$F0.
- **Paletas de P2:** sprites $1A (armadura) y $1B (oro), que nadie más usa; la $1C es del doble de la daga; toman el brillo de la de P1 (fundidos).
- Con un jugador (`SIM=0`) todos los ganchos siguen el camino original.

## Pruebas (`fuente/pruebas`, MAME 0.264 con Lua)
- `reg.sh`: original contra hack a un jugador, RAM vuelta a vuelta.
- `solo.sh`: P2 solo en el hack contra P1 en la original.
- `leng.lua`: arrastre de las lenguas, comparado con la original.
- `sts.sh` (robots), `boss.lua` (jefes), `k1.lua` (cambios de fase y final), `f1.lua` (entrar, morir, continuar), `g1.lua` (oro, magias, cámara).
- Azar: hay que fijar `[1300-1307]` y `[d5a0]` en cada vuelta; el primero lo mueve otra tarea que depende del reloj.

## Límites conocidos
- En la partida perdida solo firma el récord quien tiene más puntos.
- El final sale con un solo Arthur: son partidas grabadas y un dibujo de fondo. El mapa dice READY.
- Los puntos de un jefe hecho de varias partes pueden ir al más cercano y no al que da el último golpe.
- Jefes de las fases 4 y 5 y Lucifer: probados con robots sin cuelgues, pero ninguno llegó a matarlos.
- Sin paquete HBMAME.
