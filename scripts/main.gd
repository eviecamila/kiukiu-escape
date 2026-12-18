extends Node
## Cambia entre pantallas. Cada pantalla es un script que se instancia por código.

const PANTALLAS = {
	"arranque": preload("res://scripts/pantallas/arranque.gd"),
	"menu": preload("res://scripts/pantallas/menu.gd"),
	"formulario": preload("res://scripts/pantallas/formulario.gd"),
	"cine_nacimiento": preload("res://scripts/pantallas/cinematica.gd"),
	"cine_camila": preload("res://scripts/pantallas/cinematica.gd"),
	"cap4": preload("res://scripts/niveles/cap4.gd"),
	"cap5": preload("res://scripts/niveles/cap5.gd"),
	"cap6_camila": preload("res://scripts/niveles/cap6_camila.gd"),
	"cap6_pepe": preload("res://scripts/niveles/cap6_pepe.gd"),
	"reloj": preload("res://scripts/niveles/carretera.gd"),
	"cine_destino": preload("res://scripts/pantallas/cinematica.gd"),
	"viaje": preload("res://scripts/niveles/ruta.gd"),
	"sinaloa": preload("res://scripts/pantallas/decision.gd"),
	"jefe": preload("res://scripts/niveles/jefe.gd"),
	"final": preload("res://scripts/pantallas/final.gd"),
	"laboratorio": preload("res://scripts/pantallas/laboratorio.gd"),
	"ruta": preload("res://scripts/niveles/ruta.gd"),
	"mapa": preload("res://scripts/niveles/mapa.gd"),
	"mapas": preload("res://scripts/pantallas/mapas.gd"),
	"mapa_mexico": preload("res://scripts/pantallas/mapa_mexico.gd"),
	"editor_chapters": preload("res://scripts/pantallas/editor_chapters.gd"),
	"editor": preload("res://scripts/pantallas/editor.gd"),
	"editor_controles": preload("res://scripts/pantallas/editor_controles.gd"),
}

var actual: Node = null


func _ready():
	Game.ir_a.connect(_pedir_cambio)
	_cambiar("arranque")


func _pedir_cambio(id):
	_cambiar.call_deferred(id)


func _cambiar(id):
	if not PANTALLAS.has(id):
		push_error("Pantalla desconocida: %s" % id)
		return
	get_tree().paused = false
	if actual != null:
		remove_child(actual)
		actual.queue_free()
	if id != "editor":
		get_window().content_scale_size = Vector2i(640, 360)
	if id != "editor":
		get_window().content_scale_size = Vector2i(640, 360)
	Game.usar_pantalla(id)
	actual = PANTALLAS[id].new()
	add_child(actual)
