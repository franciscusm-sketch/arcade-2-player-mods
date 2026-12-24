# Prompt maestro: convertir un juego arcade en 2 jugadores simultáneos (MAME / HBMAME) — v8

> **Versión 8, 21-12-2026.** La buena es siempre la de número más alto (historial al final). Reúne lo aprendido en Golden Axe, Shinobi, Ghosts'n Goblins, Kicker,
> RoboCop, Commando y Hammerin' Harry. Sustituye a todas las anteriores (`PROMPT_HACK_MULTIJUGADOR.md`, su `v2` de GnG y
> los `PROMPT_HACK_2JUGADORES.md` de cada carpeta).
>
> **Cómo usarlo:** pégalo al empezar un proyecto, junto con la carpeta del código de MAME, la carpeta de
> trabajo con la ROM y, si se parece la máquina, un proyecto anterior (apéndice B: cuál y qué herramientas
> reutilizar). Casi cada línea fue un fallo real, muchas veces encontrado por el usuario jugando.
>
> **El caso típico** es un juego con 2 jugadores **alternos** que pasa a **simultáneos**. Para 3 o más, sección 5c.
> Lo que depende del procesador está en el apéndice A.
>
> Los datos concretos de cada juego están en su `NOTAS_JUEGO.md` o LEEME, no aquí.

**Índice:** 0 ficha · 1 entrega y eficiencia · 2 reglas por defecto · 3 herramientas · 4 investigación · 5 diseño ·
6 lista de comprobación · 7 pruebas · 8 rendimiento · 9 `.bat` y paquete · 10 errores · 11 mantener este prompt ·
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
- **Mapa de memoria:** ROM (y huecos que el mapa admite pero el set no llena), **bancos de ROM** y registro que los
  elige, RAM de trabajo, sprites, vídeo, color, E/S, perro guardián. ¿Se puede ejecutar código en RAM?
- **Interrupciones:** VBLANK, otras periódicas (NMI, temporizadores) y qué bit las habilita.
- **Otras CPU:** sonido (latch o chips directos) y protección. Averigua si la de protección calcula algo del
  jugador (en RoboCop, las balas enemigas).
- **Entradas:** P1, P2, COIN/START, DIP. ¿Hay ya mando de P2 (el de cocktail)? ¿Se voltea la pantalla en su turno?
  ¿DIP de "mandos de pie: uno/dos"?
- **Color:** paleta en RAM (se recolorea al vuelo) o en PROM (solo se elige entre las paletas que existen).
- **Sprites:** cuántos, tamaño, límite por línea, orden de dibujo. ¿La tabla de objetos es la de sprites?
- **Comprobación de ROM/RAM al arrancar:** dónde está la tabla de sumas y qué pasa si falla.
- **Modo de 2 jugadores original:** ninguno, alterno o simultáneo. **¿Vidas o energía con *continue*?**
- **ROM y RAM libres** candidatas (se confirman en la sección 4).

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

### 1c. Eficiencia

- **La salida de cada orden, siempre acotada** (`| head`, `| cut -c1-150`, `grep`): un guion que falla en cada fotograma puede imprimir miles de líneas.
- Pide al desensamblador rangos con la dirección y el texto, sin los bytes: ocupa la mitad.
- Ficheros largos (fuente, montador): escríbelos **directamente a disco por trozos**. Meterlos dentro de otro guion hizo perder dos veces 900 líneas.
- Las pruebas largas, en segundo plano, mientras se escriben las notas o el paquete.

- **`NOTAS_JUEGO.md` desde el primer día:** ficha, RAM, rutinas, tablas, estados y modos, textos y tareas, ganchos,
  huecos libres (por banco), rutas de fases, límites conocidos y pendientes. Una sesión nueva lo lee y sigue.
- Reutiliza las herramientas del proyecto anterior más parecido (apéndice B).
- Pruebas proporcionadas: lo tocado y la regresión a un jugador; la batería completa, antes de entregar. Una línea
  por comprobación (OK/FALLO).
- **No preguntes lo que puedas decidir:** valor razonable, una línea para decirlo y sigue. Pregunta solo si cambia
  el diseño: ampliar la ROM, reglas raras de bonus, perder una función del juego que el usuario use.
- Una sola tanda de copia por entrega.
- **Comentarios del usuario:** suelen llegar en un mensaje, en un fichero (`bugs/beta-testing.txt`) o como capturas.
  - Si es un fichero, contesta dentro, debajo de cada punto: `>> HECHO / CORREGIDO / NO SE PUEDE / NO REPRODUCIDO`,
    con el porqué y la alternativa.
  - Las capturas sin texto también son peticiones: di cómo las has entendido.
  - Lo que diga a mitad de trabajo entra en la misma entrega.
- **Cómo debe informar** (díselo al empezar): fase, qué jugador, qué pasaba justo antes y captura con F12 (el `.bat`
  las guarda en la carpeta del proyecto). Mejor varios fallos juntos.

### 1d. Fichero de trucos (`cheat/<set>.xml`), desde la primera entrega

- Vidas y energía infinitas, invencible (P1 y P2 por separado), munición, tiempo, créditos; **elegir fase al empezar,
  saltar a la siguiente**, ir al jefe o al bonus.
- Cada salto **imita lo que hace el juego** (las variables que deja la salida, o el índice de fase escrito después de
  que el juego lo ponga a 0). Compruébalo en todas las fases antes de darlo.
- Ojo con las variables que cambian de sitio en el turno de P2 o tras un relevo: usa condiciones por número de jugador.

## 2. Reglas de juego por defecto (no hace falta preguntarlas)

**Entrar y seguir**
- START1 = uno. START2 en el título = los dos (2 créditos). En partida, el que falta entra con su START y un crédito.
- El que entra empieza con **sus puntos a 0**, y se pintan su rótulo y su marcador.
- Quien agota las vidas ve GAME OVER en su lado y puede volver con su START y un crédito. En *continue* sigue
  **el que pulsa su START**, con su mando, su color y su lado; el otro entra después.
- Si no hay vidas sino energía y *continue*, el caído vuelve igual.

**Morir**
- Reaparece junto al compañero **sin reiniciar la fase ni la música**, con **unos 3 segundos de inmunidad** (parpadeo).
- Si caen los dos: cada uno pierde su vida y se repite el tramo como en el original.

**Independiente para cada uno:** vidas o energía, munición, arma, proyectiles en vuelo, puntos, vida extra, récord.
Los dos cogen objetos, activan mecanismos y plataformas, provocan el fin de fase y saltan textos y mapas.
Fuego amigo solo si el original lo tiene.

**Pantalla:** la cámara sigue al que empuja hacia fuera (5a); nadie queda fuera. **Rezagado:** si uno frena el avance 0,6 s o queda fuera
0,75–1,5 s (muros, ascensores, plataformas), se reúne con el otro con inmunidad y sin perder vida. Sin esto, dos
jugadores pueden bloquear la partida para siempre.

**Letreros:** a dos, `READY` y `GAME OVER` a secas y centrados. `PLAYER n` solo al escribir el nombre del récord.

**Escenas sin control:** P2 sale también en la presentación, las entradas (helicóptero...), los intermedios y el final.
**Saltar escenas:** todo lo que P1 puede saltar o acelerar con un botón (intro, intermedios, mapas, cuentas atrás, final), P2 también, con su botón.

**Personalización:** si el usuario pide un subtítulo de "edición", va bajo el logotipo, sin quitar los créditos originales.

## 3. Herramientas

No depures solo jugando, y no empieces de cero. Por este orden:

1. **El driver de MAME del usuario** (`src/mame/<fabricante>/<juego>.cpp` y su vídeo): mapa, E/S, DIP, interrupciones,
   formato de gráficos. Léelo de su carpeta, no de memoria ni de una web resumida.
2. **Un MAME real en el entorno.** `apt-get install mame` lo trae en un minuto: verifica el romset, carga los trucos y
   juega la ROM con guiones Lua. Si el driver difiere mucho del del usuario, clona su versión y compila solo ese driver
   (`make SUBTARGET=x SOURCES=src/mame/.../x.cpp TOOLS=0 USE_QTDEBUG=0`, unos 25 min con 2 núcleos).
   - `-video none -sound none -nothrottle` y un guion Lua como corrutina que cede en cada fotograma: 700–2.000 fps.
     `set_value` pulsa, `install_read_tap`/`install_write_tap` vigilan, `video:snapshot()` captura.
   - Trampa de excepciones: vigila la lectura de los vectores de error e imprime la pila.
   - `-debug -debugger none` y `dasm` desensamblan cualquier CPU, también las secundarias.
   - **Ciclos exactos por rutina:** `trace fichero,maincpu,noloop,{tracelog "~%d\n",totalcycles}` durante 60 fotogramas y un guion que reste y sume por
     etiqueta. Ojo: cuenta las vueltas de lógica por un punto que se ejecute **una vez por vuelta**, no por interrupción.
   - **Carga:** un `write_tap` en la variable "lógica en marcha" con `machine.time` da el tiempo de cada vuelta y los fotogramas perdidos.
   - En los `tap`, guarda la referencia en una variable global o el recolector los borra. El `print` del depurador no admite `=` fuera de paréntesis.
   - **Con MAME y Lua a 1.500–2.000 fps no hizo falta emulador propio.** Escríbelo solo si esto se queda corto.
3. **Mini emulador propio**, para lo que MAME no da cómodo (millones de fotogramas, etiquetar accesos, perfilar por
   ciclos): un núcleo ya probado en C (Musashi, `superzazu/z80`, los de MAME) y el mapa, las interrupciones y el vídeo
   copiados del driver, con envoltorio en Python. En máquinas sencillas son unas 100 líneas y da 10.000 fps.
   En Python puro también se puede en 8 bits, pero se queda corto para el estrés.
4. **Valídalo contra MAME:** mismas entradas, misma RAM y mismas capturas. Un fallo en una bandera (el acarreo de `DAA` en los puntos)
   parece un fallo del hack.

**Qué debe tener el emulador**
- `run` con puntos de parada, entradas por jugador, lectura y escritura, estados, captura por capas, traza de los
  últimos PC, vigilancia de accesos (PC, dirección, valor, **banco** y etiqueta del objeto en curso), cobertura, perfil por
  rutina, registro de órdenes de sonido.
- **Modo de CPU acelerada** (más ciclos por línea) para la regresión: quita el ruido de tiempos.
- **Avisos de lo que en la máquina real cuelga:** error de dirección, perro guardián, escritura en ROM, salto a zona vacía.
- **Estados guardados: restaura RAM y E/S, nunca la ROM.** Si no, se ejecuta código viejo y las pruebas mienten.
- **Punto seguro:** lee y escribe variables solo al empezar la vuelta del juego (o tras terminar la IRQ en curso), nunca a
  mitad del intercambio de contexto. Ojo: el bonus puede tener otro bucle.

**Desensamblador, ensamblador y montador**
- Listado `.lst` completo separando código y datos, siguiendo saltos, tablas y cobertura.
- **Referencias cruzadas en el listado** (quién llama a cada rutina) y siembra automática: rutinas puestas en objetos (`mov [obj],imm`), tablas y huecos que
  parecen código. Con eso salió casi todo el programa en la primera pasada.
- Los parches, declarados en el propio fuente (dirección, bytes originales, destino), y el montador que los compruebe y aplique.
- Ensamblador existente si se puede; si no, genera la tabla de instrucciones a partir del desensamblador. Valídalo
  reensamblando el programa original: idéntico byte a byte.
- El montador (`build.py`) comprueba los **bytes originales de cada gancho**, que el código nuevo cae solo en zonas
  libres declaradas (por banco), que nada se solapa ni pisa la tabla de sumas, y que los saltos cortos llegan; reparte las
  rutinas entre huecos, recalcula las sumas de arranque, lista los ganchos y dice cuánto queda libre.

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
- **ROM libre: no te fíes del relleno.** Hay datos dentro de zonas `FF` y zonas de ceros que sí están libres. Decide con
  vigilancia de lecturas en todas las fases y la demo, descartando la rutina de suma de control.
- **ROM llena: de dónde sacar sitio** (Commando tenía 0 bytes y salieron 2.800):
  - modo de prueba o servicio (avisa: se pierde);
  - comprobación de RAM/ROM del arranque, dejando una inicialización mínima (unos 450 bytes en Kicker);
  - código que ningún salto alcanza;
  - entradas de tabla que los mapas nunca usan (tiles, códigos de colisión);
  - rutinas repetidas en el original, y las que sustituyas por otras más rápidas.
- **Bancos de ROM:** una rutina de la ROM fija puede llamarse con distintos bancos activos. Mide el banco en cada gancho en
  todas las situaciones. Si son varios, pon una entrada **en la misma dirección en cada banco**.
- **El arranque y el autotest corren antes que nada:** un gancho en una rutina común se ejecuta también ahí, con la RAM
  sin inicializar.
- **Recorre las fases por su camino real.** Pueden no ir seguidas (Shinobi). Un salto falso invalida las pruebas que
  dependan de él: compruébalo con la ROM original.

## 5. Diseño de P2

### 5a. Técnicas

| Técnica | Cuándo | Ejemplos |
|---|---|---|
| **Rutina llamada dos veces** con otro objeto | las rutinas del jugador son relativas a un registro (IX/IY, X, A0) | Commando, GnG |
| **Intercambio de contexto** | usan direcciones fijas; hay modo alterno | Shinobi, RoboCop, Kicker |
| **Hueco de objeto nuevo** | el juego ya es simultáneo o sobra ROM | Golden Axe |

Se combinan: rutina llamada dos veces y un intercambio pequeño para lo que use direcciones fijas (en Commando, 10 bytes).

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
  - Vertical: juntos, el de abajo. Separados pero caben, quieta salvo lo que sobresalga. No caben, manda el último que tiró hacia fuera (con memoria), y el que se cae.
  - Tras mover, el foco se queda en el **umbral real del guion**, no en lo pedido: si la cámara está bloqueada y se sigue acumulando, luego da un tirón enorme.
  - Si alguien pide subir o bajar y el guion no atiende la vertical, llévale la horizontal a él: muchos guiones cambian de eje al llegar a una x.
  - Mira a qué altura de pantalla deja trepar el original: el margen de arriba tiene que quedar por debajo, o el que sube se clava en la escalera.
- **Fin de fase a dos:** cada uno hace su animación con su suelo real (nada de desplazar su x "solo para el código"), se esperan para posar a la vez, con tiempo máximo.
  Durante la celebración no actúan ni la reunión del rezagado ni las reapariciones.
- **Listas de "montado en" y de cajas sólidas** guardan la dirección del jugador: sácalas y vuelve a meterlas por jugador, o los dos comparten plataforma.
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

### 5b. Sprites y color de P2

- **Si el juego tiene lista de dibujo enlazada:** un nodo propio para el cuerpo de P2, y se le copian posición y fotograma justo antes de dibujar.
- **Escenas sin control:** tras montar la lista de sprites, copia los que usan la paleta del protagonista, desplazados y con la paleta de P2. Una sola rutina cubre
  presentación, intermedios, récord y final; si solo queda P2, se recolorean en vez de copiarse.
- **Sprites:** huecos que nadie use; si no los hay, dibuja a P2 en un búfer, cópialo al final del fotograma a los huecos vacíos y
  devuélvelos ocultos al empezar el siguiente. Primero el cuerpo, después las balas.
- **Paleta en RAM:** no reserves una fija por no haberla visto ocupada (en RoboCop era la del jefe). Al copiar los sprites, dale a P2
  una que nadie use ese fotograma, guarda la original y devuélvela al soltarla. Hazlo **en el VBLANK**, justo antes de copiar los
  sprites: el juego recarga paletas en fundidos y pausas sin ejecutar los objetos. Vigila la caché de paletas en todos sus caminos.
- **Color en PROM:** solo puedes elegir otra paleta. No hay transparencias ni mezclas: no las prometas. Saca una imagen con el
  personaje en todas, elige la que más se distinga de P1 y de los enemigos, y enséñala. Comprueba que vale en todos los bancos de
  paleta y en la presentación.
- Recolorea solo el personaje y sus copias, no efectos ni símbolos. Iconos y retratos del marcador, a juego.

### 5c. Tres jugadores (Golden Axe)

- **Entradas:** busca un puerto sin usar y copia el cableado de otro juego de la misma placa con 3 jugadores (`bullet` en System 16B).
  START3 y COIN3 en bits libres; ojo si el original usaba ese bit para otra cosa (reiniciar). Aquí sí hace falta tocar el driver.
- **Huecos:** los objetos de P3 y los suyos asociados (montura, fuego), con el mismo esquema que P1/P2, en huecos que el juego deje
  de repartir mientras P3 esté (14 enemigos en vez de 16).
- **Selección de personaje:** nadie repite; al acabarse el tiempo, uno distinto a cada uno; si solo queda uno, se asigna.
- **Marcador** en tres zonas iguales. Cámara a la media de los que juegan. Fuego amigo y estadísticas finales, también para P3.
- Avisa de lo que no quepa: columnas de resultados, récord de P3.

## 6. Lista de comprobación

Repásala entera antes de cada entrega. Salta lo que el juego no tenga.

**Entrada y partida**
- [ ] Mando, COIN y START de cada uno; créditos; juego libre; DIP de vidas, cabina y mandos (sin voltear, sin "mando único").
- [ ] Empezar a dos, entrar a mitad, volver tras agotar vidas, *continue* con cada START.
- [ ] Al entrar: puntos a 0, rótulo y marcador pintados.
- [ ] P2 se crea con la plantilla del juego, no copiando a P1 (podría estar saltando o agarrado).
- [ ] P2 no actúa en la demo. Al acabar, se borra su estado: la siguiente partida de uno empieza limpia, también el marcador.
- [ ] **Relevo en todos los caminos de muerte:** normal, por tiempo, por caída, y cuando el último vivo cae mientras el otro espera.
- [ ] La identidad sigue al jugador, no al hueco: mando, color y lado, tras relevo y tras *continue*.
- [ ] GAME OVER solo cuando no queda nadie. Los dos firman su récord, cada uno con su mando.

**Morir y reaparecer**
- [ ] Junto al compañero, sin reiniciar fase, con inmunidad que acaba bien (sprites visibles).
- [ ] Altura y estado del suelo sacados de los datos de la fase, no del compañero (puede estar saltando o cayendo). Evita fosos,
      muros y bordes; si no cuadra, donde está el compañero.
- [ ] El que espera no bloquea nada que solo pueda hacer el principal (en GnG, coger la llave: reaparece en ese momento).
- [ ] Al empezar fase, P2 en sitio seguro.
- [ ] Tiempo agotado y pausas por golpe: decide qué pasa con el otro y dilo.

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
- [ ] Puntos al que lo hace: bala, granada, magia, rehén, jefe, y **cada tipo de objeto recogible** (en GnG los tesoros iban a P1).
- [ ] Vida extra de cada uno, también la que sale como objeto. Objetos y premios para quien los coge.
- [ ] Premio de tiempo de fin de fase para los dos. Pantalla de tiempo agotado: mira las vidas de los dos, no las de P1.
- [ ] Objetos "gestor" que hacen de muchos (bloques rompibles): sus marcas propias no caben en un byte por objeto.
- [ ] Plataformas y vehículos llevan a los dos.
- [ ] Número de enemigos a la vez: se deja como el original salvo que el usuario pida ajustarlo.

**Fases y pantallas**
- [ ] Cualquiera provoca la salida; los dos hacen la animación y la fase espera a ambos, con tiempo máximo.
- [ ] Mapas, textos e intermedios: los salta cualquiera (pulsación nueva). Si el original no deja, dilo.
- [ ] Bonus para los dos, con recursos propios, contador de cada uno y premio claro (al que más acierta; empate, a los dos).
- [ ] **P2 en todas las escenas:** presentación, entrada, intermedios, final. Suele bastar una copia en espejo de los sprites con su
      color. Busca **todas** las rutinas que ponen esa escena (Commando tenía dos helicópteros) y prueba el caso de P2 solo.
- [ ] **P2 salta escenas igual que P1.** Busca cada lectura del mando "del jugador activo" fuera de la partida (en Hammerin' Harry, `[0C0B]` en 3 sitios)
      y haz que mire también el de P2 cuando se juega a dos. Prueba: pulsa el botón de cada uno en cada escena y mide cuánto dura; sin pulsar, igual que el original.
- [ ] Textos que nombran a un jugador, neutros y centrados. Suelen estar en tablas `[posición][color][texto]` y se reescriben en su sitio.

**Música, efectos y dibujo**
- [ ] Al morir uno, ni se corta la música ni suena la de muerte; solo si no queda nadie. Pruébalo con el registro de órdenes.
- [ ] Más efectos a la vez: no se pierden los importantes.
- [ ] Lo que congela el juego congela también al otro. Los efectos siguen a su dueño.
- [ ] Color correcto en cada fotograma, también en fundidos y al salir del bonus. Orden y prioridad de los sprites.
- [ ] Límite de sprites por línea y total con la pantalla llena.
- [ ] Marcador de cada uno en su zona, también al entrar, tras relevo y al continuar. Si no hay sitio, quita lo menos útil y dilo.

**Estabilidad**
- [ ] Pasa el autotest (sumas recalculadas) y llega a la demo. Perro guardián, pila, cola de tareas y escrituras en ROM.

## 7. Pruebas

- **Regresión a un jugador, siempre:** original y hack con las mismas entradas durante miles de fotogramas, con muertes, fin de partida
  y varias semillas; RAM, vídeo y sprites idénticos salvo lo del hack. Excluye solo lo justificado (pila, tarea en curso).
  - Compara al empezar cada vuelta del juego, no a mitad.
  - Si el azar depende de los ciclos, fuérzalo igual en las dos o usa el modo de CPU acelerada.
  - Echa solo el crédito que gastas, o los rótulos de P2 saldrán como diferencias.
- **P2 solo contra P1 original (la prueba más útil con intercambio de contexto):** deja fuera a P1 en el hack, da a P2 las mismas entradas que a P1 en la ROM original y
  compara, vuelta a vuelta, jugador, cámara, objetos y puntos. Tienen que ser iguales. En minutos y sin jugar sacó tres fallos que ningún robot habría enseñado.
- **Muestreo que no miente:** captura la RAM y pon las entradas **al empezar cada vuelta de lógica** (con el `tap`), no por fotograma. Casa los datos por tramo y contador
  de lógica, y reinicia el azar del robot en cada carga. Las variables de carga del fondo dependen de los ciclos: exclúyelas.
- Si algo difiere, traza las dos versiones en esa vuelta y busca la primera instrucción distinta.
- **Una prueba por función** de la sección 6 y **una por cada comentario del usuario**.
- **Estrés a dos** por todas las fases reales, con muertes de verdad: ¿alguien fuera de pantalla? ¿25 s sin avanzar? ¿P2 desaparece? ¿cola
  desbordada? ¿alguien ajeno escribe en la RAM del hack?
- **Robots:** al azar, y otro que avanza hacia la salida, dispara y salta. El segundo es el que llega a los jefes y descubre las paletas
  y huecos que no estaban libres.
- **Robots en desacuerdo, obligatorio:** uno activo y otro quieto (y al revés), cada uno para un lado, uno trepando y otro en el suelo. Dos robots que avanzan juntos no
  ven nada: así pasó Hammerin' Harry los 45 tramos con la cámara rota. Mide distancia avanzada y cambios de sentido de la cámara, y compáralos con el original (`cam.py`, `esc.lua`).
- **Los jefes se matan de verdad:** baja su vida a 1 y deja que el golpe y la rutina de fin de fase sean los del juego (`boss.py`), con varias posiciones de los dos. Forzar el
  estado a mano se salta justo lo que falla.
- **Salidas y escenas:** guarda un estado al empezar, en la puerta y al terminar cada fase, y mira las capturas en secuencia.
- **Mira las capturas tú mismo**, ampliadas. Muchos fallos de color, prioridad y restos de sprites solo se ven así.
- **En MAME real, al final:** la ROM y el `.bat` definitivos con entradas automáticas.
- **Cuando una prueba falle, sospecha también de la prueba:** repítela con la ROM original y comprueba que imita al juego
  (los golpes llegan a mitad de fotograma, otro procesador repone la energía, un enemigo te toca sin parar).

## 8. Rendimiento

| Juego | Presupuesto | A dos |
|---|---|---|
| RoboCop | 68000, 2 VBLANK por vuelta | sobra |
| Shinobi | 68000, justo | 22 % de fotogramas perdidos a lo loco (original a uno: 18 %) |
| Ghosts'n Goblins | 25.000 ciclos | 2 % de fotogramas perdidos |
| Commando | 50.304 ciclos (el original ya usa el 65–85 %) | 98 % de velocidad; peor segundo, 82 % |
| Hammerin' Harry | 145.400 ciclos (el original usa el 30–65 %) | 95–100 % con dos robots golpeando sin parar; peor segundo, 50 % (empezó en 46 % perdidos) |

- Mide el original en el peor momento **antes de diseñar**. Mide después la **velocidad real** (pasos de lógica por fotograma): media y peor segundo.
- **En qué se fue el tiempo la última vez, por orden:** intercambios de contexto (14 por vuelta → 5), dos barridos de colisión por objeto (uno solo con las dos cajas y descarte
  por distancia), golpes cuando nadie golpea (una marca global), y el bucle de sólidos (un centinela al final ahorra una comparación por elemento).
- Pasado el 100 % se cae a **media velocidad de golpe**: hay que bajar la media del 85 %, no del 100 %.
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

- Busca MAME por este orden: `mame.exe` arrastrado encima (`%1`), ruta guardada (`mame_ruta.txt`), PATH. Si no, pide arrastrarlo a la
  ventana (`set /p`), acepta también la carpeta, comprueba que existe y lo guarda.
- Ejecuta desde la carpeta de MAME (`pushd`) para usar los filtros y controles del usuario, con rutas propias por `%~dp0`:
  `-rompath`, `-snapshot_directory "%~dp0snap"` y, en el de trucos, `-cheat -cheatpath`. Añade `-nowriteconfig -noautosave`.
- La carpeta `roms` lleva el set completo, para no depender del romset del usuario.
- Avisa del CRC ("pulsa una tecla") y, si MAME falla, explica cómo volver a elegir la ruta.
- Dos lanzadores: jugar y probar con trucos (el segundo llama al primero).
- Para distinguir fichero de carpeta usa `%%~aI` (empieza por `d`), no `if exist "ruta\"`.
- CRLF, sin acentos y siempre entrecomillado: `set "X=%X:"=%"`, `echo "%X%"`. Una ruta con `&` o paréntesis rompe lo demás.
- **Pruébalo con Wine** (`env -i ... wine64 cmd /c`) y un `mame.exe` ficticio que escriba sus argumentos: sin ruta, arrastrado, guardada, que ya
  no existe, y en carpetas con espacios, paréntesis y `&`.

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
- Dejar que solo P1 pueda saltar la intro y las escenas (lo vio el usuario jugando).
- Prometer efectos que la placa no tiene.

**Pruebas**
- Leer variables a mitad de un intercambio; dar vidas al jugador equivocado; pruebas que pasaban también con la versión rota.
- Comparar movimientos en coordenadas de pantalla (la cámara desplaza a todos).
- Inmunidad permanente en las pruebas con el parpadeo activado: el personaje no sale en las capturas.
- Atribuir al hack un fallo sin repetirlo con la ROM original.

## 11. Mantener este prompt

- **Versión en el nombre:** `PROMPT_HACK_2JUGADORES_vN.md`. Cada vez que el usuario pida actualizarlo, o al cerrar un proyecto:
  1. parte del número **más alto** que haya entre la carpeta `prompt` de todos los proyectos y el proyecto de Claude;
  2. guarda el resultado como `vN+1`, sin sobrescribir la anterior;
  3. cambia el número en el título, en la cabecera y en la última línea, y añade una línea al historial;
  4. deja en la carpeta `prompt` solo la nueva y mueve las demás a `prompt/anteriores/`;
  5. dile al usuario el número nuevo y qué cambia.
- **Uno solo.** Si dos copias tienen el mismo número o una no lo lleva, compara por **fecha y contenido**: puede ser una rama con cosas que
  faltan en la otra. Pasó: lo aprendido en GnG estuvo fuera de esta línea hasta esta versión.
- Al cerrar un proyecto, añade lo aprendido **en su sección**, sin duplicar; si contradice algo, sustitúyelo. Actualiza el apéndice B.
- Lo específico de un juego va a su `NOTAS_JUEGO.md`.

---

## Apéndice A. Particularidades por CPU

**68000** (Sega System 16, Data East)
- **Error de dirección:** palabra o palabra larga en dirección impar cuelga la máquina. En Musashi, `M68K_EMULATE_ADDRESS_ERROR` viene
  desactivado: actívalo. Variables de palabra en direcciones pares.
- Ensamblador: vasm (`vasmm68k_mot`) o `asm68k.py` (Shinobi). Programa entrelazado par/impar.
- `movem` para bloques; evita `divu`/`mulu` en caminos calientes.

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
  `DD CB d op`, sin cifrar. El mapa `AS_OPCODES` suele cubrir solo la ROM: la RAM no ejecuta.
- IM 0: el driver da el `rst`. Mira si `exx` y `ex af,af'` están reservados a las interrupciones.
- `ld ix,nn` → `ld ix,(nn)` ocupa lo mismo: hace variable una dirección fija.
- `ld a,(hl)` + `inc l` (11 ciclos) en vez de `ld a,(ix+d)` (19). Con interrupciones cerradas, la pila sirve de lista rápida.

**NEC V30 / x86 de 16 bits** (Irem M72–M90, algunos Seta y Data East)
- Herramientas ya hechas: `nasm` (`cpu 186`) y `capstone` en modo 16 bits, más las instrucciones `0F xx` propias de NEC (test1, set1, rol4...).
- El código usa `ss:` para la RAM y `ds`/`es` para tablas de ROM: en los ganchos, `ss:` siempre explícito.
- El código nuevo va en otro segmento: gancho `call far` (5 bytes) y, para llamar a rutinas cercanas del original, apilar vuelta lejana + dirección de un `retf`
  suyo y saltar (`CALL0` en `hh2p.asm`). Para llamadas cercanas de 3 bytes, un trampolín en un hueco del mismo segmento.
- Las rutinas que reescribas dejan sitio en su segmento: úsalo para los caminos cortos.
- `rep movsw` cuesta 8 ciclos por palabra: es la forma barata de cambiar de contexto.

## Apéndice B. Proyectos y qué reutilizar

Cada proyecto tiene su carpeta en `D:\CLAUDE\ROMS\` (desde el 22-12-2026; antes estaban directamente en `D:\CLAUDE\`). Las rutas de abajo son relativas a `D:\CLAUDE\`. El código de MAME sigue en `D:\CLAUDE\MAME`.

| Juego (fecha) | Máquina | Estado | Aporta | Dónde |
|---|---|---|---|---|
| **Golden Axe, 3J** (7 dic) | System 16B, 68000 | completo, con paquete HBMAME | tres jugadores, selección de personaje, 38 parches automáticos | `ROMS/GOLDEN AXE/LEEME_3JUGADORES.md`, `emulador/`, `hbmame/` |
| **Shinobi** (12 dic) | System 16A, 68000, paleta en RAM | completo, con paquete HBMAME | intercambio de contexto, bonus a dos, magia, música, recoloreado | `ROMS/Shinobi/LEEME_2JUGADORES.md`, `trabajo/hack2j/asm68k.py`, `emulador/` |
| **Ghosts'n Goblins** (20 dic) | 6809, ROM por bancos, 4 paletas de sprites ocupadas | jugable; fases 3–7 poco probadas | bancos, sumas, cámara por columnas, presentación, *continue* | `ROMS/GNG/2p/NOTAS_JUEGO.md`, `bugs/beta-testing.txt` |
| **Kicker** (20 dic) | 6809, Konami, PROM | **a medias:** P2 invulnerable, sin objetos ni relevo | huecos con varios bucles, sumas de arranque, puntos por tarea | `ROMS/KICKER/NOTAS_JUEGO.md`, `tools/asm6809.py`, `tools/emu/` |
| **RoboCop** (21 dic) | 68000 + HuC6280, paleta en RAM | jugable de principio a fin; jefes por revisar | tabla de rutinas, protección, paleta por fotograma, pruebas en Lua | `ROMS/ROBOCOP/NOTAS_JUEGO.md`, `trabajo/pruebas/lib.lua` |
| **Commando** (21 dic) | Z80 cifrado, PROM, ROM llena | completo y probado por el usuario; sin paquete HBMAME | sacar ROM, sprites prestados, cola de tareas, escenas en espejo, `.bat` | `ROMS/COMMANDO/NOTAS_JUEGO.md`, `trabajo/` (emulador, ensamblador, montador, pruebas) |
| **Hammerin' Harry** (21 dic) | Irem M81, V30, paleta en RAM | completo, probado con robots en los 45 tramos; corregido tras jugarlo el usuario (cámara y fin de jefe); sin paquete HBMAME | contexto simétrico y ligero, cámara por quien empuja, escenas copiadas, prueba de P2 solo, perfil por ciclos | `ROMS/HHARRY/NOTAS_JUEGO.md`, `fuente/` (ensamblador, montador, `pruebas/`) |

**Por hacer:** Cabal (solo ROM). Terminar Kicker.

**Para empezar rápido:** el banco de pruebas, siempre `ROMS/HHARRY/fuente/pruebas` (`lib.lua`, `run.py`, `reg.py`, `solo2.py`, `stress.lua`, `prof.py`): solo hay que cambiar
direcciones. V30, además `v30d.py`, `rec.py` y `build.py`. Z80, copia `ROMS/COMMANDO/trabajo/tools`; 6809, `ROMS/KICKER/tools`; 68000 de Sega, `ROMS/Shinobi/emulador` y `trabajo/hack2j`;
otro 68000, el banco Lua de RoboCop. El `.bat`, el de Hammerin' Harry (probado con Wine).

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
| **v8** | 21-12-2026 | Hammerin' Harry tras jugarlo: cámara por quien empuja, fin de fase a dos, robots en desacuerdo, jefes matados de verdad | `ROMS/HHARRY/prompt/PROMPT_HACK_2JUGADORES_v8.md` |

**Fin del prompt — versión 8 (21-12-2026)**
