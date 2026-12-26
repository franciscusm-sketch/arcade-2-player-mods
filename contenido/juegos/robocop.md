# RoboCop

**Data East, 1988** · set `robocop` (World, rev. 4) · 68000 a 10 MHz + HuC6280 · versión del 21-12-2026

Dos RoboCop a la vez; el segundo, dorado. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va muy bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/42g7b3zj9ZU" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=42g7b3zj9ZU">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![RoboCop a dos](img/robocop/a_dos.png) | ![RoboCop a dos](img/robocop/a_dos_3.png) |

## Qué cambia en la jugabilidad

| | Original | A dos |
|---|---|---|
| Quién juega | Uno, y el otro espera su turno | Los dos a la vez, cada uno con su mando |
| Energía, arma, munición y puntos | Del que juega | **De cada uno**, con su marcador: J1 a la izquierda, J2 a la derecha |
| Al quedarse sin energía | *Continue* o fin de partida | **El otro sigue**, sin cortar la música ni volver atrás. El caído vuelve con su START y un crédito, junto al compañero |
| GAME OVER | Al caer el que juega | Solo cuando caen **los dos**. En el *continue* vale el START de cualquiera |
| Tiempo de la fase | Uno | **Uno para los dos** |
| Fin de fase | Lo provoca el jugador | Lo provoca cualquiera, y la fase espera unos 3 s a que el otro enfunde también |
| Bonus de tiro | Una mira | **Dos miras.** Los aciertos cuentan juntos y el premio de energía y puntos es para los dos |
| Enemigos | Van a por el jugador | Van a por **el más cercano**; si te agarran, no cambian de presa |

- **Por qué así:** RoboCop no tiene vidas, solo energía y *continue*; por eso el que cae vuelve con un crédito y no se pierde la partida del otro.
- **Al volver**, el jugador tiene 2,8 s de inmunidad y conserva sus puntos.
- **Las armas** que caen son para quien las coge. Los ascensores y plataformas llevan a los dos, juntos o por separado.
- **La cámara** va al punto medio y no empuja a nadie fuera por los lados. Si uno se queda fuera por arriba o por abajo (ascensores) más de 1,6 s, aparece junto al otro.
- Con un solo jugador, nada de esto se aplica: es el juego original.

## Cómo se juega

- **START 1** empieza solo. **START 2** con 2 créditos, los dos. En partida, el START del que falta le mete por 1 crédito.
- Los textos y escenas se saltan con el botón de cualquiera. A dos, los rótulos dicen solo READY? y GAME OVER, sin número de jugador.
- Al acabar, cada uno firma su récord con su mando.
- `PROBAR_CON_TRUCOS.bat` abre el juego con trucos (TAB > Cheat): energía infinita de cada jugador, tiempo, créditos, armas e ir a cualquier fase.

## Lo interesante

- **La "protección" ayudó.** Un segundo procesador (HuC6280) le dice al 68000 qué rutinas ejecutar en cada vuelta, con índices a una tabla. Cambiar punteros de esa tabla es el gancho ideal: una de las entradas era un `rts` libre.
- El HuC6280 también comprueba las balas enemigas contra el jugador. Para el jugador 2 se repite esa cuenta en el 68000 con las mismas tablas.
- **Paleta prestada en cada fotograma:** la de J2 se elige entre las que ningún otro sprite usa en ese momento, y se devuelve al soltarla. La primera versión usaba una fija que resultó ser la del ED-209, el jefe de la fase 1, y salía dorado (lo vio el autor jugando).
- El bucle principal espera 2 interrupciones por vuelta: sobra procesador.

## Cómo se probó

- **A un jugador, idéntico al original:** 6.133 vueltas con las mismas entradas dan la misma memoria y los mismos textos. Solo cambia que parpadea PUSH START en el hueco de J2 si sobran créditos.
- Robots a dos por las 7 fases y los dos bonus, más de 100.000 fotogramas sin cuelgues; vencieron a los jefes de las fases 1 y 5. Final del juego, créditos y récords de los dos, comprobados.
- **Colores:** la paleta de cada sprite enemigo se comparó con la del juego original en todas las fases: cero diferencias.
- Música vigilada al morir cada uno: sigue sonando hasta que caen los dos.
- En MAME 0.289 sin modificar (compilado solo con este juego). Después, **jugado por el autor** en su MAME.

## Límites conocidos

- Al volver a entrar, el jugador conserva sus puntos.
- La grúa y los jefes de las fases 2, 3, 4, 6 y 7 no los han vencido los robots: los ha visto el autor jugando, pero no a fondo.
- Ya no hay partida por turnos: START 2 es siempre a la vez.

## Código fuente

[`fuente/robocop`]({{REPO}}/tree/main/fuente/robocop): `robo2p.s`, `build.py` (se monta con tu propia ROM; necesita las binutils de 68000) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/robocop/NOTAS_JUEGO.md).
