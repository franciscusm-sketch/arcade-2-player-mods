# Pedírselo a una IA

Hace falta una IA que edite imágenes. Las hojas de estas páginas se redibujaron con ChatGPT. En el emulador, el botón **«Copiar instrucciones para la IA»** copia este mismo texto.

1. Exporta la hoja desde el emulador.
2. Súbela a la IA junto con las instrucciones.
3. Guarda el resultado en la carpeta [Remix](zx-remasterizar.html#las-carpetas-y-los-nombres) e impórtalo.

## Para una hoja de sprites

```text
{{PROMPT_HOJA}}
```

## Qué añadir según el caso

**Para fijar el estilo.** Cuanto más concreto, mejor:

```text
Estilo: ilustración de cómic de los años 80, luz desde arriba a la izquierda, colores vivos. El personaje de las casillas A6 a B7 es el protagonista: pelo castaño, gafas de sol y camiseta negra.
```

**Para corregir unas casillas** sin rehacer el resto:

```text
En la hoja que me has dado, las casillas B3 y C7 tienen otra ropa. Corrige sólo esas dos para que coincidan con B2. El resto de la imagen tiene que quedar idéntico, incluidas las tiras de cuadritos.
```

**Para un mapa,** que no lleva tiras:

```text
Redibuja este decorado de un juego de ZX Spectrum con más detalle, volumen y textura. Mantén la misma proporción de ancho y alto. Cada muro, plataforma, hueco y objeto tiene que quedar exactamente en su sitio y con su tamaño, porque el juego se va a dibujar encima. No añadas personajes ni objetos nuevos. Lo que es negro liso en el original sigue siendo negro.
```

**Si tienes una lámina de «referencia de estilo»,** súbela también:

```text
La segunda imagen enseña cómo se redibujaron otras partes de este mismo juego: a la izquierda el original y a la derecha el resultado. Usa el mismo estilo, los mismos materiales y los mismos colores.
```

## Consejos

- **Revisa las tiras.** Es lo que más estropean las IA. Al importar, el emulador te dice qué casillas no ha podido leer.
- **Si cambia el tamaño** pero conserva la proporción, el emulador intenta devolverla a su medida. Es mejor que no lo cambie.
- **Si pierde la transparencia,** el emulador quita el fondo cuando es de un color liso.
- **Con muchas casillas sale peor.** Si empieza a mezclar personajes, pídele que se concentre en unas filas y repite con las demás.
- **Pide otra versión en vez de insistir** si el estilo no te gusta. Los retoques sobre retoques van degradando la imagen.
