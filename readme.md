# Kiu Kiu Escape (prototipo v10 · versión 0.10.0)

**Estado:** lo de la 0.10.0 **no se ha ejecutado en Godot** (donde se programó no hay Godot). Pasó una
revisión estática y un simulador propio, sin gráficos, de las reglas del juego. Si sale un error, copia el texto
del panel **Depurador** (o una captura) y pásalo para corregirlo.

La numeración: la 0.9.1 fue el arreglo de las gallinas; esta es la **0.10.0**; el juego completo será la **1.0**.

## Lo nuevo de la 0.10.0

| Qué | Cómo quedó |
|---|---|
| Versión | Sale en el menú principal (`v0.10.0`). Está en `Game.VERSION` (`scripts/game.gd`) y en `project.godot` |
| Pausa | Pausa con **Música** y **Efectos** (de 20 en 20 %), **Volver al punto de control** (pide confirmación; no sale en el roguelite) y **Guardar rápido** |
| Guardado rápido | Solo en los capítulos de la campaña (ver abajo). **Es una lectura provisional de tu idea, revísala** |
| Pantalla | Opciones: **Pantalla completa** (también **F11**, donde sea) y **Tamaño de ventana** (640 x 360 hasta 1920 x 1080). Solo en compu |
| Velocidad del texto | Opciones: Lenta, Normal, Rápida o Instantánea. Vale para todos los cuadros de diálogo |
| Controles | Opciones > **Controles**: **Teclado** (las 8 teclas), **Mando** (A, B, botón 3 y pausa) y **Controles táctiles** en Auto, Sí o No |
| Táctil en compu | Con los controles táctiles en **Sí**, el mouse hace de dedo (joystick y botones). En un celular, todo igual que antes |
| Botón 3 en los mapas | **Cacarear** (Q o L, X o Y en control, botón X en móvil): la parvada se reúne a tu alrededor 4 segundos **sin que te muevas** y los guardias con oído reaccionan |
| Oído de los guardias | Opción nueva en el editor: **Sordo** (de fábrica: ni se entera), **Oye** (va a ver qué fue) u **Oye y te da una orden** (si el mapa tiene órdenes; si no, se porta como "Oye") |

**Guardado rápido, tal como lo entendí** (tu idea: "solo un quick save; la segunda vez se reinicia el capítulo, a menos que avance un poco más"):

1. En la pausa, **Guardar rápido** guarda tu **último checkpoint** del capítulo (no la posición exacta). Antes de pasar por un checkpoint no se puede.
2. Hay **uno solo**. Para guardar otra vez hay que **llegar a un checkpoint nuevo**.
3. Al abrir el juego, **Continuar (guardado rápido)** te deja en ese checkpoint. Solo sirve **una vez**.
4. Si vuelves a continuar **sin haber guardado otro**, el capítulo **empieza de nuevo** y el guardado se borra.
5. Al terminar el capítulo, o al empezar una partida nueva, se borra.

Funciona en: Cap. 4, Cap. 5, Cap. 6 (Camila), Cap. 6 (Pepe), el Camino (reloj) y el Jefe. No en mapas propios, casetas, viaje ni roguelite.

**El cacareo:** los números están al inicio de `scripts/niveles/mapa.gd` (`RADIO_CACAREO` 7 casillas, `ESPERA_CACAREO` 1.5 s, `REUNIDA` 4 s).
Cacarear llama la atención: un guardia que oye va al lugar y, si en el camino te ve, te persigue como siempre.
Si hay una pared entre una gallina y su lugar en el corro, esa gallina sigue tu rastro en vez de cruzar la pared.

**Lo que dejé para después** (necesita decisiones tuyas): ritmo y música propia en el reloj (P1: faltan tus tipos de computadora), desobediencia de
la parvada (P3: faltan los niveles), canciones (P9), las dificultades (C6: faltan vidas por dificultad y qué región/estado es cada nivel),
dónde esconderse (J3: va dentro de los mapas) y las placas de la parvada (J4: dependen de "esperen aquí", J1, que dejaste para después).

## Arreglo de la 0.9.1

Las gallinas que te siguen ahora **cruzan las puertas contigo**, al salir y al entrar a una caseta.

| Qué | Cómo quedó |
|---|---|
| Salir o entrar | Las libres van contigo. Las demás se quedan donde están |
| Caídas | Se quedan donde cayeron, aunque hayan nacido en otra caseta. Con un huevo se levantan y te siguen |
| Contador | Libres de entre **todas** las del nivel, casetas incluidas |
| La salida pide | "Todas" y "Al menos N" también cuentan las de adentro |
| Mapa 2D en una caseta | Van de paso: salen contigo |
| Casetas del Camino | También salen contigo y te siguen por el camino |

## Cómo abrirlo

1. Descarga **Godot 4.7** (versión estándar, no la de .NET).
2. Descomprime el zip.
3. En el gestor de proyectos: **Importar** y elige `project.godot`.
4. Espera a que importe los archivos y presiona **F5**.

## Lo nuevo de la v8

| Qué | Cómo quedó |
|---|---|
| Forma nueva de escribir guiones | `>` para las opciones y Tab para lo de adentro. Ya no hay llaves que cerrar |
| Preguntas anidadas | Un Tab más por cada nivel |
| Vueltas | `-> repite`, y lugares con nombre: `== nombre` y `-> nombre` |
| Condiciones | `? marca`, llaves, huevos, gallinas y número de plática |
| Memoria | `+ marca` se recuerda en todo el mapa |
| Editor de guion | Ventana con botones, colores, revisión por renglón y **Probar plática** |
| Textos con llaves | Se siguen entendiendo; hay botón para convertirlos |

Para probarlo: mapa **prueba de ramas**. Cómo se escribe: sección **Guiones**, más abajo.

## Lo nuevo de la v7

| Qué | Cómo quedó |
|---|---|
| Tamaño de las casetas | De fábrica 3 de ancho x 2 de fondo x 4 de alto. Cada una se ajusta en el editor |
| Forma | Con volumen: frente con puerta, costados y techo, armados con tu dibujo |
| Entrar | Por la puerta (el círculo azul al frente). Si la tapas, desde cualquier lado |
| Pisos | Hasta 5 por mapa 2.5D, también dentro de las casetas |
| Escaleras | Con Acción subes o bajas. Las gallinas que te siguen van contigo |

**Ojo con tus mapas anteriores:** las casetas ahora ocupan más. Si no hay espacio se achican solas, pero
pueden taparte un paso. El panel derecho del editor te avisa; baja el tamaño o muévelas.

## Lo nuevo de la v6

| Qué | Cómo quedó |
|---|---|
| Casetas de la historia | Se puede entrar a las del Camino y su interior se diseña en el editor |
| Casetas en tus mapas | Cada caseta nueva trae cuarto; doble clic para diseñarlo |
| Preguntas | Los diálogos aceptan opciones `{sí: ... }{no: ... }` |

## Lo nuevo de la v5

| Qué | Cómo quedó |
|---|---|
| Sin mouse | El juego se maneja con teclado o control. El mouse solo funciona en el editor de mapas |
| Intro | Pon tu canción como `assets/music/propias/intro.ogg` (o `.mp3` / `.wav`). Se brinca solo con A |
| Formulario | La gallina cambia de facciones y gestos según los parámetros |
| Texto | Sale letra por letra con un sonido por personaje. B lo muestra todo; A solo cuenta cuando ya terminó |
| Cinemáticas | A pasa de cuadro; mantener B las salta |
| Inventario | Barra abajo al centro. Ya no se carga nada sobre la cabeza |
| Escenas | Los personajes entran caminando, hacen gestos y hablan |
| Guardias | Cono de visión, sospecha, persecución, búsqueda y rodean obstáculos. Se les puede hablar |
| Smartwatch | Botón 3 lo abre. Con el picotazo, el botón 3 cambia entre cacareo y cruceta |
| Editor | Altura en 2D, opciones por personaje y guardia, casetas con interior |

### Expresiones y escenas

- En cualquier texto (en `textos.gd` o en el editor), empieza el cuadro con la cara entre corchetes:
  `[enojado] Texto`. Hay: `normal`, `feliz`, `triste`, `enojado`, `sorpresa`, `duda`, `amor`, `nervioso`.
- Retratos opcionales: `assets/retratos/<personaje>_<cara>.png` o `<personaje>.png` (48x48).
- Voces: `assets/sfx/voces/<personaje>.wav` (también `.ogg` o `.mp3`). Reemplaza el archivo para cambiarla.
  Quien no tenga archivo usa `otro.wav` con un tono propio.
- Escenas por código: función `escena(pasos)` en `scripts/mundo/nivel.gd`; ahí mismo está la lista de pasos.
  Ejemplos en `scripts/niveles/cap4.gd` y `cap5.gd`.
- Tiempos de la intro: agrega `"pausa": 4.0` a un cuadro de `ARRANQUE` en `textos.gd`.

## Mapas propios

Menú principal > **Mapas** > **Editor de mapas**. Se usa con mouse y teclado, en PC.

1. Elige **Nuevo 2.5D** (el RPG) o **Nuevo 2D** (el plataformero de la computadora).
2. Escoge una pieza a la izquierda y pinta. Cada pieza explica qué hace en el panel derecho.
3. Ponle nombre y presiona **PROBAR**. Al salir de la prueba regresas al editor.
4. Presiona **Guardar**. El archivo queda en `res://mapas`.

| Acción | Cómo |
|---|---|
| Pintar | Clic izquierdo (se puede arrastrar) |
| Borrar | Clic derecho |
| Mover la vista | Botón central, o las barras |
| Zoom | Ctrl + rueda, o los botones Zoom |
| Deshacer / Guardar / Salir | Ctrl+Z / Ctrl+S / Esc |
| Cambiar de piso | Re Pág / Av Pág, o la barra **Pisos** |
| Cambiar las opciones de una pieza ya puesta | Brocha **Elegir / editar** y clic en ella |

**Con qué puedes llenar un mapa 2.5D:** gallinas obedientes, caídas, con llave o bajo computadora; llaves y
huevos; puertas por color (grupos A a D); computadoras a tu medida (ver **Computadoras**); 3 tipos de guardia;
personajes y notas con tu texto; casetas con otro mapa adentro; escaleras y pisos; puntos de control; órdenes;
y lo que pide la salida.
**En un mapa 2D:** 10 bloques (3 son para tus dibujos), escaleras, pinchos, fichas y guardias. Ancho de 20 a 80
y alto de 10 a 40 (crece por arriba). En el panel del mapa eliges **A quién controlas** y el **Fondo**.

**A quién controlas:** se elige en el panel del mapa (cada interior tiene el suyo).

### Opciones por pieza

Haz clic en la pieza ya puesta (con su misma brocha o con **Elegir / editar**).

| Pieza | Opciones |
|---|---|
| Personaje | Dibujo, nombre, letrero de acción, texto, voz, entrada y qué pasa después de platicar |
| Nota | Nombre, letrero de acción, texto y voz |
| Guardia | Visión (1 a 8 casillas), actitud, **oído**, nombre, letrero, texto y voz. El quieto: hacia dónde mira |
| Caseta | Ancho, fondo, alto, letrero de acción e interior |
| Escalera | Grupo y letrero de acción |
| Computadora | Doble clic: tipo, formato de dificultad y todo lo suyo (ver **Computadoras**) |

- **Letrero de acción:** sale tal cual lo escribas (`Darle un beso a la camila`). Vacío: `Hablar con <nombre>`.
- **Texto:** cada renglón es un cuadro, en la misma caja de diálogo. Acepta guiones (ver **Guiones**).
- **Actitud:** persigue si te ve, solo si traes gallinas, o tranquilo.
- **Oído:** qué hace si cacareas (botón 3) a menos de 7 casillas, en su mismo piso: nada (sordo), va a ver qué fue
  (oye) o te da una orden (si el mapa tiene órdenes). Los mapas de antes quedan con todos sordos.
- A un guardia se le habla mientras patrulla, y solo si tiene texto o letrero.

### Casetas con interior

1. Pon una caseta: ya trae un cuarto en blanco.
2. **Doble clic** en ella para diseñarlo (con la brocha **Caseta** o **Elegir / editar**).
3. Editas adentro; **Volver afuera** (o Esc) regresa. **Guardar** guarda todo en el mismo archivo.
4. En el panel puedes **Cambiar a 2D (en blanco)**, **Usar un mapa guardado** o **Quitar interior** (queda de adorno).
5. **Copiar caseta** deja el pincel poniendo copias. **Pegar la caseta copiada** la mete en una que ya está puesta.
6. **Guardar interior aparte** lo deja como un mapa más de la lista.

En el juego: se entra con A frente a la puerta (se marca con un círculo azul). De un interior 2.5D se sale pisando
la salida; de uno 2D, con la meta o con B. Pasar por la puerta guarda un punto de control. Llaves, huevos y las
gallinas que te siguen pasan contigo, en los dos sentidos. Caben hasta 4 casetas una dentro de otra.
**PROBAR** estando adentro prueba solo ese interior.

### Tamaño de las casetas

La casilla donde pintas la caseta es el **centro del frente**: la caseta crece hacia los lados y hacia atrás, y la
puerta queda en la casilla de abajo. El editor sombrea en amarillo lo que llena.

| Medida | Rango | De fábrica |
|---|---|---|
| Ancho | 1, 3 o 5 casillas | 3 |
| Fondo (hacia atrás) | 1 a 4 casillas | 2 |
| Alto (solo cómo se ve) | 3 a 6 | 4 |

Solo llena piso vacío. Si algo estorba, se achica (primero de fondo, luego de ancho) y el panel lo avisa.
Cuando Kiu o un guardia pasan por detrás, la caseta se transparenta.

### Pisos y escaleras

1. Elige **Escalera que sube** y ponla. Se crea su par (**Escalera que baja**) en el piso de arriba, en la misma
   casilla o la libre más cercana. Si ese piso no existía, también se crea. Si arriba ya había una suelta, se
   une con esa.
2. Pasa de piso con la barra **Pisos** o con Re Pág / Av Pág y diseña como siempre.
3. **Calcar el de abajo** dibuja en gris lo sólido del piso inferior, para alinear.
4. El **grupo** (A a D) une las dos puntas: cambiarlo en una cambia su par. **Ir a su par** te lleva a la otra.
5. Presiona **PROBAR**: siempre empieza en el Piso 1, donde va el inicio.

| Detalle | Cómo funciona |
|---|---|
| Lo que ocupa | 2 casillas: la pintada (el pie) y la de atrás. Si no cabe, queda de 1 |
| Usarla | Acción junto a ella. Apareces en una casilla libre junto a su par |
| Gallinas | Las que te siguen suben y bajan contigo |
| Guardias | No usan escaleras. Los de otro piso esperan a que llegues |
| Punto de control | Se guarda solo al cambiar de piso |
| Salida | Puede estar en cualquier piso. Las gallinas se cuentan juntando todos los pisos y casetas |
| Tamaño y suelo | De cada piso. Nombre, música, salida, órdenes y demás son de todo el mapa |
| Órdenes | "Regresen a la entrada" solo sale en el Piso 1 |

Borrar una escalera deja suelta a su par; el editor lo avisa. **Quitar el de arriba** borra el último piso con
todo lo que tenga (Deshacer lo regresa). Caben 5 pisos y 4 escaleras que suban entre un piso y el siguiente.
Los mapas 2D no tienen pisos.

### Casetas de la historia

Las dos casetas del Camino (el nivel del smartwatch) tienen interior.

1. En el editor, botón **Casetas de la historia** (arriba a la derecha) y elige izquierda o derecha.
2. Diseña el cuarto y presiona **Guardar**. Queda en `mapas/historia/camino_1.json` o `camino_2.json`.
3. En el juego, acércate a la puerta y presiona A. Al salir apareces ahí y el nivel sigue donde iba.

Sin diseñar, adentro hay un cuarto vacío con su salida. Lo que juntes adentro no cambia la historia.
Para agregar casetas a otro nivel hay que tocar código (`scripts/mapas/historia.gd` y el script del nivel).

### Guiones: preguntas, vueltas y condiciones

En el texto de un personaje, nota, guardia o en "Al empezar":

```
Holis, quieres una patada?
> sí
    Ah bueno
    Pateo
> no -> repite
    Pego
    Pero ya en serio...
    No la quieres?
```

| Escribes | Qué hace |
|---|---|
| `> sí` | Opción de la pregunta de arriba |
| Tab | Lo que pasa solo con esa opción. Otro nivel de preguntas lleva otro Tab |
| `-> repite` | Vuelve a preguntar; el renglón de arriba es la nueva pregunta |
| `== nombre` / `-> nombre` | Nombra un lugar / brinca a él |
| `-> fin` / `-> cortar` | Termina / termina sin contar (no hay premio, se puede volver a hablar) |
| `+ marca` | Se recuerda algo |
| `? marca` / `? si no` | Pasa solo si se recuerda / si no |
| `> opción ? llave` | La opción solo sale si se cumple |

Se elige con arriba/abajo y A.

**Editor de guion:** botón **Abrir editor de guion (preguntas)** debajo de cualquier texto con diálogo.

| Parte | Qué hace |
|---|---|
| Botones de **Meter** | Ponen cada pieza en su renglón, con su Tab |
| Enter | Después de una opción o de un `?`, ya deja el Tab puesto |
| Abajo a la derecha | Errores (**MAL**) y avisos (**Ojo**) con número de renglón |
| **Probar plática** | La juegas ahí mismo, diciendo cuántas llaves, huevos y gallinas traes |
| **Reglas** | El resumen, sin salir de la ventana |
| **Listo** o Esc / Ctrl+S | Regresa al mapa / guarda el mapa sin cerrar la ventana |

Todas las reglas, con ejemplos: `mapas/LEEME.md`.

**Para ver qué tan vacío está:** el panel derecho cuenta las cosas que hay que hacer (total y por pantalla) y el
porcentaje de piso sin nada a 5 casillas o menos. **Zonas vacías: sí** las pinta de rojo. El marco blanco que sigue al
mouse es más o menos lo que se ve en pantalla. Esto solo mide cantidad: si es divertido se sabe jugándolo.

**Meter un mapa en la historia:** en **Aparece en la historia** elige el momento y guarda. Sale en ese punto de
la campaña, sin borrar capítulos. Si le falta algo para poderse terminar (renglones **FALTA**), no entra.

**Mapa 2D en una computadora:** en su taller (doble clic en ella) elige un mapa guardado, o pica **Diseñar su
propio mapa 2D aquí** y queda guardado dentro de esa computadora.

**La revisión es aproximada:** comprueba inicio, salida, camino, llaves, computadoras y escaleras. No revisa si
los guardias hacen imposible pasar, ni si un mapa 2D se puede saltar.

**Quién ve el editor:** aparece al correr desde Godot, no en la versión que publiques (release). Para dárselo
a quien juegue, pon `EDITOR_PARA_JUGADORAS = true` en `scripts/mapas/formato.gd`; en ese caso sus mapas se
guardan en `user://mapas`. Sigue necesitando mouse.

El formato de los archivos está en `mapas/LEEME.md`.

## Lo reciclado de tu prototipo anterior

Al reciclarlo (v3), la jugabilidad, el movimiento y los niveles 2.5D no cambiaron.

| Tuyo | Dónde quedó |
|---|---|
| Kiu blanco (`kiu_0/1/2`) | Kiu. Café, Negro y Dorado son **recolores** de tu dibujo |
| Gallina café (`walk`, `idle`) | Gallinas comunes, con animación al estar quietas |
| La misma, recolorada en gris | Gallos |
| `die.png` | Voltereta cuando cae una compañera; el cuadro de cresta rosa y ojos de X es la gallina inmóvil |
| `egg.png` | Objeto para revivir |
| Tilesets | Pared de ladrillo, tierra (con menos contraste), jaulas, bloques del plataformero y casetas en el camino. El pasto lo armé con tus verdes |
| Botón A | Botón táctil (y su versión hundida) e ícono de pista. La tecla E es tu botón gris con otra letra |
| `logo.png`, `menu.png` | Menú principal |
| Pixelify Sans | Fuente de todo el juego (el smartwatch conserva la suya) |
| `overworld.mp3`, `boss1.mp3` | Niveles de granja, camino y cinemáticas; jefe final |
| Cacareos, derrota, madera | Cacarear, perder, mensajes y botones |

**No entró:** nada de tu código ni diálogos viejos, `chinita mimmosa.png` / `icon.png` (no sé de quién son)
y los sonidos de disparo (aquí no se dispara).

Siguen siendo provisionales: personas, computadora, nota, hoja, cono, smartwatch, picotazo, dibujos del
arranque y cinemáticas, heno, madera, metal, vidrio, concreto, carretera, llave (nueva, `llave_0.png`) y las rolas `menu`, `piano`,
`sigilo` y `escape`.

**Antes de publicar:** revisa `CREDITOS.md` (derechos de las rolas de Suno y la firma del fondo del menú).

## Controles

| Acción | Teclado | Control | Móvil |
|---|---|---|---|
| Mover / elegir | WASD o flechas | Stick o cruceta | Joystick (izquierda) |
| **A** (botón 1): aceptar, interactuar, cacarear, saltar | E, Espacio, Enter o J | A | Botón A |
| **B** (botón 2): volver, salir, mostrar todo el texto | F, K, B o Retroceso | B | Botón B |
| **Botón 3:** cacarear (mapas), smartwatch, cruceta del reloj, reiniciar (mapa 2D y estados) | Q o L | X o Y | Botón X |
| Pausa | Esc o P | Start | Botón II |

Todo se puede cambiar en **Opciones > Controles** (Esc siempre pausa y la cruceta y el stick siempre mueven).
Si pones una tecla que ya tenía otra acción, se la quitas; si esa acción se queda sin teclas, recibe las que tú tenías.
En los menús siguen sirviendo las flechas, Enter y Espacio aunque cambies las teclas del juego. **F11:** pantalla completa.

El mouse solo funciona en el editor de mapas (y, con los controles táctiles en **Sí**, como dedo).

## Qué se juega

**Arranque:** dibujos pixelart de un color sobre negro con el texto avanzando abajo. Solo la A lo brinca (en celular, un toque).

**Historia:**

1. Cap. 2: formulario de parámetros del ave. Al incubar pregunta "¿Así está bien?" y, si dices que sí, interrumpe Louis Z.
2. Cinemáticas: nacimiento de Kiu y llegada de Camila.
3. Cap. 4: ocultar los 2 gallos y luego a Kiu en la jaula repleta de gallinas. Si lo escondes mal, pierdes.
4. Cap. 5: leer la nota, sacar gallos, enseñarle la nota a Pepe (con tiempo) y darle hoja a Kiu.
5. Cap. 6 (Camila): sigilo para llevar 3 aves a la oficina de Pepe.
6. Cap. 6 (Pepe): manejar la camioneta y detenerse en el punto medio.
7. Camino: smartwatch en pixelart (chats, tutorial de los 3 cacareos, app QWays) y herramienta de picotazo.
8. Viaje: 3 salas (Veracruz, Jalisco y Sinaloa), cada una con una computadora distinta.
9. **Sinaloa:** ahí termina el **any%**. Kiu decide quedarse o ir a patear a Ziegler.
10. **Jefe final (final verdadero):** hackear 3 computadoras para bajar su escudo, esquivando las ondas, y patearlo 3 veces.

**Mapas:** los que hagas con el editor, sueltos o metidos en la historia.

**Roguelite:** se abre al llegar a Sinaloa. 11 salas al azar, de Quintana Roo a Sonora, con órdenes, compañeras,
mejoras entre salas y una computadora de tipo al azar. El mundo se pausa mientras la usas.

## Computadoras

En el editor: pon la pieza **Computadora** y dale **doble clic** (o **Configurar**). Cada una tiene:

- **Tipo:** Mapa 2D, Cuestionario o Cambio de estados.
- **Grupo** (qué puertas abre), título y mensaje al resolver.
- **Formato de dificultad** y qué pasa si pierdes (se reintenta, o se pierde el nivel).

| Formato | Mapa 2D y cuestionario | Cambio de estados |
|---|---|---|
| Sin límite | Sin reloj ni vidas | Sin reloj ni límite de toques |
| Vidas | Tú eliges cuántas (1 a 9) | No aplica |
| Tiempo | 5 a 600 segundos | Igual |
| No la cagues | Tiempo y una sola vida | Tiempo y solo los toques de la mejor solución |
| Limitado | Tiempo y vidas que tú elijas | Tiempo y toques que tú elijas |

Con tiempo sale un reloj de arena que pasa de verde a rojo; los últimos 5 segundos se cuentan (`4.9s`).
Cada caída o reinicio a mano (2D), o cada respuesta mala (cuestionario), cuesta una vida.

| Tipo | Qué se configura | Archivo |
|---|---|---|
| Mapa 2D | Mapa guardado, al azar o propio; personaje y fondo | `scripts/ui/plataformero.gd` |
| Cuestionario | Tus preguntas (1 a 4 opciones, una o varias correctas), cuántas para pasar y el orden; o las del juego (seguridad, matemáticas, SQL) | `scripts/ui/preguntas.gd` |
| Cambio de estados | Ancho (1 a 8) y alto (1 a 6), de 2 a 6 estados con tu texto, cuál es la meta, y estado inicial al azar o el tuyo (picando casillas o como `[0,0,0,1,1,1,1,1,1]`) | `scripts/ui/terminal.gd` |

- En el cambio de estados cada toque avanza la casilla y sus vecinas (arriba, abajo, izquierda y derecha). El
  taller avisa si tu estado inicial no tiene solución y en cuántos toques se resuelve.
- **Probar esta computadora** la juega sola, con teclado o control (fuera del editor el mouse no hace nada):
  B la cierra y otra B regresa al editor.
- **Copiar computadora** deja el pincel poniendo copias de esa.
- **Escaleras en 2D:** se trepan con arriba y abajo, A salta desde ellas y la punta de arriba se puede pisar.
- **Tus fondos:** pon un PNG (por ejemplo 480 x 240) en `assets/plataforma/fondos` y sale en la lista.
- **Tus bloques:** cambia `mio1.png`, `mio2.png` y `mio3.png` en `assets/plataforma/bloques` (12 x 12).
- Los dibujos nuevos de fondos, bloques y escalera son provisionales. Los genera `herramientas/gen_v9.py`.
- **Las preguntas del juego** siguen en `scripts/preguntas_banco.gd`; ahí la primera opción es la correcta.
- Los 3 mapas 2D de fábrica siguen en `plataformero.gd`, lista `NIVELES`. El juego no revisa si un mapa 2D se
  puede saltar: pruébalo jugando.
- **Un tipo nuevo:** crea un script que herede de `computadora.gd`, súmalo en `scripts/ui/computadoras.gd` y en
  `TIPOS` de `scripts/mapas/compu.gd`; sus opciones y su parte del taller van en `compu.gd` y
  `scripts/pantallas/taller_compu.gd`.

## Pruebas rápidas (solo desde el editor)

Menú > Opciones > **Pruebas**: salta al arranque, formulario, smartwatch, viaje, Sinaloa, jefe o a cualquier
computadora. No guarda nada. Ahí mismo puedes abrir el roguelite sin pasar la historia.
Esa opción no aparece en el juego exportado.

## Requisitos del GDD

| Requisito | Cómo está |
|---|---|
| RPG pixelart 2.5D (mapa 3D, movimiento 2D) | Hecho en los niveles, con inventario. Todavía sin estadísticas ni experiencia |
| Entornos 100% 2D | Arranque, formulario, smartwatch y computadoras |
| Cutscene de arranque estilo Undertale | Hecha, con dibujos provisionales |
| Confirmación y diálogo de Louis Z. | Hechos |
| Varios tipos de computadora | 3 tipos configurables (los capítulos usan variantes de ellos) |
| Louis Z. como jefe final | Hecho; diálogos pendientes |
| Any% en Sinaloa y final verdadero | Hecho; textos de los finales pendientes |
| Roguelite se abre al llegar a Sinaloa | Hecho |
| Rescatar aves: directo, llave o computadora | Directo y computadora. La llave ya existe, **solo en mapas del editor** |
| Mapa extenso; jugar con Camila, Kiu y la camioneta | **Falta** el mapa extenso en los capítulos. En el editor, hasta 60 x 40 y eliges a quién controlas |
| Libertad de obedecer o desacatar | Cap. 4, Cap. 5, viaje, roguelite y mapas propios. Se cuenta, pero **aún no cambia la historia** |
| Compañeras que mueren y objetos que reviven | En el viaje, el roguelite y los mapas propios |
| Sprites propios en los botones táctiles | Listo: ver `assets/ui/LEEME_botones.txt` |
| Demo web con anuncios | Preset web y un espacio reservado. **No hay sistema de anuncios real** |
| Pago único y DLC | Solo pantallas de aviso. **No hay cobros** |
| Skins | 4 colores de tu Kiu |
| PC / móvil / consolas | Teclado, táctil y control. Falta exportar y probar en cada equipo |

## Cosas provisionales que te toca revisar

- La historia está en `scripts/textos.gd`: lo marcado `[TUYO]` sale de tus notas (a veces recortado),
  lo marcado `[PROV]` lo puse para que funcione y `[PENDIENTE]` está esperando tu texto.
- **Te faltan:** `JEFE_INTRO`, `JEFE_FIN`, `FINAL_ANY` y `FINAL_TRUE`. Hoy se ven entre corchetes.
- **Provisionales nuevos:** la frase "En Daisy Chicks, la obediencia es la clave.", la pregunta de Sinaloa,
  la frase de derrota, las salas del viaje (`VIAJE`) y todas las preguntas de `preguntas_banco.gd`.
- El diálogo de Louis Z. del formulario sale de tu comentario en el GDD.
- La pelea contra Ziegler (3 vidas, ondas, 3 patadas) es una propuesta mía. Los números están al inicio de `niveles/jefe.gd`.
- Las pistas y objetivos cortos están dentro de cada archivo de `scripts/niveles/` y `scripts/pantallas/`.
- La opción de **obedecer** en el Cap. 4 la agregué por el requisito de libertad del GDD.
- En el Cap. 5 la primera opción cuenta como obedecer y la segunda como desacatar; ambas llevan al mismo resultado.
- En el Cap. 6 se reutiliza la nota del Cap. 5, porque no hay otra escrita.
- La escena de Camila hablando con Pepe está como "pendiente".
- Del formulario, solo **consumo de alimento** afecta el juego (la velocidad de Kiu en el camino).
- Las reglas del roguelite (órdenes, puntos, mejoras) son una propuesta mía.
- La velocidad de los guardias en mapas propios es un número mío (al inicio de `niveles/mapa.gd`).
- **Nuevo en v5:** las entradas de Pepe y Camila, y las caras de cada escena en Cap. 4, 5 y 6.
- **Nuevo en v5:** qué facción cambia con cada parámetro del formulario (`ui/gallina_viva.gd`).
- **Nuevo en v5:** las voces y los dibujitos de emociones.
- **Nuevo en v8:** en el mapa `prueba_ramas.json`, el de las patadas es tu ejemplo; el nombre "Patadas", la
  taquera, el llavero y el texto de "Al empezar" son relleno mío para probar. Bórralo cuando no lo ocupes.
- **Nuevo en v7:** las caras de la caseta (`caseta_atras`, `caseta_frente`, `caseta_lado`, `caseta_techo`, sacadas
  de tu `caseta_0.png`), las escaleras, su sonido (`escalera.wav`) y las medidas de fábrica de las casetas.
- En el Cap. 6, `GUARDIAS_CAP6` (en `textos.gd`) tiene a Eduardo con tus dos líneas y 2 empleados sin texto.

- **Nuevo en 0.10:** el guardado rápido (lectura mía de tu idea), los números del cacareo, las velocidades del texto
  (20, 36, 60 y "instantánea") y los tamaños de ventana son propuestas mías. Los nombres de los botones del control están en `game.gd`.

## Detalles que vi en tus textos (los dejé tal cual)

- "Cozumel, QRO": Cozumel está en Quintana Roo (Q. Roo); QRO es Querétaro.
- "cacaraquea" y "Dejame" (sería "Déjame").
- "vió" y "dió" van sin tilde.
- El formulario deja elegir el sexo, pero la historia dice que "se determinó que era hembra" y Kiu es un enigma.

## Cambiar arte y música

Reemplaza los archivos **con el mismo nombre**:

- `assets/sprites/`: personajes y texturas. `_0`, `_1`, `_2`... son los cuadros de caminar;
  `_quieto_0`... los de estar parado (opcionales); `ave_cayendo_*` la voltereta.
  Kiu es de 32x32; si lo redibujas a otro tamaño, ajusta `MEDIDAS` en `scripts/mundo/actor.gd`.
- `assets/arranque/`: dibujos del arranque (160x80, **en blanco** sobre transparente; el color se pone en
  `COLOR_DIBUJO` de `pantallas/arranque.gd`).
- `assets/ui/`: logo, fondo del menú, botones, retrato de Louis Z. y smartwatch.
- `assets/plataforma/`: `bloque.png` (48x48), `pinchos.png` y `meta.png` (12x12).
- `assets/cinematicas/`: imágenes de las cinemáticas.
- `assets/music/` y `assets/sfx/`: qué archivo suena en cada caso está al inicio de `scripts/sonido.gd`
  (`PISTAS` y `EFECTOS`).

### Poner tu música

- Pon tu rola en `assets/music/propias/` con el nombre de la que reemplaza: `menu`, `piano`, `granja`, `sigilo`,
  `escape` o `jefe` (`.ogg`, `.mp3` o `.wav`). Gana sobre la original sin tocar código. Detalles en el
  `LEEME.txt` de esa carpeta.
- Desde LMMS conviene exportar en `.ogg` (44100 Hz).
- En el editor, cada mapa puede usar su propia rola.
- La canción de la intro se llama `intro`.
- Los sonidos de texto están en `assets/sfx/voces/` (los generó `herramientas/gen_v5.py`).

La carpeta `herramientas/` tiene los scripts que generaron o adaptaron el arte y el audio. Godot la ignora.
Ojo: si los vuelves a correr, sobrescriben lo que hayas reemplazado. Si corres los generadores viejos
(`gen_arte.py`, `gen_arte_v2.py`), corre al final `reciclar_arte.py` para recuperar tu arte.

## Falta definir

1. ¿Qué cambia en la historia si obedeces o desacatas?
2. La tercera forma de rescatar aves (quedó en blanco en el GDD).
3. ¿Qué se conserva entre partidas del roguelite?
4. ¿Qué incluye la demo y dónde se corta?

## Exportar

- **Web:** Proyecto > Exportar > preset **Web** (ya incluido). Godot pide instalar las plantillas de exportación.
  Para probarlo hay que servir la carpeta con un servidor web o subirlo a un sitio como itch.io.
- **Mapas:** el preset Web ya incluye `mapas/*.json`. En un preset nuevo, escribe eso en la pestaña de recursos,
  en el filtro para archivos que no son recursos. Antes de publicar, borra los mapas de prueba.
- **PC:** agrega un preset de Windows, Linux o macOS.
- **Android:** necesita JDK y Android SDK; sigue la guía oficial de exportación de Godot.
- **iOS:** necesita una Mac y cuenta de desarrollador de Apple.
- **Consolas (Xbox, Switch, PlayStation):** Godot no exporta directo. Se necesita programa de desarrollador
  del fabricante y un servicio o empresa de portabilidad.
