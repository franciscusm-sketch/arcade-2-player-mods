# Bionic Commando, 2 jugadores simultáneos: notas técnicas (24-12-2026, corregido el 26-12-2026)

## Ficha
- Set `bionicc` (Euro): `tse_02.1a`/`tse_04.1b` ($0–$1FFFF, par/impar) y `tse_03.2a`/`tse_05.2b` ($20000–$3FFFF). El ZIP es *merged*: los clones van en subcarpetas y no se tocan.
- 68000 a 12 MHz sin cifrar, unos 199.700 ciclos por fotograma (6 MHz de píxel, 384×260: 60,1 Hz). Z80 de sonido. MCU 8751: lee monedas y mandos por DMA; no calcula nada del jugador.
- IRQ2 = VBLANK, IRQ4 = entradas. Mini sistema cooperativo con tareas (`trap`); la lógica es la tarea `$84EE`, **una vuelta por VBLANK**. Un cambio de tarea solo ocurre en las esperas (`$458C`).
- A5 = `$FFC000`. Paleta en RAM (`$28A(a5)`, se vuelca por cuartos). 128 sprites por lista. La Y crece hacia arriba.
- Sumas de ROM en `$2FFF0–$2FFF6` (una palabra por cada 64 KB): `build.py` las recalcula.
- El monedero no se bloquea durante la partida.
- ROM libre: `$2BBE0–$2FEFF` (17 KB) y los vectores `$C0–$3FF`.

## Lo importante: el modo simultáneo ya estaba a medias en la ROM
Capcom dejó un segundo jugador en `$690`, su brazo en `$D60`, gráficos y paleta propios (paletas de sprites 0 = P1, 7 = P2), enemigos que eligen entre los dos,
colisiones para los dos, una cámara para dos (`$93B0`, `$9620`) y una pantalla de récord en la que firman dos a la vez.
Faltaba: llamar a la rutina del jugador para P2, sus balas, el mando, vidas y puntos, reaparición, escenas y unas 20 rutinas de objetos que solo miraban a `$640`.
**No hay intercambio de contexto:** P1 es siempre `$640` y P2 siempre `$690`.

## RAM (desplazamientos sobre A5)
| Dirección | Qué |
|---|---|
| `532` | estado: 0 inicio, 2 preparar fase, 4 jugando, 6 continue, 8 fin de fase, A espera |
| `550` créditos (.w) · `558` monedas/START · `55A/55C` mandos P1/P2 (.w: actual, anterior) · `562` mando en uso | bits del mando: 0 B, 1 A, 2 der., 3 izq., 4 abajo, 5 arriba |
| `567` "dos jugadores" (siempre 0) · `568` jugador actual (elige gráficos) · `56A` partida de verdad · `56D` vidas iniciales | |
| `57E` vidas P1 · `57F` índice de vida extra · `584` siguiente · `588` fase · `58C` puntos · `5A0` tiempo · `5BE` P1 caído | |
| `595` = fase y `596/598` = cámara | arranque a mitad de fase (lo usan los trucos y las pruebas) |
| `640` / `690` | **jugadores** (80 bytes): +0 activo, +2/3/4/5 estado, +8 X, +C Y, +10 visible, +17 número, +1E mando, +30 golpe, +35 arma, +3B inmunidad |
| `6E0` 8 balas (0-3 de P1, 4-7 de P2) · `960` / `D60` brazos (16 eslabones de $40) | |
| `8E0` cámara (+8 X, +C Y) · `1160` 30x$40 · `18E0` · `2060` · `27E0` objetos (+17 = tipo) | |
| `3A72` | puntero a la salida · `3AA6` quién firma |
| `3B00–3DBF` | **RAM del hack** (`mode`, `st0`, `st1`, `vis`, `scn`, vidas y puntos de P2; `TB` autor, `TGT` objetivo, `TB2`) |

## Rutinas
`$8600` fotograma · `$8FF8` lógica · `$126C0` jugador · `$14D48` brazo · `$A626` choques · `$9034` cámara · `$27B0` sprites · `$8678` tarea de muerte y paracaídas de P1 · `$8380` continue ·
`$5AFA` fin de fase · `$79F2` entrada · `$20BA` encolar tarea (`$6xx` = puntos, bit 7 = P2) · `$295F8` récord · `$12690` fuera de pantalla · `$12DB0` pierde vida.

## Diseño
- `h_play` llama a `$126D4` con P2 y `$568`=1: así usa sus gráficos sin tocar nada.
- `st1`: 0 fuera, 1 jugando, 2 en paracaídas. El de P1 lo lleva su tarea original; el de P2, `chute`.
- `reune`: el rezagado (`apart`) o el que sale de pantalla (`h_off`) baja en paracaídas sin perder vida y conserva el arma. Foso = fuera por abajo con la cámara en su tope.
- Autor: al morir un objeto, `h_own` (final de los 12 bucles de choque) apunta quién fue; `h_q` pone el bit 7 en los puntos.
- Objetos que solo miraban a P1: `NEAR` les presenta al más cercano (intercambio de 80 bytes solo durante su rutina); trampas, puertas y plataformas se ejecutan para los dos.
- Escenas: P1 es el actor y P2 una copia de sus sprites 24 px detrás con la paleta 7. Si solo queda P2, él hace de actor (`$568`=1). Al terminar, `regroup` los separa.
- **Paracaídas:** el de P1 dibuja en `$FE0800` (16 sprites) y el de P2 en `$FE0880`. Los sprites no se borran solos: quien deja de dibujar tiene que limpiar su hueco (`clspr`, y `$88F4` para P1).
  Si nadie pulsa, `$8888` suelta solo al jugador en la última pasada, y ahí **acaba dibujando ella misma en `$FE0800`**. Por eso `chute` no la llama en esa pasada (`+$11` = 0): hace la cuenta y pone el estado 4.
- Erratas del original corregidas (solo afectan a P2): `$230EC` y `$23616`.

## Montar y probar
- `python3 fuente/build.py` (necesita `binutils-m68k-linux-gnu`) lee `bionicc.zip` y escribe `roms/bionicc.zip`. Comprueba los bytes de los 69 ganchos.
- `fuente/pruebas` (ajustar rutas en `run.py`): `reg.py` un jugador contra el original · `solo.py` P2 solo contra P1 original · `f1.lua` funciones · `f2.lua` reunión · `par.lua` paracaídas sin pulsar nada (ningún sprite olvidado) · `escs.py 2pcd` salidas de las 5 fases · `stress.py` robots (`restos` = fotogramas con sprites de paracaídas olvidados: tiene que ser 0) · `tr.py` trucos.
- **Saltos falsos:** poner `532`=8 lejos de la salida, o teletransportar la cámara, cuelga también el original (el fondo se carga por columnas). Usa `595/596/598`.
- La tarea `$40` de la entrada sigue viva unos 10 s: forzar el fin de fase antes no hace nada.
