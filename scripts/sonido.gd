extends Node
## Música en bucle y efectos de sonido.

## Nombres que usan un archivo distinto a "<nombre>.ogg".
const PISTAS = {"granja": "overworld.mp3", "jefe": "boss1.mp3"}
## Para cambiar una rola sin tocar código: pon un archivo con el nombre de la pista
## (por ejemplo jefe.mp3) en esta carpeta. Gana sobre la original.
const CARPETA_PROPIAS = "res://assets/music/propias"
## Decibeles extra para emparejar el volumen de cada rola.
const GANANCIA_PISTA = {"overworld.mp3": 2.5, "boss1.mp3": 3.0}
## Efectos con archivo propio: [archivo, decibeles extra]. Si hay varios, se sortea.
## Para volver al sonido anterior, borra su línea (usa assets/sfx/<nombre>.wav).
const EFECTOS = {
	"cacareo": [["cluck/1.ogg", 2.0], ["cluck/2.ogg", -5.0]],
	"perder": [["death/1.ogg", -4.0]],
	"mensaje": [["madera/2.ogg", 6.0]],
	"ok": [["madera/1.ogg", 8.0]],
}

## Sonido por letra de cada personaje: un archivo con su nombre en esta carpeta
## ("Camila" -> camila.wav, "Louis Z." -> louis_z.wav). Quien no tenga archivo usa
## otro.wav con un tono propio. Puedes cambiarlos o agregar más (wav, ogg o mp3).
const CARPETA_VOCES = "res://assets/sfx/voces"

var musica: AudioStreamPlayer
var voz_player: AudioStreamPlayer
var voces_cargadas = {}
var apagando: Tween = null
var pista_actual = ""
var ganancia = 0.0
var pausada = false
var posicion_pausa = 0.0


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	musica = AudioStreamPlayer.new()
	add_child(musica)
	# Respaldo para archivos que no se repiten solos (los .wav).
	musica.finished.connect(musica.play)
	voz_player = AudioStreamPlayer.new()
	add_child(voz_player)


## nombre: una pista ("escape") o un archivo dentro de assets/music ("propias/mia.mp3").
func tocar(nombre):
	if apagando != null:
		apagando.kill()
		apagando = null
	if nombre == pista_actual and musica.playing and not pausada and not musica.stream_paused:
		aplicar_volumen()
		return
	var ruta = _ruta_pista(nombre)
	if not ResourceLoader.exists(ruta):
		return
	pista_actual = nombre
	pausada = false
	posicion_pausa = 0.0
	musica.stream_paused = false
	ganancia = GANANCIA_PISTA.get(ruta.trim_prefix("res://assets/music/"), 0.0)
	var flujo = load(ruta)
	if flujo is AudioStreamOggVorbis or flujo is AudioStreamMP3:
		flujo.loop = true
	musica.stream = flujo
	aplicar_volumen()
	musica.play()


## Quita la música. La siguiente pantalla pone la suya.
func callar():
	musica.stop()
	musica.stream_paused = false
	pausada = false
	posicion_pausa = 0.0


## Vista previa en el editor: reproduce o reanuda si estaba en pausa.
func reproducir_vista_previa(nombre: String):
	if nombre == "":
		detener_musica()
		return
	if nombre == pista_actual and pausada and musica.stream != null:
		reanudar_musica()
		return
	tocar(nombre)


func pausar_musica():
	if musica.playing and not musica.stream_paused:
		posicion_pausa = musica.get_playback_position()
		musica.stream_paused = true
		pausada = true


func reanudar_musica():
	if musica.stream == null:
		return
	if pausada or musica.stream_paused:
		musica.stream_paused = false
		if not musica.playing:
			musica.play(posicion_pausa)
		pausada = false
	elif not musica.playing:
		musica.play(posicion_pausa)


func detener_musica():
	musica.stop()
	musica.stream_paused = false
	pausada = false
	posicion_pausa = 0.0


func posicion_musica() -> float:
	if pausada or musica.stream_paused:
		return posicion_pausa
	if musica.playing:
		return musica.get_playback_position()
	return 0.0


func duracion_musica() -> float:
	if musica.stream != null:
		return musica.stream.get_length()
	return 0.0


func esta_reproduciendo() -> bool:
	return musica.playing and not pausada and not musica.stream_paused


func esta_pausada() -> bool:
	return pausada


## Baja la música poco a poco y la apaga.
func desvanecer(segundos = 0.6):
	if apagando != null:
		apagando.kill()
	apagando = create_tween()
	apagando.tween_property(musica, "volume_db", -45.0, segundos)
	apagando.tween_callback(callar)


## ¿Hay un archivo para esa pista?
func existe(nombre) -> bool:
	return ResourceLoader.exists(_ruta_pista(nombre))


func _ruta_pista(nombre) -> String:
	var base = nombre.get_basename()
	for extension in ["ogg", "mp3", "wav"]:
		var propia = "%s/%s.%s" % [CARPETA_PROPIAS, base, extension]
		if ResourceLoader.exists(propia):
			return propia
	var archivo = nombre
	if nombre.get_extension() == "":
		archivo = PISTAS.get(nombre, "%s.ogg" % nombre)
	var ruta = "res://assets/music/%s" % archivo
	if ResourceLoader.exists(ruta):
		return ruta
	# Si cambiaste el formato (por ejemplo .mp3 por .wav), usa el que haya con ese nombre.
	for extension in ["ogg", "mp3", "wav"]:
		var otra = "%s.%s" % [ruta.get_basename(), extension]
		if ResourceLoader.exists(otra):
			return otra
	return ruta


func efecto(nombre):
	var ruta = "res://assets/sfx/%s.wav" % nombre
	var extra = 0.0
	if EFECTOS.has(nombre):
		var opciones = EFECTOS[nombre]
		var elegido = opciones[randi() % opciones.size()]
		ruta = "res://assets/sfx/%s" % elegido[0]
		extra = elegido[1]
	if not ResourceLoader.exists(ruta):
		return
	var reproductor = AudioStreamPlayer.new()
	reproductor.stream = load(ruta)
	reproductor.volume_db = linear_to_db(maxf(Game.volumen_sfx, 0.001)) + extra
	add_child(reproductor)
	reproductor.finished.connect(reproductor.queue_free)
	reproductor.play()


func aplicar_volumen():
	musica.volume_db = linear_to_db(maxf(Game.volumen_musica, 0.001)) - 6.0 + ganancia


# ------------------------------------------------------------ voces
## Un "blip" del personaje. forzada: nombre de una voz en la carpeta (opcional).
func voz(quien, forzada = ""):
	var clave = forzada if forzada != "" else clave_voz(quien)
	if not voces_cargadas.has(clave):
		voces_cargadas[clave] = _buscar_voz(clave)
	var dato = voces_cargadas[clave]
	if dato.is_empty():
		return
	voz_player.stream = dato["flujo"]
	voz_player.pitch_scale = dato["tono"] * randf_range(0.96, 1.04)
	voz_player.volume_db = linear_to_db(maxf(Game.volumen_sfx, 0.001)) - 4.0
	voz_player.play()


## "Chat: Pepe" -> "pepe", "Louis Z." -> "louis_z", "Narración" -> "narracion".
func clave_voz(quien) -> String:
	var limpio = quien.to_lower().strip_edges().trim_prefix("chat: ").trim_suffix(" (en papel)")
	var sin_acentos = {"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n"}
	var clave = ""
	for original in limpio:
		var c = sin_acentos.get(original, original)
		if c in "abcdefghijklmnopqrstuvwxyz0123456789":
			clave += c
		elif c == " " and clave != "":
			clave += "_"
	clave = clave.trim_suffix("_")
	return clave if clave != "" else "otro"


## Nombres de las voces disponibles (para el editor de mapas).
func voces() -> Array:
	var lista = []
	if DirAccess.dir_exists_absolute(CARPETA_VOCES):
		for archivo in ResourceLoader.list_directory(CARPETA_VOCES):
			if archivo.get_extension().to_lower() in ["ogg", "mp3", "wav"]:
				lista.append(archivo.get_basename())
	lista.sort()
	return lista


func _buscar_voz(clave) -> Dictionary:
	for extension in ["ogg", "mp3", "wav"]:
		var ruta = "%s/%s.%s" % [CARPETA_VOCES, clave, extension]
		if ResourceLoader.exists(ruta):
			return {"flujo": load(ruta), "tono": 1.0}
	var comodin = "%s/otro.wav" % CARPETA_VOCES
	if ResourceLoader.exists(comodin):
		# Cada nombre sin voz propia suena con su propio tono, siempre el mismo.
		return {"flujo": load(comodin), "tono": 0.8 + (absi(clave.hash()) % 9) * 0.06}
	return {}
