extends RefCounted
## TODOS los textos de historia viven aquí para que los edites en un solo lugar.
## [TUYO]  = copiado de tus notas del Acto I (a veces recortado, sin reescribir).
## [PROV]  = provisional, lo puse para que el juego funcione. Cámbialo a tu gusto.

const TITULO = "Kiu Kiu Escape"

# [TUYO] parámetros del formulario del Cap. 2
const PARAMETROS = {
	"sexo": ["macho", "hembra"],
	"rol": ["ponedora", "reproductora", "carne"],
	"personalidad": ["amorosa", "protectora", "defensora", "hostil", "depresiva"],
}

# Arranque (lore público, sin spoilers). [TUYO] recortado de tus notas; [PROV] lo mío.
# Para cuadrarlo con tu canción, puedes agregar "pausa": 4.0 a cualquier cuadro
# (segundos que se queda cuando su texto ya salió; si no pones nada son 2.8).
const ARRANQUE = [
	# [TUYO]
	{"img": "fabrica", "texto": "En el año 202X, el avance de Ziegler ha dado mejoras en la industria agropecuaria, y ha optimizado la producción de huevo y pollo,"},
	{"img": "genetica", "texto": "todo gracias a la modificación genética que facilitaba el sexado de aves, y la obediencia de las mismas que hacían las labores de alimentación y logística más sencillas."},
	{"img": "daisy", "texto": "Daisy Chicks S. A. de C. V., una empresa con granjas de crianza y producción de huevo, ubicada en la isla de Cozumel."},
	{"img": "camila", "texto": "Camila fue contratada por Daisy Chicks en 203X."},
	# [PROV] sale de la intención del GDD
	{"img": "obedece", "texto": "En Daisy Chicks, la obediencia es la clave."},
]

# Formulario del ave. [PROV] diálogo tomado de tu comentario en el GDD ("o algo similar")
const FORM_PREGUNTA = "¿Así está bien?"
const FORM_LOUIS = ["Louis Z.", "¿Creíste tener libre albedrío? Pues estás mal, yo, Louis Z., mando aquí."]

const CINES = {
	"cine_destino": [
		# [TUYO]
		{"img": "trailer", "texto": "Kiu aprendió lo básico para utilizar su smartwatch brindado por Pepe y Camila, ahora tiene un nuevo destino por completar: Llegar a Obregón Sonora a derrocar a Louis Ziegler, el tirano que convirtió a todas sus amigas en esclavas obedientes."},
	],
	"cine_nacimiento": [
		# [TUYO]
		{"img": "incubadora", "texto": "En el año 202X, en la incubadora industrial La Gallinita Voladora S.A. de C. V., ubicada en Obregón, Sonora (matriz del imperio de Ziegler), nace Kiu."},
		{"img": "trailer", "texto": "Cuando Kiu nació, pasó por bastantes filtros de calidad, y se determinó que era hembra y estaba en buen estado de salud. Se seleccionó y asignó a una caja (de varias), para el largo y traumático viaje."},
		{"img": "yate", "texto": "Daisy Chicks S. A. de C. V., una empresa con granjas de crianza y producción de huevo, ubicada en la isla de Cozumel, QRO."},
		{"img": "jaulas", "texto": "Kiu buscaba a su mamá, pero nunca supo dónde estaba, así que compartió toda su etapa inicial con sus 19 compañeras (más pollos), y conectó a Karen como su mamá."},
	],
	"cine_camila": [
		# [TUYO]
		{"img": "camila_pepe", "texto": "Camila fue contratada por Daisy Chicks en 203X. Meses después de que llegara Kiu, comenzó su trabajo bajo el nombre legal que fue asignado en su acta (es mujer trans)."},
		# [PROV] escena todavía sin escribir en tus notas + [TUYO] resultado
		{"img": "camila_pepe", "texto": "[Escena pendiente: conversación de Camila con Pepe Peña]\nPepe lo tomó a bien y le ofreció su apoyo."},
		{"img": "manual", "texto": "Pepe Peña, el encargado de la granja, dio una plática de inducción sobre la gestión de la mortalidad y la eficiencia de la granja."},
		{"img": "hospital", "texto": "Esta plática impactó profundamente a Camila. A su regreso, se sintió doblemente comprometida a proteger a Kiu y a las demás gallinas."},
	],
}

# ---------------- Cap. 4
const CAP4_INTRO = [
	# [TUYO]
	["Narración", "Tres semanas después, Pepe Peña hizo una inspección y detectó que habían aves macho y muchas gallinas enfermas."],
	["Narración", "Pepe, siguiendo las órdenes de los directivos, da la orden a los empleados de retirar los gallos (incluyendo a Kiu)."],
]
const CAP4_DECIDE = "Camila ya lleva 2 gallos en la mano. Recuerda la charla..."  # [PROV]
const CAP4_OPCIONES = ["Obedecer: llevarlos a la jaula de descarte", "Desacatar: esconderlos"]  # [PROV]
const CAP4_CIERRE = [
	# [TUYO]
	["Narración", "Pepe habló seriamente con Camila sobre ese hecho, y Camila le dijo que Kiu es un gallo especial, que no merece morir así nomás."],
	["Narración", "Pepe dijo que no hay excepciones. Camila, con impotencia de por medio, tuvo que regresar los gallos a la jaula mencionada."],
]
const CAP4_ERROR = "Escondiste a Kiu donde no era."  # [PROV]

# ---------------- Cap. 5
const CAP5_INTRO = [
	# [TUYO]
	["Narración", "Un día antes de la ejecución, Kiu, en un acto de supervivencia y resistencia, desarrolló una habilidad única."],
	["Narración", "Al día siguiente, Camila entró temprano a trabajar y encontró un mensaje abajo de la jaula de Kiu."],
]
const NOTA_KIU = "Sca nos de aki camilla"  # [TUYO]
const CAP5_PEPE = [
	# [TUYO]
	["Narración", "Pepe también había llegado temprano, y vió a Camila desacatando las órdenes de los directivos."],
	["Narración", "Le dijo que si no encontraba un motivo válido para sacar esos gallos, estaba despedida."],
]
const CAP5_RISA = "Pepe, al ver esta hoja, se rió, cuestionando su cordura."  # [TUYO]
const CAP5_PREGUNTA = "Camila le dió a Kiu una pluma y papel."  # [TUYO]
const CAP5_OPCIONES = [  # [TUYO]
	"Kiu, escribe que no te maten, por favor, el jefe anda enojado",
	"Escríbele ‘estupido’ al jefe, que vea que no te vas a dejar fácil",
]
const CAP5_CIERRE = [  # [TUYO]
	["Kiu (en papel)", "nome mates xfa :("],
	["Narración", "Pepe vió que Kiu escribió la hoja, y se percató que Kiu tenía inteligencia y habilidades sobrenaturales."],
	["Narración", "Pepe, quien profesaba la obediencia, se volvió un protector secreto."],
]
const CAP5_ERROR = "Tardaste demasiado: Pepe sacrifica los gallos."  # [TUYO] adaptado

# ---------------- Cap. 6
const CAP6_INTRO = [  # [TUYO]
	["Narración", "Un día después, los directivos le propusieron a Pepe dar un seminario en una primaria. Pepe vió la oportunidad perfecta y accedió."],
	["Narración", "El plan: una caja con una gallina muerta, a Kiu y otra gallina, llevada a la oficina de Pepe de forma oculta."],
]
const CAP6_OFICINA = [  # [TUYO]
	["Narración", "Pepe metió todo en una caja, pero la gallina muerta fue resguardada en una bolsa aparte."],
]
const CAP6_VISTA = "Te vieron llevando las aves."  # [PROV]
## Empleados del Cap. 6: lo que dicen si les hablas (un cuadro por línea).
## En el mismo orden en que patrullan. Sin líneas, no se les puede hablar.
## Para meter preguntas, cambia la lista por un texto entre tres comillas,
## con el formato de mapas/guion.gd ({sí: ... }{no: ... }).
const GUARDIAS_CAP6 = [
	{"nombre": "Eduardo", "lineas": ["hola, camila", "Espero que no hagas nada irrelevante, va?"]},  # [TUYO]
	{"nombre": "Empleado", "lineas": []},  # [PENDIENTE]
	{"nombre": "Empleado", "lineas": []},  # [PENDIENTE]
]
const CAP6_PEPE_INTRO = "Pepe maneja, Camila va de copiloto y atrás va la caja. Detente en el punto medio para liberar a Kiu."  # [PROV]
const CAP6_CIERRE = [  # [TUYO]
	["Narración", "En el viaje a la escuela, Pepe liberó a Kiu a medio camino, y lo dota de un smartwatch diseñado para aves."],
	["Narración", "Continuó su camino, dió su plática con los niños de la primaria, y al volver, metió la gallina muerta a la caja."],
	["Narración", "El jefe abre la caja, se enoja por la muerte de la gallina, y suspende a Pepe por 2 días."],
]

# ---------------- Smartwatch (mensajes [TUYOS], tal cual)
const PERDIDO = "Kiu se sentía perdido porque no sabía a donde llegar exactamente, y el smartwatch simplemente no venía con instrucciones."
const CHAT_PEPE = [
	"Kiu, no te alarmes, tienes que ir hacia Obregón, yo confío en tus habilidades, porque eres un ser muy inteligente.",
	"Para saber a donde llegar, entra a tu interfaz, y busca la aplicación de mapas (QWays), aquí sabrás donde estás y a dónde ir, mucha suerte y no confíes en nadie.",
]
const CHAT_CAMILA = [
	"Dejame adivinar… ¿Te perdiste? No te preocupes Kiu, te voy a enseñar a moverte por medio de tu reloj.",
	"Para presionar en un lugar, simplemente cacaraquea 3 veces, el primer cacareo es la posición horizontal, el segundo es la posición vertical, y el tercero es para confirmar.",
	"Si te equivocaste, no pasa nada, simplemente deja pasar 2 segundos de inactividad y se cancelará la entrada.",
]
const CHAT_CAMILA_2 = "Con esto dicho, quiero que entres a la aplicación de mapas, y sepas como llegar. Existe una herramienta que te permite presionar la pantalla directamente, espero que la encuentres. Mucha suerte Kiu."
# Coordenadas dentro del mapa de 220x160 [PROV]
const DESTINOS = {"Cozumel": Vector2(206, 108), "Veracruz": Vector2(142, 114),
	"Guadalajara": Vector2(96, 102), "Obregón": Vector2(52, 50)}

# ---------------- Roguelite [PROV] (los estados siguen tu idea "cada nivel es un estado")
const ESTADOS = ["Quintana Roo", "Campeche", "Tabasco", "Veracruz", "Puebla", "Estado de México",
	"Michoacán", "Jalisco", "Nayarit", "Sinaloa", "Sonora"]
const ORDEN_QUIETOS = "¡Quietos todos!"
const ORDEN_ENTRADA = "¡Regresen a la entrada!"

# ---------------- Viaje de la historia, decisión en Sinaloa y jefe final
# [PROV] salas del viaje (posición del estado en ESTADOS) y computadora de cada una
const VIAJE = [
	{"estado": 3, "compu": "preguntas"},
	{"estado": 7, "compu": "sql"},
	{"estado": 9, "compu": "plataforma"},
]
const SINALOA_PREGUNTA = "Kiu llegó a Sinaloa. ¿Se queda aquí o va a patear a Ziegler?"  # [PROV]
const SINALOA_OPCIONES = ["Quedarse en Sinaloa", "Ir a patear a Ziegler"]  # [TUYO]
# [PENDIENTE] escribe aquí tus textos
const JEFE_INTRO = [["Louis Z.", "[Diálogo pendiente: Louis Z. recibe a Kiu]"]]
const JEFE_FIN = [["Louis Z.", "[Diálogo pendiente: Louis Z. es derrotado]"]]
const JEFE_DERROTA = "Louis Z. te obligó a obedecer."  # [PROV]
const FINAL_ANY = "[Texto pendiente: Kiu se queda en Sinaloa]"
const FINAL_TRUE = "[Texto pendiente: final verdadero]"

const MEJORAS = {
	"velocidad": "Patas veloces (+velocidad)",
	"sigilo": "Plumas discretas (te ven menos)",
	"revivir": "Un objeto para revivir (+1)",
	"vidas": "Un intento extra (+1)",
}
