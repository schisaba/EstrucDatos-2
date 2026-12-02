## Efectos dramáticos del juicio (diseño propio):
## - objecion(): estallido blanco con letras rojas en relieve (abogados).
## - corte(): banda diagonal naranja con líneas de velocidad, el retrato del
##   acusado entrando de lado y letras grandes (acusaciones entre sospechosos).
## Ambas funciones se pueden esperar con "await".
extends Control

const RUTA_SONIDO_OBJECION := "res://sonidos/objecion.mp3"

var _lineas: Array = []  # líneas de velocidad del corte: [y, x, largo, velocidad]
var _banda: Control
var _audio: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_audio = AudioStreamPlayer.new()
	if ResourceLoader.exists(RUTA_SONIDO_OBJECION):
		_audio.stream = load(RUTA_SONIDO_OBJECION)
	add_child(_audio)


## Estallido con texto (por defecto "¡OBJECIÓN!").
func objecion(texto := "¡OBJECIÓN!", color_texto := Color("e01e1e")) -> void:
	var capa := Control.new()
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.size = size
	add_child(capa)
	var centro := size / 2.0
	var estallido := Control.new()
	estallido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estallido.size = size
	estallido.pivot_offset = centro
	capa.add_child(estallido)
	var puntos := _puntos_estallido(centro, minf(size.x * 0.36, 460.0), 24)
	var dibujar_estallido := func() -> void:
		estallido.draw_colored_polygon(puntos, Color.WHITE)
		var borde := puntos.duplicate()
		borde.append(puntos[0])
		estallido.draw_polyline(borde, Color("1a1a1a"), 6.0, true)
	estallido.draw.connect(dibujar_estallido)

	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.theme_type_variation = &"LabelTitulo"
	etiqueta.add_theme_font_size_override("font_size", 86 if texto.length() < 12 else 64)
	etiqueta.add_theme_color_override("font_color", color_texto)
	etiqueta.add_theme_color_override("font_outline_color", Color("4a0000"))
	etiqueta.add_theme_constant_override("outline_size", 18)
	etiqueta.add_theme_color_override("font_shadow_color", Color("6a0a0a"))
	etiqueta.add_theme_constant_override("shadow_offset_x", 7)
	etiqueta.add_theme_constant_override("shadow_offset_y", 9)
	etiqueta.add_theme_constant_override("shadow_outline_size", 18)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.size = Vector2(size.x, 200)
	etiqueta.position = Vector2(0, centro.y - 100)
	etiqueta.pivot_offset = etiqueta.size / 2.0
	etiqueta.rotation = -0.1
	capa.add_child(etiqueta)

	# El grito suena solo con "¡OBJECIÓN!" (no con "¡CONTRADICCIÓN!").
	if texto == "¡OBJECIÓN!" and _audio.stream != null:
		_audio.play()

	estallido.scale = Vector2(0.1, 0.1)
	etiqueta.scale = Vector2(2.4, 2.4)
	etiqueta.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(estallido, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(etiqueta, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(etiqueta, "modulate:a", 1.0, 0.1)
	tw.tween_property(estallido, "scale", Vector2.ONE, 0.08)
	_sacudir(capa)
	tw.tween_interval(0.85)
	tw.tween_property(capa, "modulate:a", 0.0, 0.2)
	await tw.finished
	capa.queue_free()


## Corte dramático de acusación con el retrato de quien acusa.
func corte(retrato: Texture2D, texto := "¡TE EQUIVOCAS!") -> void:
	var capa := Control.new()
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.size = size
	add_child(capa)
	var alto := minf(size.y * 0.6, 340.0)
	var y0 := size.y / 2.0 - alto / 2.0

	_banda = Control.new()
	_banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banda.size = size
	_banda.clip_contents = true
	capa.add_child(_banda)
	var sesgo := 70.0
	var poligono := PackedVector2Array([Vector2(-sesgo, y0 + 20), Vector2(size.x + sesgo, y0), Vector2(size.x + sesgo, y0 + alto - 20), Vector2(-sesgo, y0 + alto)])
	var colores := PackedColorArray([Color("ffb02e"), Color("ff6a1a"), Color("c81e1e"), Color("ff8a24")])
	_lineas.clear()
	var rng := RandomNumberGenerator.new()
	for i in 46:
		_lineas.append([y0 + rng.randf_range(10, alto - 10), rng.randf_range(0, size.x), rng.randf_range(120, 520), rng.randf_range(1400, 2600)])
	var banda := _banda
	var dibujar_banda := func() -> void:
		banda.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
		banda.draw_polygon(poligono, colores)
		for l in _lineas:
			banda.draw_line(Vector2(l[1], l[0]), Vector2(l[1] + l[2], l[0]), Color(1, 0.95, 0.8, 0.45), 3.0)
		banda.draw_line(poligono[0], poligono[1], Color("1a0d0d"), 8.0)
		banda.draw_line(poligono[3], poligono[2], Color("1a0d0d"), 8.0)
	_banda.draw.connect(dibujar_banda)
	set_process(true)

	var imagen := TextureRect.new()
	imagen.texture = retrato
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	imagen.size = Vector2(alto + 40, alto + 40)
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.position = Vector2(size.x + 40, y0 - 20)
	capa.add_child(imagen)

	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.theme_type_variation = &"LabelTitulo"
	etiqueta.add_theme_font_size_override("font_size", 84)
	etiqueta.add_theme_color_override("font_color", Color("170b0b"))
	etiqueta.add_theme_color_override("font_outline_color", Color("ffd27a"))
	etiqueta.add_theme_constant_override("outline_size", 10)
	etiqueta.size = Vector2(size.x * 0.66, alto)
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.position = Vector2(-size.x * 0.7, y0)
	etiqueta.rotation = -0.06
	capa.add_child(etiqueta)

	var tw := create_tween().set_parallel()
	tw.tween_property(imagen, "position:x", size.x - alto - 60, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(etiqueta, "position:x", 20.0, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).set_delay(0.08)
	tw.chain().tween_interval(1.0)
	tw.chain().tween_property(capa, "modulate:a", 0.0, 0.22)
	_sacudir(capa)
	await tw.finished
	set_process(false)
	_banda = null
	capa.queue_free()


func _process(delta: float) -> void:
	for l in _lineas:
		l[1] -= l[3] * delta
		if l[1] + l[2] < 0:
			l[1] = size.x
	if _banda:
		_banda.queue_redraw()


func _puntos_estallido(centro: Vector2, radio: float, picos: int) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in picos * 2:
		var angulo := TAU * i / (picos * 2)
		var r := radio * rng.randf_range(0.85, 1.1) if i % 2 == 0 else radio * 0.62
		puntos.append(centro + Vector2(cos(angulo) * r * 1.5, sin(angulo) * r * 0.62))
	return puntos


func _sacudir(nodo: Control) -> void:
	var tw := create_tween()
	for d in [Vector2(14, -6), Vector2(-12, 8), Vector2(8, -4), Vector2(-5, 3), Vector2.ZERO]:
		tw.tween_property(nodo, "position", d, 0.04)
