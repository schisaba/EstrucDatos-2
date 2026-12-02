## Funciones de apoyo para la interfaz (retratos, iconos, colores y estilos).
class_name Util
extends RefCounted

const COLOR_PAPEL := Color("efe6cf")
const COLOR_TINTA := Color("2b2620")
const COLOR_HILO := Color("c0262d")
const COLOR_DORADO := Color("c9a227")
const COLOR_SOSPECHOSO := Color("b3262d")
const COLOR_TESTIGO := Color("2f6b3a")
const COLOR_FASE := {1: Color("e3b83c"), 2: Color("3b6fb6"), 3: Color("d9772b")}

## Paleta apagada de la noche (inspirada en juegos de inspección de documentos)
const NOCHE_PARED := Color("3b4236")
const NOCHE_MESA := Color("5a4a36")
const NOCHE_MESA_OSCURA := Color("40342a")
const DOC_EXPEDIENTE := Color("e6d8b0")
const DOC_FICHA := Color("cfdccb")
const DOC_COARTADA := Color("efe9dc")
const DOC_EVIDENCIA := Color("c9a97a")
const DOC_LIBRETA := Color("e9e1c4")

const EMOCIONES := ["neutral", "seguro", "nervioso", "enojado", "sorprendido", "triste"]

static var _cache := {}
static var _cache_puntos := {}


static func _cargar(ruta_sin_extension: String) -> Texture2D:
	if _cache.has(ruta_sin_extension):
		return _cache[ruta_sin_extension]
	var tex: Texture2D = null
	for ext in [".png", ".svg", ".jpg"]:
		if ResourceLoader.exists(ruta_sin_extension + ext):
			tex = load(ruta_sin_extension + ext)
			break
	_cache[ruta_sin_extension] = tex
	return tex


## Retrato base de un sprite: "personaje_3", "abogado_a", ...
## Si existe sprites/expresiones/<base>_<emocion>.png|svg se usa esa variante.
static func textura_sprite(base: String, emocion := "neutral") -> Texture2D:
	if emocion != "neutral":
		var variante := _cargar("res://sprites/expresiones/%s_%s" % [base, emocion])
		if variante != null:
			return variante
	return _cargar("res://sprites/" + base)


## Indica si existe una imagen propia para esa emoción (si no, se usan efectos).
static func tiene_expresion(base: String, emocion: String) -> bool:
	return emocion == "neutral" or _cargar("res://sprites/expresiones/%s_%s" % [base, emocion]) != null


static func base_individuo(ind: Dictionary) -> String:
	return "personaje_%d" % clampi(int(ind.get("spriteId", 1)), 1, 6)


## Retrato de un individuo: imagen personalizada (data URL) o su sprite.
static func textura_individuo(ind: Dictionary, emocion := "neutral") -> Texture2D:
	var imagen: String = ind.get("imagen", "")
	if imagen.begins_with("data:image"):
		if _cache.has(imagen):
			return _cache[imagen]
		var tex := _textura_desde_data_url(imagen)
		if tex != null:
			_cache[imagen] = tex
			return tex
	return textura_sprite(base_individuo(ind), emocion)


static func textura_abogado(lado: String, emocion := "neutral") -> Texture2D:
	return textura_sprite("abogado_a" if lado == "A" else "abogado_b", emocion)


static func icono(nombre: String) -> Texture2D:
	var tex := _cargar("res://iconos/" + nombre)
	return tex if tex != null else _cargar("res://iconos/desconocido")


static func _textura_desde_data_url(url: String) -> Texture2D:
	var coma := url.find(",")
	if coma == -1:
		return null
	var bytes := Marshalls.base64_to_raw(url.substr(coma + 1))
	var img := Image.new()
	var error := img.load_jpg_from_buffer(bytes)
	if error != OK:
		error = img.load_png_from_buffer(bytes)
	if error != OK:
		return null
	return ImageTexture.create_from_image(img)


## Círculo de color (para los indicadores de los detectives).
static func punto(color: Color, tam := 12) -> Texture2D:
	var clave := "%s_%d" % [color.to_html(), tam]
	if _cache_puntos.has(clave):
		return _cache_puntos[clave]
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var c := (tam - 1) / 2.0
	for x in tam:
		for y in tam:
			var d := Vector2(x - c, y - c).length()
			img.set_pixel(x, y, Color(color, clampf(c - d + 0.5, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	_cache_puntos[clave] = tex
	return tex


static func caja(fondo: Color, borde := Color.TRANSPARENT, ancho_borde := 0, radio := 6, margen := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(ancho_borde)
	s.set_corner_radius_all(radio)
	s.set_content_margin_all(margen)
	return s


static func etiqueta(texto: String, variacion := "", tam := 0, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = texto
	if variacion != "":
		l.theme_type_variation = variacion
	if tam > 0:
		l.add_theme_font_size_override("font_size", tam)
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	return l


static func imagen(tex: Texture2D, tam: Vector2, pixelada := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = tam
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pixelada:
		r.material = material_pixelado()
	return r


static var _material_pixelado: ShaderMaterial

## Material compartido que pixela y apaga los colores (estética de la noche).
static func material_pixelado() -> ShaderMaterial:
	if _material_pixelado == null:
		_material_pixelado = ShaderMaterial.new()
		_material_pixelado.shader = load("res://shaders/pixelado.gdshader")
	return _material_pixelado


static func nombre_corto(nombre: String) -> String:
	var partes := nombre.split(" ")
	if partes.size() > 1 and partes[0] == "Profesor":
		return "Prof. " + partes[1]
	return partes[0]


static func texto_urgencia(prioridad: int) -> String:
	match prioridad:
		1:
			return "ALTA"
		2:
			return "MEDIA"
	return "BAJA"


static func vaciar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()
