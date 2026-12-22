# RoboCop

**Data East, 1988** · set `robocop` (World, rev. 4) · 68000 a 10 MHz + HuC6280 · versión del 21-12-2026

Dos RoboCop a la vez; el segundo, dorado.

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/42g7b3zj9ZU?start=124" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=42g7b3zj9ZU&t=124s">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![RoboCop a dos](img/robocop/a_dos.png) | ![RoboCop a dos](img/robocop/a_dos_3.png) |

## Cómo se juega a dos

- **START 2** con 2 créditos: los dos. En partida, el START del que falta le mete por 1 crédito, junto al compañero y con inmunidad.
- Energía, arma, munición, puntos y marcador de cada uno (J1 a la izquierda, J2 a la derecha).
- Si muere uno, el otro sigue sin tocar la música ni la fase. GAME OVER solo cuando caen los dos; cada uno firma su récord.
- Los textos se saltan con el botón de cualquiera. A dos pone READY? sin PLAYER 1.
- **Bonus de tiro con dos miras**, aciertos en común y premio para los dos.
- Si alguien se queda fuera por arriba o por abajo 1,6 s (ascensores), se reúne con el otro.

## Lo interesante

- **La "protección" ayudó.** Un segundo procesador (HuC6280) le dice al 68000 qué rutinas ejecutar en cada vuelta, con índices a una tabla. Cambiar punteros de esa tabla es el gancho ideal: una de las entradas era un `rts` libre.
- El HuC6280 también comprueba las balas enemigas contra el jugador. Para el jugador 2 se repite esa cuenta en el 68000 con las mismas tablas.
- **Paleta prestada en cada fotograma:** la paleta de J2 se elige entre las que ningún otro sprite está usando en ese momento y se devuelve al soltarla. La primera opción era la del ED-209, el jefe de la fase 1.
- El bucle principal espera 2 interrupciones por vuelta: sobra procesador.

## Límites

- Al volver a entrar, el jugador conserva sus puntos.
- La grúa y los jefes de las fases 2, 3, 4, 6 y 7 no los ha vencido el robot de prueba: es lo primero que hay que mirar jugando.

## Código fuente

[`fuente/robocop`]({{REPO}}/tree/main/fuente/robocop): `robo2p.s`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/robocop/NOTAS_JUEGO.md).
