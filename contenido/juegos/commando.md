# Commando

**Capcom, 1985** · set `commando` · Z80 a 3 MHz con instrucciones cifradas · versión del 21-12-2026

Super Joe ya no va solo: un segundo soldado, de verde, a su lado en todo el recorrido.

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/2pboswndY5o" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=2pboswndY5o">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![Commando a dos](img/commando/a_dos.png) | ![Commando a dos](img/commando/a_dos_2.png) |

## Cómo se juega a dos

- **START 2** con 2 créditos empieza a dos; con 1 crédito, el segundo entra a mitad. El que agota sus vidas vuelve con su START.
- Al reaparecer, 2,5 s de inmunidad junto al compañero; la música no se corta si el otro sigue en pie. Si caen los dos, se repite el tramo.
- La pantalla avanza con el que más empuja y no deja atrás al otro. Si alguien frena 1,5 s, se reúne con el compañero.
- Los enemigos apuntan al más cercano. Puntos, granadas, vidas y vida extra de cada uno. Sin fuego amigo (el original no lo tiene).
- El helicóptero del principio y del final: saltan los dos, uno por cada lado.
- A dos, el sitio de las medallas de zona es el marcador de P2.

## Lo interesante

- **La ROM estaba llena.** El código nuevo (2.815 bytes) va repartido en huecos: el **modo de prueba oculto** (se quitó), código muerto y entradas de tablas a las que nunca se llega.
- **Instrucciones cifradas:** el Z80 de Capcom descifra solo los bytes que lee como instrucción. El montador cifra el código nuevo con la misma fórmula, sin tocar los datos.
- **Jugador "sombra":** el principal sigue en su sitio de memoria y P2 es una sombra. La rutina del jugador se llama dos veces, y en los fotogramas impares los enemigos "ven" a la sombra.
- **Sprites prestados:** ningún hueco de sprite estaba siempre libre. Los de P2 se copian cada fotograma en huecos libres y se devuelven al empezar el siguiente.
- **Había dos helicópteros:** el del principio y el del final del juego usan rutinas distintas. Arreglar uno y olvidar el otro es un error típico.
- **Cola de tareas:** si la lógica se adelanta al bucle principal, cede un fotograma para que el fondo no se quede atrás para siempre.

## Anécdotas en capturas

![Presentación antes y después](img/commando/presentacion_antes_despues.png)
<p class="pie">La pantalla de presentación decía "PLAYER" con un solo soldado (izquierda, captura del autor). Ahora pone "PLAYERS" y sale el soldado verde junto al azul.</p>

![Los dos saltan del helicóptero](img/commando/helicoptero.png)
<p class="pie">Al principio, cada soldado salta del helicóptero por un lado. Como el helicóptero del final usa otra rutina, hubo que arreglarlo dos veces.</p>

## Rendimiento

98 % de la velocidad de media con dos robots disparando sin parar; el peor segundo, 82 %. A un jugador, 100 %. El original ya usaba el 65–85 % del procesador.

## Límites

- El modo de prueba oculto ya no existe: su ROM es ahora la del parche.
- Los textos entre zonas no se pueden saltar (tampoco en el original).

## Código fuente

[`fuente/commando`]({{REPO}}/tree/main/fuente/commando): `commando2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/commando/NOTAS_JUEGO.md).
