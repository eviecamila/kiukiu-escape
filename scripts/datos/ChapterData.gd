class_name ChapterData
extends Resource
## Datos de un capítulo/estado para el overworld 3D de La Ruta a Sonora.

enum TipoTransporte { NINGUNO, BARCO, TROCA, AVION, TREN }

@export_group("Identidad")
@export var id: String = "cozumel"
@export var numero_capitulo: String = "00"
@export var nombre: String = "Isla Cozumel"
@export var subtitulo: String = "Aguas claras · Inicio del viaje"
@export var descripcion: String = ""
@export var color_acento: Color = Color("38bdf8")

@export_group("Mapa 3D y Transporte")
@export var posicion_3d: Vector3 = Vector3.ZERO
@export var offset_camara: Vector3 = Vector3(2.8, 7.6, 8.8)
@export var transporte_hacia_siguiente: TipoTransporte = TipoTransporte.TROCA
@export var duracion_viaje: float = 1.1

@export_group("UI estilo Celeste")
@export var tiene_lado_b: bool = false

@export_group("Conexión con el Editor")
@export var jugable: bool = false
@export var lugar_editor: String = ""
@export var gallinas_totales: int = 3


static func crear(datos: Dictionary) -> ChapterData:
	var c := ChapterData.new()
	c.id = str(datos.get("id", ""))
	c.numero_capitulo = str(datos.get("cap", "00"))
	c.nombre = str(datos.get("nombre", ""))
	c.subtitulo = str(datos.get("sub", ""))
	c.descripcion = str(datos.get("nota", ""))
	c.color_acento = datos.get("color", Color("38bdf8"))
	c.posicion_3d = datos.get("pos", Vector3.ZERO)
	c.offset_camara = datos.get("offset", Vector3(2.8, 7.6, 8.8))
	c.transporte_hacia_siguiente = int(datos.get("transporte", TipoTransporte.TROCA))
	c.duracion_viaje = float(datos.get("duracion", 1.1))
	c.tiene_lado_b = bool(datos.get("lado_b", false))
	c.lugar_editor = str(datos.get("lugar", ""))
	c.gallinas_totales = int(datos.get("gallinas", 3))
	return c
