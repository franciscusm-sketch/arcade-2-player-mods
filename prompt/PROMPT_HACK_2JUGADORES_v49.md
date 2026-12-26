# Prompt maestro: convertir un juego arcade en 2 jugadores simultáneos (MAME / HBMAME) — v49

> **Versión 49, 26-12-2026. Es el prompt GLOBAL: solo método y lo que sirve para cualquier juego.** Reúne lo aprendido en 28 juegos (apéndice B).
> Sustituye a todas las anteriores. La 9 no existe: varios juegos hechos a la vez crearon cada uno la suya y se retiraron; aquí están unidas.
>
> **Carpetas fijas (no hace falta preguntarlas; si alguna no está conectada, pide acceso):**
>
> | Qué | Dónde |
> |---|---|
> | Código fuente de MAME | `D:\CLAUDE\MAME` (en `SRC`) |
> | MAME con el que juega el usuario (ruta por defecto de los `.bat`) | `D:\EMULADORES\groovymame_0287.222c_win-7-8-10\mame.exe` |
> | Este prompt, siempre el de número más alto | `D:\CLAUDE\ROMS\prompt global` |
> | Cómo está hecho el repositorio de GitHub y cómo actualizarlo | `D:\CLAUDE\ROMS\prompt global\REPOSITORIO_GITHUB.md` |
> | Juego: ROM original, resultado y notas | `D:\CLAUDE\ROMS\<JUEGO>` |
> | Prompt individual del juego | `D:\CLAUDE\ROMS\<JUEGO>\prompt\PROMPT_<JUEGO>_2J.md` |
>
> **Al terminar cada juego se hacen dos cosas, en este orden: su prompt individual, que dice de qué versión del global parte, y la versión nueva del global** (sección 11).
>
> **Cómo trabaja el usuario:** un solo proyecto común, **«Arcade ROM mods»** (juegos a 2 o 3 jugadores), con **un chat por juego** (sección 11). Cada chat lee este prompt y el individual de su juego. Puede haber varios trabajando a la vez:
> este prompt y la web son de todos, así que mira siempre cómo están justo antes de escribir (sección 11).
>
> **Cómo usarlo en un juego nuevo:** basta con decir el juego. Lee este prompt, la ficha del driver en el código de MAME y, si se parece la máquina, un proyecto
> anterior (apéndice B). Casi cada línea fue un fallo real, muchas veces encontrado por el usuario jugando.
>
> **El caso típico** es un juego con 2 jugadores **alternos** que pasa a **simultáneos**. Para 3 o más, sección 5c.
> Lo que depende del procesador está en el apéndice A.
>
> Los datos concretos de cada juego (direcciones, rutinas) están en su `NOTAS_JUEGO.md`, no aquí.

## Instrucciones del proyecto común «Arcade ROM mods»

Valen para todos los chats del proyecto, uno por juego. Es también el texto que va en las instrucciones del proyecto en Claude: es corto a propósito, porque el método está en este prompt y copiarlo allí daría dos versiones.

```
Modificamos juegos arcade para 2 o 3 jugadores simultáneos en el MAME normal. Un chat por juego. Habla en español.
Al empezar, lee en este orden:
1. D:\CLAUDE\ROMS\prompt global\PROMPT_HACK_2JUGADORES_vN.md, el de número más alto.
2. D:\CLAUDE\ROMS\<JUEGO>\prompt\PROMPT_<JUEGO>_2J.md y NOTAS_JUEGO.md, si existen.
Otros chats pueden estar trabajando: antes de escribir en el prompt global o en la web, mira cómo están ahora.
No toques la carpeta de otro juego. Nunca subas ROM a GitHub.
Web: https://github.com/franciscusm-sketch/arcade-2-player-mods
Antes de tocarla, lee D:\CLAUDE\ROMS\prompt global\REPOSITORIO_GITHUB.md en vez de explorar el repositorio.
```

Cómo mover o cerrar un chat y dónde apuntar los fallos: sección 11.

**Índice:** 0 ficha · 1 entrega y eficiencia · 2 reglas por defecto · 3 herramientas · 4 investigación · 5 diseño ·
6 lista de comprobación · 7 pruebas · 8 rendimiento · 9 `.bat` y paquete · 10 errores · 11 prompts individuales y global ·
A procesadores · B proyectos

---

## 0. Antes de nada: ficha de la máquina (10 minutos)

Rellénala en `NOTAS_JUEGO.md` antes de desensamblar. Sale casi toda del driver de MAME y cambia el plan entero.
No supongas que el hardware es el del proyecto anterior.

- **Carpeta correcta:** comprueba que contiene la ROM del juego pedido (en RoboCop estaba conectada la de Cabal).
  Si el mensaje del usuario nombra dos juegos, manda la carpeta y lo último que diga.
- **Set y ficheros:** set padre y clones. Un ZIP "merged" trae los clones en subcarpetas: identifica por CRC los
  ficheros del programa del set elegido y no mezcles clones.
- **CPU y reloj:** tipo exacto, ciclos por fotograma (reloj / refresco) y si está **cifrada** (Konami-1, FD1094,
  Capcom...: si el código desde el reset no tiene sentido, lo está).
- **¿Dónde corre la lógica?** (y qué variable vale distinto de 0 mientras corre: es el punto seguro de las pruebas y el
  medidor de carga). En el bucle principal o entera dentro de la IRQ de VBLANK, con el bucle principal
  solo para tareas encoladas (GnG, Kicker, Commando). ¿Cuántos VBLANK espera cada vuelta? Si espera dos
  (RoboCop), el presupuesto es el doble.
  Mira qué bit de interrupción habilita el juego: Green Beret usa una que salta un fotograma sí y otro no (30 vueltas/s, el doble de ciclos, y los tiempos van en vueltas).
- **Refresco según la versión de MAME:** puede cambiar (Trojan: 60 Hz en 0.264 y 55,4 en 0.289, un 8 % de ciclos). Mide con los ciclos de la versión del usuario.
- **¿Hay tareas o planificador?** (1942, CPS-1, Tiger Road). Apunta qué hace cada una, quién interrumpe a quién y dónde cede el paso: decide dónde es seguro cambiar de contexto.
- **¿Se puede anidar la IRQ de la lógica?** Rastan abría las interrupciones justo antes del `rte`: con vueltas de más de un fotograma desbordaba la pila y parecía un fallo del hack.
- **Mapa de memoria:** ROM (y huecos que el mapa admite pero el set no llena), **bancos de ROM** y registro que los
  elige, RAM de trabajo, sprites, vídeo, color, E/S, perro guardián. **¿La RAM puede ejecutar código?** Si puede, cambia el diseño entero (5d).
- **Interrupciones:** VBLANK, otras periódicas (NMI, temporizadores) y qué bit las habilita.
- **Otras CPU:** sonido (latch o chips directos) y protección. Averigua si la de protección calcula algo del
  jugador (en RoboCop, las balas enemigas).
- **Entradas:** P1, P2, COIN/START, DIP. ¿Hay ya mando de P2 (el de cocktail)? ¿Se voltea la pantalla en su turno?
  ¿DIP de "mandos de pie: uno/dos"? ¿El juego **bloquea el monedero** durante la partida (`coin_lockout_w`)? Entonces nadie puede entrar a mitad: déjalo abierto.
- **Color:** paleta en RAM (se recolorea al vuelo) o en PROM (solo se elige entre las paletas que existen).
  Con PROM, mira pronto si alguna distingue a P2: si no, es la única pregunta que merece parar (5b).
- **Sprites:** cuántos, tamaño, límite por línea, orden de dibujo. ¿La tabla de objetos es la de sprites?
- **Ejes:** hacia dónde crece la Y y si la pantalla está girada.
- **Comprobación de ROM/RAM al arrancar:** si llega a ejecutarse, dónde está la tabla de sumas y qué pasa si falla. Si suma por chip o por XOR, basta con compensar en bytes libres.
- **Diales y ratones:** ¿quién los lee? Si es un microcontrolador con una línea que elige mando, haz una segunda lectura en la misma interrupción cambiando esa línea. Guarda el dial en variables propias y pásalo al
  contexto una vez por vuelta. Los botones, con flanco por jugador: el original suele comparar el puerto entero y uno dispararía al soltar el otro.
- **¿El driver pide ROM internas de un chip?** (`m68705p5/bootstrap.bin`). Como el `.bat` usa su propio `-rompath`, tienen que ir en `roms`. Muchas veces están dentro del volcado del propio chip: compruébalo por CRC.
- **Los nombres de ROM cambian entre versiones de MAME** (Flying Shark: `b02_18-1.p8` y `.m8`). Con la suma cambiada, MAME ya no la encuentra por CRC y solo mira el nombre: pon la misma ROM con todos sus nombres.
- **¿Qué se mueve, el jugador o el fondo?** En Black Tiger y Rygar el avance mueve el mapa y el jugador casi no cambia de sitio: decide el diseño de la cámara a dos (5a).
- **¿Hay un modo simultáneo a medias, sin usar?** Búscalo antes de diseñar: enemigos que comprueban un segundo bloque igual al del jugador (`tst.b` a dos direcciones separadas por el
  tamaño de la ficha), choques repetidos para otra dirección, cámara con dos ramas, firma de récord para dos. Bionic Commando (alterno de cara al público) lo tenía casi entero.
- **Modo de 2 jugadores original:** ninguno, alterno o simultáneo. **¿Vidas o energía con *continue*?**
- **ROM y RAM libres** candidatas (se confirman en la sección 4).
- **La placa que diga el encargo puede estar equivocada:** búscala en el driver. Super Pang se pidió como CPS-1 y es una placa de Mitchell con Z80 cifrado; de Ghouls'n Ghosts solo valía el método.

## 1. Qué hay que entregar y cómo trabajar

### 1a. Entrega

> **Mientras se itera, solo lo mínimo para probar:** ROM modificada, `.bat`, fichero de trucos y una nota de
> cambios. **El paquete de HBMAME** (driver, IPS, ZIP, README, capturas, SUBMISSION) **solo cuando el usuario lo pida.**

- **Tiene que funcionar en el MAME normal, sin recompilar:** mismos nombres y tamaños de ROM en una carpeta
  `roms` propia que el `.bat` pasa con `-rompath`. El aviso de CRC se acepta. No uses ROM que exija cambiar el
  driver, salvo permiso del usuario.
- Solo se modifica el programa de la CPU principal (gráficos, PROM y sonido, solo si se acuerda).
- Con **un solo jugador, el juego es idéntico al original**, comprobado (sección 7). Las excepciones pedidas por
  el usuario (textos, presentación, subtítulo) se dicen expresamente.
- El simultáneo sustituye al alterno, sin voltear la pantalla.
- Todo reproducible desde la carpeta del proyecto: fuente, ensamblador, montador, emulador, pruebas.
- Di siempre qué está probado en el emulador, qué en MAME real y qué falta.

### 1b. Forma de trabajar

1. **Por fases, cada una probada:** ficha → mando y créditos → P2 aparece y se mueve → muere, reaparece y continúa →
   marcador → enemigos y colisiones → puntos → salidas de fase y transiciones → presentación, bonus y pantallas
   especiales → colores → rendimiento → paquete. Si el juego lo permite, entrega ya jugable de principio a fin:
   un primer hito con P2 invulnerable (Kicker) obliga a otra ronda.
2. Antes de entregar, **repasa la sección 6 entera**.
3. Ante un fallo: **reprodúcelo primero con una prueba que falle** (y que falle también con la versión anterior);
   arregla y deja la prueba en la batería.
4. Trabaja en una copia; al terminar, remonta en el equipo del usuario y compara el SHA1.

### 1b bis. El orden que mejor ha salido (Hammerin' Harry: jugable a la primera)

1. Ficha y MAME en el entorno (con un guion que mete moneda y START y saca capturas).
2. Desensamblado completo con referencias cruzadas **antes de escribir nada**, y lista de quién lee y escribe cada variable del jugador.
3. Leer enteras solo estas rutinas: jugador, colisiones, cámara, muerte, bucle de partida, marcador, crear y borrar objeto. El resto, por búsqueda.
4. Diseñar el conjunto y escribir **todos los ganchos de una vez**, con salida inmediata al código original si no hay partida a dos.
5. Regresión a un jugador → **P2 solo contra P1 original** (sección 7) → funciones → robots → rendimiento → capturas.
**Repetido en ocho juegos más, y volvió a salir:** los dos jugando en la primera ROM que arrancó. Lo que más ahorra es la lista de **cada variable con las zonas de código que la
tocan**: de ahí sale el bloque de contexto casi hecho, qué es de cada jugador y qué técnica conviene (5a).

### 1c. Eficiencia

- **La salida de cada orden, siempre acotada** (`| head`, `| cut -c1-150`, `grep`): un guion que falla en cada fotograma puede imprimir miles de líneas.
- Pide al desensamblador rangos con la dirección y el texto, sin los bytes: ocupa la mitad.
- Ficheros largos (fuente, montador): escríbelos **directamente a disco por trozos**. Meterlos dentro de otro guion hizo perder dos veces 900 líneas.
- Las pruebas largas, en segundo plano, mientras se escriben las notas o el paquete.
- Antes de lanzar 50 pruebas, lanza una y mira que entra en partida. No lances dos baterías a la vez con los mismos ficheros temporales.
- Copia al entorno, **al empezar**, todo lo que vayas a necesitar del equipo del usuario: la conexión se puede caer a mitad.
- **Si se cae al entregar:** manda un ZIP por el chat, di claramente que no está en su carpeta y, al volver, cópialo y compara el SHA1 **fichero a fichero**.
  Si el usuario ya lo ha descomprimido, Windows lo deja en una subcarpeta con el nombre del ZIP: mira ahí antes de decir que falta, y pásalo a la carpeta del juego (Flying Shark).
  Los `.png` pueden cambiar al copiarse sin que sea un fallo; ROM, código, trucos y `.bat` tienen que ser idénticos. Al volver, mira antes qué hay: otro chat puede haber escrito algo.
  En su carpeta no se puede borrar sin permiso: no dejes temporales. `tar` no pisa ficheros que ya existan.
- Si necesitas otro proyecto, pide su carpeta de **solo lectura** una vez.
- El montador, con rutas fijas: las variables de entorno no pasan de una orden a otra y una vez escribió en la carpeta de la ROM original.

- **`NOTAS_JUEGO.md` desde el primer día:** ficha, RAM, rutinas, tablas, estados y modos, textos y tareas, ganchos,
  huecos libres (por banco), rutas de fases, límites conocidos y pendientes. Una sesión nueva lo lee y sigue.
- Reutiliza las herramientas del proyecto anterior más parecido (apéndice B).
- Pruebas proporcionadas: lo tocado y la regresión a un jugador; la batería completa, antes de entregar. Una línea
  por comprobación (OK/FALLO).
- **No preguntes lo que puedas decidir:** valor razonable, una línea para decirlo y sigue. Pregunta solo si cambia
  el diseño: ampliar la ROM, reglas raras de bonus, perder una función del juego que el usuario use.
- Una sola tanda de copia por entrega.
- **Qué ha probado ya el usuario, sin preguntarle:** la fecha de `cfg\<set>.cfg` en la carpeta de su MAME dice cuándo cerró ese juego por última vez (y cuántas monedas echó), y `cheat\output.xml`, qué trucos entendió MAME.
  Con `-nowriteconfig` no hay `.cfg`. Dice que se abrió, no que se jugara bien.
- **Comentarios del usuario:** suelen llegar en un mensaje, en un fichero (`bugs/beta-testing.txt`) o como capturas.
  - Si es un fichero, contesta dentro, debajo de cada punto: `>> HECHO / CORREGIDO / NO SE PUEDE / NO REPRODUCIDO`,
    con el porqué y la alternativa.
  - Las capturas sin texto también son peticiones: di cómo las has entendido. En Green Beret las dos que había en `snap` eran dos fallos, y a primera vista parecían normales: **reproduce el momento de la captura** y mira los segundos siguientes.
  - **Mira su carpeta `snap` al empezar:** guarda ahí capturas con F12 y a veces no lo dice. Antes de dar algo por fallo, repite la misma pantalla con la ROM original
    (en Trojan, los textos pegados al continuar eran del original; el rótulo que faltaba, nuestro).
  - Lo que diga a mitad de trabajo entra en la misma entrega.
- **Cómo debe informar** (díselo al empezar): fase, qué jugador, qué pasaba justo antes y captura con F12 (el `.bat`
  las guarda en la carpeta del proyecto). Mejor varios fallos juntos.

### 1d. Fichero de trucos (`cheat/<set>.xml`), desde la primera entrega

- Vidas y energía infinitas, invencible (P1 y P2 por separado), munición, tiempo, créditos; **elegir fase al empezar,
  saltar a la siguiente**, ir al jefe o al bonus.
- Cada salto **imita lo que hace el juego** (las variables que deja la salida, o el índice de fase escrito después de
  que el juego lo ponga a 0). Compruébalo en todas las fases antes de darlo.
- Ojo con las variables que cambian de sitio en el turno de P2 o tras un relevo: usa condiciones por número de jugador.
- **Fase inicial:** escríbela en el estado justo anterior a prepararla. **Saltar de fase:** pon la marca de "fase terminada" del juego, en el punto donde él la pone.
- Invencible sin parpadeo: mantén el contador de inmunidad en un valor cuyo bit de parpadeo esté a 0.
- La condición se evalúa en cada acción: guárdala antes en una variable temporal. `maincpu.mb@dir` parchea la ROM; guarda el byte al activar y devuélvelo al desactivar.
- **Todos con condición, también los de créditos.** Un truco que escribe siempre cae en la prueba de RAM del arranque y el juego no pasa de ahí (R-Type). Condición: una variable que el arranque deja puesta al acabar.
- **Pruébalos de verdad:** `Xvfb` + `xdotool` abren el menú y un guion Lua lee el efecto.

## 2. Reglas de juego por defecto (no hace falta preguntarlas)

**Entrar y seguir**
- START1 = uno. START2 en el título = los dos (2 créditos). En partida, el que falta entra con su START y un crédito.
- El que entra empieza con **sus puntos a 0**, y se pintan su rótulo y su marcador.
- Quien agota las vidas ve GAME OVER en su lado y puede volver con su START y un crédito. En *continue* sigue
  **el que pulsa su START**, con su mando, su color y su lado; el otro entra después.
- Si no hay vidas sino energía y *continue*, el caído vuelve igual.
- En partida de uno, START2 con crédito mete a P2: es una diferencia admitida con el original, y se dice.

**Morir**
- Reaparece junto al compañero **sin reiniciar la fase ni la música**, con **unos 3 segundos de inmunidad** (parpadeo).
- Aparece en **el mismo piso**, desde un poco más arriba y con la caída normal del juego. No exijas suelo firme: en una fase de ascensor no volvería nunca.
  **Mientras cae no se agarra a nada:** en Green Beret caía sobre el final de una escalera y se quedaba colgado arriba (visto por el usuario).
- Si caen los dos: cada uno pierde su vida y se repite el tramo como en el original.

**Independiente para cada uno:** vidas o energía, munición, arma, proyectiles en vuelo, puntos, vida extra, récord.
Los dos cogen objetos, activan mecanismos y plataformas, provocan el fin de fase y saltan textos y mapas.
Fuego amigo solo si el original lo tiene.

**Pantalla:** la cámara sigue al que empuja hacia fuera (5a); nadie queda fuera. **Rezagado:** si uno frena el avance 0,6 s o queda fuera
0,75–1,5 s (muros, ascensores, plataformas), se reúne con el otro con inmunidad y sin perder vida. Sin esto, dos
jugadores pueden bloquear la partida para siempre. Si el juego guarda dónde está la salida, se mueve **el que esté más lejos de ella**. También cuando el otro trepa por una cuerda.
**Nunca durante una escena de victoria o de salida:** en Tiger Road se la quitaba al ganador y la fase no terminaba.

**Premios de fin de fase, de tiempo y mejoras permanentes:** para los dos.

**Letreros:** a dos, `READY` y `GAME OVER` a secas y centrados. `PLAYER n` solo al escribir el nombre del récord.

**Escenas sin control:** P2 sale también en la presentación, las entradas (helicóptero...), los intermedios y el final.
**Saltar escenas:** todo lo que P1 puede saltar o acelerar con un botón (intro, intermedios, mapas, cuentas atrás, final), P2 también, con su botón.

**Cambiar las reglas, no solo añadir un jugador:** por defecto se conserva la mecánica original y lo único que varía es la dificultad. Las reglas nuevas las pone el usuario. Si las pide, cierra antes de programar:
de quién es cada cosa compartida, qué pasa cuando uno se queda sin nada y el otro sigue, cuándo se acaba y quién paga, a quién le toca lo nuevo que aparece, y los empates. Los dos Arkanoid son el ejemplo:
- **Arkanoid, a la vez sin más:** cada uno con su bola; muere quien pierde las de su color y el otro sigue.
- **Arkanoid II, cooperativo:** la bola es del último que la toca; con todas perdidas explotan los dos, pero solo pierde vida el que se quedó antes sin bolas de su color; las nuevas salen de colores alternos.
Dos juegos de la misma serie pueden querer reglas distintas: no copies las de uno en el otro. Con un jugador, siempre el original.

**Personalización:** si el usuario pide un subtítulo de "edición", va bajo el logotipo, sin quitar los créditos originales.

## 3. Herramientas

No depures solo jugando, y no empieces de cero. Por este orden:

1. **El driver de MAME del usuario** (`src/mame/<fabricante>/<juego>.cpp` y su vídeo): mapa, E/S, DIP, interrupciones,
   formato de gráficos. Léelo de `D:\CLAUDE\MAME\SRC`, no de memoria ni de una web resumida.
2. **Un MAME real en el entorno.** `apt-get install mame` lo trae en un minuto: verifica el romset, carga los trucos y
   juega la ROM con guiones Lua. Si el driver difiere mucho del del usuario, clona su versión y compila solo ese driver
   (`make SUBTARGET=x SOURCES=src/mame/.../x.cpp TOOLS=0 USE_QTDEBUG=0`, unos 25 min con 2 núcleos).
   - `-video none -sound none -nothrottle` y un guion Lua como corrutina que cede en cada fotograma: 700–2.000 fps.
     `set_value` pulsa, `install_read_tap`/`install_write_tap` vigilan, `video:snapshot()` captura.
   - Trampa de excepciones: vigila la lectura de los vectores de error, o que el PC salga de la ROM, e imprime registros, pila y objeto en curso.
   - `-debug -debugger none` y `dasm` desensamblan cualquier CPU, también las secundarias.
   - **Ciclos exactos por rutina:** `trace fichero,maincpu,noloop,{tracelog "~%d\n",totalcycles}` durante 60 fotogramas y un guion que reste y sume por
     etiqueta. Ojo: cuenta las vueltas de lógica por un punto que se ejecute **una vez por vuelta**, no por interrupción.
   - **Carga:** un `write_tap` en la variable "lógica en marcha" con `machine.time` da el tiempo de cada vuelta y los fotogramas perdidos.
   - En los `tap`, guarda la referencia en una variable global o el recolector los borra. El `print` del depurador no admite `=` fuera de paréntesis.
   - **Un error dentro de un `tap` se calla:** si no imprime nada, sospecha del guion. En 16 bits mira la máscara: dos variables de un byte comparten palabra.
     No uses un `tap` que **cambie** lo escrito: ensució otras direcciones y colgó el juego original (Rastan).
   - **Lo que carga `dofile` no ve las globales que cambies después en el guion:** redefinir ahí `wait` o `joy` no hace nada dentro de la biblioteca, y la prueba miente. Pásalas como parámetro o defínelas en la biblioteca (Flying Shark).
   - **Un `tap` de lectura sobre la ROM ve también las instrucciones:** en 68000, un recorrido con robot invencible da en 3 minutos qué código y qué datos se usan. Anula antes las sumas de control que corren durante la partida, o parecerá que se lee todo.
   - Si hay que compilar MAME, hazlo **al principio y en segundo plano**.
   - **Con MAME y Lua a 1.500–2.000 fps no hizo falta emulador propio** en ningún 68000 ni V30. En Z80 sí compensa: ya está hecho (apéndice B).
3. **Mini emulador propio**, para lo que MAME no da cómodo (millones de fotogramas, etiquetar accesos, perfilar por
   ciclos): un núcleo ya probado en C (Musashi, `superzazu/z80`, los de MAME) y el mapa, las interrupciones y el vídeo
   copiados del driver, con envoltorio en Python. En máquinas sencillas son unas 100 líneas y da 10.000 fps.
   En Python puro también se puede en 8 bits, pero se queda corto para el estrés.
4. **Valídalo contra MAME:** mismas entradas, misma RAM y mismas capturas. Un fallo en una bandera (el acarreo de `DAA` en los puntos)
   parece un fallo del hack.

5. **Si la placa se parece a la de un proyecto anterior, adapta su emulador:** el de Commando pasó a 1942 y a Green Beret cambiando mapa, bancos, interrupciones y vídeo.
   **Ojo al núcleo Z80 de Rygar y anteriores:** `BIT n,(HL)` volvía a escribir el valor en memoria. Con registros de E/S es grave. Corregido en `ARKANOID 1/fuente/tools/z80/z80.c` y en `RYGAR/fuente/tools/z80/z80.c` y en `SOLOMON'S KEY/fuente/tools/z80/z80.c`: parte de uno de esos. Sigue sin corregir Black Tiger (mirado el 26-12): cópialo al tocarlo y repite sus pruebas. En 1942, Rygar, Commando y Green Beret (corregidos el 26-12) se repitieron las pruebas y no cambió nada.
   Para saber si un núcleo está corregido: en `z80.c`, la línea `if (reg == &hl` lleva además `x_ != 1`.
   Al corregirlo, quita solo la **escritura** del final: los ciclos y las banderas de `BIT` ya estaban bien.
6. **Mapa de accesos:** qué direcciones se han leído o escrito y desde dónde. De una pasada da la RAM libre, la ROM que nadie lee y el código muerto.
7. **Robot invencible por todas las fases antes de diseñar** (un `ret` en los choques de una ROM de prueba, o el DIP de invulnerabilidad si lo hay): recorre el juego solo y completa el desensamblado.
**Qué debe tener el emulador**
- `run` con puntos de parada, entradas por jugador, lectura y escritura, estados, captura por capas, traza de los
  últimos PC, vigilancia de accesos (PC, dirección, valor, **banco** y etiqueta del objeto en curso), cobertura, perfil por
  rutina, registro de órdenes de sonido.
- **Modo de CPU acelerada** (más ciclos por línea) para la regresión: quita el ruido de tiempos.
- **Avisos de lo que en la máquina real cuelga:** error de dirección, perro guardián, escritura en ROM, salto a zona vacía.
- **Una NMI por línea ya activada no se repite.** Si tu emulador la repite, parece un cuelgue del hack (Solomon's Key).
- **Estados guardados: restaura RAM y E/S, nunca la ROM.** Si no, se ejecuta código viejo y las pruebas mienten.
- **Punto seguro:** lee y escribe variables solo al empezar la vuelta del juego (o tras terminar la IRQ en curso), nunca a
  mitad del intercambio de contexto. Ojo: el bonus puede tener otro bucle.

**Desensamblador, ensamblador y montador**
- Listado `.lst` completo separando código y datos, siguiendo saltos, tablas y cobertura.
- **Referencias cruzadas en el listado** (quién llama a cada rutina) y siembra automática: rutinas puestas en objetos (`mov [obj],imm`), tablas y huecos que
  parecen código. Con eso salió casi todo el programa en la primera pasada. Procesa las tablas de punteros **antes** de adivinar código en los huecos.
- Listado compacto, con varias instrucciones por línea, y variables normalizadas: `$10BE(a5)` y `$10D0BE` pueden ser la misma.
- Que el montador **genere** el código de guardar y cargar contexto a partir de una lista (dirección, bytes): añadir una variable es una línea.
- Los parches, declarados en el propio fuente (dirección, bytes originales, destino), y el montador que los compruebe y aplique.
- Ensamblador existente si se puede; si no, genera la tabla de instrucciones a partir del desensamblador. Valídalo
  reensamblando el programa original: idéntico byte a byte.
- El montador (`build.py`) comprueba los **bytes originales de cada gancho**, que el código nuevo cae solo en zonas
  libres declaradas (por banco), que nada se solapa ni pisa la tabla de sumas, y que los saltos cortos llegan; reparte las
  rutinas entre huecos, recalcula las sumas de arranque, lista los ganchos y dice cuánto queda libre.
- **Parches con el original escrito al lado** (`spang3p.asm`): cada uno lleva banco, dirección, bytes y el desensamblado que sustituye; si no coincide, no monta. Con 196 parches no se coló ninguna dirección mal puesta.
  **Para publicarlo,** cambia ese texto por su huella (CRC32 de los bytes originales): comprueba lo mismo y no copia nada de la ROM (`publicar_fuente.py`).
  Mejor aún, **escribe la huella desde el principio** (`;@ cuántos_bytes crc32`, en `ROMS/ROLLING THUNDER/fuente`): el código de tu carpeta y el publicado son el mismo, y no hay que convertir nada.
- **Z80 cifrado con Kabuki:** el ensamblador tiene que saber qué bytes se leen como instrucción (M1) y cuáles como dato, y cifrar cada uno a su manera. Hecho en `ROMS/SUPER PANG/fuente`.

**Tablas del juego que reutiliza el hack** (marcos, iconos, colores del marcador): en el fuente, solo el sitio (`RMB n`); el montador las copia de la ROM original al montar (`COPIAS` en `fuente/gng/tools/build.py`). Así el fuente publicado no lleva nada de la ROM.

**El montador comprueba los huecos:** cada tramo de código acaba con una etiqueta y el montador da error si se pasa de su hueco o pisa la tabla de sumas de control. El ensamblador rechaza etiquetas repetidas: el de GnG se quedaba con la última sin avisar.

## 4. Investigación antes de tocar nada

- **Localiza:** bucle principal e IRQ, estados y modos (demo, juego, muerte, fin de fase, mapa, récord, *continue*),
  tabla de objetos, objeto jugador (a veces varios huecos), bloque de variables por jugador, cámara, colisiones, puntos,
  marcador, textos, cola de tareas, color.
- **El modo alterno es la mejor pista:** la variable de "jugador actual", el bloque que se intercambia al cambiar de
  turno (es lo que hay que duplicar), el marcador de P2 y el punto donde se elige el mando.
- **Tabla de rutinas del bucle principal:** si existe, cambiar sus punteros es el gancho más limpio (RoboCop).
- **Mide qué lee y escribe cada rutina** (jugador, enemigos, objetos creados por el jugador, salidas) con vigilancia y
  etiqueta de objeto. A veces es poquísimo: la IA de Kicker solo lee la X del jugador.
- **RAM libre:** juega todas las fases vigilando escrituras **y lecturas**. Una zona vacía al principio puede usarse en fases
  avanzadas (el fuego del dragón de P3 en Golden Axe). Lejos de la pila. Los almacenes de P2 del modo alterno quedan
  libres, pero confirma quién los lee.
- **Huecos de objeto o de sprite "libres":** además de medir, busca en el código **todos los bucles que los recorren**
  (en Kicker, el de objetos recogibles trataba a P2 como un premio).
- **Variables "del jugador" que no lo son:** si solo las toca la rutina de un enemigo, son suyas. En Ghouls'n Ghosts, un contador de esqueletos metido en el contexto duplicaba enemigos.
- **¿Una sola rutina de colisiones?** Basta con llamarla una vez por jugador. Lista también los enemigos que **escriben** en el jugador (agarres, arrastres): son los que se rompen a dos.
- **¿Qué listas gasta la rutina del jugador al recorrerlas?** (contador que baja, puntero que avanza). Llamada dos veces, el segundo la encuentra vacía: en Tiger Road solo uno podía coger la escalera. Guárdala y reponla antes de cada jugador.
- **Tipo de entrada de cada tramo** (andar, volar, caer, trepar): suele haber una tabla, y P2 tiene que crearse en ese modo.
- **Paleta libre:** mídela en **todas** las fases y busca en todas las tablas de color del programa. La $B de Rastan parecía libre y se usaba en tres rondas.
  Mídela también con **cada arma, magia y transformación**: en Ghouls'n Ghosts, la $1C solo la usaba una magia y P2 se la pisaba.
- **ROM libre: no te fíes del relleno.** Hay datos dentro de zonas `FF` y zonas de ceros que sí están libres. Decide con
  vigilancia de lecturas en todas las fases y la demo, descartando la rutina de suma de control. En Trojan, 6 bytes `FF` eran el final de un texto y 2 se
  leían como mapa: los encontró la regresión a un jugador, no la vigilancia.
- **ROM cifrada: busca el sitio libre en los datos ya descifrados.** En bruto el relleno no se ve: en Pang la ROM fija parecía llena y tenía 12 KB que, leídos como dato, eran todo `FF`.
- **El hueco siguiente a una tabla no está libre:** la rutina que busca sitio, con la tabla llena, puede devolver la dirección de después y escribir en ella (Pang, `EE00`, tras los globos). No salió midiendo accesos: lo vio la
  regresión, con un arpón fantasma en una sola fase.
- **Código muerto:** lo que el desensamblador no alcanza **y** la vigilancia no ve leer. Busca además punteros a su interior: una zona descartada era un enemigo que no había salido.
- **ROM llena: de dónde sacar sitio** (Commando tenía 0 bytes y salieron 2.800):
  - modo de prueba o servicio (avisa: se pierde);
  - comprobación de RAM/ROM del arranque, dejando una inicialización mínima (unos 450 bytes en Kicker).
    Mira qué **tablas** hay entre ese código: en Flying Shark, la de valores iniciales del vídeo estaba dentro de la prueba de RAM y, al borrarla, el suelo salía de otro banco;
  - código que ningún salto alcanza;
  - entradas de tabla que los mapas nunca usan (tiles, códigos de colisión);
  - rutinas repetidas en el original, y las que sustituyas por otras más rápidas.
  - rutinas de dibujo desenrolladas, reescritas como bucle con el mismo resultado (Green Beret: 437 bytes);
  - trucos ocultos de teclado y rutinas de depuración;
  - **relleno aleatorio al final de una EPROM:** 1942 tenía 2.800 bytes de ruido que nadie lee;
  - en 68000, los vectores sin usar (`$C0–$3FF`);
  - **el código del modo alterno que deja de usarse** al pasar a simultáneo. En GnG, la rutina que cambiaba de jugador al morir dio 39 bytes de ROM fija; antes hay que cortar con un `BRA` cada salto que llega a ella.
- **Bancos de ROM:** una rutina de la ROM fija puede llamarse con distintos bancos activos. Mide el banco en cada gancho en
  todas las situaciones. Si son varios, pon una entrada **en la misma dirección en cada banco**. Antes de llamar a otro banco, busca sitio en el que está puesto casi siempre.
- **El arranque y el autotest corren antes que nada:** un gancho en una rutina común se ejecuta también ahí, con la RAM
  sin inicializar.
- **Protección repartida (Taito, Arkanoid):** sumas por páginas de 4 KB en medio de la partida, trozos de código comparados con una copia y un microcontrolador que recibe toda la ROM y mira la suma **y cuántos bytes
  valen FF**. Busca los bucles `add a,(hl)` y los `cpi`. El montador recalcula las sumas, compensa lo del chip en bytes libres y se niega a tocar los trozos comparados. Los fallos no salen al arrancar, sino rondas después.
- **Los mapas de fase pueden estar entre el código** y parecer relleno (`00`, `FF`): solo la vigilancia de lecturas en todas las fases lo dice, descartando antes las rutinas de suma.
- **Tareas que nadie arranca** (editor de fases, modos de desarrollo): busca quién llama a cada entrada de la tabla de tareas. En Arkanoid dieron 1.600 bytes.
- **Condiciones pensadas para uno solo:** busca los `cp 1` sobre cosas que a dos se duplican. En Arkanoid II la cápsula que multiplica las bolas solo salía con una bola en juego: a dos no habría salido casi nunca, y ninguna prueba lo avisa.
- **Pila por tarea:** mide hasta dónde baja la pila de cada una en el original antes de colgar ganchos. En Arkanoid II son 32 bytes y ya se salían; la solución es dar pila propia a la partida a dos y a las tareas justas.
  **Mídela también a dos y con carga:** en 1942 a la de enemigos le quedaban 2 bytes de 48 y ninguna prueba lo decía. Si hay tareas que nadie arranca, su pila es RAM libre: basta cambiar la entrada de la tabla de pilas.
- **Mira qué deja el despachador de tareas en los registros y qué usa cada tarea como pila:**
  - En GnG pone el banco con A, así que el número de tarea no llega a la tarea: para desviar dos tareas hace falta una entrada para cada una.
  - La tarea del reloj usa U como pila (`PSHU`), así que una tarea del hack que cambiaba U hacía que el reloj escribiera encima de los puntos de P1: miles de puntos y vidas extra sin parar.
  - **Las tareas nuevas guardan todos los registros** que no sean suyos.
  - Para pasar una tarea a otro banco, pon también la variable de «banco del bucle principal» que la IRQ repone al salir (`<$D9` en GnG). No cortes las interrupciones: cambia la temporización y la regresión a un jugador falla.
- **Una tarea que interrumpe a otra le cambia el jugador cargado a mitad** (1942). Si la del jugador hace el cambio de contexto y la de enemigos está resolviendo un choque, los puntos van al otro (0,2–0,4 % de las bajas con carga).
  El autor sale de la **bala**, no de "quién está cargado", y los puntos se dan con las interrupciones cerradas. Los premios que llegan después (formación entera) miran al autor apuntado en el enemigo.
- **Protección repartida (Toaplan, Slap Fight):** el programa relee unos 40 bytes de su propio código por todas partes y salta a basura si cambian. Lístalos (`ld a,(dir de ROM)`) y que el montador se niegue a tocarlos.
  En Flying Shark son 20 palabras sueltas y además cuatro sumas de toda la ROM que corren a trozos durante la partida: tardan minutos en saltar. Las sumas se pueden quitar enteras, y dan sitio.
- **Núcleo de tareas que solo ceden:** si la tarea de la partida no cede nunca porque va cargada, las demás (textos, puntos, tiempo) no corren. Cede uno de cada 8 fotogramas (Black Tiger).
- **Tras ceder, el banco puede ser otro:** duerme solo desde ROM fija, y al copiar plantillas de objetos pon antes el banco del objeto (Black Tiger).
- **Protección de Capcom con 8751 (Black Tiger):** el chip solo devolvía una tabla de 16 bytes, pero el programa suma además tres trozos de su propio código (33 bytes cada uno) y se cuelga si cambian. Que el montador se niegue a tocarlos.
- **Fallos dormidos del original:** a dos hay más objetos y más bajas a la vez, y salen fallos que a uno casi no se ven. En Black Tiger, una rutina cambiaba el guion de un objeto cuyo hueco ya era de otro. Si el cuelgue está en código
  original, mira si el hueco sigue siendo del mismo objeto, y protégelo **solo a dos** para no perder la regresión.
- **Fichas que el bucle principal crea por pasos (Rolling Thunder):** si la interrupción entra a mitad, ve la posición del ocupante anterior, borra la ficha y las cuentas quedan mal para siempre. Con más carga sale más. Créalas con las interrupciones cerradas, restaurando después el estado.
- **Dos CPU que se esperan con semáforos (Namco System 86):** apunta qué hace cada una entre señal y señal. El contexto se cambia en el tramo en que la otra está parada esperando.
- **Crédito para entrar a mitad cuando las monedas las lleva un microcontrolador:** no se le puede quitar desde el programa. Busca en su código una compra en partida sin usar: el de Namco (CUS60) la tiene.
- **Estado que se incrementa a ciegas:** si una rutina hace `inc (estado)` al acabar y otra, en ese mismo fotograma, ya había puesto otro estado, sale uno que no existe y el juego se cuelga. En Pang, fase terminada justo cuando
  acababa de morir alguien (14 + 1 = 15). Con más jugadores pasa más. Antes de incrementar, comprueba que el estado sigue siendo el tuyo.
- **Tareas que también se llaman como subrutina** (demo, celebraciones): alguna condición decide si acaban en `ret` o devolviendo el control al planificador. En Bomb Jack era «mundo parado y el jugador no está muriendo»: a dos se
  daba con el cargado ya fuera y el otro muriendo, el `ret` sacaba basura de la pila y la máquina se reiniciaba. Lista esas condiciones y prueba cada combinación de estados de los dos.
- **La suma del arranque puede no contar lo que parece:** en Bomb Jack lee el perro guardián dentro del bucle, pierde A y solo cuenta el bit 0 de cada byte. Compruébala con la ROM original antes de rehacer la tabla.
- **Colas entre el programa y la interrupción (sonido, textos, vídeo):** búscalas en todos los juegos. Si uno mete y la otra saca sin protección, el original se salva porque la lógica acaba antes del vblank; a dos no siempre acaba.
  En Rygar la rutina que mete sonidos leía la cuenta, la interrupción sacaba el último y el número de sonido caía encima del puntero de la cola: el juego se quedaba **mudo**, sin colgarse. Arreglo: cortar las interrupciones
  mientras se mete y restaurar el estado que hubiera. En Z80, `ld a,i` da el estado en P/V, pero en un NMOS puede decir "cortadas" si la interrupción entra justo ahí: si lo dice, léelo otra vez.
  **Cómo es una cola que aguanta** (R-Type, no hubo que tocar nada): quien mete y quien saca usan índices distintos, meter va con las interrupciones cerradas y sacar copia los datos antes de avanzar el índice.
  Si el **dueño viaja dentro de la entrada** (un registro que esa tarea no usaba), tampoco hay confusión de dueños.
- **Cola de tareas con dueño** (un bit que dice de quién es): cuando la tarea acaba, su hueco queda libre un momento, y si la interrupción mete ahí la orden del otro jugador, se marca con el dueño equivocado. Quien
  busca hueco no puede dar nunca el de la tarea en curso (Solomon's Key: una de cada dos veces si coincidía; ningún robot lo vio, lo sacó `SOLOMON'S KEY/fuente/pruebas/carrera.py`).
- **La ROM de sonido como almacén:** si las dos CPU comparten RAM y esa RAM ejecuta código, el Z80 de sonido puede copiar el hack al arrancar. En Slap Fight sobraban 941 bytes ahí con la ROM principal llena.
- **¿Quién lee los mandos y cuándo entra la interrupción?** Si solo se habilita dentro de la espera del fotograma, no hacen falta `di`/`ei`, y los choques de los dos caben en el tiempo del VBLANK.
- **Recorre las fases por su camino real.** Pueden no ir seguidas (Shinobi). Un salto falso invalida las pruebas que
  dependan de él: compruébalo con la ROM original.
- **Busca las direcciones de las fichas de jugador en toda la ROM, no solo en el código que se ha ejecutado.** La IA de algunos enemigos, el tiempo agotado y el final no salían en la cobertura, y todos miraban solo a P1 y P2 (Super Pang).
- **El desensamblado no es toda la ROM:** en Magician Lord faltaban unas 9.000 instrucciones de enemigos, y con ellas una veintena de lecturas del jugador. Busca también por bytes (`$4000(a6)` = la palabra `4000` tras un modo A6) y siembra
  el desensamblador con cada `move.l #rutina,$4(An)`.
- **Datos detrás del `jsr`** (textos, plantillas de objeto): la rutina los lee de la pila y vuelve después. Enséñaselo al desensamblador (cuántos bytes salta cada una) o el listado se descoloca justo ahí.
- **Menú de depuración que sigue dentro:** código que solo corre si una dirección de ROM vale cierto número. En Magician Lord fueron 4 KB libres; confirma que nadie de fuera lo llama.
- **Hueco de disparo garantizado:** si antes de disparar el juego comprueba que hay sitio, el disparo no contempla quedarse sin él y puede salir con la pila descuadrada. A dos sí pasa: prueba a llenar los huecos.

## 5. Diseño de P2

### 5a. Técnicas

| Técnica | Cuándo | Ejemplos |
|---|---|---|
| **Rutina llamada dos veces** con otro objeto | las rutinas del jugador son relativas a un registro (IX/IY, X, A0) | Commando, GnG |
| **Intercambio de contexto** | usan direcciones fijas; hay modo alterno | Shinobi, RoboCop, Kicker |
| **Despertar el modo nativo** | quedan restos de un segundo jugador simultáneo | Bionic Commando |
| **Hueco de objeto nuevo** | el juego ya es simultáneo o sobra ROM | Golden Axe |
| **Copia del código del jugador** | direcciones fijas y ROM de sobra (10–20 KB) | R-Type, Cabal (P3) |

Se combinan: rutina llamada dos veces y un intercambio pequeño para lo que use direcciones fijas (en Commando, 10 bytes).

**Despertar el modo nativo (Bionic Commando: jugable en la primera ROM, 98–100 % de velocidad):** llama a la rutina del jugador con la segunda ficha y haz un **censo de cada lectura fija de P1**
que no tenga su pareja de P2. Lo que falte se rellena por tipos:
- objetos que miran a P1: cambia su puntero en la tabla de tipos por uno que, solo durante esa rutina, ponga al más cercano en el sitio de P1;
- trampas, puertas y plataformas: la rutina dos veces, una por jugador, con sus marcas de contacto aparte;
- quien elige objetivo al nacer, que vuelva a elegir. Corrige también las erratas del original en la rama de P2, que nadie probó (dos saltos al revés).
- **Si el juego ya tiene una forma vistosa de volver (paracaídas), úsala para todo:** muerte, entrada a mitad y reunión del rezagado (sin perder vida ni arma). Evita buscar suelo o sitio libre.

**Con intercambio, cómo repartir el fotograma.** Elige por la CPU que sobre y por cuánto miran los enemigos al jugador:

| Reparto | Cambios por vuelta | Cuándo | Juegos |
|---|---|---|---|
| **Pasadas por objetivo:** A → cambio → B → enemigos de B → cambio → enemigos de A | 2 (4 si está menos agrupado) | la IA lee al jugador por todas partes; es la opción normal | Trojan, Tiger Road, Ghouls'n Ghosts |
| **Bloque de objetivo:** se cambia solo lo que mira la IA (posición, estado) antes de cada enemigo | 2, más unos bytes por enemigo | la IA lee pocas variables | Green Beret, Rastan, Hammerin' Harry |
| **Alterna:** la pasada del cargado, cambio, la del otro **y se queda cargado** | 1 | CPU muy justa | 1942 |

- **Pasadas por objetivo, detalles:**
  - Cada objeto lleva su objetivo en un byte: el más cercano, revisado cada 8–16 fotogramas, con histéresis de 24–32 px. **No cambia mientras ese jugador vaya montado, agarrado o arrastrado** por él.
    La histéresis no basta: bloquéalo de verdad. En Tiger Road el gigante cambiaba de objetivo, dejaba al primero agarrado para siempre y golpeaba al otro, con cuelgue si subía una escalera.
  - **Agarres que solo suelta el enemigo:** antes de mover o golpear a su presa, que compruebe que aún la tiene. Añade un vigilante que la suelte pasado el tiempo normal: el enemigo puede desaparecer porque el otro jugador mueve la cámara.
  - **Escaleras, cuerdas y puertas son de los dos:** no las repartas por objetivo.
  - En cada pasada van los enemigos de ese jugador, enteros, y sus colisiones con **todos**. Los disparos de los dos, antes que cualquier enemigo.
  - Escribe tus propios bucles y llama a las tablas de rutinas del original. Con un jugador corre el código original intacto.
  - Si un objeto padre descuenta a sus partes de un contador de vivos, párate en el fin de la tabla y no en el contador.
  - Lo creado hereda el objetivo de quien lo crea y, si nace en la segunda pasada, espera a la vuelta siguiente. Un jefe de varias piezas lleva un solo objetivo.
  - **El objetivo como autor:** al morir, escribe en ese byte quién lo mató. El muerto se procesa en la pasada de ese jugador y los puntos salen a su nombre.
  - Las banderas de contacto del enemigo las borra solo la pasada de su objetivo.
  - Objetos con la colisión dentro de su rutina (barriles, trampas): enteros en la pasada de quien ataque; si no, por turnos de 4 fotogramas. Con turnos de 1, los que solo miran uno de cada 4 verían siempre al mismo.
- **Alterna, detalles:** los enemigos ven a cada jugador en fotogramas alternos. Los que persiguen tiemblan: dales el objetivo en una variable propia (`TGT`). Lo rápido (balas, cuerpos,
  disparos) se comprueba contra los dos siempre; si dan al otro, deja una marca y resuélvela cuando esté cargado, comprobando de quién es.
- **Con uno solo vivo, corre la rutina original completa** con su contexto: P2 solo sale idéntico por construcción (Rastan).
- **Turnar el orden** de los jugadores cada 8 vueltas, para que ninguno se lleve siempre el golpe.
- **Alterna + cambio ligero al golpear (Slap Fight):** un cambio completo por fotograma, y solo cuando un enemigo tocado es del otro se cambian vidas, arma y puntos pendientes mientras corre su rutina. No hace falta un gancho por enemigo.
  Un cambio de más cada 64 fotogramas evita que los ritmos pares (cada 32) vean siempre al mismo jugador.
- **El autor se mira donde se suman los puntos, no donde se procesa el golpe (Slap Fight):** hay enemigos que pagan varios fotogramas después, con el contexto ya devuelto. Engánchate en la rutina común de puntos y que elija el marcador
  según el autor apuntado en el enemigo. Busca además **todos** los sitios que marcan «golpeado» (`set 6,(iy+6)`): el misil teledirigido lo hacía por su cuenta, sin pasar por los choques, y sus bajas iban al otro.
- **Copia solo lo vivo:** en listas de disparos, salta las casillas vacías en los dos lados. Una variable con bits de la fase y del jugador se cambia con máscara.
- **Tablas grandes por jugador (disparos): no las copies.** Haz variable su dirección y mete solo el puntero en el contexto. En Z80, pon los bloques de P2 con el mismo byte bajo: solo cambia el alto.
- **Al contexto van también** la lista de huecos libres de sus proyectiles, la pila de "quién me agarra", el mando actual y el anterior, y el lado del marcador.
- **Quien provoca un cambio de estado (salida, fin de fase, victoria) queda cargado.** El código de después solo mira al cargado; si no, se cuelga esperando.
- **Copia del código (R-Type, Cabal):** el montador copia las rutinas del jugador a ROM libre y cambia solas las direcciones de RAM, los saltos hacia fuera, los sprites y el mando.
  No hay intercambios, relevo ni principal. En R-Type, 418 instrucciones; en Cabal, 109 referencias y 6 retoques a mano. Reubica las tablas de punteros a código y comprueba que ningún salto
  relativo sale del trozo. Los enemigos siguen necesitando objetivo: elígelo **solo cuando alguien pregunta** y recuérdalo 8 fotogramas.
  - Con segmentos (V30), pon la copia en **los mismos desplazamientos** de otro segmento: saltos, tablas y punteros a rutina valen sin tocarlos. Solo se cambian las llamadas hacia fuera, con un puente.
  - Los objetos sueltos que crea P2 corren desde el bucle original: su rutina tiene que ser un puente a la copia, o mirarán a P1.
- **Clonar solo lo que mira a P1 (Rolling Thunder):** si la rutina del jugador ya es relativa a un registro, llámala dos veces, y que el montador clone las rutinas de choque y de distancia cambiando ficha, daño y energía. En 6809 fueron 8 clones, y jugaban los dos en la primera ROM.
- **La última ficha de enemigos para P2:** los bucles que cuentan vivos no llegan a ella. Que ningún enemigo la coja mientras P2 espera para volver.
- **Dueño por objeto y bucle de objetos propio (Magician Lord: los dos jugando en la primera ROM, 100 % de velocidad):** si todo son objetos con su rutina, apunta el dueño al crearlos (el del objeto en curso) y, en el bucle, carga el
  contexto del dueño antes de cada uno. El contexto fueron 14 bytes. Para los enemigos, escribe antes la posición del jugador más cercano en una variable y cambia sus lecturas fijas por ella: misma longitud, sin gancho.
- **Quien toca pasa a principal:** puertas, elevadores y libros que solo miran al objeto 1 valen sin tocarlos si, al preguntar «¿quién me toca?», se intercambian los dos jugadores enteros. La marca de «escena sin control» es de los dos: cópiala al intercambiar.
- **Variante simétrica del intercambio (la mejor hasta ahora, Hammerin' Harry):** un bloque por jugador y una rutina `setctx(n)` que guarda el cargado y carga el
  otro. No hay principal ni sombra, así que no hace falta relevo: si uno queda fuera, el otro sigue igual. Fuera del intercambio, solo los enlaces de listas.
- **Cambio ligero para la IA:** los enemigos solo miran posición, sentido y estado. Cambiar esas 4 palabras en vez del bloque entero quitó la mitad del coste;
  el bloque entero solo se carga cuando hay golpe o contacto.
- **Un byte por objeto** en una tabla aparte: dueño u objetivo, último que le pegó y "ya golpeado" del segundo jugador. Lo que sale lanzado de un golpe **hereda el
  autor** y se lo pasa a lo que mate.
- **Cámara sin tocar sus guiones:** si el original persigue la variable de posición del jugador, pon ahí el **foco**, llama a su rutina, mide cuánto la ha movido y
  aplícalo a los dos. Los topes van en las rutinas comunes que limitan el avance.
- **Qué foco poner (el punto medio NO sirve):** con el medio, el que va delante arrastra media cámara, hay guiones que no llegan a su tope y no pasan a la vertical, y
  con alturas distintas oscila. Lo que funciona (`focus` en `ROMS/HHARRY/fuente/hh2p.asm`):
  - Horizontal: si el otro no estorba (está dentro de la zona muerta), se sigue al primero como en el original. Si estorba, manda quien **empuja** hacia fuera, a su paso y
    1 px más; si nadie empuja o tiran cada uno para su lado, quieta.
    Si **no caben** los dos, quieta: nunca vuelvas a seguir al principal. En Shinobi lo hacía y P1 arrastraba a P2 por el borde, pero no al revés, porque la cámara se calcula
    justo después de mover a P1. Prueba: uno quieto y el otro andando hacia cada lado, siendo cada uno el que anda; el quieto no se mueve.
  - Vertical: juntos, el de abajo. Separados pero caben, quieta salvo lo que sobresalga. No caben, manda el último que tiró hacia fuera (con memoria), y el que se cae.
  - Tras mover, el foco se queda en el **umbral real del guion**, no en lo pedido: si la cámara está bloqueada y se sigue acumulando, luego da un tirón enorme.
  - Si alguien pide subir o bajar y el guion no atiende la vertical, llévale la horizontal a él: muchos guiones cambian de eje al llegar a una x.
  - Mira a qué altura de pantalla deja trepar el original: el margen de arriba tiene que quedar por debajo, o el que sube se clava en la escalera.
- **Otras cámaras que funcionaron:**
  - Original por umbrales (Rastan, Green Beret): a dos, mover al jugador no pide cámara. Se decide después (o al empezar la vuelta siguiente), se llama a la rutina original y se resta a los dos lo
    avanzado, **también a sus cajas de golpe**. Si nadie empuja, deja más margen al de atrás que cuando el de delante empuja. Los topes de pantalla, después de la cámara: si no, el del borde deja de empujar y no arranca.
  - Original que clava al jugador en el centro (Trojan): muévelo siempre y resta después. Ojo con lo que mueve la cámara sin mover al jugador (ascensores).
  - Original que lee la estructura del jugador (Ghouls'n Ghosts): dale un jugador ficticio solo durante esa rutina.
  - Quien se está muriendo no cuenta para el foco. Ensancha los límites de pantalla en **todas** sus copias (Tiger Road tenía cuatro).
- **Fin de fase a dos:** cada uno hace su animación con su suelo real (nada de desplazar su x "solo para el código"), se esperan para posar a la vez, con tiempo máximo.
  Durante la celebración no actúan ni la reunión del rezagado ni las reapariciones.
- **Listas de "montado en" y de cajas sólidas** guardan la dirección del jugador: sácalas y vuelve a meterlas por jugador, o los dos comparten plataforma.
- **Plataformas para dos sin reescribirlas:** engánchate en la entrada de la rutina de interacción y llámala otra vez con los datos del otro. El estado "montado" puede estar en una global
  (al contexto), en el objeto (copia aparte) o solo en una de las partes del objeto.
- **Corrientes y cintas que arrastran:** el empuje, "qué me lleva" y los contadores del objeto son por jugador. Al reaparecer, borra lo que recuerde de él. Mide los px por fotograma de cada
  uno contra la original, también cada uno en una de sentido contrario.
- **Generador de enemigos por posición:** a dos, dale el centro de la cámara y, en los topes, el jugador más adelantado; si no, el jefe no sale.
- **Reagrupar sin mil ganchos:** si la rutina de juego no corrió en la vuelta anterior (escena, transición, repetición), el otro pasa a "llegando": sale como copia del primero y se
  separa cuando este pisa suelo en estado normal.
- **Muerte de uno en un juego que cambia de estado al morir:** no cambies de estado mientras quede alguien en pie; cuenta aparte y reaparece. Si no queda nadie, el original hace el resto.
- **Cuándo se dan por caídos los dos:** en el momento del segundo golpe, no al acabar su explosión, y desde ahí nadie reaparece ni entra. Si el primero vuelve mientras explota el segundo, sigue la partida con el
  avance y la música ya parados (R-Type). Esa marca se borra también en el título: olvidada, no dejaba entrar a P2 en la partida siguiente.
- **Estado inicial de P2:** la rutina original de empezar vida, con la música tapada y guardando antes lo que sea de la fase.
- **Congelar el tiempo:** la misma variable puede servir para la llave y para el jefe final. Comprueba qué está pasando antes de congelar al compañero.
- **Principal y sombra:** el código original trabaja con el *principal*; el otro es la *sombra*. Mando, color, lado del
  marcador, balas y puntos salen del **número de jugador**, no del hueco. Así el **relevo** es un intercambio permanente:
  si el principal se queda sin vidas, la sombra ocupa su sitio y nadie nota nada.
- **Mide los campos antes de recortar el intercambio.** En Shinobi se quitaron dos que solo leía la magia, y la de P2 dejó
  de funcionar.
- **Pocos intercambios grandes, no uno por enemigo** (era lo más caro en Shinobi). Opciones:
  - la IA de cada enemigo una vez, con intercambio ligero si apunta a P2, y una segunda pasada solo de colisiones (RoboCop);
  - objetos y enemigos ven a P1 en fotogramas pares y a P2 en impares (Commando).
- **Apuntar al más cercano:** engánchate en la rutina común que calcula la dirección o la distancia. Si no la hay y son muchas
  rutinas parecidas, genera los parches buscando el patrón de bytes (38 en Golden Axe).
- **Banderas que viven en el enemigo, el objeto o la plataforma** ("ya golpeado", "hay alguien encima") son por jugador:
  una copia por hueco para P2.
- **Objetos creados por un jugador** (armas, magia) recuerdan a su dueño: le siguen, le puntúan y usan su color.
- **Autor de cada baja:** anótalo en el enemigo al matarlo; los puntos se dan varios fotogramas después.
- **Tareas diferidas** (puntos, marcador): marca al encolar de qué jugador son (un bit libre del parámetro).
- **Reutiliza la rutina original con los datos cambiados** (sumar puntos, pintar marcador): intercambia, llama y deshaz. Si corre
  fuera de la IRQ, corta las interrupciones y luego **restaura el estado que hubiera**, no las actives a ciegas.
- **CPU de protección que calcula algo del jugador:** replica ese cálculo para P2 con sus mismas tablas.
- **Bancos:** rutina de salto lejano en la ROM fija que cambia de banco, llama y vuelve. El código que lee tablas de un banco
  tiene que correr con ese banco activo.
- Guarda **todo registro** que uses en rutinas que ya existían, y respeta los valores de salida.
- **Alterno con punteros a ficha y cuerpo (Rygar):** es el caso más barato. Se cambia el puntero de la ficha y se copian solo los bytes personales del cuerpo.
  Mira byte a byte: el estado del mundo (topes de la fase, cuerda, posición del mapa) puede vivir **dentro** del cuerpo del jugador y se queda fuera.
- **Gancho en la espera del fotograma:** si las escenas bloqueantes llaman todas a la misma rutina de espera, ahí se dibuja a P2 copiando a P1, y una marca avisa al bucle a dos para reunirlos al volver.
- **Cámara de velocidad fija:** si los enemigos compensan el avance con una constante cuando hay una marca de "se ha movido el mapa", la cámara va a esa velocidad o parada.
- **Cámara virtual por jugador (Black Tiger):** si el código mueve el scroll en vez del jugador, cada uno guarda el suyo y su código corre sin cambios; la cámara de verdad es el punto medio. Mientras tanto la interrupción usa una copia.
- **Cámara proporcional a la X del avión (Flying Shark):** aquí el punto medio **sí** vale. Limita los píxeles por fotograma.
- **Cámara con velocidad proporcional a la distancia (Magician Lord):** también vale el punto medio en horizontal. En vertical manda el de abajo, y más deprisa si se acerca al borde. Un foso solo mata si la cámara ya no puede bajar.
- **No reúnas a nadie con quien está cayendo:** puede ser un foso y morirían los dos. Espera a que pise suelo.
- **Empujar solo cuenta si lo que frena es el otro jugador:** contra el borde del mapa, el que empuja se traía al compañero cada 45 fotogramas.
- **Congelar a quien está fuera de pantalla, pero no si se está muriendo:** su cuenta no acaba y la partida se queda esperando.
- **Cámara desde «¿puede avanzar el fondo?» (Rolling Thunder):** si el original pregunta eso a una rutina antes de mover la cámara, que conteste «tope de mapa» cuando dejaría fuera al otro: el jugador anda por la pantalla, como al final de la fase. Hacia abajo no se bloquea nunca; el que queda arriba se reúne.
- **Puertas y sitios donde uno se mete:** de uno en uno, o la segunda entrada cruza la munición.
- **Hacer variable una dirección fija sin gastar sitio:** en Z80, `ld ix,nn` y `ld ix,(nn)` ocupan lo mismo, y `ld a,(nn)` lo que un `call`; en 68000, `lea objeto,An`, `movea.l (var),An` y `jsr` ocupan 6 bytes.
  Con lo rápido en la NMI y el resto en una cola de tareas (Solomon's Key), punteros por jugador salen mucho más baratos que intercambiar objetos. La NMI recarga siempre su puntero al entrar: el bucle principal puede estar a mitad del cambio.
- **Escenas con guion (despegue, aterrizaje):** manda uno con el código original y el otro le acompaña desplazado (Flying Shark).
- **Tienda:** por turnos, cada uno con su mando y su dinero, y un rótulo que diga de quién es el turno (Black Tiger).
- **Al que se queda dentro de un muro** (bloques que se crean a dos), reúnelo con el otro sin quitarle vida (Solomon's Key).
- **Cuerdas y tramos guiados:** los dos como una unidad, uno desplazado, con los mandos sumados. Si cae uno, el otro sigue en el mismo punto.
- **Dos cambios de contexto por vuelta:** paso de A, cambio, paso de B, cámara y enemigos de B con B cargado, cambio, enemigos de A. En Rygar subió la ronda más cargada del 94 al 99 %.
- **Un solo cambio por vuelta con los dos en cada fotograma (Bomb Jack):** pasada del cargado, cambio, pasada del otro, y se queda cargado quien esté en juego; el orden se alterna solo. Vale si los enemigos no miran al cargado: al acabar
  cada pasada se apunta la posición y el estado en una tabla de los dos, y choques, bombas, objetos y objetivo salen de ahí. Son 52 bytes de contexto y 3.000 ciclos.
- **Efecto común guardado en la ficha del jugador** (la P de Bomb Jack): que el cambio de contexto lo pase de uno a otro, y que su contador baje solo en la primera pasada.
- **Juego de una sola pantalla con un bucle de partida de variables fijas (Arkanoid):** corre el **bucle entero dos veces por vuelta**, una por jugador, con todo lo suyo en el contexto (nave, bolas, disparos,
  velocidad, premio activo, botón, dial, vidas). Lo común (enemigos, muro, premio que cae) se queda fuera. En Arkanoid fueron 102 bytes, 35 parches, y los dos jugando en la primera ROM.
- **Plantilla del recién nacido:** guarda el contexto justo al acabar la preparación de la ronda. Renacer y entrar a mitad son copiarla y desplazar la x. También sirve si la partida empezó con uno solo.
- **Juegos de bola o pala:** una bola por jugador, y muere quien pierde las suyas. Las bolas botan en las dos palas (prueba la otra pala cargando solo sus 5 variables). Las palas se cruzan sin chocar.
- **Proyectiles compartidos (Arkanoid II):** si las bolas son de los dos, el bucle corre una sola vez. Contexto solo para la nave (92 bytes) y un byte de dueño por bola; los puntos, el color y quién pierde la vida salen de ese byte.
  Reglas del usuario que gustan: la bola es del último que la toca, nadie muere mientras quede una y al multiplicarse alternan de color.
- **Animaciones con esperas (aparecer, explotar):** no las repitas para P2. Mientras duran, la interrupción copia los sprites de P1 desplazados y con el otro color.
- **Rutinas que solo miran el objeto 0 (jefe contra bola):** un envoltorio que pone cada objeto en el sitio del 0, llama y lo devuelve.
- **Lo que solo puede atender uno (premio que cae):** hazlo una vez por vuelta, en la pasada de quien lo tenga encima.

### 5b. Sprites y color de P2

- **Si el juego tiene lista de dibujo enlazada:** un nodo propio para el cuerpo de P2, y se le copian posición y fotograma justo antes de dibujar.
- **Escenas sin control:** tras montar la lista de sprites, copia los que usan la paleta del protagonista, desplazados y con la paleta de P2. Una sola rutina cubre
  presentación, intermedios, récord y final; si solo queda P2, se recolorean en vez de copiarse.
  - Si las escenas tienen su propio dibujante de figuras (Ghouls'n Ghosts), engánchate ahí: por cada figura del protagonista, dibújala otra vez detrás según hacia dónde mira y cambia la paleta de lo recién
    escrito. Lista antes los tipos de figura de cada escena con una captura de lecturas; el caballo o vehículo se copia también.
  - La paleta de P2 puede no estar cargada fuera de la partida: escríbela con el brillo de la de P1, y en escenas en sepia usa el mismo sepia más oscuro.
  - Lo desplazado puede salirse por un borde y asomar por el otro: ocúltalo.
  - Si el protagonista **sale de la pantalla y ahí se para**, su copia se queda congelada en el borde. Cuando pare, baja la separación a 0 y la copia sale también (Green Beret, `OFS`).
  - Si la figura está hecha con **fichas del fondo** y no con sprites (final de Rastan), busca la rutina que pinta el bloque y llámala otra vez unas columnas al lado con otra paleta. Saca esa paleta de la
    de P1 por cálculo en cada llamada (rojo a azul, piel más oscura): así sigue los fundidos.
- **Lo que suelta el jugador** (trozos de armadura, casco, arma) son objetos aparte con la paleta de P1: apunta quién los creó y recoloréalos al dibujar (Ghouls'n Ghosts, visto por el usuario).
- **Sprites:** huecos que nadie use; si no los hay, dibuja a P2 en un búfer, cópialo al final del fotograma a los huecos vacíos y
  devuélvelos ocultos al empezar el siguiente. Primero el cuerpo, después las balas. Mejor aún:
  - si cada enemigo tiene su bloque de sprites, dibuja a P2 en el de uno que no esté (Trojan: de 5.000 ciclos a 300);
  - o colócalo en la interrupción, en los huecos vacíos **de ese fotograma** (1942), con pila propia;
  - si los huecos libres quedan **detrás** de los enemigos (R-Type), dibuja ahí y, al cerrar la lista, súbelo delante si queda sitio;
  - si la lista es dinámica (Green Beret), no necesita huecos. Para parpadear, llama a la rutina de dibujo y devuelve el puntero y el contador.
  - si el hardware dibuja más sprites de los que el juego usa (Slap Fight: 512 y usa 256), haz variable la base de la tabla: P2 usa los mismos índices en la otra mitad. Las balas, a una base aún mayor, para que nunca queden tapadas.
  - si hay poquísimos (16 en Arkanoid), haz tu propia lista: primero lo que no puede parpadear, luego enemigos y disparos por turnos, y las sombras con lo que sobre. La interrupción copia esa lista solo mientras
    el bucle la renueva (un contador que baja); en las demás escenas sale la original.
  - Busca huecos con dueño que en partida no pintan nada: rótulos de la demo, máscaras fuera de pantalla (Rastan). Mira en el driver si hay huecos que solo salen en media pantalla (1942).
- **Paleta en RAM:** no reserves una fija por no haberla visto ocupada (en RoboCop era la del jefe). Al copiar los sprites, dale a P2
  una que nadie use ese fotograma, guarda la original y devuélvela al soltarla. Hazlo **en el VBLANK**, justo antes de copiar los
  sprites: el juego recarga paletas en fundidos y pausas sin ejecutar los objetos. Vigila la caché de paletas en todos sus caminos.
  **Prueba que lo demuestra:** saca de la ROM original las paletas de cada fase y, con robots a dos, compara la de cada sprite ajeno en cada fotograma;
  tiene que dar cero (RoboCop: 1.900 sprites del jefe mal antes del arreglo, 0 después). Con la versión rota debe fallar.
  Si el juego vuelca su paleta entera en cada VBLANK, escribe la de P2 justo después: no hay nada que guardar. Cambia también los tonos de otros modos (la capa de vuelo de Tiger Road).
- **Los jefes grandes usan sprites y paletas que en las fases parecen libres** (Black Tiger): mide también con cada jefe en pantalla y ten un segundo juego de huecos y color para ellos.
- **Color en PROM:** solo puedes elegir otra paleta. No hay transparencias ni mezclas: no las prometas. Saca una imagen con el
  personaje en todas, elige la que más se distinga de P1 y de los enemigos, y enséñala. Comprueba que vale en todos los bancos de
  paleta y en la presentación. Si todas las útiles dejan a P2 igual, **pregunta si se puede tocar la PROM de sprites**: suele tener filas sin usar y el MAME normal la acepta (1942).
- **Ninguna paleta buena para P2, aunque estén en RAM** (Ghosts'n Goblins: 4 paletas de sprites, todas en uso):
  - Mide en qué parte de los fotogramas queda libre cada una, mirando dos fotogramas seguidos, porque los sprites se ven con uno de retraso y la paleta cambia en el momento. En GnG: la 1 libre el 69 %, la 3 el 16 %, la 2 nunca.
  - Cambiar de paleta en cada fotograma hace que P2 cambie de color de golpe cuando no queda ninguna libre.
  - Si no hay una opción que se vea bien siempre, **haz dos versiones con el mismo fuente** (una constante): P2 con la paleta prestada y P2 con la de P1.
  - Cada versión, con su carpeta de ROM y su `.bat`.
  - En la web van como `variantes` del juego en `juegos.json`, y el parcheador mete las dos carpetas en el paquete (ver `REPOSITORIO_GITHUB.md`).
  - Que decida el usuario jugando.
- **Conserva los colores de efecto:** pon el color de P2 solo al dibujar y solo si la paleta es la normal (quemarse, recibir un golpe).
- **Efecto que pinta a los dos igual** (la P de Bomb Jack los pone azules): dale a P2 otra paleta y calcúlala en cada fotograma de la viva, con rojo y azul cambiados. Sigue sus parpadeos y fundidos.
- **Color de P2 en un solo gancho:** si varias rutinas montan la tabla de sprites (partida, inicio y fin de fase, muerte), busca la subrutina común que añade cada objeto
  y decide ahí, por hueco e identidad (Kicker, `$8FC2`). Mapea también **los colores de parpadeo** (poca energía, golpe): si no, P2 parpadea con la paleta de P1 (visto por el usuario).
- **Marcador de P2 sin copiarlo:** si todos los rótulos salen por una rutina con la posición en los datos, suma ahí un desplazamiento en RAM (a 0 fuera del marcador). En Magician Lord fueron 3 parches de 4 bytes.
- **Barra de energía de P2 sin reescribirla:** guarda la fila de P1, deja pintar al original, copia la fila debajo y repón la de P1. Al mover líneas, busca restos de otros rótulos.
  Antes de elegir fila, mira en el driver **qué filas del marcador son fijas** y cuáles se desplazan con el fondo: en Kicker solo las 4 primeras, y el indicador ya estaba en la última.
  Entonces sube el de P1 una fila (y lo que hubiera encima) y pon el de P2 debajo, con rótulos «1P»/«2P»; jugando solo, la disposición original.
- **Despegues y entradas con guion:** el guion mueve a uno; el otro es una copia desplazada que se acerca a su sitio (resta sin signo). Cada uno toma el mando donde se le veía.
  Apaga la copia en el final y en la firma, o duplicará cursores y logotipos.
- **Pantallas sin acción:** esconde los sprites de los dos, también los de P1 que ahora pinte el hack.
- Recolorea solo el personaje y sus copias, no efectos ni símbolos. Iconos y retratos del marcador, a juego.
- **Paletas elegidas en cada fotograma (Super Pang):** con todas ocupadas alguna vez, mira cuáles no usa ningún sprite de este fotograma, guarda la original, pinta la tuya y devuélvela después. Si el juego la recarga mientras tanto, renueva la copia.
  Las fichas de texto suelen tener paletas aparte y muchas libres: compruébalo en todas las fases y en todos los modos.

### 5c. Tres jugadores (Golden Axe, Cabal, Super Pang, Pang)

- **Entradas:** busca un puerto sin usar y copia el cableado de otro juego de la misma placa con 3 jugadores (`bullet` en System 16B).
  START3 y COIN3 en bits libres; ojo si el original usaba ese bit para otra cosa (reiniciar). Aquí sí hace falta tocar el driver.
- **Huecos:** los objetos de P3 y los suyos asociados (montura, fuego), con el mismo esquema que P1/P2, en huecos que el juego deje
  de repartir mientras P3 esté (14 enemigos en vez de 16).
- **Selección de personaje:** nadie repite; al acabarse el tiempo, uno distinto a cada uno; si solo queda uno, se asigna.
- **Marcador** en tres zonas iguales. Cámara a la media de los que juegan. Fuego amigo y estadísticas finales, también para P3.
- Avisa de lo que no quepa: columnas de resultados, récord de P3.
- **Si el juego ya es simultáneo,** copia a P3 el código de P2 (5a). El autor del golpe suele ir en 2 bits y el valor 3 queda libre; no lo mezcles con `or` si ya hay autor (1 + 2 = 3).
- **Set nuevo en el driver** (`<juego>3p`, clon del original), sin tocar los puertos del original. Puerto que se detecta solo: bits altos siempre a 1. Si lee 0, no existe y la ROM sigue valiendo a dos.
- **Gancho en el puntero de estado:** si el juego salta cada fotograma a una dirección guardada en RAM, engánchate justo antes para leer el mando nuevo y borrar al jugador nuevo sin partida.
- START del nuevo también durante mapas y cargas. Mira o puntero de otro color.
- **Récord del tercero:** repite la firma en el lado de P1 con sus puntos y su mando. Guarda sus puntos antes de que el juego los borre.
- Colisiones repartidas entre fotogramas pares e impares: pon a P3 en el que quede libre.
- **Si el código ya trabaja con un registro índice** (`ix` = ficha), P3 es una tercera ficha en RAM libre y no hace falta clonar nada: solo arreglar los «si no es P1, es P2». Mira antes si el hueco que sigue a la ficha de P2 está libre.
- **El número de P3 puede estar cogido:** con el dueño multiplicado por 2, el 4 significaba «nadie». Mueve esa marca. Lo mismo con las tareas que parecen libres: una se usaba solo en la fase 40.
- **Salida de P3:** que el sitio esté vacío no basta. Pruébala fase a fase dejándolo quieto: no puede morir antes que los otros dos.
- **Marcadores a tres (lo pidió el usuario):** jugadores a la izquierda y tiempo o nivel a la derecha. Compón cada panel en RAM y cópialo entero, uno por fotograma: no parpadea y todos los estados (jugar, continuar, firmar, fuera) salen de una sola rutina.
  Anula uno a uno los dibujos viejos (también los iconos que se animan) y dibuja solo si en pantalla hay una señal del marcador, para no pisar mapas ni finales.
  Si los textos viejos salen todos por una rutina común, filtra ahí por **número de texto** en vez de anular cada llamada (Pang).
- **Antes de montar paletas por fotograma, mide si hay una libre siempre.** Super Pang las necesitaba; en Pang la 6 no la usa nadie en las 50 fases y basta con cambiar el color de los sprites de P3 nada más ponerlos.
- **El juego hermano da el método y el banco de pruebas, no las direcciones.** De Super Pang a Pang se aprovecharon emulador, montador, marcadores y pruebas, y P3 jugó en la primera ROM; todo lo demás (claves, fichas, estados) hubo que leerlo.
- **Tablas de animación con el número de jugador:** además de `ld a,(ix+n)`, busca `add a,(ix+n)`. Es el dibujo roto en una sola postura.
- **P3 solo:** mira las pantallas que solo hablan de P1 y P2 (próxima vida extra, elegir ciudad): que tome el sitio de P1.
- **La pantalla puede ser la memoria del juego:** las letras de la firma se guardaban en las fichas y se leían de ahí. Si mueves el dibujo, dales un sitio en RAM.
- Si hay varios modos, prueba en cada uno entrar, caer, volver y quedarse sin vidas: las reglas del original no son las mismas (Tour y Panic).

### 5d. Código en RAM (si la placa lo permite; Trojan)

- Los ganchos y el motor se llaman desde cualquier banco sin saltos lejanos y no gastan ROM fija. La imagen puede ir en huecos de cualquier banco.
- Dos zonas: la que la demo no toca (ganchos, copiada **justo después de que el arranque borre la RAM**) y la que solo está libre en partida (motor, copiado al empezar).
- Permite escribir las constantes del fotograma dentro de las propias instrucciones.
- El código que quede en un banco no puede llamar a rutinas que cambien de banco: al volver ejecuta basura. Un puente en RAM lo arregla.
- Vigila las escrituras en esas zonas durante el estrés y deja margen con la pila.

## 6. Lista de comprobación

Repásala entera antes de cada entrega. Salta lo que el juego no tenga.

**Entrada y partida**
- [ ] La moneda se acepta durante la partida (monedero sin bloquear).
- [ ] Mando, COIN y START de cada uno; créditos; juego libre; DIP de vidas, cabina y mandos (sin voltear, sin "mando único").
- [ ] Empezar a dos, entrar a mitad, volver tras agotar vidas, *continue* con cada START.
- [ ] Al entrar: puntos a 0, rótulo y marcador pintados. Ojo: el original puede pintarlos solo al empezar una partida alterna, y el que entra a mitad sale sin marcador hasta que puntúa (Kicker).
- [ ] Al entrar a mitad: qué pasa con las balas que ya volaban y con las marcas de la partida anterior (los dos únicos fallos graves de Flying Shark).
- [ ] P2 se crea con la plantilla del juego, no copiando a P1 (podría estar saltando o agarrado).
- [ ] P2 no actúa en la demo. Al acabar, se borra su estado: la siguiente partida de uno empieza limpia, también el marcador.
- [ ] **Relevo en todos los caminos de muerte:** normal, por tiempo, por caída, y cuando el último vivo cae mientras el otro espera.
- [ ] La identidad sigue al jugador, no al hueco: mando, color y lado, tras relevo y tras *continue*.
- [ ] **El último en caer también lleva GAME OVER en su lado** en la pantalla de continuar: se salta el camino del que cae antes (Trojan). Prueba los dos órdenes. Si el original pone su GAME OVER en el centro acto seguido, es solo estética.
- [ ] **Pantalla de continuar a dos:** un solo mensaje según haya créditos (INSERT COIN, o PUSH 1P OR 2P START), cuántos quedan (son comunes) y el letrero de cada lado, repintado mientras dure la cuenta.
      Prueba a **meter la moneda durante la cuenta**: el original de Trojan dejaba los dos mensajes a la vez. A un jugador, como el original.
- [ ] GAME OVER solo cuando no queda nadie. Los dos firman su récord, cada uno con su mando, y se dice de quién es el turno.
- [ ] **Firma del segundo:** el juego compara con un récord ya cambiado por el primero. Prueba los dos órdenes, el empate y que solo entre uno.
- [ ] *Continue:* anota quién pulsa START **antes** de que el juego lo acepte (puede ser en el mismo fotograma). También con botón mantenido.
- [ ] El modo a dos se apaga en el final y en la demo.
- [ ] **Ganar la ronda y caer el último en el mismo fotograma:** decide cuál vale (en Bomb Jack, la ronda) y que el otro no llegue a apuntarse; si no, empieza una ronda sin nadie y se queda colgada. Red de seguridad: al colocar a los jugadores,
      si ninguno tiene vidas, fin de partida.

**Morir y reaparecer**
- [ ] Junto al compañero, sin reiniciar fase, con inmunidad que acaba bien (sprites visibles).
- [ ] Altura y estado del suelo sacados de los datos de la fase, no del compañero (puede estar saltando o cayendo). Evita fosos,
      muros y bordes; si no cuadra, donde está el compañero.
- [ ] El que espera no bloquea nada que solo pueda hacer el principal (en GnG, coger la llave: reaparece en ese momento).
- [ ] Al empezar fase, P2 en sitio seguro y en el modo del tramo (andar, volar, caer).
- [ ] No reaparece mientras el compañero cae por un pozo, se balancea o está a mitad de una maniobra. En vuelo, limita la altura.
- [ ] Si el compañero trepa por una cuerda o escalera fija: o aparece también trepando (Rastan), o espera; pero mira que no haya tramos largos de solo trepar, o no volvería nunca.
- [ ] **Suelo que mata** (fuego, pinchos, agua): prueba a reaparecer con el compañero en cada sala que lo tenga. Sin puntos de control se reaparece en la escena en que se está, y se puede caer encima (Rastan,
      visto por el usuario, sin arreglar). Idea sin probar: guardar el último sitio donde el compañero pisó suelo firme y usarlo si sigue en pantalla; si no, esperar.
- [ ] **Reaparecer encima de cada cosa que agarra** (escalera, cuerda, repisa), con el compañero al lado: ¿responde el mando a los cuatro lados?
- [ ] El agarrado se suelta con su mando. Si solo lo suelta el enemigo, también cuando este muere, sale de pantalla o el otro se le acerca más.
- [ ] Los dos cogen la misma escalera o cuerda, con el otro al lado, delante y lejos.
- [ ] Tiempo agotado y pausas por golpe: decide qué pasa con el otro y dilo. Prueba también con uno ya fuera o ya muriendo.

**Cámara**
- [ ] Uno avanza y el otro **quieto**: el quieto no se mueve ni 1 px en el mundo (posición + cámara), y el otro avanza a velocidad normal.
- [ ] Uno arriba y otro abajo, subiendo y bajando escaleras: la cámara no cambia de sentido más que en el original.
- [ ] Jugadores limitados a los bordes; nadie empuja al otro contra un muro ni fuera.
- [ ] **Velocidad máxima:** muchos juegos dibujan una columna nueva cada N píxeles. Limita el objetivo a menos de N/2 por fotograma,
      siempre que alguien muera, entre o reaparezca. Si salta, faltan columnas.
- [ ] Vertical: si caer se mide contra la cámara, prioridad al de abajo.
- [ ] Al morir uno, no salta hacia el otro y vuelve. Jefes y transiciones con cámara fija.
- [ ] Rezagado y fuera de pantalla: se reúne con el otro.

**Enemigos, colisiones y puntos**
- [ ] Al más cercano (mismo piso o carril primero). Balas, golpes, explosiones, vehículos y agua o fosos contra los dos.
- [ ] Proyectiles con huecos propios; el límite de uno no frena al otro (tampoco en el bonus).
- [ ] **Temporizadores y cerrojos del jugador que el original cuenta solo para «el jugador»** (golpe en curso, invulnerabilidad tras golpe, enfriamientos): con intercambio de contexto
      o pasadas por objetivo, cuéntalos también para P2, sin duplicar los comunes que vivan en la misma rutina. Síntoma: tras el primer golpe nada le hace daño, y «depende de cómo
      entras» porque le pasa al que hace de secundario (Kicker, visto por el usuario). Prueba: el secundario quieto entre enemigos recibe varios golpes seguidos, en cada combinación de papeles.
- [ ] **Lo que el original comprueba contra "lo propio"** (tu bola, tu cuerpo, tu disparo), también contra lo del otro. En Solomon's Key se podía crear un bloque encima del compañero o de su bola de fuego: el original
      solo miraba la de quien lanza. Busca cada lectura del objeto del jugador en las rutinas que colocan o borran cosas.
- [ ] Puntos al que lo hace: bala, granada, magia, rehén, jefe, y **cada tipo de objeto recogible** (en GnG los tesoros iban a P1).
- [ ] Vida extra de cada uno, también la que sale como objeto. Objetos y premios para quien los coge.
- [ ] Premio de tiempo de fin de fase para los dos. Pantalla de tiempo agotado: mira las vidas de los dos, no las de P1.
- [ ] **Ataques que dependen de «enemigo al alcance»** (patada, puñetazo, katana cuando hay alguien cerca): el juego puede contar los enemigos solo contra la caja de P1, y P2 se queda sin cuerpo a cuerpo (Shinobi).
- [ ] **Huecos de objetos ampliados** (más disparos para dos): censa qué ocupa cada hueco en **todas** las escenas, también las raras que solo salen al final de algo (en el bonus de Shinobi, del hueco 10 en adelante
      eran los abanicos del PERFECT: con dos huecos de más, a veces se perdía uno y el juego se quedaba esperando en «PERFEC»). Fuerza esas escenas en las pruebas con los dos disparando, en varios momentos.
- [ ] Objetos "gestor" que hacen de muchos (bloques rompibles): sus marcas propias no caben en un byte por objeto.
- [ ] Plataformas y vehículos llevan a los dos.
- [ ] Contadores que se reinician al cambiar de fase (rizos, bombas): el premio se paga con los de cada uno, antes de ponerlos a 0.
- [ ] Número de enemigos a la vez: se deja como el original salvo que el usuario pida ajustarlo.

**Fases y pantallas**
- [ ] El jefe lo remata P2 y la escena siguiente no espera a P1. Repítelo con los dos muy separados y con el que no remata junto a la salida.
- [ ] Cualquiera provoca la salida; los dos hacen la animación y la fase espera a ambos, con tiempo máximo.
- [ ] **Animaciones del jugador (morir, celebrar) para P2:** con el intérprete de animaciones del propio juego, no con un parpadeo. Antes, mira **todos** los huecos que usa (en la pose
      de fin de fase de Kicker, los brazos iban en otros dos) y cuáles ocupa la escena (la burbuja «GUTS!» usaba los del secundario). Que quede dentro de la pantalla, junto al otro.
- [ ] Mapas, textos e intermedios: los salta cualquiera (pulsación nueva). Si el original no deja, dilo.
- [ ] Bonus para los dos, con recursos propios, contador de cada uno y premio claro (al que más acierta; empate, a los dos).
- [ ] **P2 en todas las escenas:** presentación, entrada, intermedios, final. Suele bastar una copia en espejo de los sprites con su
      color. Busca **todas** las rutinas que ponen esa escena (Commando tenía dos helicópteros) y prueba el caso de P2 solo.
- [ ] **P2 salta escenas igual que P1.** Busca cada lectura del mando "del jugador activo" fuera de la partida (en Hammerin' Harry, `[0C0B]` en 3 sitios)
      y haz que mire también el de P2 cuando se juega a dos. Prueba: pulsa el botón de cada uno en cada escena y mide cuánto dura; sin pulsar, igual que el original.
      **La primera presentación tras START2 suele ir antes de que P2 esté activo** (se crea al empezar la fase): mira «partida empezada a dos», no «P2 juega» (Shinobi).
      A dos, exige **pulsación nueva**: si vale el botón mantenido, quien sigue machacando el ataque corta la escena sin querer (Ghouls'n Ghosts).
- [ ] **Avisos de «una sola vez» en la ficha del jugador** (escena inicial, tutorial): bórralos también en la de P2. Si no, con P1 fuera vuelve a salir la intro en vez del mapa.
      Prueba empezar vida con P1 fuera, con P2 fuera y con los dos, y que mapa y escenas muestren solo a quien juega.
- [ ] Textos que nombran a un jugador, neutros y centrados. Suelen estar en tablas `[posición][color][texto]` y se reescriben en su sitio.

**Música, efectos y dibujo**
- [ ] Al morir uno, ni se corta la música ni suena la de muerte; solo si no queda nadie. Pruébalo con el registro de órdenes, y mira el programa de sonido: un efecto puede encadenar la música él solo.
- [ ] Más efectos a la vez: no se pierden los importantes.
- [ ] Lo que congela el juego congela también al otro. Los efectos siguen a su dueño.
- [ ] Color correcto en cada fotograma, también en fundidos y al salir del bonus. Orden y prioridad de los sprites.
- [ ] Límite de sprites por línea y total con la pantalla llena.
- [ ] Al repintar el marcador, los colores son los de siempre; borrar un icono de uno no borra el del otro.
- [ ] Marcador de cada uno en su zona, también al entrar, tras relevo y al continuar. Si no hay sitio, quita lo menos útil y dilo.

**Estabilidad**
- [ ] Pasa el autotest (sumas recalculadas) y llega a la demo. Perro guardián, pila, cola de tareas y escrituras en ROM.

## 7. Pruebas

- **Pruebas que matan a un jugador a propósito:** durante las esperas, anula el daño de los demás; en cuanto los enemigos atacan de verdad, fallan al azar porque muere otro.
- **Regresión a un jugador, siempre:** original y hack con las mismas entradas durante miles de fotogramas, con muertes, fin de partida
  y varias semillas; RAM, vídeo y sprites idénticos salvo lo del hack. Excluye solo lo justificado (pila, tarea en curso).
  - Compara al empezar cada vuelta del juego, no a mitad.
  - Si el azar depende de los ciclos, fuérzalo igual en las dos o usa el modo de CPU acelerada. Puede vivir en **varias semillas**, y una puede moverla otra tarea o el bucle libre: fíjalas todas, en cada vuelta.
  - Por **todas** las fases, no solo la primera: repón vidas y fuerza el fin de fase igual en las dos ROM.
  - Si has cambiado algo a propósito también a un jugador, compara contra el original **con solo ese cambio**, no lo excluyas a mano.
  - Diferencias de una vuelta que luego desaparecen, en variables que copia otra tarea, son del muestreo. Cuenta cuántas líneas difieren antes de buscar un fallo.
  - Echa solo el crédito que gastas, o los rótulos de P2 saldrán como diferencias.
- **P2 solo contra P1 original (la prueba más útil con intercambio de contexto):** deja fuera a P1 en el hack, da a P2 las mismas entradas que a P1 en la ROM original y
  compara, vuelta a vuelta, jugador, cámara, objetos y puntos. Tienen que ser iguales. En minutos y sin jugar sacó tres fallos que ningún robot habría enseñado,
  y ha vuelto a encontrar fallos únicos en casi todos los juegos posteriores.
  - Repón la energía igual en las dos versiones, para pasar por varias fases. Compara también la hora de la muerte y la **cantidad exacta** de puntos (en Green Beret, 40 en vez de 200).
  - Si la cámara del hack no es idéntica, hazla sin pasar del umbral de cámara: sigue cubriendo casi todo.
  - Si P1 y P2 tienen fichas separadas, empieza la partida de uno igual en las dos ROM y, en una vuelta fija, pasa la ficha de P1 a P2 en el hack: así el azar coincide desde el principio. Corta la
    comparación en la primera muerte. En Bionic Commando sacó dos enemigos y una plataforma que seguían mirando a P1.
  - Ruido que no es fallo (R-Type): el número de hueco de paleta que toca a cada objeto y los restos de fichas ya borradas. Compara solo fichas vivas y sin esos bytes; el resto, exacto.
  - **Sin jugar hasta la fase en las dos ROM (Bomb Jack):** guarda un estado de la original al empezar cada fase y cárgalo en el hack cambiando a mano las variables del modo a dos. 162 comparaciones en unos minutos. Repítela con los choques
    anulados en las dos, para que duren. Sacó unos 10 puntos por aterrizar que iban siempre a P1.
- **Para saltar de fase o al jefe, usa el arranque por posición del propio juego** (el que emplea al repetir tramo): teletransportar deja el fondo y el suelo sin cargar y mata o cuelga también al original.
- **Prueba unitaria de cada rutina del original que sustituyas:** miles de entradas al azar, original y nueva, comparando memoria y salidas. Da los ciclos de las dos y permite optimizar sin miedo.
- **Prueba también a no hacer nada.** Los robots pulsan sin parar y nunca llegan a los finales por tiempo (bajar solo del paracaídas, menús, pausas). Una pasada sin tocar el mando por cada estado con espera, con cada jugador.
- **Sprites sin dueño, en cada fotograma de los robots:** si un jugador no está usando un grupo de sprites (paracaídas, explosión, brazo), ese grupo tiene que estar escondido. Cuenta los que quedan; tiene que dar 0. La prueba debe fallar con la ROM vieja.
- **Una prueba que no entra en partida también da OK.** Que imprima fases, muertes y vueltas; desconfía de los ceros.
- **Comprueba el dueño en cada baja:** para en la rutina de puntos, mira de qué tabla es la bala y compáralo con el marcador que sube (`1942/fuente/pruebas/repaso.py`). Los robots no lo ven: los puntos suben igual, pero en el lado equivocado.
  La versión más barata: **que dispare solo uno** y mira que el marcador del otro no suba, con cada arma y por todas las fases. En Slap Fight, 116 de 3.600 bajas iban al otro con 60 pruebas de funciones en verde.
- **Muestreo que no miente:** captura la RAM y pon las entradas **al empezar cada vuelta de lógica** (con el `tap`), no por fotograma. Casa los datos por tramo y contador
  de lógica, y reinicia el azar del robot en cada carga. Las variables de carga del fondo dependen de los ciclos: exclúyelas.
  Empieza a dar entradas a partir de un **valor fijo del contador** del juego: la carga dura distinto en cada ROM y, si no, todo sale desfasado una vuelta (Rastan).
  Si una vuelta pasa de un fotograma, el mando del robot puede entrar antes en una ROM que en la otra: si lo primero que difiere es la variable del mando, es de la prueba.
- **Mandos leídos por otra CPU:** el muestreo cae en ciclos distintos y la regresión difiere sin haber fallo. Para esa CPU, escribe tú los mandos ya leídos y atiende su perro guardián.
- **Mira qué hace el robot de la regresión** (muertes, áreas, posición): en Slap Fight las primeras decían IGUAL con la nave congelada en una explosión.
- **Dos CPU con RAM compartida:** para comparar byte a byte, un azar por CPU, la secundaria primero en cada fotograma y el doble de reloj. En Arkanoid II pasó de miles de diferencias a 0 en 180.000 fotogramas.
- **La regresión, también a velocidad real:** la acelerada decía IGUAL y a velocidad normal salió un cuelgue, porque las partidas son otras y cogieron otra cápsula.
- **Si el hack cambia la suma de arranque, el arranque dura distinto** y el azar ya sale movido: parte en las dos ROM del mismo estado guardado, con el juego en el título.
- **La ROM con sumas malas saca un aviso en MAME que espera una tecla:** sin `xdotool key space` el guion Lua no llega a arrancar.
- **Vigilante en el estrés:** que avise si nada avanza en 2.500 fotogramas (Flying Shark).
- **Un reinicio por perro guardián no da ningún error:** MAME vuelve a lanzar el guion y la partida sigue. Cuenta los arranques en cada registro (Rolling Thunder: dos cuelgues que solo se vieron así).
- **El contador de fotogramas también es azar:** si la carga dura distinto, llega desfasado y cambian muertes y enemigos. Iguálalo al empezar cada tramo, no solo la primera vez.
- **Mide cuánto dura cada estado de cada jugador** (agarrado, trepando, cayendo) y compáralo con el original. En Tiger Road los robots decían OK con uno agarrado 8.219 fotogramas (lo normal, 72), porque el otro seguía avanzando.
- **Matar en cientos de sitios y probar el mando después** (`escaleras.py` de Green Beret): cada 60 vueltas de una partida con robots, guarda el estado, mata a P2, espera a que reaparezca y pulsa los cuatro lados.
  Si no se mueve, atasco. Sacó 8 de 231 que ningún estrés había visto: un jugador parado no bloquea nada, porque el otro sigue avanzando.
- **Robots que usan el decorado:** el azar casi nunca sube una escalera. Haz uno que vaya a cada escalera, cuerda o puerta, con enemigos vivos (`hund.lua` y `escal2.lua` de Tiger Road).
- **Prueba el paquete como lo recibe otro:** parchea el ZIP original en una carpeta vacía, arranca ese paquete en MAME y comprueba que los CRC que da por malos son justo los de las ROM cambiadas.
- **Monta el código como lo recibe otro:** copia solo lo publicado a una carpeta vacía, monta desde el ZIP original y compara el SHA1. En R-Type faltaba el listado que lee el montador: como sale de la ROM no se publica,
  y ahora lo genera él.
- Si algo difiere, traza las dos versiones en esa vuelta y busca la primera instrucción distinta.
- **Si tocas código después de la batería, repítela sobre la ROM que vas a entregar.** Lo probado es ese fichero, no el de hace dos cambios.
- **Una prueba por función** de la sección 6 y **una por cada comentario del usuario**.
- **Estrés a dos** por todas las fases reales, con muertes de verdad: ¿alguien fuera de pantalla? ¿25 s sin avanzar? ¿P2 desaparece? ¿cola
  desbordada? ¿alguien ajeno escribe en la RAM del hack?
- **Robots:** al azar, y otro que avanza hacia la salida, dispara y salta. El segundo es el que llega a los jefes y descubre las paletas
  y huecos que no estaban libres.
- **Robots en desacuerdo, obligatorio:** uno activo y otro quieto (y al revés), cada uno para un lado, uno trepando y otro en el suelo. Dos robots que avanzan juntos no
  ven nada: así pasó Hammerin' Harry los 45 tramos con la cámara rota. Mide distancia avanzada y cambios de sentido de la cámara, y compáralos con el original (`cam.py`, `esc.lua`).
- **Los jefes se matan de verdad:** baja su vida a 1 y deja que el golpe y la rutina de fin de fase sean los del juego (`boss.py`), con varias posiciones de los dos. Forzar el
  estado a mano se salta justo lo que falla. Una fase que "no acaba" puede ser el jefe, que se reinicia en cada muerte: repite con el jugador invencible.
- **Graba en vídeo una partida automática y mírala** (`-aviwrite`, con los dos robots y el jefe con poca vida para que llegue al final). Ves de golpe lo que ninguna
  prueba mide: en Hammerin' Harry, los dos posando en el mismo sitio al acabar la fase. Ese vídeo vale además para la web.
- **Ruta completa forzada** (`ruta.lua` de Tiger Road): lleva a la salida con las variables que deja el juego, cámara incluida. Pásala también por el original: dice qué atascos son de la prueba.
- **Salidas y escenas:** guarda un estado al empezar, en la puerta y al terminar cada fase, y mira las capturas en secuencia.
- **Mira las capturas tú mismo**, ampliadas. Muchos fallos de color, prioridad y restos de sprites solo se ven así.
  Los robots no ven el dibujo: en Black Tiger mataron a los 8 jefes sin avisar de que salían a medias o de otro color. Compara la captura de cada jefe con la de la ROM original y vigila si dos escriben en el mismo sprite o paleta (`paletas.py`).
- **En MAME real, al final:** la ROM y el `.bat` definitivos con entradas automáticas.
- **Cuando una prueba falle, sospecha también de la prueba:** repítela con la ROM original y comprueba que imita al juego
  (los golpes llegan a mitad de fotograma, otro procesador repone la energía, un enemigo te toca sin parar).
- **Un «parado» del estrés no es un fallo hasta guiarlo a mano:** guarda el estado de la parada, mírala en captura y lleva a los jugadores tú mismo; prueba también quitando a P2 (queda el código del original).
  En Commando, 8 paradas en 445.000 vueltas eran el robot al azar, que no encontraba el hueco entre búnkeres. Un robot solo no sirve para comparar: muere tanto que repite tramos y no llega a esos sitios.
- **Vuelo fantasma (Magician Lord, `puertas.lua`):** clava a los jugadores en el aire cada fotograma para que la cámara recorra el mapa, baja al que toque en cada puerta y pulsa. En minutos cruza todas las salas a dos, con cada jugador.
  Con los jefes, deja su daño a un punto del límite y que lo remate un disparo de verdad.
- **Un estado por fase con un robot invencible** (Rygar, `tour.py`): recorre todo el juego original en minutos. Con esos estados se prueba cualquier fase a dos, y los datos de mapa
  que contienen sirven para el truco de elegir fase.
- **La música tras una muerte se mide:** MAME con `-wavwrite`, matar a uno sin nada más en pantalla y comparar la energía de los últimos segundos. Prueba los demás efectos igual para elegir uno que no la corte.
- **Carreras, a la fuerza:** los robots casi nunca caen en la ventana (en Rygar, 1 de más de 200 partidas). Para en la entrada de la rutina, avanza k instrucciones, mete la interrupción y comprueba el resultado; repite para cada k, en la ROM
  original y en la tuya (`RYGAR/fuente/pruebas/carrera.py`: 39 fallos de 114 en la original, 0 de 162 en el hack).
- **Los robots vigilan también lo que no se ve:** escrituras en ROM y punteros de cola fuera de su zona. Una escritura en ROM suelta fue la única pista del sonido perdido: no la des por ruido.
  Si con la original no sale y a dos sí, hay un caso nuevo: en Solomon's Key llevó hasta la bola encerrada en piedra. Cuenta las escrituras también en la original antes de decidir.
  Si la hace código del original con un registro **sin cargar** en un camino raro, compara el valor del registro en ese punto con la original: en Commando, el fin de la entrada de nombre por tiempo hace
  `ld (iy+2),0` con el IY que quedara; en la original cae en RAM y a dos en ROM, que la placa ignora. Inofensivo, pero apúntalo para que el siguiente no lo vuelva a investigar.
- **Con el original terminado, llega hasta el título:** el final a dos puede quedarse colgado después de los créditos. Prueba el final con cada uno de principal.
- El Lua de MAME 0.264 no da acceso a los trucos: pruébalos con `Xvfb` + `xdotool` y teclado x11.
- **P3 solo contra P1 solo en el original,** con varias semillas y las fases avanzadas: encontró un enemigo que se lanzaba en picado mirando siempre a P1, que ni la regresión ni los robots enseñaban.
- **Comparar dos versiones en el mismo instante:** el mismo guion y la misma semilla en las dos ROM dan la misma partida, fotograma a fotograma. Es la mejor captura de «antes y después», y enseña fallos: en Super Pang, un globo tapaba el marcador antiguo de P3.
  Si un fallo ya está corregido y no guardaste la captura, monta una copia aparte quitando ese arreglo y repite el guion: en Pang salieron así el arpón fantasma y el dibujo roto de P3, en el mismo fotograma que la versión buena.

## 8. Rendimiento

| Juego | Presupuesto | A dos |
|---|---|---|
| RoboCop | 68000, 2 VBLANK por vuelta | sobra |
| Shinobi | 68000, justo | 22 % de fotogramas perdidos a lo loco (original a uno: 18 %) |
| Ghosts'n Goblins | 25.000 ciclos | 2 % de fotogramas perdidos |
| Commando | 50.304 ciclos (el original ya usa el 65–85 %) | 98 % de velocidad; peor segundo, 82 % |
| 1942 | 50.304 ciclos (el original usa el 52 %) | aviones al 100 %, enemigos al 99–99,8 %; peor segundo, 77 % |
| Green Beret | 101.376 ciclos por vuelta (30/s) | 99–100 %; peor segundo, 77 % |
| Trojan | 54.144 ciclos (el original usa el 55–85 %) | 90–98 %; peor segundo, 50 % |
| Ghouls'n Ghosts | 68000, 167.700 ciclos | 95–99 % sin optimizar |
| Tiger Road | 68000, 166.000 ciclos | sin pérdidas, salvo un pico aislado |
| Rastan | 68000, 133.333 ciclos (el original llega al 67 % de media) | 97–100 %; 95 % en lo más cargado |
| R-Type | V30, 145.400 ciclos | 0,2–7 % perdidos; 12 % en la fase 5 |
| Cabal, 3J | 68000 a 10 MHz | 100 % |
| Bionic Commando | 68000, 199.700 ciclos | 98–100 %; peor segundo, 58 % |
| Arkanoid | Z80, 101.376 ciclos (el original usa el 34–45 %) | 99,7–100 %; peor segundo, 97 % |
| Arkanoid II | Z80 a 6 MHz, 100.000 ciclos | 100 % hasta 8 bolas; con 20, 50 % (el original 80 %); con 32, 50 % (igual que el original) |
| Slap Fight | Z80, 104.760 ciclos (el original usa el 43 % de media) | 99,5–100 % |
| Flying Shark | 68000, 127.700 ciclos (el original usa el 40–58 % de media) | 98–100 %; en lo más cargado, 96–97 % |
| Black Tiger | Z80, 100.608 ciclos | 92–98 %; con la pantalla muy cargada, a ratos el 60 % |
| Solomon's Key | Z80, 66.667 ciclos | pierde menos del 0,1 % de los fotogramas |
| Super Pang, 3J | Z80 a 8 MHz, 139.300 ciclos (el original usa el 62–66 %) | 99,9 % |
| Rolling Thunder | 2 × 6809, 25.600 ciclos por fotograma cada una | 99–100 %; en lo más cargado, 93–95 % (código original a uno, 81 %) |
| Pang, 3J | Z80 a 8 MHz, 139.300 ciclos | pierde lo mismo que el original (1,4 %) |
| Bomb Jack | Z80, 67.584 ciclos (el original usa el 90 % y no siempre acaba) | jugadores 100 %; enemigos 86 % (original a uno, 82 %) |
| Magician Lord | 68000 a 12 MHz, 200.000 ciclos | 100 % en las 8 fases |
| Hammerin' Harry | 145.400 ciclos (el original usa el 30–65 %) | 95–100 % con dos robots golpeando sin parar; peor segundo, 50 % (empezó en 46 % perdidos) |

- Mide el original en el peor momento **antes de diseñar**. Mide después la **velocidad real** (pasos de lógica por fotograma): media y peor segundo.
- **En qué se fue el tiempo la última vez, por orden:** intercambios de contexto (14 por vuelta → 5), dos barridos de colisión por objeto (uno solo con las dos cajas y descarte
  por distancia), golpes cuando nadie golpea (una marca global), y el bucle de sólidos (un centinela al final ahorra una comparación por elemento).
- Pasado el 100 % se cae a **media velocidad de golpe**: hay que bajar la media del 85 %, no del 100 %. **Salvo si toda la lógica va en la IRQ y la petición queda pendiente** (Rastan): entonces la vuelta
  siguiente empieza nada más acabar y pasarse un 10 % solo cuesta un 10 %.
- **Quita ese escalón (1942):** cuenta los fotogramas en la interrupción; si la vuelta se ha pasado por poco, la siguiente empieza sin esperar otro entero. De 96 % a 99,8 %. Mide por separado
  la vuelta del jugador y la de los enemigos.
- **El original puede ir ya lento:** en Bomb Jack la NMI corta las tareas que no acaban y los enemigos corren al 82 % con uno solo. Mídelo antes de diseñar: la meta es igualar al original, no el 100 %.
- **Rutinas rápidas solo a dos:** con un `ld a,(TWOP)` a la entrada, a un jugador se conservan hasta las ralentizaciones del original.
- **El mismo escalón con tareas en la IRQ (Arkanoid):** la interrupción anidada levanta una marca; al acabar la vuelta, si está puesta, se da otra sin esperar. Son 15 bytes.
- **Si la IRQ va cerrada mientras corre la lógica (Flying Shark):** déjala abierta, que solo apunte, y haz su trabajo al llegar tarde. De perder el 25 % en los picos al 2–4 %.
- **Reconoce la interrupción al entrar, no al salir (Rolling Thunder):** si el original la reconoce al salir, borra la que llegó mientras tanto y pierde un fotograma entero. A dos, reconócela al entrar y, al salir, no la toques si el bucle principal no tiene nada pendiente. Del 30 % de fotogramas perdidos al 6 %, mejor que el original a uno.
  Decide al salir según lo que hiciste al entrar en **esa** interrupción, no según el estado del juego: si no, una CPU se adelanta a la otra.
- **Lo que más ha dado después:** descartar choques por distancia horizontal antes de llamar a la rutina (Green Beret); una rejilla de 16 × 16 casillas con lo de los jugadores (R-Type); rehacer el
  montaje y el borrado de sprites y la búsqueda del objeto n (Rastan); decidir objetivo a un enemigo por fotograma, y sumas de mapa que valen para todo el fotograma (Trojan).
- **Busca trabajo inútil del original:** borrar una ficha cada fotograma sin crear a nadie, recorrer listas vacías, fundidos de paleta que no cambian nada.
- Lo que no hace falta en cada fotograma (marcador, listas de apoyos), uno de cada 2 o 4.
- Perfila por rutina. Optimizar rutinas del **original** da más que recortar el hack: bucles de colisión, dibujo de objetos de varios
  sprites, listas compactas de lo que está vivo.
- **Cola de tareas:** si la lógica va en la IRQ y se desborda, queda desfasada **para siempre** (fondo tarde, balas que no matan). No escribas si
  está llena y, si se acumula, cede un fotograma de lógica al bucle principal.
- **Fondo:** a dos, cárgalo un tramo antes si el búfer lo permite.
- Reparte trabajo entre fotogramas pares e impares; descarta pronto lo imposible; evita multiplicaciones y divisiones.
- En 8 bits, un bucle con tabla ahorra bytes y cuesta ciclos: decide rutina a rutina.
- La fluidez se comprueba con minutos de juego cargado, no con una prueba corta. Tras cada optimización, regresión y capturas.

## 9. `.bat` y paquete

### El `.bat`: el usuario no edita nada

- Busca MAME por este orden: `mame.exe` arrastrado encima (`%1`), ruta guardada (`mame_ruta.txt`), **ruta por defecto**, PATH. Si no, pide arrastrarlo a la
  ventana (`set /p`), acepta también la carpeta, comprueba que existe y lo guarda.
- **Ruta por defecto, en todos los juegos:** `set "DEFECTO=D:\EMULADORES\groovymame_0287.222c_win-7-8-10\mame.exe"` y, si no hay ruta guardada,
  `if exist "%DEFECTO%" set "EXE=%DEFECTO%"`. Si no existe no avisa: sigue con PATH y, si hace falta, pregunta. No vale para los juegos que necesitan `mamehacks.exe`.
  **Solo en el lanzador de la carpeta del juego:** los de la web (`docs/kit/`) no la llevan, porque es una ruta del PC del usuario. Si copias un lanzador de la web a la carpeta, añádela; al revés, quítala.
- Ejecuta desde la carpeta de MAME (`pushd`) para usar los filtros y controles del usuario, con rutas propias por `%~dp0`:
  `-rompath`, `-snapshot_directory "%~dp0snap"` y, en el de trucos, `-cheat -cheatpath`. Añade `-nowriteconfig -noautosave`.
- La carpeta `roms` lleva el set completo, para no depender del romset del usuario.
- Avisa del CRC ("pulsa una tecla") y, si MAME falla, explica cómo volver a elegir la ruta.
- Dos lanzadores: jugar y probar con trucos (el segundo llama al primero).
- Para distinguir fichero de carpeta usa `%%~aI` (empieza por `d`), no `if exist "ruta\"`.
- La ruta se guarda **entre comillas** (`echo "%EXE%"`) y se le quitan al leerla: sin ellas, una carpeta con `&` queda cortada.
- CRLF, sin acentos y siempre entrecomillado: `set "X=%X:"=%"`, `echo "%X%"`. Una ruta con `&` o paréntesis rompe lo demás.
- **Pruébalo con Wine** (`env -i ... wine64 cmd /c`) y un `mame.exe` ficticio que escriba sus argumentos: sin ruta, arrastrado, guardada, que ya
  no existe, y en carpetas con espacios, paréntesis y `&`. Prueba también con la ruta por defecto presente y ausente.

### Si hace falta compilar MAME (tres jugadores): uno solo para todos

- Siempre `D:\CLAUDE\MAME\SRC`, ejecutable `mamehacks.exe`. No crees otro por juego.
- Cada hack deja un fichero en `MAME\parches\` (modelo: `cabal3p.py`) que declara `FUENTES`, modifica el driver y `mame.lst`, se puede repetir y respeta CRLF.
- `compilar_mame.bat` los aplica todos. Compilado en el PC del usuario el 24-12-2026 y Cabal abierto con él. `mamehacks.exe` solo lleva esos drivers: para lo demás, el MAME normal.
- **El lanzador de estos juegos mira antes `mamehacks.exe` que la ruta guardada.** La guardada puede ser la de un MAME viejo sin el tercer mando, y entonces P3 no responde sin que nada avise (Golden Axe apuntaba a `goldnaxe.exe`).
- **Comprobar un `.exe` de Windows sin ejecutarlo:** busca dentro el nombre del set y los CRC de las ROM (`grep -c` sobre el binario). Si están, lleva la versión buena del parche.
- El set nuevo encuentra sus ROM **por CRC** dentro del ZIP aunque se llamen como en el original: el mismo paquete vale para el set nuevo y, a dos, para el MAME normal.
- MAME 0.289 pide para el YM2413 la ROM `ym2413.zip`, aunque el juego no la traiga. El lanzador busca primero la del usuario; de reserva, un ZIP hecho con la tabla libre que hay en el código de MAME (avisa del CRC).
- Ya lleva cuatro: Golden Axe, Cabal, Super Pang y Pang, recompilado en el PC del usuario el 26-12 a las 22:46. Varios parches pueden tocar el mismo driver: pruébalos en los dos órdenes. Al añadir uno, pon también su carpeta en `compilar_mame.bat` y dile al usuario que lo ejecute.
- **Probar aquí el `mamehacks.exe` del usuario:** con Wine (`env -i`), `-video gdi` y un guion Lua, contra el paquete que da el parcheador. Es lo que recibirá la gente, no la ROM del banco de pruebas.
- El lanzador de la web también busca en la carpeta `roms` del MAME del usuario (`%DIRM%roms`): `-rompath` anula su configuración, y sin eso no encuentra las ROM de los chips que ya tenga.

### Paquete HBMAME (solo cuando lo pida)

- Set propio (`<juego>2p`), clon del original; nombres de ROM propios, CRC y SHA1.
- Driver listo para pegar: `INPUT_PORTS`, `ROM_START` y línea `GAME`, con la misma máquina e *init*. P2 como `PORT_PLAYER(2)` en vez de
  `PORT_COCKTAIL`. No toques los puertos del original.
- IPS contra el original y un guion que construya el ZIP y compruebe cada CRC.
- README en inglés: qué cambia, controles, DIP, ROM, cómo remontar, notas técnicas, **límites conocidos** y capturas. SUBMISSION.txt breve.
- Fuente completo. Para compilar un MAME reducido en Windows: MSYS2 y copia de seguridad del árbol.

## 10. Errores que no hay que repetir

**Investigación**
- Dar por probadas fases con un salto que en realidad colgaba el juego.
- Dar por libre RAM, un hueco o una paleta porque al principio estaba vacía.
- Trabajar con ficheros de un clon, o suponer el hardware del proyecto anterior.
- Escribir núcleo y desensamblador desde cero teniendo el código de MAME.

**Código**
- Estropear un registro que el código original daba por intacto (`A0` en el mando de RoboCop), o cambiar el valor de salida de una rutina
  "equivalente" (`A` tras la colisión en Commando; solo lo vio la regresión, 2.700 fotogramas después).
- Suponer que tras un `jsr` hay relleno: comprueba los bytes originales.
- Llamar a código de un banco sin saber cuál está activo en todas las situaciones (la llave de GnG).
- Dejar crecer el código sobre la tabla de sumas o fuera de su zona sin que el montador avise.
- Activar interrupciones a ciegas en una rutina que también corre en el arranque.
- Sustituciones de texto masivas en el fuente: nombra cada límite con `EQU`.
- Copiar un bucle del juego sin ver que alguna rutina **saca de la pila la dirección de vuelta** para saltarse pasos: lo seguro es cambiar solo su `call [objeto]`.
- Devolver solo el acarreo cuando el original también devuelve `Z` ("ha muerto").
- Nombres de etiqueta que son instrucciones o registros (`ST`, `STC`, `SPL`).
- Insertar una comprobación delante de código que esperaba un valor en un registro y no volver a cargarlo (la cámara de Trojan). Guardar un dato propio en un registro que usa la rutina llamada: mejor en RAM.
- Usar una rutina auxiliar del juego sin mirar qué registros gasta (en Green Beret, `C` llevaba el tipo de puntos).
- Cambiar el **acarreo** en un gancho que solo sustituye una lectura (`ld a,(nn)` no lo toca): más adelante el original hace `sbc` sin limpiarlo. Lo vio la prueba de P2 solo, por 1/256 de píxel (Green Beret).
- Usar un dato que se calcula en el bucle de juego en una rutina que también se llama al montar la fase.
- Usar como índice un campo de "sentido" o de estado sin mirar todos sus valores.
- Bloques que cruzan de página con `inc l`; `jr` entre trozos que el montador reparte; reescribir una zona y olvidar el salto a la rutina nueva.
- Código nuevo donde el arranque copia otra cosa: en R-Type caía detrás del programa de sonido y se copiaba con él.

**Juego**
- Optimizar el intercambio midiendo solo a los enemigos.
- Copiar la altura del compañero al reaparecer.
- Recursos compartidos: disparos, huecos de armas, límite del bonus.
- Puntos de un tipo de objeto que iban siempre a P1; no poner a 0 los del que entra.
- Acabar la partida por el hueco principal aunque el compañero tenga vidas.
- Color y marcador ligados al hueco: tras un relevo, P2 "se convertía" en P1.
- Recolorear solo cuando corre el código del jugador; dejar un modo de color activo al salir del bonus.
- Cámara que salta más que el paso de dibujado.
- Una rutina auxiliar (`other`) que devuelve algo en `AL` llamada con un dato vivo en `AX`: el compañero retrocedía 4 px por fotograma. Anota en cada auxiliar qué registros estropea.
- Dar por buena la cámara con pruebas en las que los dos van juntos.
- Arreglar una escena y olvidar su gemela al final del juego.
- Restos de sprites al cortar una escena a medias.
- Llamar para P2 a una rutina del original que solo calcula **casi siempre**: en su última pasada (soltarse sola, acabar, aterrizar) dibujaba en los sprites fijos de P1 y allí se quedaban, congelados
  (paracaídas de Bionic Commando, lo vio el usuario). Lee **todas** sus salidas, también las de tiempo agotado, buscando direcciones fijas de sprites, vídeo o ficha de P1.
- Dejar que solo P1 pueda saltar la intro y las escenas (lo vio el usuario jugando). Y olvidar la primera, la que sale justo tras START2 (Shinobi).
- Ampliar un grupo de huecos (disparos) hasta pisar los de otros objetos que solo aparecen en una escena rara: en Shinobi colgaba el final perfecto del bonus, solo a veces.
- Rehacer un icono del marcador con los trozos en el orden equivocado (fila por columna): en una captura entera no se nota. Amplía el marcador y compáralo con el original.
- Prometer efectos que la placa no tiene.
- Leer el mando solo antes del primer cambio de contexto: P2 aparecía y no se movía.
- Cargar el contexto de "quien lo mató" sin comprobar que sigue vivo.
- Poner el tope de pantalla al mover al jugador: el que está en el borde deja de empujar y la cámara no arranca, o el que trepa no sale nunca por arriba (Rastan, los dos casos).
- Colocar un sprite alto con la regla de los normales (el logotipo de 1942 salía cortado).

- Suponer el orden de los bits del mando: compruébalo pulsando. Con los bits cambiados, la reunión del rezagado no saltaba nunca y nada más fallaba.

**Pruebas**
- Leer variables a mitad de un intercambio; dar vidas al jugador equivocado; pruebas que pasaban también con la versión rota.
- Comparar movimientos en coordenadas de pantalla (la cámara desplaza a todos).
- Inmunidad permanente en las pruebas con el parpadeo activado: el personaje no sale en las capturas.
- Atribuir al hack un fallo sin repetirlo con la ROM original.
- Forzar entre dos fotogramas una variable que el juego pone a mitad de uno (fase acabada): se salta la preparación.
- Teletransportar al jugador sin mover la cámara ni soltar los agarres. Saltar de fase durante la presentación.
- Robots que pulsan izquierda y derecha a la vez: cuelgan también algunos originales. En MAME al usuario no le pasa: lo filtra si no se activa `joystick_contradictory`, pero `set_value` desde Lua se lo salta.
- Tomar por cuelgue un texto largo que no se puede saltar (45 segundos en Ghouls'n Ghosts) o una carga dentro de la interrupción: mira la captura.
- Seguir probando una ROM vieja porque el montaje se cortó (`| head`). Regalar puntos en una prueba y dar así una vida extra. Dejar inmunidad forzada y tapar el golpe que se quería probar.
- Regalar puntos en una prueba de fin de partida: caen varias vidas extra y el jugador no se muere. Deja pasar unos fotogramas y pon las vidas después.
- Poner puntos a mano sin subir también el récord: algunos juegos (1942) dan por hecho que ya está al día y guardan otra cifra en la tabla. Parecía un fallo de la firma y era de la prueba.
- Comparar un byte de estado entero para saber si se está jugando: en Slap Fight, tras batir el récord cambia un bit y ya no podía entrar nadie.
- `LDI` y `LDIR` cambian BC: un gancho dentro de un bucle `djnz` lo rompe. Guarda BC siempre (Arkanoid II: un cuelgue y una cápsula que no se borraba).
- `inc l` y `dec l` cambian Z: entre un `bit` o un `and` y su salto, la condición ya no es la que mirabas. Dos veces en un día en Bomb Jack (todos los sprites a 32x32; bombas sin recoger).
- Reemplazar una rutina sin respetar los registros que dejaba: alguien contaba con `D = 0` al volver (Solomon's Key).
  Lo mismo al salir antes de tiempo de una rutina desviada: en Flying Shark el recuento de bombas escribía con los punteros que dejaba la del marcador, y no acababa nunca.
- Valor absoluto con el acarreo en vez del signo: el límite de separación fallaba con coordenadas negativas (Black Tiger).
- Un montador que usa `set` de Python o empata por tamaño da una ROM distinta cada vez: ordena también por nombre (Flying Shark).
- En los trucos de MAME, los valores de `<item>` son decimales si no llevan `0x`; los de `<action>`, hexadecimales.
- En los trucos, el nombre de la CPU es el del driver (`cpu1`, no siempre `maincpu`), y `0B` se lee como binario: escribe `0x0b`.
- Un gancho que sustituye un `jsr` y luego comprueba el modo a dos pierde la bandera que devolvía la rutina: salta con ella **antes** de comprobar nada (Rolling Thunder).
- Ficheros temporales con nombre corriente (`/tmp/g.py`) en el equipo del usuario: otro chat puede tener uno igual. Usa un nombre con el juego.
- `cp a/* b/* destino/`: no pisa los repetidos y deja la ROM original. Prueba el guion de montaje desde una carpeta vacía.
- Empezar la partida a dos sin poner antes los límites de vida extra de P2: ganaba una vida con 0 puntos.
- Cambiar por un `ret` una escena del original (la explosión) sin repetir lo demás que hacía: también paraba la tarea de enemigos.
- Cortar la salida del montador con `| head`: el proceso muere al escribir y deja la ROM a medias. Guarda la salida en un fichero y muéstrala después.
- Fin de partida compartido que vuelve a P1: si al otro le queda una vida apuntada, el original se queda esperando para siempre. Pon a 0 las vidas de los dos.
- Rutina del original que guarda en la pila la ficha del jugador mientras se elige quién continúa: vuelve a leerla después.
- Crear a P2 copiando a P1 en el primer fotograma, antes de que el juego haya puesto la plantilla: P2 sale invisible y no anda.

### Errores de Ghosts'n Goblins (v42)

- Una tarea del hack que cambiaba un registro que la tarea siguiente usa como pila (U), y suponer que el despachador pasa el número de tarea en un registro (sección 4).
- Usar de contador de un bucle un registro que el propio bucle pisa (`LDD` cambia B). La regresión a un jugador lo encontró en la pantalla de récords: el código nuevo corre también en modos que las pruebas de partida no visitan.
- Coger un objeto por un camino que solo mira las variables de P1: la armadura que cogía P2 se la ponía a P1. Con contexto, cambia también el de las rutinas de recoger.
- **Dejar el código solo en el entorno de Claude:** el de GnG no estuvo en su carpeta hasta la cuarta entrega. En cada entrega van al disco el fuente, el montador, las pruebas y los estados que usen.

## 11. Prompts individuales y prompt global

| | Individual | Global (este) |
|---|---|---|
| Dónde | `D:\CLAUDE\ROMS\<JUEGO>\prompt\PROMPT_<JUEGO>_2J.md` | `D:\CLAUDE\ROMS\prompt global\PROMPT_HACK_2JUGADORES_vN.md` |
| Qué lleva | cómo seguir con ese juego y lo aprendido en él | método para cualquier juego |
| Versión | una sola, con fecha, y **la versión del global de la que parte** | número; la anterior va a `anteriores\` |

**Al empezar un juego:** lee el global de número más alto y apunta cuál es. No lo copies a la carpeta del juego.

**Al entregar, y tras cada tanda de cambios:**

**1. El individual** (corto, 6–12 KB, sin copiar el global). Empieza con esta cabecera:

```
> Juego y set: ...        Fecha: ...
> Parte del prompt global: vN
> Lo aprendido aquí está unido en el global: vM  (o "pendiente")
```

Después: encargo, estado, qué está probado y qué falta · qué leer, cómo montar y cómo probar, con órdenes exactas · decisiones tomadas y qué no se puede romper · trampas del juego y dónde mirar
según el fallo · **"Aprendido aquí"**: cada punto con la sección del global donde va, y su fila para las tablas de la 8 y del apéndice B. Marca lo que solo vale para máquinas parecidas.

**2. El global,** en su carpeta. Puede haber **otros juegos en marcha a la vez**, así que:

1. **Vuelve a mirar la carpeta justo antes de escribir.** Parte del número más alto que haya **ahora**, no del que leíste al empezar: puede traer ya lo de otro juego.
2. Añade lo tuyo **en su sección**. Si ya está, no lo repitas; si contradice algo, di en qué caso vale cada cosa. No quites lo de otros juegos.
3. Guarda como número más alto + 1, **sin sobrescribir nunca un fichero que ya exista**. Cambia título, cabecera, última línea, apéndice B e historial.
4. Mira otra vez la carpeta. Si otra sesión ha usado tu número o uno mayor, une lo tuyo sobre la suya y guarda con el siguiente.
5. Mueve las anteriores a `anteriores\`; arriba queda solo la última.
6. Escribe en el individual el número en que ha quedado unido.

**Si el usuario manda el mismo encargo a varios chats** ("actualiza el prompt y la web"), el primero lo habrá hecho ya. Antes de escribir, compara con lo que haya: fecha de la última versión, último commit de la
web y si aparece lo de tu juego. Añade solo lo que falte y dilo así. No subas de número por cambiar palabras.

Si no puedes escribir en esa carpeta, deja "pendiente" en el individual y dilo.

**Si el usuario pide poner el global al día, o mirar las notas de proyectos anteriores para mejorarlo:**

- Lee los individuales con "pendiente" y los juegos sin individual.
- Lee también **el `NOTAS_JUEGO.md` de cada juego,** aunque su individual diga que ya está unido. Las notas se escriben mientras se trabaja y guardan cosas que no siempre pasan al individual: trampas, medidas, ideas descartadas y por qué.
- Únelo todo en una sola versión.

**3. Di al usuario** el número nuevo y qué cambia.

### El proyecto común «Arcade ROM mods»

Un proyecto y un chat por juego, con el nombre del juego. **Lo que manda está en el disco, no en los chats:** un chat nuevo o movido tiene que poder seguir solo con las carpetas.

El texto de las instrucciones del proyecto está al principio de este prompt. Si cambia allí, avisa al usuario para que lo cambie también en el proyecto.

- **Antes de mover o cerrar un chat:** ¿están en su carpeta el código, el montador, las pruebas, `NOTAS_JUEGO.md` y los fallos que el usuario contó allí? Lo que solo esté en el chat, al individual.
- **Las carpetas `prompt` de algunos juegos guardan copias viejas del global** (v4 a v8): no las uses. Vale solo la de `prompt global`.
- **Fallos que cuente el usuario:** al individual del juego, en "Pendiente", con fecha y sus palabras, aunque no se arreglen ese día.

### La web, cuando la pida

Todo está en **`D:\CLAUDE\ROMS\prompt global\REPOSITORIO_GITHUB.md`**: qué hay en cada carpeta, pasos, reglas y pendientes. Léelo solo cuando toque la web, y no explores el repositorio.
Si cambias cómo está hecho, corrige ese fichero (y su copia en `prompt/` del repositorio), no este. **Nunca subas ROM ni nada sacado de ellas.**

**Cada página cuenta también el proceso, y eso no se quita al pasarla a la plantilla:** fallos encontrados con capturas de antes y después, gráficas de lo medido
(la de la cámara de Hammerin' Harry), anécdotas. Al usuario le interesan. Si no encajan en las secciones de la plantilla, van en una propia.

---

## Apéndice A. Particularidades por CPU

**68000** (Sega System 16, Data East, Capcom, Taito, TAD)
- **Error de dirección:** palabra o palabra larga en dirección impar cuelga la máquina. En Musashi, `M68K_EMULATE_ADDRESS_ERROR` viene
  desactivado: actívalo. Variables de palabra en direcciones pares.
- Ensamblador: **GNU as** (`binutils-m68k-linux-gnu`, `--register-prefix-optional`), lo usado en los cuatro últimos; también vasm o `asm68k.py` (Shinobi). Programa entrelazado par/impar.
- Desensamblar: `dasm.py` de Tiger Road (capstone, sigue tablas de punteros y de palabras relativas) u `objdump -b binary -m m68k:68000` con un guion de referencias.
- Casi todo va relativo a A5: `move.l d16(a5),(a0)+` desenrollado para el contexto. La copia de cada variable, con la **misma paridad** que la original.
- Ganchos: `jsr abs.l` ocupa 6 bytes. Con 4, `bsr.w` si cae a menos de 32 KB, o `jsr abs.w` a un trampolín `jmp abs.l` entre los vectores. `jsr abs.w` no pasa de `$7FFF`.
- `jsr tabla(pc,dn.w)`: el gancho tiene que sumar el desplazamiento a la tabla original. `move.l #dir,(sp)` + `rts` para volver a otro sitio.
- `$FFFFC61C` y `$00FFC61C` son la misma RAM, pero no comparan igual en 32 bits. `sbcd`/`abcd` usan el bit X: límpialo antes.
- `movem` para bloques; evita `divu`/`mulu` en caminos calientes.

**CPS-1 (Capcom)**
- Driver `src/mame/capcom/cps1.cpp`, vídeo en `cps1_v.cpp`. Gráficos en RAM `$900000`: textos `$900000`, SCROLL2 `$904000`, SCROLL3 `$908000`, paletas `$910000`, sprites `$920000/$928000`.
- 16 tareas cooperativas: partida, textos y azar son tareas distintas. En textos, +$80 es una columna y +4 una fila.
- El marcador puede dibujarse como texto o como sprites según la fase. Sobran decenas de KB de ROM.

**Neo Geo** (68000 a 12 MHz)
- El programa va en un fichero con los bytes de cada palabra cambiados. `neogeo.zip` tiene que ir en `roms`.
- **Créditos y START los lleva la BIOS:** llama al juego por `$128` cuando alguien puede entrar, y mira el estado de cada uno en `$10FDB6/$10FDB7` (0 o 2: puede entrar; 3: no). Entrar a mitad sale casi gratis.
- Textos en la capa fija: +$20 es una columna y +1 una fila. 256 paletas en `$400000`: mira cuáles están vacías en la tabla de la ROM.
- En MAME, la memoria de vídeo no se lee desde Lua sin estropearla: apunta con un `tap` lo que se escribe en `$3C0000–$3C0004`.
**6809** (Konami, Capcom de los 80, Williams)
- Presupuesto pequeño (unos 25.000 ciclos). ¿Konami-1? Opcodes cifrados.
- **Página directa:** anota el valor de DP. El acceso directo y el extendido a la misma dirección son la misma variable. Una variable de página
  directa **no** vale como puntero inmediato: `LDU #P2V` cargaba `$00DA` en vez de `$2ADA`.
- Interrupciones: `PSHS CC / ORCC #$50 / ... / PULS CC`; nunca `ANDCC` a ciegas. Una NMI no se enmascara: sincronízate con ella o usa su bit.
- Bloques: `ldd`/`std` con `,x++`, `pshu`/`pulu`. Puntos con `DAA`. Big-endian.
- `LDX #dir` → `LDX dir` (3 bytes los dos): hace variable una dirección fija sin gastar ROM.
- Ensamblador: `asm6809.py` (Kicker), lwasm o vasm.

**Z80** (Capcom, Konami...)
- **Opcodes cifrados:** solo los bytes leídos como instrucción (M1), también el segundo tras CB/ED/DD/FD. Operandos, datos y el último byte de
  `DD CB d op`, sin cifrar. El mapa `AS_OPCODES` suele cubrir solo la ROM: la RAM no ejecuta. No siempre están cifrados: 1942 y Trojan, de la misma casa, van en claro.
- IM 0: el driver da el `rst`. Mira si `exx` y `ex af,af'` están reservados a las interrupciones.
- `ld ix,nn`, `ld iy,nn` y `ld hl,nn` → `(nn)` ocupan lo mismo: hacen variable una dirección fija. `ld de,nn` y `ld bc,nn`, **no**: crecen un byte.
- **Copiar, en ciclos por byte:** `pop hl` + `ld (nn),hl`, 13; `ldi` desenrollado, 16; `ldir`, 21; poner a cero con `push`, 5,5. Intercambiar dos bloques: 40 desenrollado, 57 en bucle.
  Con la pila, solo con interrupciones cerradas o dentro de una NMI con su máscara apagada.
- `ld` no toca las banderas: permite preparar registros entre la comparación y el salto.
- Un contador de cola que da la vuelta con `and 1Fh` se puede mudar cambiando la máscara (`and 5Fh` para xx40–xx5F).
- `ld a,(hl)` + `inc l` (11 ciclos) en vez de `ld a,(ix+d)` (19). Con interrupciones cerradas, la pila sirve de lista rápida.
- **Código poco frecuente en la ventana del banco:** un banco vacío se ejecuta desde la propia ventana (Rygar, 2 KB). Hace falta una rutina de salto que apunte el banco en la variable que repone la
  interrupción, y no llamar desde ahí a nada que cambie de banco. Lo que se ejecuta siempre, a RAM.

**NEC V30 / x86 de 16 bits** (Irem M72–M90, algunos Seta y Data East)
- Herramientas ya hechas: `nasm` (`cpu 186`) y `capstone` en modo 16 bits, más las instrucciones `0F xx` propias de NEC (test1, set1, rol4...).
- El código usa `ss:` para la RAM y `ds`/`es` para tablas de ROM: en los ganchos, `ss:` siempre explícito.
- El código nuevo va en otro segmento: gancho `call far` (5 bytes) y, para llamar a rutinas cercanas del original, apilar vuelta lejana + dirección de un `retf`
  suyo y saltar (`CALL0` en `hh2p.asm`). Para llamadas cercanas de 3 bytes, un trampolín en un hueco del mismo segmento.
- Las rutinas que reescribas dejan sitio en su segmento: úsalo para los caminos cortos.
- `rep movsw` cuesta 8 ciclos por palabra: es la forma barata de cambiar de contexto.
- **Placa M72 (R-Type):** en la lista de sprites, los últimos van delante, y uno de ancho 2 ocupa dos huecos. El V30 copia el programa del Z80 a su RAM al arrancar: código nuevo en esa zona de la ROM viaja con él.
- `ret` a otra dirección tras un `call far`: `add sp,2`, `push dirección`, `retf`. Sirve para saltarse el trozo original que sigue al gancho.
- `nasm` con `[map symbols fichero]` da la dirección de cada etiqueta, y el montador no las repite a mano.

## Apéndice B. Proyectos y qué reutilizar

Cada proyecto tiene su carpeta en `D:\CLAUDE\ROMS\` (desde el 22-12-2026; antes estaban directamente en `D:\CLAUDE\`). Las rutas de abajo son relativas a `D:\CLAUDE\`. El código de MAME sigue en `D:\CLAUDE\MAME`.

| Juego (fecha) | Máquina | Estado | Aporta | Dónde |
|---|---|---|---|---|
| **Golden Axe, 3J** (7 dic) | System 16B, 68000 | completo, con paquete HBMAME | tres jugadores, selección de personaje, 38 parches automáticos | `ROMS/GOLDEN AXE/LEEME_3JUGADORES.md`, `emulador/`, `hbmame/` |
| **Shinobi** (12 dic) | System 16A, 68000, paleta en RAM | completo; corregido hasta el 15-12 tras jugarlo el usuario (cámara, cuerpo a cuerpo y premios de P2, inmunidad, saltar la primera presentación, PERFECT del bonus); probado por el usuario por encima; paquete HBMAME del 12-12, sin los arreglos | intercambio de contexto, bonus a dos, magia, música, recoloreado, errores de dirección en el emulador | `ROMS/Shinobi/prompt/PROMPT_SHINOBI_2J.md`, `NOTAS_JUEGO.md`, `trabajo/hack2j/` (`asm68k.py`), `emulador/` |
| **Ghosts'n Goblins** (20 dic) | 6809, ROM por bancos, 4 paletas de sprites ocupadas | jugable, con **dos versiones de color** (P2 morado o igual que P1, 26 dic); fases 3–7 poco probadas; probado por el usuario por encima | bancos, sumas, cámara por columnas, presentación, *continue*, marcador a dos en tareas del bucle principal, calderos ocultos para los dos | `ROMS/GNG/prompt/PROMPT_GNG_2J.md`, `2p/NOTAS_JUEGO.md`, `2p/fuente/`, `bugs/beta-testing.txt` |
| **Kicker** (20 dic) | 6809, Konami, PROM | jugable a dos (versión 3, 26 dic); probado por el usuario por encima; proyectiles, jefe y objetos solo con el principal | intercambio de contexto, temporizadores por jugador, color en la subrutina común de sprites, animaciones del juego para P2, dos indicadores en las filas fijas, sumas de arranque, puntos por tarea | `ROMS/KICKER/prompt/PROMPT_KICKER_2J.md`, `NOTAS_JUEGO.md`, `tools/` (núcleo 6809, ensamblador, montador, pruebas) |
| **RoboCop** (21 dic) | 68000 + HuC6280, paleta en RAM | completo; jugado por el usuario por encima («el más fino a la primera»), ED-209 recoloreado corregido el 21; jefes 2, 3, 4, 6 y 7 sin vencer en pruebas; repasado el 26 sin cambiar la ROM | tabla de rutinas, protección, paleta por fotograma, prueba de paletas ajenas, pruebas en Lua | `ROMS/ROBOCOP/prompt/`, `NOTAS_JUEGO.md`, `trabajo/` (montador, `pruebas/lib.lua`) |
| **Commando** (21 dic) | Z80 cifrado, PROM, ROM llena | completo y jugado por el usuario; repasado el 26 sin cambiar la ROM (núcleo Z80 corregido, código publicado que se monta solo); sin paquete HBMAME | sacar ROM, sprites prestados, cola de tareas, escenas en espejo, `.bat` | `ROMS/COMMANDO/prompt/`, `NOTAS_JUEGO.md`, `trabajo/` (emulador, ensamblador, montador, pruebas) |
| **Hammerin' Harry** (21 dic) | Irem M81, V30, paleta en RAM | completo, probado con robots en los 45 tramos y los 6 jefes; corregido tras jugarlo el usuario (cámara, fin de jefe, P2 salta escenas, pose en el mismo sitio); probado por el usuario por encima el 26; sin paquete HBMAME | contexto simétrico y ligero, cámara por quien empuja, escenas copiadas, prueba de P2 solo, perfil por ciclos | `ROMS/HHARRY/prompt/PROMPT_HHARRY_2J.md`, `NOTAS_JUEGO.md`, `fuente/` (ensamblador, montador, `pruebas/`) |

| **R-Type** (23 dic) | Irem M72, V30, paleta en RAM | completo con robots en las 8 fases y el final; probado por el usuario por encima; repasado el 26 con lo aprendido en los demás, sin cambios en la ROM | copia automática del código del jugador, rejilla de choques, objetivo bajo demanda, montador que genera su propio listado | `ROMS/R-TYPE/NOTAS_JUEGO.md`, `fuente/` |
| **Green Beret** (23 dic) | Konami GX577, Z80, PROM, ROM llena | completo con robots en las 8 fases; probado por el usuario por encima; escalera al reaparecer y salto de la valla corregidos el 26, sin rejugar; con vídeo en la web | contexto con punteros, bloque de objetivo para la IA, compactar rutinas, mapa de accesos, `escaleras.py` | `ROMS/GREEN BERET/prompt/`, `NOTAS_JUEGO.md`, `trabajo/` |
| **Cabal, 3J** (23 dic) | TAD/Seibu, 68000, paleta en RAM | completo con robots en las 20 fases y el final; `mamehacks.exe` compilado y abierto en Windows; probado por el usuario por encima | copia automática de P2, puerto nuevo, récord de P3, un MAME para todos | `ROMS/CABAL/NOTAS_JUEGO.md`, `fuente/` |
| **1942** (24 dic) | Z80 con bancos, PROM, planificador | completo con robots en las 32 fases; probado por el usuario por encima; repasado el 26-12 (puntos al otro jugador y pila justa) | contexto alterno, sprites en la interrupción, formación, PROM de color, sin escalón | `ROMS/1942/NOTAS_JUEGO.md`, `fuente/` |
| **Trojan** (24 dic) | Z80 con bancos, paleta en RAM | completo con robots en las 12 fases, jefes 1–4 vencidos; probado por el usuario por encima | código en RAM, pasadas por objetivo, objetivo = autor, pruebas unitarias | `ROMS/TROJAN/NOTAS_JUEGO.md`, `fuente/` |
| **Tiger Road** (24 dic) | 68000, paleta en RAM | completo con robots, jefes y final; probado por el usuario por encima; escaleras, agarre del gigante y fin de fase corregidos el 26, sin rejugar | pasadas por objetivo, reagrupar, barra por copia de fila, robots de escaleras, desensamblador 68000 | `ROMS/TIGER ROAD/NOTAS_JUEGO.md`, `fuente/` |
| **Rastan** (24 dic) | Taito, 68000, paleta en RAM | completo con robots, 6 jefes y final; probado por el usuario por encima | contexto generado desde una lista, cámara por umbrales, sprites sin uso real, segunda figura con fichas en el final, montaje de sprites más rápido | `ROMS/RASTAN/NOTAS_JUEGO.md`, `fuente/` |
| **Ghouls'n Ghosts** (24 dic) | CPS-1, 68000 | jugado por el usuario, bien lo probado (colores, iconos, magia y mapa corregidos después); jefes 4, 5 y Lucifer sin derrotar en pruebas | pasadas por objetivo, P2 en escenas desde el dibujante, plataformas y corrientes para dos, sumas compensadas | `ROMS/GHOULS N GHOSTS/NOTAS_JUEGO.md`, `fuente/` |
| **Rygar** (24 dic) | Tecmo, Z80 con ventana de banco, paleta en RAM | completo con robots en las 27 rondas, jefe y final; probado por el usuario por encima | punteros a ficha y cuerpo, gancho en la espera, cuerdas en pareja, código en la ventana, estados por ronda, cola de sonidos protegida (26 dic) | `ROMS/RYGAR/NOTAS_JUEGO.md`, `fuente/` |
| **Bionic Commando** (24 dic) | Capcom, 68000 + MCU, paleta en RAM | completo con robots en las 5 fases, salidas y final; probado por el usuario por encima; paracaídas congelado corregido el 26, sin rejugar | despertar un modo simultáneo oculto, presentar al más cercano, paracaídas como reunión, regresión idéntica también en texto | `ROMS/BIONIC COMMANDO/NOTAS_JUEGO.md`, `fuente/` |
| **Arkanoid** (25 dic) | Taito, Z80 + 68705, PROM, 16 sprites | completo con robots en las 33 rondas, Doh y final; probado por el usuario por encima | bucle entero dos veces, plantilla, dos diales por un microcontrolador, lista de sprites con prioridades, protecciones | `ROMS/ARKANOID 1 y 2/ARKANOID 1/NOTAS_JUEGO.md`, `fuente/` |
| **Black Tiger** (24 dic) | Capcom, Z80 con bancos + 8751, paleta en RAM | completo con robots en las 8 fases, 8 jefes y final; probado por el usuario por encima | cámara virtual por jugador, tienda por turnos, segundo juego de sprites y color con jefes | `ROMS/BLACK TIGER/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |
| **Solomon's Key** (24 dic) | Tecmo, Z80 a 4 MHz, NMI + cola de tareas | completo con robots en las 52 salas y final; probado por el usuario por encima; dos fallos raros corregidos el 26, sin rejugar | punteros por jugador que ocupan lo mismo, bit de dueño en la cola, rutinas del original más rápidas, carreras forzadas (`carrera.py`) | `ROMS/SOLOMON'S KEY/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |
| **Flying Shark** (25 dic) | Toaplan (Twin Cobra), 68000 + DSP, paleta en RAM, ROM llena | completo con robots en las 50 zonas; probado por el usuario por encima | punteros por jugador, autor por hueco, pareja en escenas, IRQ sin escalón | `ROMS/FLYING SHARKS/NOTAS_JUEGO.md`, `fuente/` |
| **Arkanoid II** (26 dic) | Taito, 2 Z80 con RAM compartida, PROM, 512 sprites | completo con robots en las 34 rondas, dos jefes y final; probado por el usuario por encima. **Reglas cooperativas propias** | bolas compartidas con dueño, contexto pequeño de la nave, sprites de P2 desde la interrupción, copia desplazada en animaciones | `ROMS/ARKANOID 1 y 2/ARKANOID 2/NOTAS_JUEGO.md`, `fuente/` |
| **Slap Fight** (25 dic) | Toaplan, Z80 + 68705, PROM, ROM llena | completo con robots en las 40 áreas y firmas; probado por el usuario por encima; puntos que iban al otro (misiles, enemigos grandes) corregidos el 26, sin rejugar | contexto alterno con cambio ligero, base de sprites variable, código guardado en la ROM de sonido, bytes vigilados, `repaso.py` (autor de cada baja) | `ROMS/SLAP FIGHT/NOTAS_JUEGO.md`, `fuente/` |
| **Super Pang, 3J** (26 dic) | Mitchell, Z80 cifrado con Kabuki, bancos, paleta en RAM | completo con robots en las 40 fases y Panic; `mamehacks.exe` ya compilado con él y juego abierto en el PC del usuario; *sin jugar* a fondo; publicado en la web | tercera ficha con `ix`, paletas por fotograma, marcadores a tres compuestos en RAM, parches con el original al lado, dos modos | `ROMS/SUPER PANG/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |
| **Pang, 3J** (26 dic) | Mitchell, Z80 cifrado con Kabuki, bancos, paleta en RAM | completo con robots en las 50 fases y el final; `mamehacks.exe` ya compilado con él en el PC del usuario y probado con Wine; *sin jugar*; publicado en la web | tercera ficha con `ix`, paleta libre fija, filtro de textos por número, `solo3.py` que compara también los sprites, `busca.py` | `ROMS/PANG/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |
| **Bomb Jack** (26 dic) | Tehkan, Z80 a 4 MHz, NMI + 5 tareas por fotograma, paleta en RAM | completo con robots en 59 rondas; *sin jugar* por el usuario; no está en la web | un cambio de contexto por vuelta, el mundo con tabla de posiciones, sprites de los dos montados en la NMI, `solo2.py` desde estados del original, `reaparece.py` | `ROMS/BOMBJACK/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |
| **Rolling Thunder** (26 dic) | Namco System 86, 2 × 6809 + HD63701, PROM, ROM de sobra | completo con robots, jefe y final; *sin jugar*; publicado en la web. Áreas 4, 7 y 8 sin llegar a la salida en pruebas | clones hechos por el montador, dos CPU sincronizadas, cámara por «tope de mapa», IRQ sin escalón, compra de crédito en el microcontrolador | `ROMS/ROLLING THUNDER/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |
| **Magician Lord** (26 dic) | Neo Geo, 68000, paleta en RAM | completo con robots en las 8 fases, jefes y final; *sin jugar*; publicado en la web | dueño por objeto, contexto de 14 bytes, quien toca pasa a principal, rótulos desplazables, vuelo fantasma por las puertas | `ROMS/MAGICIAN LORD/prompt/`, `NOTAS_JUEGO.md`, `fuente/` |

*Sin jugar* = pendiente de que lo pruebe el usuario. Ninguno de los de esta tanda tiene paquete HBMAME.
**Balance del usuario (26-12-2026):** los ha probado todos, sin jugarlos a fondo; «en general están bastante bien, a falta de pulir algunos fallitos». Los fallos concretos se miran en el chat de cada juego.
**Por hacer:** pulir lo que encuentre el usuario. En Kicker, proyectiles, jefe y objetos para P2.
**Sin prompt individual** (uno): Golden Axe. Sus datos están en las notas o el LEEME: créalo la próxima vez que se toque.

**Para empezar rápido** (copia y cambia direcciones y rutas):

| Máquina | Parte de |
|---|---|
| Z80 sin cifrar | `ROMS/GREEN BERET/trabajo`; matamarcianos vertical, `ROMS/SLAP FIGHT/fuente` (dos Z80 y 68705 simulado); de una pantalla, con dial o con 68705 (núcleo propio en `emu.c`), `ROMS/ARKANOID 1 y 2/ARKANOID 1/fuente`; con dos Z80 y RAM compartida, `ROMS/ARKANOID 1 y 2/ARKANOID 2/fuente`; con bancos, `ROMS/1942/fuente`; con código en RAM, `ROMS/TROJAN/fuente` (`solo2.py`, `unit.py`, `stress.py`); con punteros a la ficha del jugador, `ROMS/RYGAR/fuente` (`tour.py`, `lib2.py`) |
| Z80 cifrado | `ROMS/COMMANDO/trabajo`; con Kabuki, bancos y tareas (Mitchell, Capcom), `ROMS/PANG/fuente` (descifra al instante) o `ROMS/SUPER PANG/fuente` |
| 68000 de Toaplan (Twin Cobra y parecidos) | `ROMS/FLYING SHARKS/fuente` |
| Z80 de Capcom con bancos y tareas | `ROMS/BLACK TIGER/fuente` |
| Z80 con NMI y cola de tareas | `ROMS/SOLOMON'S KEY/fuente`; con tareas fijas por fotograma, `ROMS/BOMBJACK/fuente` |
| 68000 de Neo Geo, o motor de objetos relativo a A5/A6 | `ROMS/MAGICIAN LORD/fuente` |
| 68000 con dos fichas de jugador | `ROMS/BIONIC COMMANDO/fuente` (`xr.py`, `solo.py`) |
| 68000 | `ROMS/TIGER ROAD/fuente` (`dasm.py`, `ruta.py`) o `ROMS/RASTAN/fuente`; CPS-1, `ROMS/GHOULS N GHOSTS/fuente`; Sega, `ROMS/Shinobi/emulador` y `trabajo/hack2j` |
| V30 | `ROMS/HHARRY/fuente` (contexto) o `ROMS/R-TYPE/fuente` (copia del código) |
| 6809 | dos 6809 y Namco System 86 (clones, desensamblador con tablas), `ROMS/ROLLING THUNDER/fuente`; `ROMS/KICKER/tools`; con ROM por bancos y tareas, `ROMS/GNG/2p/fuente` (ensamblador que rechaza etiquetas repetidas, montador que comprueba huecos y copia tablas de la ROM, emulador `gngmachine.py`) |
| Tres jugadores | 68000: `ROMS/CABAL/fuente` y `MAME/parches/cabal3p.py`; Z80: `ROMS/SUPER PANG/fuente` y `ROMS/PANG/fuente`, con `MAME/parches/spang3p.py` y `pang3p.py` |
| Banco Lua general | `ROMS/HHARRY/fuente/pruebas` |
| `.bat` | el de Ghouls'n Ghosts (con ruta por defecto; probado con Wine, también con `&`) |

## Historial de versiones

| Versión | Fecha | Qué es | Dónde quedó |
|---|---|---|---|
| v1 | 12-12-2026 | Original: Golden Axe y Shinobi | `ROMS/Shinobi/prompt/PROMPT_HACK_MULTIJUGADOR.md` (copias en CABAL, GNG y KICKER) |
| v2 | 20-12-2026, 19:14 | Rama de Ghosts'n Goblins | `ROMS/GNG/2p/PROMPT_HACK_MULTIJUGADOR_v2.md` |
| v3 | 20-12-2026, 21:22 | Kicker, para 2 jugadores (sale de la v1, sin la v2) | `ROMS/KICKER/prompt/PROMPT_HACK_2JUGADORES.md` |
| v4 | 21-12-2026, 10:45 | RoboCop | `ROMS/ROBOCOP/prompt/PROMPT_HACK_2JUGADORES.md` |
| v5 | 21-12-2026, 12:35 | Commando | `ROMS/COMMANDO/prompt/anteriores/PROMPT_HACK_2JUGADORES_v5.md` |
| v6 | 21-12-2026 | Todas unificadas y reescritas; numeración | `ROMS/HHARRY/prompt/anteriores/PROMPT_HACK_2JUGADORES_v6.md` |
| v7 | 21-12-2026 | Hammerin' Harry: orden de trabajo, contexto simétrico y ligero, prueba de P2 solo, perfil por ciclos, V30 | `ROMS/HHARRY/prompt/anteriores/PROMPT_HACK_2JUGADORES_v7.md` |
| v8 | 21-12-2026 | Hammerin' Harry tras jugarlo: cámara por quien empuja, fin de fase a dos, robots en desacuerdo, jefes matados de verdad | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v8.md` |
| v9 | 24-12-2026 | **Retirada.** Hubo varias a la vez (1942, Trojan, Cabal), cada una solo con lo suyo | nada que buscar: todo está en la v10 |
| v10 | 24-12-2026 | Une R-Type, Green Beret, Cabal, 1942, Trojan, Tiger Road, Rastan y Ghouls'n Ghosts. Reparto del fotograma, copia de código, código en RAM, prompts individuales | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v10.md` |
| v11 | 24-12-2026 | Rygar: punteros a ficha, gancho en la espera, cámara de velocidad fija, código en la ventana del banco, prueba de música | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v11.md` |
| v12 | 24-12-2026 | Ruta de MAME por defecto en los `.bat`; Ghouls'n Ghosts tras jugarlo: trozos de armadura, P2 en escenas y mapa, iconos del marcador | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v12.md` |
| v13 | 24-12-2026 | Bionic Commando: buscar y despertar un modo simultáneo oculto, censo de lecturas de P1, arranque por posición en las pruebas | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v13.md` |
| v14 | 24-12-2026 | Ghouls'n Ghosts, segunda ronda del usuario: paletas que solo usa una magia, avisos de una sola vez por jugador, saltar escenas con pulsación nueva | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v14.md` |
| v15 | 25-12-2026 | Arkanoid: bucle entero dos veces por vuelta, plantilla, dos diales, protecciones de ROM, lista de 16 sprites, fallo de `BIT n,(HL)` en el núcleo Z80 | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v15.md` |
| v16 | 25-12-2026 | Slap Fight: contexto alterno con cambio ligero, base de sprites variable, ROM de sonido como almacén, protección de Toaplan, regresión con mandos de otra CPU | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v16.md` |
| v17 | 26-12-2026 | Arkanoid II: proyectiles compartidos con dueño, copia desplazada en animaciones, condiciones pensadas para uno, pila por tarea, regresión con dos CPU | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v17.md` |
| v18 | 26-12-2026 | Unidos Flying Shark, Black Tiger y Solomon's Key, que faltaban; todos los juegos probados por el usuario; proyecto común con un chat por juego; cómo actualizar la web | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v18.md` |
| v19 | 26-12-2026 | Proyecto «Arcade ROM mods»: instrucciones, mover chats y encargos repetidos en varios chats. Repaso de Rastan: figuras de fondo, topes, desfase en las pruebas. Corregidas una regla partida y otra contradictoria | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v19.md` |
| v20 | 26-12-2026 | Las instrucciones del proyecto común pasan al principio. Reaparecer sobre suelo que mata (Rastan) | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v20.md` |
| v21 | 26-12-2026 | Repaso de Trojan tras jugarlo: rótulo del último en caer; mirar la carpeta `snap` | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v21.md` |
| v22 | 26-12-2026 | Repaso de Black Tiger: fallos dormidos del original, comparar el dibujo de los jefes, sumas de protección de Capcom; ya tiene prompt individual | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v22.md` |
| v23 | 26-12-2026 | Repaso de Tiger Road tras probarlo: listas que gasta el jugador, agarres con cerrojo y vigilante, victoria intocable, medir la duración de cada estado | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v23.md` |
| v24 | 26-12-2026 | Repaso de Rygar tras probarlo: carreras entre el programa y la interrupción en las colas, cómo forzarlas en las pruebas, núcleo Z80 corregido también allí | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v24.md` |
| v25 | 26-12-2026 | Repaso de Bionic Commando tras probarlo: rutinas del original que dibujan en su última pasada, probar sin tocar el mando, sprites sin dueño | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v25.md` |
| v26 | 26-12-2026 | Repaso de Solomon's Key tras probarlo: dueño equivocado en la cola de tareas, comprobaciones contra lo del otro, escrituras en ROM como pista; ya tiene prompt individual | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v26.md` |
| v27 | 26-12-2026 | Repaso de R-Type tras probarlo: cuándo se dan por caídos los dos, cómo es una cola que aguanta, trucos y prueba de RAM, copia en otro segmento, montar solo con lo publicado | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v27.md` |
| v28 | 26-12-2026 | Los dos Arkanoid tras probarlos: añadir un jugador o cambiar las reglas, contar la jugabilidad en cada página, un juego por página, textos de la ROM que copia el montador | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v28.md` |
| v29 | 26-12-2026 | Lo de la web pasa a un fichero aparte, `REPOSITORIO_GITHUB.md`, para no explorar el repositorio cada vez | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v29.md` |
| v30 | 26-12-2026 | Repaso de Cabal tras probarlo: el MAME de tres jugadores ya compila en Windows, qué MAME debe elegir el lanzador, comprobar un `.exe` sin ejecutarlo, ver qué ha probado el usuario | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v30.md` |
| v31 | 26-12-2026 | Repaso de Commando: ya tiene prompt individual, núcleo Z80 corregido, avisos del estrés y escrituras en ROM del original que no son fallos; su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v31.md` |
| v32 | 26-12-2026 | Repaso de Green Beret tras probarlo: reaparecer sin agarrarse a escaleras, copia congelada en el borde, matar en cientos de sitios y probar el mando, acarreo en los ganchos, reproducir las capturas del usuario | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v32.md` |
| v33 | 26-12-2026 | Repaso de 1942 tras probarlo: el autor de los puntos sale de la bala, pilas medidas a dos, comprobar el dueño en cada baja; núcleo Z80 corregido y su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v33.md` |
| v34 | 26-12-2026 | Repaso de RoboCop tras probarlo: ya tiene prompt individual; prueba de paletas ajenas contra el original; la ruta por defecto va solo en el lanzador local, no en el de la web; su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v34.md` |
| v35 | 26-12-2026 | Hammerin' Harry: ya tiene prompt individual; grabar en vídeo una partida automática encuentra fallos; las páginas de la web conservan el proceso (capturas de antes y después, gráficas) | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v35.md` |
| v36 | 26-12-2026 | Repaso de Flying Shark tras probarlo: globales de Lua y `dofile`, mapa de ROM con un `tap`, tablas dentro de la prueba de RAM, sumas durante la partida; su carpeta ya está como las demás | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v36.md` |
| v37 | 26-12-2026 | Repaso de Slap Fight tras probarlo: el autor se mira al sumar los puntos, armas que marcan el golpe por su cuenta, prueba de que dispare solo uno; su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v37.md` |
| v38 | 26-12-2026 | Trojan: pantalla de continuar clara a dos; su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v38.md` |
| v39 | 26-12-2026 | Kicker, versión 3 tras probarlo el usuario: temporizadores del jugador que solo cuenta el principal, color de P2 en un solo gancho (también al parpadear), animaciones del juego para P2, segundo indicador en filas fijas, marcador al entrar a mitad, pruebas con daño anulado; ya tiene prompt individual y su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v39.md` |
| v40 | 26-12-2026 | Shinobi tras probarlo el usuario: ya tiene prompt individual y notas; cámara quieta si no caben los dos; primera presentación tras START2; cuerpo a cuerpo según «enemigo al alcance»; censo de huecos en escenas raras al ampliar los disparos; su código publicado se monta solo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v40.md` |
| v41 | 26-12-2026 | Super Pang a 3 jugadores, en Tour y Panic: comprobar la placa antes de creer el encargo, tercera ficha de jugador, paletas elegidas en cada fotograma, marcadores a tres, Z80 con Kabuki, `ym2413.zip` | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v41.md` |
| v42 | 26-12-2026 | Ghosts'n Goblins: ya tiene prompt individual y su código está en su carpeta; para poner el global al día se leen también los `NOTAS_JUEGO.md`; dos versiones cuando ninguna paleta sirve; registros del despachador de tareas; código del modo alterno como sitio libre; tablas del juego copiadas por el montador | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v42.md` |
| v43 | 26-12-2026 | Super Pang publicado en la web: parches con huella en vez del código original, comparar dos versiones en el mismo instante, probar el `mamehacks.exe` del usuario con el paquete de la web, buscar las ROM de los chips en su MAME | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v43.md` |
| v44 | 26-12-2026 | Pang a 3 jugadores: sitio libre en ROM cifrada, hueco de sobra tras una tabla, estados que se incrementan a ciegas, paleta libre fija, filtro de textos por número, aprovechar el juego hermano | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v44.md` |
| v45 | 26-12-2026 | Bomb Jack: un solo cambio de contexto por vuelta, tareas que acaban en `ret`, ronda ganada y última vida en el mismo fotograma, P2 solo desde estados del original, originales que ya van lentos | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v45.md` |
| v46 | 26-12-2026 | Rolling Thunder: dos CPU con semáforos, clones hechos por el montador, cámara por «tope de mapa», interrupción reconocida al entrar, fichas creadas por pasos, reinicios que no avisan | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v46.md` |
| v47 | 26-12-2026 | Magician Lord (primera Neo Geo): dueño por objeto, quien toca pasa a principal, lecturas del jugador buscadas por bytes, cámara proporcional, no reunir con quien cae, vuelo fantasma en las pruebas | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v47.md` |
| v48 | 26-12-2026 | Pang publicado en la web con el MAME de cuatro juegos a tres; capturas de «antes» montando una copia sin el arreglo | `ROMS/prompt global/anteriores/PROMPT_HACK_2JUGADORES_v48.md` |
| **v49** | 26-12-2026 | Rolling Thunder publicado en la web; ganchos con huella desde el principio | `ROMS/prompt global/PROMPT_HACK_2JUGADORES_v49.md` |

**Fin del prompt — versión 49 (26-12-2026)**
