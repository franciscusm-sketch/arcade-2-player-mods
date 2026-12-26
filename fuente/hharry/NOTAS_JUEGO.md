# Hammerin' Harry (hharry) a 2 jugadores simultáneos: notas

Todo lo necesario para seguir en otra sesión sin volver a investigar. Direcciones `seg:off` del V30; RAM en `A000:xxxx`.

## Ficha
- Set `hharry` (World, Irem **M81**), driver `src/mame/irem/m72.cpp`. El ZIP trae los clones en subcarpetas; se usan los ficheros de la raíz.
- **CPU:** NEC V30 (x86 de 16 bits) a 8 MHz, sin cifrar. 145.400 ciclos por fotograma, 55 Hz.
- **ROM de programa** (4 ficheros, par/impar): `00000-3FFFF` y `60000-7FFFF`. `40000-5FFFF` no lo llena ninguna ROM. Sin bancos.
- **RAM** `A0000-A3FFF` (pila desde 4000 hacia abajo; no pasa de 3FB8). Sprites `C0000`, paletas `C8000/CC000`, fondos `D0000/D8000`.
- **E/S:** puerto 0 mandos (P1 byte bajo, P2 alto; bit0 der, 1 izq, 2 abajo, 3 arriba, 6 botón 2 = saltar, 7 botón 1 = golpear), 2 = START/monedas, 4 = DIP, salida 0 = sonido.
- **Lógica:** entera en la IRQ de VBLANK (`0:005E`). El bucle principal (`1000:`) dibuja columnas, marcador y cambia de pantalla. `[F2]`=FF mientras corre la lógica; si aún corre al llegar el siguiente VBLANK, se pierde un fotograma.
- **Color:** paletas en RAM, 16 de sprites que se reparten solas (`234` = id de cada hueco, `244` = usos). Datos en `25000 + id*30h`.
- **Original:** 2 jugadores alternos, vidas y continue. P1 y P2 tienen bloque propio (`A44` / `A54`).
- **Suma de arranque:** tabla en `1000:3BA2`, 3 trozos x 2 sumas, cada una con su complemento. `build.py` la recalcula.

## RAM original importante
| Dir. | Qué es |
|---|---|
| `F0` | modo de la IRQ: 0 nada, 2 carga, **4 juego**, 6 escenas |
| `F4` | contador de lógica, baja 1 por vuelta |
| `FC/FD/FE` | reloj (fracción, segundos BCD, minutos) |
| `99C` | 1 dos jugadores, 2 turno de P2, 4 vida perdida, 8 tiempo agotado, 10h tramo siguiente, 20h fase superada |
| `996/997` | fase (0-5) / tramo |
| `A44+n` | bloque: 0-2 puntos BCD, 3 vidas, 4 fase, 5 tramo, 6 vuelta, 8 poderes, Ah continues |
| `A6B` | 1 = demo |
| `AE` | qué repintar del marcador (bits 0-3), bit 4 para el reloj |
| `BE0-C3F` | **jugador**: +0 rutina, +3 giro/plano, +Ch fotograma, +10h x, +12h y, +14h/+16h velocidad, +28h poderes (`C08`), +2Ah mando, +4Ch inmunidad |
| `C08` | 1 golpeado, 20h velocidad, 40h martillo, 80h martillo gigante, 100h casco |
| `C40`, `C80` | cabezas de las listas de enemigos; objetos en `CC0-2CBF` (128 x 40h; +4/+6 enlaces) |
| `B98-B9E` | rutinas de cámara; `2C/36` y `40/4A` posición de cada plano; `34/3E`, `48/52` lo que avanza |
| `2CC4` | caja del cuerpo; `2CD0` caja del golpe; `2D26` lista de sólidos; `3074` quién va montado en qué |
| `BA8/BAA` | temblor de martillazo |

Coordenadas en 1/64 de punto, relativas a la pantalla: x de D400 a 2C00, y de E400 (arriba) a 2000 (abajo).

## Rutinas originales
`0:0244` jugador+cámara · `02BC`/`0291` listas de objetos · `0303` borrado aplazado (**hace `pop` de la dirección de vuelta**) · `01E3` crear objeto · `0358/039C` entrar/salir de la lista de dibujo · `047A` cambiar paleta · `06BB` sumar puntos · `061E` fase superada · `1740` nace el jugador · `1CDD` cae · `1DC1` celebra · `1E8F` muere · `2183` vigila golpes · `2CF2` daño por contacto · `2D7F` contacto (objetos, salidas) · `2E05` golpe a un objeto · `2F4C`/`3118` choque con sólidos · `2B0A` plataformas · `3E5E-4008` cámara por umbrales · `3E8A`/`3ECE` tope de avance · `6D7B` coger objeto · `1000:026D-04D8` bucle de partida · `1000:067E` carga de tramo · `1000:20E7` marcador · `1000:22C2` continue · `1000:23D4` récord.

## Cómo está hecho
- **Intercambio de contexto.** El código original trabaja siempre con `0BE0`. `setctx` guarda el jugador cargado en su bloque (`B1`/`B2`) y carga el otro: `BE0-C3F` (menos los enlaces de dibujo +8..+B), `3260-3267`, `2CC0-2CDD` (menos `2CC2`) y `ADE`.
- **Cambio ligero** (`lite`): para la IA de los objetos solo se cambian x, y, giro y poderes. Es lo que más rendimiento dio. `setctx` lo deshace solo.
- **Cada objeto** pasa por `0:2DB7` antes de ejecutarse: ve a su dueño o al jugador más cercano. El objetivo se guarda en `TAG` y se revisa cada 8 fotogramas.
- **`TAG`** (1 byte por objeto): dueño u objetivo, último que le pegó (para los puntos) y "ya golpeado" de P2. Lo lanzado de un golpe hereda el autor (`H3309`).
- **Cámara** (`camera`, `focus`): se pone un foco en `0BF0/0BF2`, corre el guion original y se aplica a los dos lo que se haya movido. Horizontal: manda quien empuja hacia fuera; vertical: juntos, el de abajo; separados, solo lo que sobresalga. `TVX/TVY` guardan el umbral del guion para que el foco no se pase. `XLEAD`: si alguien quiere subir y el guion solo atiende la horizontal (p. ej. `0:3B2E`, tramo 4 de la fase 2), se centra en él. `3E8A/3ECE` no dejan que nadie se salga.
- **Saltar escenas:** el juego mira `[0C0B]` (flancos del mando del jugador activo) en `0:EAEF`, `0:F2DB` (intro) y `1000:24E1`. `skb` añade los botones de los dos (`[0A]`/`[0B]`) si es partida a dos. El mapa entre fases no se puede saltar ni en el original.
- **Trepar** exige `y >= EE00` en pantalla (`0:1BF8`): el margen de arriba de la cámara es `F200`.
- **Fase superada** (`victory`): 1DC1 cae, 1DF5 anda, 1E4B espera al otro, 1E5A/1E79 pose a la vez. Si uno no llega en 3 s, se le pone al lado. Con `CLR`=1 no hay reuniones. Al posar, si el otro ya posa a menos de 24 px, se aparta 28 px hacia el lado contrario al otro (antes iba hacia el lado equivocado y quedaban uno encima del otro; 22-12).
- **Dibujo:** el cuerpo de P2 tiene un nodo propio (`N2`). En las escenas se copian los sprites de Harry con la paleta de P2.
- **Paletas de P2:** ids BE (normal, verde), BF, C0, C1 (velocidad, morado).

## Variables nuevas
`3400` B1, `3490` B2, `3520` N2, `3580` TAG, `3600/3604` x,y de cada uno, `360F` MPG (dos bloques en marcha), `3614/3615` inmunidad, `3618/3619` estado (0 fuera, 1 vivo, 2 muriendo, 3 espera), `361A` jugador cargado. El juego borra `0A6C-3EFF` al cargar cada tramo. Persistentes: `3F00` partida a dos, `3F01/3F02` tiene vidas, `3F03` último START.

## Huecos
- `3D997-3FFFF`: código nuevo en `3D9A:0000` (7,8 KB usados, 2 KB libres).
- `72990-7401F` (5,7 KB) y `7F450-7FFEF` (2,9 KB) parecen libres; no se han usado ni comprobado.
- Segmento 0: quedan unos bytes en `2D4A-2D6F`, `2D84-2D8F`. `FFE8` y `1000:5197` ya usados.

## Pruebas (`fuente/pruebas`, MAME de Linux con guiones Lua)
- `reg.py`: un jugador, original contra hack, RAM y sprites en cada vuelta de lógica.
- `solo2.py`: **P2 solo en el hack contra P1 en el original**. Detecta cualquier fallo del intercambio.
- `fun.lua`, `fun2.lua`: una comprobación por función. `stress.py`, `subs.py`: robots por los 45 tramos.
- `cam.py`: uno activo y otro quieto, en desacuerdo o trepando; distancia avanzada y cambios de sentido de la cámara contra el original. `esc.lua`: escaleras. `boss.py`: jefes matados de verdad.
- `load.lua`, `brk.lua`, `prof.py`: carga, reparto por partes y ciclos exactos por rutina.

## Decisiones y límites conocidos
- A dos, el marcador no enseña el récord: su sitio es para los puntos de P2.
- El temblor del martillazo contra el suelo es uno para los dos, como en el original.
- Un solo jugador más allá del borde no puede tirar de la cámara: a 0,6 s se reúnen.
- Si uno se queda sin vidas y vuelve con START, sus puntos anteriores no entran en el récord.
- Diferencias con el original a un jugador: ninguna en la lógica. La IRQ tarda un 1-3 % más, y eso puede mover en un fotograma la carga de una columna del fondo.
- Rendimiento a dos: ver el LEEME.
