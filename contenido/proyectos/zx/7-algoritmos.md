# Cómo funciona por dentro

Resumen de lo aprendido y de lo que hace cada parte. Es JavaScript sin dependencias: se abre `index.html` y funciona. El código está en [`docs/spectrum-sin-clash`]({{REPO}}/tree/main/docs/spectrum-sin-clash) y sus notas técnicas, en [`LEEME.md`]({{REPO}}/blob/main/docs/spectrum-sin-clash/LEEME.md).

## La idea principal: mirar al programa, no sólo a la imagen

Un filtro de imagen ve puntos encendidos y apagados, y no sabe de quién es cada uno. Un emulador sabe mucho más, porque ejecuta el juego. Para cada línea de ocho puntos se anota:

- **qué instrucción** la escribió en la pantalla;
- **de qué dirección de memoria** salió el gráfico, aunque pasara antes por una copia intermedia;
- **si se mezcló** con lo que ya había o lo sustituyó.

La última es la mejor pista: **quien mezcla dibuja personajes y quien sustituye dibuja decorado.** Con eso se clasifican las rutinas de un juego en segundos, sin saber nada de él.

## Qué hace cada algoritmo

| Parte | Qué hace | Archivo |
|---|---|---|
| **Fondo aprendido** (métodos 1 y 2) | Guarda cómo es cada cuadro sin nadie delante. Lo que difiere es personaje, y el resto recupera su color. | `declash.js` |
| **Colorear sprites** (método 3) | Localiza las rutinas que mezclan y pinta la silueta exacta leyendo el gráfico de la memoria. | `declash.js` |
| **Memoria de color** (método 4) | Cada punto conserva su último color. No aprende. | `declash.js` |
| **Automático** | Mide si el juego cambia los colores al dibujar personajes y elige método. | `declash.js`, `app.js` |
| **Poses** | Agrupa líneas que vienen de direcciones seguidas, busca su máscara y reconstruye la figura sin fondo. | `hd.js` |
| **Poses por forma** | Si el juego desplaza el gráfico al vuelo y se pierde su dirección, resta el decorado y compara siluetas. | `hd.js` |
| **Mapas** | Busca cuánto se ha movido la imagen y cose cada pantalla con lo anterior, sin personajes ni marcador. | `map.js` |
| **Piezas** | Encuentra los dibujos que se repiten para montar las pantallas. | `tiles.js` |
| **Protagonista** | Comprueba qué personaje se mueve cuando pulsas las teclas. | `prota.js` |
| **Encajar paisajes** | Compara la imagen redibujada con los mapas a varios tamaños y se queda con la posición más parecida. | `map.js` |

## Lo aprendido

**No hay un filtro para todo.** Ghosts'n Goblins pinta a sus personajes y mancha el decorado. Cobra hace lo contrario. Lo que arregla uno estropea el otro, así que lo primero es saber de qué tipo es el juego.

**Ante la duda, no tocar.** Un fallo que aparece y desaparece molesta más que el defecto original. Por eso, sin pruebas suficientes, se deja el color del juego.

**Los colores tienen que ser estables.** Dar un color distinto a cada personaje parecía mejor, pero parpadeaba. El mismo color para todos se ve bastante mejor de lo que suena.

**Cada juego tiene su trampa:**

- **Cobra** mueve el suelo al doble de velocidad que el fondo, y hay que seguirlos por separado.
- **Sabre Wulf** desplaza los gráficos al vuelo, así que se pierde su dirección y sólo queda la forma.
- **Rambo** pinta el decorado y los personajes con la misma rutina: su mapa queda con rastros.
- **Batman, Alien 8 y Knight Lore** dibujan igual los muebles que a los personajes. Se distinguen por el tiempo que llevan quietos.
- **Renegade 3** mueve media pantalla de golpe.
- **Uridium** es casi todo mezcla: el método 3 colorearía la nave entera.

**Las IA dibujan muy bien y copian regular.** Cambian el tamaño, suavizan las tiras o pierden la transparencia. Hizo falta que la hoja se pudiera leer aunque volviera algo estropeada, y que un código dañado se descartara en vez de colocar mal un dibujo.

**El mapa no necesita códigos.** Se parece tanto al original que basta con buscar dónde encaja. Antes se comparaba por su posición, y al cambiar de nivel se mezclaba todo.

**Se frenaba por recordar de más.** Cada vida o cada vuelta de la demostración podía abrir un mapa nuevo del mismo sitio. En una prueba con Ghosts'n Goblins sin tocar nada, tras 20 minutos había 57 mapas; ahora hay 6. Buscar en todos ellos causaba parones de una décima de segundo.

**Hay que medir, no mirar.** Las escenas de la demo saben cuál sería la imagen perfecta, así que se cuentan los puntos equivocados de cada método. Con los juegos se repiten partidas grabadas y se comprueba que un cambio no altera a los demás.

## Lo que falta

- **Discos del +3.** Harían falta su ROM y emular la disquetera.
- **Mapas repetidos a medias.** Si dos mapas del mismo sitio sólo coinciden en parte, se quedan los dos.
- **Personajes por piezas.** En Rastan y Renegade habría que juntarlas antes de exportar.
- **Compilarlo.** Hoy usa una parte pequeña del tiempo disponible, así que no es urgente. Si crece, lo primero sería pasar la CPU y el filtro a WebAssembly.

## Cómo se hizo

El código lo escribió **Claude** (IA de Anthropic). El autor tuvo la idea, eligió qué probar, jugó cada versión y encontró los fallos. Para quitar el *color clash* de otra manera, mira también **[ZXRay](https://zxray.win/)**, un proyecto independiente con el mismo punto de partida.
