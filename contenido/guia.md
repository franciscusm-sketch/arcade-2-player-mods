# Cómo se convierte un arcade a 2 jugadores simultáneos

Resumen de lo aprendido en veintisiete juegos, con cinco procesadores distintos. Los juegos cambian, pero **lo que hay que revisar es casi siempre lo mismo**. El detalle completo está en [el prompt](prompt.html); aquí va lo esencial.

## El método

1. **Ficha de la máquina (10 minutos).** Procesador y cuántos ciclos tiene por fotograma. Dónde corre la lógica: en la interrupción de cada fotograma o en un bucle. RAM y ROM libres. Paletas. Sumas de comprobación de la ROM. Todo sale del *driver* de MAME (`src/mame/...`): no hace falta adivinar nada.
2. **Investigar con MAME.** El depurador y los guiones Lua de MAME permiten leer y escribir la memoria, poner puntos de parada y pulsar botones fotograma a fotograma. Se leen enteras solo las rutinas clave: jugador, colisiones, cámara, muerte, bucle de partida, marcador, crear y borrar objetos. El resto, por búsqueda.
3. **Diseñar al jugador 2.** Casi siempre, **intercambio de contexto** (ver abajo).
4. **Parchear.** Pequeños ganchos en el código original (un salto a código nuevo, en el sitio de una instrucción entera) y el código nuevo en una zona libre de la ROM. El montador comprueba los bytes originales de cada gancho antes de escribir: si la ROM no es la esperada, se para.
5. **Probar** con guiones automáticos en MAME (ver [Pruebas](#pruebas)).
6. **Entregar** la ROM completa con un `.bat` que la lanza en el MAME del usuario. MAME avisa de que el CRC no coincide, pero juega.

## Intercambio de contexto: P2 con el código de P1

El código original casi siempre trabaja con **un jugador en una dirección fija de memoria**. En lugar de escribir un jugador 2 nuevo:

- se guarda el bloque de datos del jugador cargado (posición, estado, mando, poderes, marcador...),
- se carga el del otro,
- y se vuelve a llamar a la misma rutina del jugador.

Así P2 anda, salta, muere, celebra y coge objetos **con el código original**, con todos sus detalles. Los enemigos se ejecutan una sola vez, mirando al jugador más cercano. Lo usan casi todos los juegos de esta web. En Golden Axe, el tercer jugador es un objeto más, en un hueco libre de la tabla de objetos.

**Cómo se reparte el fotograma.** Lo difícil no es mover a P2, sino que los enemigos "vean" al jugador correcto sin cambiar de contexto a cada momento:

| Reparto | Cambios por fotograma | Juegos |
|---|---|---|
| Un jugador con los enemigos que lo persiguen y, después, el otro con los suyos | 2 a 4 | Trojan, Tiger Road, Ghouls'n Ghosts |
| Los enemigos leen un bloque pequeño (posición y estado) que se rellena para cada uno | 2 | Green Beret, Rastan, Hammerin' Harry |
| Los enemigos ven a cada jugador en fotogramas alternos | 1 | 1942 |

**La alternativa: copiar el código.** Si sobra ROM, un guion copia todas las rutinas del jugador y les cambia las direcciones. No hay que cambiar de contexto nunca. Así se hicieron R-Type (418 instrucciones cambiadas) y el tercer jugador de Cabal. En [Rolling Thunder](juego-rthunder.html) se copian solo las rutinas que miran a P1 en una dirección fija; el resto se ejecuta dos veces.

**Lo más barato: otra ficha.** Si el juego ya es para dos y su código trabaja con un puntero a la ficha del jugador, P3 es una ficha más. Solo hay que arreglar los sitios que piensan «si no es P1, es P2». Así se hicieron [Super Pang](juego-spang.html) y [Pang](juego-pang.html).

Ojo con:

- **Lo que no está en el bloque:** listas de "quién está montado en qué plataforma" o de cajas sólidas que guardan la dirección del jugador.
- **Rutinas que sacan de la pila su dirección de vuelta** para saltarse pasos. Copiar el bucle del juego las rompe; es más seguro cambiar solo la llamada.
- **Lo que devuelve una rutina:** si el original devolvía también el indicador Z ("ha muerto") y tu versión solo el acarreo, algo se romperá lejos de allí.
- **Rendimiento:** cada intercambio cuesta. Hay que hacer pocos por fotograma.

## Añadir un jugador o cambiar las reglas

En casi todos los juegos basta con lo primero. Los dos Arkanoid son el mismo tipo de juego resuelto de las dos maneras:

- **[Arkanoid](juego-arkanoid.html), dos partidas sobre el mismo muro:** cada uno con su bola, y muere quien la pierde. El código del juego se ejecuta dos veces por fotograma, una por jugador.
- **[Arkanoid II](juego-arknoid2.html), cooperativo:** un solo grupo de bolas, y cada una es del último que la toca. Nadie muere mientras quede una, y las nuevas se reparten. El juego se ejecuta una vez y se apunta el dueño de cada bola.

La idea vino del autor, y es de lo que la IA no decide sola: conviene pensar **qué pasa cuando uno se queda sin nada y el otro sigue**, antes de programar. Con un jugador, el juego sigue siendo el original en los dos casos.

## La lista: lo que siempre hay que revisar

Esto es lo que al final hubo que hacer en todos los juegos, casi siempre porque el autor lo encontró jugando.

**Entrar y salir**

- Monedas y START de cada uno. START 2 en el título empieza a dos; a mitad de partida, el que falta entra con un crédito.
- El que entra empieza con **sus puntos a 0**, y se pintan su rótulo y su marcador.
- Quien agota las vidas ve GAME OVER en su lado y vuelve con su START. GAME OVER general solo si no queda nadie. Los dos firman el récord, cada uno con su mando.
- **Relevo:** si el jugador "principal" muere del todo y el otro sigue, el otro pasa a ser el principal **sin cambiar de color, de mando ni de lado del marcador**.
- P2 no juega en la demo, y al acabar la partida se borra su estado.

**Morir y reaparecer**

- Si cae uno, **ni se corta la música ni se repite la fase**. Reaparece junto al compañero con unos 3 segundos de inmunidad (parpadeando).
- La animación de muerte es la del original, también para P2.
- La altura al reaparecer sale de los datos de la fase, no del compañero: podría estar saltando o cayendo a un foso.
- Si caen los dos, todo como en el original.

**Lo de cada uno**

- Vidas o energía, puntos, vida extra, arma, munición, poderes, **proyectiles en vuelo** (en Shinobi los 4 shurikens eran para los dos).
- **Coger objetos:** P2 tiene que poder cogerlos, y **cada tipo de objeto que da puntos** tiene que sumar a quien lo coge (en Ghosts'n Goblins los tesoros iban a P1).
- Puntos de cada enemigo al que lo derriba: también con proyectiles, explosiones, objetos lanzados y magia.
- Marcador de cada uno en su zona. Si no cabe, se quita lo menos útil (en Hammerin' Harry, el récord) y se dice.

**Enemigos**

- Cada enemigo apunta al jugador más cercano (al del mismo piso primero). Balas, golpes, trampas y fosos afectan a los dos.
- Plataformas, ascensores y vehículos llevan a los dos. Escaleras y cuerdas, las puede coger cualquiera.
- **El que agarra no se distrae:** si un enemigo sujeta a uno, no cambia de objetivo hasta soltarlo (Tiger Road).

**Fases y escenas**

- **Cualquiera** provoca el fin de fase, y **los dos hacen la animación de completar el nivel**. La fase espera a ambos, con un tiempo máximo por si uno se atasca.
- **P2 salta intros, escenas, mapas y textos con su botón, igual que P1.** El juego suele mirar solo el mando del "jugador activo".
- P2 sale en la presentación, las escenas intermedias y el final, con su color.
- El premio de tiempo, para los dos. La pantalla de tiempo agotado mira las vidas de los dos.
- Bonus a dos con recursos propios y un premio claro.

**Cámara y scroll**

- Nadie se sale de la pantalla y nadie empuja al otro.
- **Si uno se queda atrás o fuera** (bloqueado por un muro, en un ascensor, debajo de la pantalla), a los pocos instantes aparece junto al otro, sin perder vida. Sin esto, dos jugadores pueden bloquear la partida para siempre.
- La cámara no puede saltar más de lo que el juego tarda en dibujar el fondo. Muchos juegos dibujan una columna nueva cada 16 píxeles; si la cámara salta más, faltan trozos de fondo.

**Color y dibujo**

- P2 con un color propio en todos los fotogramas: fundidos, poderes, escenas y salidas del bonus. Si no hay paletas libres, se elige una existente (Ghosts'n Goblins) o se toma prestada en cada fotograma la que nadie usa (RoboCop).
- Límite de sprites con la pantalla llena.

## La cámara, lo más difícil

Seguir el **punto medio** de los dos parece lo lógico y es lo que peor funciona. El que va delante arrastra media cámara, el otro queda clavado en el borde y, con alturas distintas, la cámara oscila. Lo que funcionó en Hammerin' Harry:

- **Horizontal:** si el otro no estorba, se sigue al primero como en el original. Si estorba, manda **quien empuja hacia fuera**, a su paso. Si nadie empuja, o tiran cada uno para su lado, la cámara se queda quieta.
- **Vertical:** juntos, el de abajo. Separados pero caben, quieta. Si no caben, manda el último que tiró hacia fuera, y el que se cae.
- Se reutilizan los guiones de cámara del juego: se les da un "foco" falso, se mira cuánto se ha movido la cámara y se aplica lo mismo a los dos jugadores.

![Cámara antes y después](img/hharry/camara.png)

## Memoria: cuando no cabe

- **ROM libre:** zonas llenas de `FF` o `00` al final de cada chip, después de confirmar que nadie las lee. Si no hay, **código muerto** (el modo de prueba oculto de Commando, la comprobación de RAM y ROM del arranque y el modo de servicio de Kicker), entradas de tablas a las que nunca se llega, o rutinas del original reescritas más cortas.
- **Varios chips:** en el 68000 y el V30 el programa va repartido en dos ROM, una con los bytes pares y otra con los impares. El montador las separa. En juegos con bancos de ROM (Ghosts'n Goblins) hay que saber qué banco está activo en cada llamada.
- **Sumas de comprobación:** muchos juegos comprueban su ROM al arrancar. O se recalculan o se quita la comprobación.
- **Código en la RAM:** si la placa puede ejecutarlo (Trojan), se copia ahí al arrancar y se llama desde cualquier banco.
- **Relleno que no lo es, y al revés:** en Trojan, unos `FF` eran el final de un texto; en 1942, 2.800 bytes que parecían datos eran ruido.
- **RAM libre:** no vale con verla vacía al principio. Hay que vigilarla durante partidas enteras, con todas las fases. Ojo también con lo que el juego **borra al cargar cada fase** (Hammerin' Harry borra un bloque entero).
- Las instrucciones cifradas (Commando, Kicker, Pang, Super Pang) obligan a cifrar también el código nuevo, solo los bytes que se ejecutan.

## Rendimiento

Un segundo jugador es más trabajo para un procesador que a veces ya iba justo.

| Juego | Procesador | Resultado a dos |
|---|---|---|
| RoboCop | 68000, 2 fotogramas por vuelta | sobra |
| Ghosts'n Goblins | 6809, 25.000 ciclos | 2 % de fotogramas perdidos |
| Commando | Z80, el original ya usa el 65–85 % | 98 % de velocidad, peor segundo 82 % |
| Shinobi | 68000, justo | 22 % perdidos a lo loco (el original, a uno, 18 %) |
| Hammerin' Harry | V30, el original usa el 30–65 % | de 46 % perdidos a 0–5 % |
| 1942 | Z80, el original usa el 52 % | 99 % de velocidad, peor segundo 77 % |
| Green Beret | Z80, 30 vueltas por segundo | 99–100 %, peor segundo 77 % |
| Trojan | Z80, el original usa el 55–85 % | 90–98 %, peor segundo 50 % |
| R-Type | V30 | 0,2–7 % perdidos, 12 % en la fase 5 |
| Rastan | 68000 | 97–100 %, 95 % en lo más cargado |
| Ghouls'n Ghosts | 68000 | 95–99 % |
| Tiger Road | 68000 | sin pérdidas, salvo un pico aislado |
| Cabal, a tres | 68000 | 100 % |
| Magician Lord | 68000 | 100 % |
| Rolling Thunder | 2 × 6809, el original pierde hasta el 19 % | 99–100 %, 93–95 % en lo más cargado |
| Pang, a tres | Z80 cifrado | pierde lo mismo que el original, el 1,4 % |
| Super Pang, a tres | Z80 cifrado, el original usa el 62–66 % | 99,9 % |
| Bionic Commando | 68000 | 98–100 %, peor segundo 58 % |
| Black Tiger | Z80 | 92–98 %, a ratos 60 % con la pantalla muy cargada |
| Flying Shark | 68000, el original usa el 40–58 % | 98–100 %, 96–97 % en lo más cargado |
| Slap Fight | Z80, el original usa el 43 % | 99,5–100 % |
| Solomon's Key | Z80 | menos del 0,1 % de fotogramas perdidos |
| Arkanoid | Z80, el original usa el 34–45 % | 99,7–100 % |
| Arkanoid II | 2 × Z80 | 100 % hasta 8 bolas; con 20, 50 % (el original, 80 %) |

- **Mide el original en su peor momento** antes de diseñar nada.
- **Perfila por rutina** contando ciclos (MAME con Lua lo permite). En Hammerin' Harry, por orden: intercambios de contexto (14 por fotograma → 5), un solo barrido de colisiones con las dos cajas, no comprobar golpes si nadie golpea y un centinela al final del bucle de sólidos.
- **Optimizar el código del original da más que recortar el parche:** bucles de colisión, dibujo de objetos y listas de lo que está vivo.
- Pasado el 100 % no se va "un poco más lento": se cae a **media velocidad de golpe**. La media tiene que quedar por debajo del 85 %.
- **Cola de tareas:** si la lógica va en la interrupción y la cola se desborda, el juego queda desfasado para siempre. Hay que ceder un fotograma.

## Pruebas

Todo automático, con MAME y guiones Lua: el guion pulsa botones, lee la memoria y hace capturas, mucho más rápido que en tiempo real.

- **A un jugador, idéntico al original.** Las dos ROM con las mismas entradas durante miles de fotogramas, comparando RAM y sprites al empezar cada vuelta de la lógica. Es lo que asegura que no se ha roto nada.
- **P2 solo contra P1 original:** en la ROM parcheada juega solo P2 y, en la original, solo P1, con las mismas entradas. Tienen que hacer exactamente lo mismo. Encontró en minutos fallos que ningún robot habría visto.
- **Robots en todas las fases**, buscando cuelgues, jugadores fuera de pantalla o fases que no avanzan.
- **Robots en desacuerdo:** uno avanza y otro quieto, cada uno para un lado, uno trepando. **Dos robots que avanzan juntos no ven nada:** así pasó Hammerin' Harry sus 45 tramos con la cámara rota.
- **Jefes matados de verdad:** se baja la vida del jefe a 1 y se deja que el golpe y el fin de fase sean los del juego. Forzar el fin de fase a mano se salta justo lo que falla.
- **Mirar las capturas uno mismo,** ampliadas. Fallos de color y restos de sprites solo se ven así.
- **Contar los arranques.** Si la máquina se cuelga, su perro guardián la reinicia, el robot empieza otra partida y todo parece ir bien (Rolling Thunder).
- **Cuando una prueba falla, sospecha también de la prueba:** repítela con la ROM original.

## Trabajar en varios juegos a la vez

Con veintisiete juegos, organizarse importa tanto como el código:

- **Un solo proyecto y un chat por juego.** Cada chat lee al empezar el prompt global y el de su juego.
- **Lo que manda está en el disco, no en el chat:** código, montador, pruebas, notas y fallos pendientes. Así un chat nuevo puede seguir donde lo dejó otro.
- **Un prompt global numerado** con lo que sirve para cualquier juego, y **uno individual corto** con lo de cada uno. Cuando varios chats crearon a la vez su propia versión 9, hubo que retirarlas todas y unirlas en la 10.
- **Mirar antes de escribir:** otro chat puede haber cambiado ya el prompt o la web.

## Errores y curiosidades

- **Un registro estropeado y un jugador que retrocede.** En Hammerin' Harry, una rutina auxiliar devolvía un valor en `AL`, justo el registro que guardaba cuánto mover al compañero. El jugador quieto retrocedía 4 píxeles por fotograma.
- **Buscar el suelo en el sitio equivocado.** Para que no posaran encima, se desplazaba al jugador "solo para el código"; pero el código usaba esa posición para buscar el suelo. El jugador 2 se quedaba cayendo para siempre al acabar la fase.
- **Un fallo encontrado grabando el vídeo de esta web:** los dos jugadores posando uno encima del otro.
- **Dos helicópteros:** en Commando, el del principio y el del final usan rutinas distintas.
- **La protección como aliada:** en RoboCop, el chip de protección decide qué rutinas se ejecutan, con una tabla perfecta para engancharse.
- **38 rutinas de enemigos** de Golden Axe, cada una eligiendo a quién atacar, parcheadas por un script.
- **El tercer mando no existe en el MAME normal.** Para Golden Axe a tres hubo que añadir al driver de MAME una entrada que la placa System 16B tiene y el juego no usa (la misma que *Bullet*, el único juego de esa placa para tres). Para dos jugadores casi nunca pasa: el mando de P2 suele estar ya, aunque sea para el turno del segundo jugador o el mueble de mesa.
- **Un truco que no dejaba arrancar.** En R-Type, el de créditos infinitos escribía en memoria a todas horas, también durante la prueba de RAM del arranque, que no terminaba nunca. Ahora espera a que el juego haya arrancado.
- **Inmunidad eterna** en Kicker: el juego solo contaba el tiempo de inmunidad del jugador principal.
- **Prometer lo que la placa no puede:** el autor pidió un P2 semitransparente en Ghosts'n Goblins; la placa no tiene transparencias.
- **Nombres prohibidos:** etiquetas como `ST` o `STC` son instrucciones o registros para el ensamblador.
- **Sustituciones de texto masivas en el código fuente** rompen cosas que no se ven: mejor nombrar cada límite con una constante.

## Herramientas

- **MAME** (el normal, versión 0.264 en Linux) con `-autoboot_script` para los guiones Lua y `-nothrottle` para ir rápido.
- Ensambladores: NASM (V30/x86), vasm o uno propio en Python (68000), y ensambladores propios en Python para 6809 y Z80.
- Desensambladores: capstone, o uno propio con las instrucciones exclusivas del NEC V30.
- Python para montar las ROM, cifrar, recalcular sumas y comparar resultados.
- Los `.bat` para Windows se probaron con Wine.

El banco de pruebas completo de Hammerin' Harry está en [`fuente/hharry/pruebas`]({{REPO}}/tree/main/fuente/hharry/pruebas) y sirve de punto de partida para otro juego cambiando las direcciones.
