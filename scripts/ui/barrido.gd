extends Node
## Texto que aparece letra por letra, con un sonido por carácter (la voz de quien habla).
## B muestra todo de golpe. Quien lo usa solo debe hacer caso a la A cuando
## "corriendo" es false.

signal completo

## Qué tan rápido sale el texto lo elige el jugador (Game.letras_por_segundo).

var etiqueta: Label = null
var quien = "Narración"
var voz = ""
var con_b = true
var letras = 0.0
var total = 0
var corriendo = false
var recien = false


func empezar(destino: Label, texto: String, habla = "Narración", voz_fija = ""):
	etiqueta = destino
	quien = habla
	voz = voz_fija
	# Así las palabras no brincan de renglón mientras aparecen.
	destino.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	destino.text = texto
	destino.visible_characters = 0
	total = texto.length()
	letras = 0.0
	corriendo = true
	# El primer cuadro no cuenta: la pulsación que abrió el texto no debe saltarlo.
	recien = true


func completar():
	if not corriendo:
		return
	corriendo = false
	etiqueta.visible_characters = -1
	Sonido.efecto("listo")
	completo.emit()


func parar():
	corriendo = false


func _process(delta):
	if not corriendo or etiqueta == null or get_tree().paused:
		return
	if recien:
		recien = false
		return
	if con_b and Input.is_action_just_pressed("kk_b"):
		completar()
		return
	var antes = int(letras)
	letras = minf(letras + delta * Game.letras_por_segundo(), float(total))
	var ahora = int(letras)
	if ahora != antes:
		etiqueta.visible_characters = ahora
		for i in range(antes, ahora):
			if etiqueta.text[i] != " " and etiqueta.text[i] != "\n":
				Sonido.voz(quien, voz)
				break
	if ahora >= total:
		completar()
