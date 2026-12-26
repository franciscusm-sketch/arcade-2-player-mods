# Resolver problemas

Empieza por arriba y sigue las flechas. Si la respuesta es «no», haz lo que pone a la derecha y vuelve a mirar.

<div class="ancho" markdown="1">
![Diagrama para resolver problemas](img/zx-clash/problemas.svg)
</div>

## Problemas de imagen

| Qué ves | Qué hacer |
|---|---|
| **Un personaje parado se queda en el decorado** | Se corrige solo cuando se mueve. Si no, «Quedan manchas o restos». |
| **Se pintan dos personajes a la vez** | Comparten memoria. Púlsalo y marca «Pintar sólo lo que he pulsado». |
| **Colorea al protagonista equivocado** | Pulsa sobre el tuyo y elige «Es el protagonista». |
| **Colorea trozos de decorado** | Método 3, versión «Sin explorar». |
| **Desaparece decorado** | Si usas el método 2, elige «Sólo pequeños» o vuelve al 1. |
| **Personajes cortados o que parpadean** | En «Controles y máquina», cambia «Captura de vídeo» a «Al final del fotograma». |

## Problemas al exportar

| Qué pasa | Qué hacer |
|---|---|
| **«Todavía no reconozco ninguna pose»** | Juega más. Si sigue igual, ese juego [no se puede remasterizar](zx-usar.html#que-juegos-funcionan-mejor) por ahora. |
| **Faltan posturas** | Sólo salen las que han aparecido en pantalla. |
| **Las imágenes van a Descargas** | Sólo Chrome y Edge permiten elegir carpeta. |
| **El mapa sale en varios trozos** | Pasa cuando se corta la partida o el juego salta de sitio. Recorre el nivel de una vez. |
| **El mapa tiene restos de personajes** | Vuelve a pasar por ese sitio cuando esté vacío. |

## Problemas al importar

| Qué pasa | Qué hacer |
|---|---|
| **«No reconozco esa hoja»** | Ha cambiado de tamaño o las tiras están estropeadas. Pide otra versión con las [instrucciones](zx-prompt.html). |
| **«No se han podido leer: B3, C7»** | Sus tiras están dañadas. Copia esas tiras del original encima con cualquier editor de imágenes. |
| **«Aún no encuentro dónde encaja»** | El mapa se guarda y se coloca solo cuando llegues a ese sitio. |
| **Hay sprites sin redibujar en el juego** | Esa postura no estaba en la hoja. Exporta otra vez: saldrá junto a las que ya tienes. |

## Va lento

- Quita «Comparar con el original» y, si no los usas, pon «Personajes» en «Como en el juego».
- Cierra «Ver todos los filtros a la vez»: hace funcionar todos a la vez.
- **¿Iba bien y se ha ido frenando?** Se ha corregido una causa: el emulador guardaba el mismo mapa una y otra vez, por ejemplo al dejar el juego en su demostración. Si te sigue pasando, dime con qué juego y cuánto tiempo llevabas.

Si nada funciona, **[cuéntamelo]({{ISSUE}})**: qué juego es, en qué momento pasa, qué método usabas y, si puedes, una captura.
