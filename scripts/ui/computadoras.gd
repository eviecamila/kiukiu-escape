extends RefCounted
## Fábrica de computadoras. crear() acepta las opciones de una computadora del mapa
## (ver mapas/compu.gd) o un tipo suelto como los de los capítulos: crear("sql").
## Para agregar un tipo nuevo: haz su script (hereda de computadora.gd), súmalo
## aquí y en Compu.TIPOS.

const Compu = preload("res://scripts/mapas/compu.gd")
const Estados = preload("res://scripts/ui/terminal.gd")
const Preguntas = preload("res://scripts/ui/preguntas.gd")
const Plataformero = preload("res://scripts/ui/plataformero.gd")

const NOMBRES = Compu.NOMBRES


static func crear(que):
	var o = Compu.de_tipo(que) if que is String else Compu.normalizar(que)
	var compu
	match o["tipo"]:
		"estados":
			compu = Estados.new()
		"plataforma":
			compu = Plataformero.new()
		_:
			compu = Preguntas.new()
	compu.opciones = o
	return compu
