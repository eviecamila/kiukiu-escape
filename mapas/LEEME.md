# Tus mapas

Cada archivo `.json` de esta carpeta es un mapa. Lo normal es hacerlos con el editor
(menú **Mapas > Editor de mapas**). Esto es por si quieres revisarlos o editarlos a mano.

`prueba_de_piezas.json`, `prueba_2d.json`, `prueba_preguntas.json` y `prueba_ramas.json` son solo para
probar que todo funciona. Bórralos cuando ya no los ocupes.

La subcarpeta `historia/` aparece cuando diseñas una caseta de la historia en el editor.

## Formato

| Campo | Qué es |
|---|---|
| `nombre` | Como aparece en la lista |
| `modo` | `sala` (2.5D) o `plataforma` (2D) |
| `filas` | Una letra por casilla; todos los renglones miden lo mismo |
| `datos` | Opciones por casilla, con llave `"x,y"` (se cuenta desde 0) |
| `jugador` | A quién controlas (vacío = Kiu en `sala`, el científico en `plataforma`) |
| `fondo` | Solo `plataforma`: fondo (vacío = rejilla) |
| `piso` | `piso_tierra`, `piso_concreto` o `piso_pasto` |
| `musica` | Archivo dentro de `assets/music` |
| `objetivo` | Texto en pantalla (vacío = uno automático) |
| `intro` | Diálogo al empezar; cada renglón es un cuadro, como `Nombre: texto`. Acepta guiones |
| `salida` | Gallinas que pide la salida (`-1` = todas). Cuentan también las de adentro de las casetas |
| `ordenes` | `true` para que salgan órdenes |
| `momento` | Dónde entra en la historia (vacío = solo en Mapas) |
| `plantas` | Solo `sala`: los pisos de arriba, en orden. Cada uno con `filas`, `datos` y `piso`. Hasta 4 (5 pisos en total) |

## Guiones: preguntas, vueltas y condiciones

Sirven en el texto de personajes, notas y guardias, y en "Al empezar". Lo más cómodo es escribirlos con el
botón **Abrir editor de guion (preguntas)** del editor de mapas.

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

Con **sí**: dice "Ah bueno", "Pateo" y termina. Con **no**: dice "Pego", "Pero ya en serio..." y vuelve a
preguntar con "No la quieres?", con las mismas opciones, hasta que digas que sí.

### Lo básico

| Escribes | Qué hace |
|---|---|
| Un renglón | Un cuadro de diálogo. `[feliz] texto` pone la cara |
| `> sí` | Opción de la pregunta, que es el renglón justo arriba |
| Renglones con Tab debajo de la opción | Pasan solo si eliges esa opción |
| Un renglón sin Tab después de las opciones | Pasa elijas lo que elijas |
| `# nota` | Comentario para ti; no sale en el juego |
| `Nombre: texto` | Solo en "Al empezar": quién habla (sin nombre, es Narración) |

El Tab es la tecla Tab (4 espacios valen igual). Las opciones pueden ir pegadas al margen de su pregunta o con
un Tab debajo de ella. Pueden ser las que quieras, con cualquier nombre; con más de 4 se tapa la pantalla.

### Preguntas dentro de preguntas

Cada nivel lleva un Tab más. Al acabar lo de adentro, sigue lo que esté en el nivel de afuera.

```
Quieres un taco?
> sí
    Va. Con salsa?
    > sí
        Fierro, con todo.
    > no
        Va, sin salsa.
    Aquí tienes tu taco.
> no
    Ni modo.
Que te vaya bien.
```

### Vueltas y brincos

| Escribes | Qué hace |
|---|---|
| `-> repite` | Vuelve a preguntar con las mismas opciones. Solo dentro de una opción |
| El renglón justo arriba de `-> repite` | Es la pregunta de esa vuelta. Si no hay renglón, sale la original |
| `> no -> repite` | La flecha junto a la opción pasa **al final** de lo que lleve adentro |
| `== nombre` | Le pone nombre a un lugar del guion |
| `-> nombre` | Brinca a ese lugar |
| `-> fin` | Termina la plática |
| `-> cortar` | Termina **sin contar**: no pasa "Después de platicar" y se puede volver a hablar |

Para decir algo y luego repetir la pregunta **original**, usa un nombre:

```
== patada
Holis, quieres una patada?
> sí
    Fierro
> no
    Pego
    -> patada
```

Si una vuelta no tiene salida, el editor lo marca como error. En el juego, si ya no hay forma de salir, la
plática se corta sola (como `-> cortar`) para que nadie se quede atorado.

### Memoria y condiciones

| Escribes | Qué hace |
|---|---|
| `+ salsa` | Pone la marca "salsa": se recuerda |
| `+ no salsa` | Borra la marca |
| `? salsa` | Lo que va con Tab debajo pasa solo si está la marca |
| `? si no` | Justo después de un bloque `?`: lo que pasa si no se cumplió |
| `? no salsa` | Si **no** está la marca |
| `> opción ? salsa` | La opción solo aparece si se cumple |
| `> opción ? salsa -> repite` | Primero la condición, luego la flecha |
| `? salsa -> nombre` | Si se cumple, brinca |
| `? llave y no pagado` | Con `y` deben cumplirse todas |

Además de tus marcas se puede revisar:

| Condición | Se cumple si |
|---|---|
| `llave` o `llave 2` | Traes al menos esas llaves |
| `huevo` o `huevo 2` | Traes al menos esos huevos |
| `gallinas 3` | Te van siguiendo al menos esas gallinas |
| `veces 2` | Es la segunda plática con ese personaje, o una posterior (las cortadas también cuentan) |

- Esas palabras no sirven como nombre de marca.
- Llaves, huevos y gallinas solo se cuentan en mapas del editor y dentro de las casetas (en los guiones de los
  capítulos valen 0). Las gallinas que te siguen cruzan las puertas contigo, así que adentro también cuentan.
- Las marcas valen en todo el mapa (pisos y casetas incluidos) o en todo el capítulo. El punto de control las
  guarda. Al empezar otra partida se borran.
- Si ninguna opción cumple su condición, la pregunta sale como un renglón normal.
- Preguntar no cobra: `? llave` revisa que la traigas, no te la quita.

```
? veces 2
    Otra vez tú.
? si no
    Buenas.
```

### Casos raros

| Quieres decir | Escribe |
|---|---|
| Un renglón que empieza con `>`, `->`, `==`, `?` o `+` | `\` al principio |
| Un `#` después de un espacio | `\#` (con número pegado, como `#1`, no hace falta) |
| Caritas como `>:v` o `>.<` | Tal cual: no se toman como opción |

### Los guiones con llaves de antes

`{sí: ... }{no: ... }` se sigue entendiendo igual. Si un texto usa llaves, todo ese texto se lee a la manera de
antes. El botón **Convertir llaves a la forma nueva** lo reescribe, y Ctrl+Z lo regresa.

## Letras de un mapa 2.5D

| Letra | Pieza | Letra | Pieza |
|---|---|---|---|
| `.` | Piso | `k` | Llave |
| `P` | Inicio de Kiu | `L` | Puerta con llave |
| `S` | Salida | `Q` | Gallina bajo llave |
| `#` | Pared | `c` | Computadora |
| `J` | Jaulas | `D` | Puerta de compu |
| `H` | Heno | `K` | Gallina bajo compu |
| `M` | Madera | `h` | Guardia de lado |
| `T` | Metal | `v` | Guardia vertical |
| `C` | Caseta | `q` | Guardia quieto |
| `g` | Gallina obediente | `n` | Personaje |
| `x` | Gallina caída | `!` | Nota |
| `r` | Huevo (revive) | `*` | Punto de control |
| `U` | Escalera que sube | `B` | Escalera que baja |

Tamaño: de 10 x 8 a 60 x 40.

## Letras de un mapa 2D

| Letra | Pieza | Letra | Pieza |
|---|---|---|---|
| `.` | Aire | `W` | Bloque de madera |
| `P` | Inicio | `A` | Bloque de metal |
| `M` | Meta | `H` | Bloque de heno |
| `#` | Ladrillo gris | `1` `2` `3` | Tus bloques |
| `R` | Ladrillo rojo | `E` | Escalera |
| `T` | Pasto | `^` | Pinchos |
| `D` | Tierra | `o` | Ficha (hay que juntarlas todas) |
|  |  | `G` | Guardia |

Alto: de 10 a 40. Ancho: de 20 a 80. Además de las letras, un mapa 2D acepta `jugador` y `fondo`
(el nombre de un PNG de `assets/plataforma/fondos`; vacío = rejilla).

## Opciones en `datos`

| Pieza | Opciones |
|---|---|
| `c` | Ver **Computadoras** |
| `D`, `K` | `grupo` |
| `n` | `figura`, `quien`, `interaccion`, `texto`, `voz`, `entrada` (`no`, `inicio`, `cerca`), `despues` (`nada`, `llave`, `huevo`, `grupo`, `irse`), `grupo` |
| `!` | `quien`, `interaccion`, `texto`, `voz` |
| `h`, `v` | `quien`, `interaccion`, `texto`, `voz`, `vision` (1 a 8), `actitud` (`persigue`, `gallinas`, `tranquilo`), `oido` (`sordo`, `oye`, `ordena`) |
| `q` | Lo de `h` y `v`, más `mira` (`abajo`, `arriba`, `izquierda`, `derecha`) |
| `C` | `interaccion`, `dentro` (un mapa completo, con este mismo formato; vacío = solo decoración), `ancho` (1, 3 o 5), `profundidad` (1 a 4), `alto` (3 a 6) |
| `U`, `B` | `grupo` (A a D), `interaccion` |

**`oido`** es lo que hace el guardia cuando el jugador cacarea (botón 3) a menos de 7 casillas y en su mismo piso:
`sordo` (de fábrica, no se entera), `oye` (va a ver qué fue y, si te ve, te persigue) u `ordena` (te da una orden, solo si el
mapa tiene `ordenes`; si no, se porta como `oye`). Si falta, vale `sordo`.

## Computadoras

Lo cómodo es el taller del editor (doble clic en la computadora). En `datos`:

| Opción | Qué es |
|---|---|
| `grupo` | `A` a `D` |
| `tipo` | `plataforma`, `cuestionario` o `estados` |
| `titulo`, `mensaje` | Texto arriba y texto al resolver (vacío = el de siempre) |
| `reto` | `libre`, `vidas`, `tiempo`, `perfecto` (No la cagues) o `limitado` |
| `vidas`, `segundos`, `movimientos` | Los límites que use el reto |
| `al_perder` | `reintentar` o `nivel` (se regresa al punto de control) |
| `nivel` | Dificultad: mapa 2D al azar (1 a 3) o casillas que se revuelven |
| `mapa`, `dentro` | Mapa 2D: archivo guardado, o un mapa propio completo |
| `personaje`, `fondo` | Mandan sobre los del mapa 2D |
| `banco` | Cuestionario: vacío = tus preguntas; `preguntas`, `mate` o `sql` = las del juego |
| `preguntas` | Lista de `{"p": "¿...?", "ops": ["a", "b"], "bien": [0]}` (1 a 4 opciones; `bien` cuenta desde 0) |
| `pasar`, `orden`, `revolver` | Correctas para pasar (0 = todas), `fijo` o `azar`, y si se revuelven las opciones |
| `columnas`, `renglones` | Cambio de estados: tamaño (hasta 8 x 6) |
| `estados`, `meta` | Nombres (2 a 6) y cuál gana (número, desde 0) |
| `al_azar`, `inicial` | `false` + lista como `[0,0,0,1,1,1,1,1,1]` para empezar así |

Las computadoras de antes (`modulos`, `preguntas`, `mate`, `sql`) se convierten solas al abrir el mapa.

## Pisos y escaleras

- El Piso 1 es el mapa mismo; los demás van en `plantas`. El inicio (`P`) solo va en el Piso 1.
- La `U` de un piso se une con la `B` **del mismo grupo** en el piso de arriba. No importa que estén en
  casillas distintas.
- La escalera ocupa su casilla y la de arriba en el dibujo del mapa (hacia el fondo). Se llega a una casilla
  libre junto a la pareja, de preferencia la de abajo.
- Sin pareja, la escalera sale en el juego pero no lleva a ningún lado.
- Los renglones de un mismo piso miden lo mismo; cada piso puede tener otro tamaño.

## Casetas

- La casilla `C` es el centro del frente: la caseta ocupa `ancho` x `profundidad` casillas hacia los lados y
  hacia atrás, solo sobre piso vacío (si no cabe, se achica). La puerta es la casilla de abajo.
- Un mapa viejo sin esas medidas usa ancho 3, profundidad 2 y alto 4.
- En el editor, cada caseta nueva ya trae un cuarto en blanco. **Doble clic** en ella para diseñarlo
  (con la brocha **Caseta** o **Elegir / editar**). `Esc` o **Volver afuera** para salir.
- **Casetas de la historia** (arriba a la derecha) abre los interiores del Camino. Diseña, **Guardar**,
  y así sale en el juego. Se guardan en `mapas/historia/camino_1.json` y `camino_2.json`.
- En un interior 2.5D la zona verde regresa afuera. En 2D, la meta o B.
