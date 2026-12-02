## Escena de diálogo del juicio: fondo según el lado de la sala, retrato
## grande detrás de la bancada, placa con el nombre y caja de texto.
## Cada bloque trae una emoción: si existe la imagen
## (sprites/expresiones/<sprite>_<emocion>.png|svg) se usa; si no, se
## simula con movimiento, color y un icono (sudor, enojo, sorpresa...).
extends Control

signal terminado
signal _avanzar

## Lo asigna dia.gd: (actor, emocion) -> Array de Texture2D
var obtener_retratos: Callable
## Lo asigna dia.gd: (actor, emocion) -> bool (hay imagen propia de la emoción)
var tiene_imagen: Callable
var efectos: Control

var _fondo: Control
var _retratos: HBoxContainer
var _bancada: Control
var _icono: TextureRect
var _caja: PanelContainer
var _placa: Label
var _texto: RichTextLabel
var _indicador: Label
var _actor_actual := ""
var _escribiendo := false
var _saltar_escena := false
var _tween_texto: Tween
var _tween_emocion: Tween
var _material_suave: ShaderMaterial

const COLOR_LADO := {
	"A": Color("2f4f7a"), "B": Color("7a2f4a"), "TESTIGOS": Color("4f6a3a"), "JUEZ": Color("4a3524"),
}


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fondo = Control.new()
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.draw.connect(_dibujar_fondo)
	add_child(_fondo)

	_retratos = HBoxContainer.new()
	_retratos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retratos.alignment = BoxContainer.ALIGNMENT_CENTER
	_retratos.add_theme_constant_override("separation", 10)
	add_child(_retratos)

	_bancada = Control.new()
	_bancada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bancada.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bancada.draw.connect(_dibujar_bancada)
	add_child(_bancada)

	_icono = TextureRect.new()
	_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icono.size = Vector2(84, 84)
	_icono.hide()
	add_child(_icono)

	_caja = PanelContainer.new()
	_caja.theme_type_variation = &"PanelDialogo"
	_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caja)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_child(v)
	var placa := PanelContainer.new()
	placa.theme_type_variation = &"PlacaNombre"
	placa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(placa)
	_placa = Util.etiqueta("", "", 17, Color(0.1, 0.08, 0.03))
	placa.add_child(_placa)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_font_size_override("normal_font_size", 19)
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_texto)
	_indicador = Util.etiqueta("▼  clic para continuar", "LabelPequeno", 12)
	_indicador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_indicador)

	var saltar := Button.new()
	saltar.text = "Saltar escena"
	saltar.position = Vector2(14, 12)
	saltar.pressed.connect(_saltar)
	add_child(saltar)
	resized.connect(_acomodar)


## Reproduce una lista de bloques (diccionarios del servidor). Se puede esperar.
func reproducir(bloques: Array) -> void:
	if bloques.is_empty():
		return
	_saltar_escena = false
	show()
	_acomodar()
	for bloque in bloques:
		if _saltar_escena:
			break
		await _mostrar_bloque(bloque)
	hide()
	terminado.emit()


func _mostrar_bloque(b: Dictionary) -> void:
	var actor: String = b.get("actor", "JUEZ")
	var emocion: String = b.get("emocion", "neutral")
	var efecto: String = b.get("efecto", "")
	var texturas: Array = obtener_retratos.call(actor, emocion)
	_actor_actual = actor
	_fondo.queue_redraw()
	# Mientras suena el efecto no debe verse el bloque anterior.
	_texto.text = ""
	_placa.text = b.get("hablante", "")
	_indicador.modulate.a = 0.0
	_icono.hide()
	if efecto != "":
		_retratos.visible = false

	if efectos and not _saltar_escena:
		if efecto.begins_with("CORTE"):
			# "CORTE:¡MENTIRA!" -> el texto del corte viene después de los dos puntos
			var texto_corte := efecto.substr(6) if efecto.length() > 6 else "¡TE EQUIVOCAS!"
			await efectos.corte(texturas[0] if not texturas.is_empty() else null, texto_corte)
		elif efecto == "OBJECION":
			await efectos.objecion("¡OBJECIÓN!")
		elif efecto == "CONTRADICCION":
			await efectos.objecion("¡CONTRADICCIÓN!", Color("f0b020"))

	_poner_retratos(texturas, actor)
	_retratos.visible = true
	_aplicar_emocion(emocion, tiene_imagen.call(actor, emocion))
	_placa.text = b.get("hablante", "")
	_texto.text = b.get("texto", "")
	_texto.visible_ratio = 0.0
	_indicador.modulate.a = 0.0
	_escribiendo = true
	if _tween_texto and _tween_texto.is_valid():
		_tween_texto.kill()
	_tween_texto = create_tween()
	_tween_texto.tween_property(_texto, "visible_ratio", 1.0, clampf(_texto.text.length() * 0.022, 0.3, 3.0))
	_tween_texto.tween_callback(_fin_escritura)
	await _avanzar


func _fin_escritura() -> void:
	_escribiendo = false
	_texto.visible_ratio = 1.0
	var tw := create_tween().set_loops()
	tw.tween_property(_indicador, "modulate:a", 1.0, 0.4)
	tw.tween_property(_indicador, "modulate:a", 0.3, 0.4)
	_indicador.set_meta("tween", tw)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_pulsar()
		accept_event()


func _unhandled_input(evento: InputEvent) -> void:
	if visible and evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_pulsar()
			get_viewport().set_input_as_handled()


func _pulsar() -> void:
	if _escribiendo:
		if _tween_texto and _tween_texto.is_valid():
			_tween_texto.kill()
		_fin_escritura()
	else:
		if _indicador.has_meta("tween"):
			(_indicador.get_meta("tween") as Tween).kill()
			_indicador.remove_meta("tween")
		_avanzar.emit()


func _saltar() -> void:
	_saltar_escena = true
	if _escribiendo:
		_pulsar()  # termina de escribir
	_pulsar()  # avanza (y el bucle se detiene)


# ------------------------------------------------------------------ dibujo --

func _lado(actor: String) -> String:
	if actor.ends_with("_A"):
		return "A"
	if actor.ends_with("_B"):
		return "B"
	if actor.begins_with("TESTIGOS"):
		return "TESTIGOS"
	return "JUEZ"


func _acomodar() -> void:
	var alto_caja := 150.0
	_caja.position = Vector2(24, size.y - alto_caja - 14)
	_caja.size = Vector2(size.x - 48, alto_caja)
	_fondo.queue_redraw()
	_bancada.queue_redraw()


func _poner_retratos(texturas: Array, actor: String) -> void:
	Util.vaciar(_retratos)
	var lado := 390.0 if texturas.size() == 1 else 250.0
	if actor == "JUEZ":
		lado = 230.0
	for tex in texturas:
		var r := TextureRect.new()
		r.texture = tex
		r.custom_minimum_size = Vector2(lado, lado)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if actor == "JUEZ" else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if actor != "JUEZ":
			if _material_suave == null:
				_material_suave = ShaderMaterial.new()
				_material_suave.shader = load("res://shaders/retrato_suave.gdshader")
			r.material = _material_suave
		_retratos.add_child(r)
	var ancho := texturas.size() * lado + (texturas.size() - 1) * 10
	var base_y := size.y - 150.0 - 14.0 - lado + 40.0
	if actor == "JUEZ":
		base_y = size.y - 150.0 - lado - 70.0
	var x := size.x * (0.5 if texturas.size() > 1 or actor == "JUEZ" else (0.36 if _lado(actor) == "A" else 0.64)) - ancho / 2.0
	_retratos.position = Vector2(x, base_y)
	_retratos.size = Vector2(ancho, lado)
	_retratos.pivot_offset = Vector2(ancho / 2.0, lado)
	_retratos.set_meta("base", _retratos.position)
	_icono.position = Vector2(x + ancho - 70, base_y + 10)


func _dibujar_fondo() -> void:
	var color: Color = COLOR_LADO.get(_lado(_actor_actual), Color("3a3a3a"))
	_fondo.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	var franjas := 9
	for i in franjas:
		var c := color.darkened(0.15 + 0.05 * (i % 2))
		_fondo.draw_rect(Rect2(size.x * i / franjas, 0, size.x / franjas + 1, size.y * 0.75), c)
	_fondo.draw_rect(Rect2(0, size.y * 0.75, size.x, size.y * 0.25), Color("2a1d14"))
	for i in 6:
		_fondo.draw_circle(Vector2(size.x * 0.5, size.y * 0.25), 380 - i * 55, Color(1, 0.95, 0.8, 0.03))


func _dibujar_bancada() -> void:
	var alto := 82.0
	var y := size.y - 150.0 - 14.0 - alto + 34
	var rect := Rect2(size.x * 0.12, y, size.x * 0.76, alto)
	_bancada.draw_rect(rect, Color("7a5233"))
	_bancada.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 10)), Color("a8784a"))
	var x := rect.position.x + 30
	while x < rect.end.x - 20:
		_bancada.draw_rect(Rect2(x, y + 18, 40, alto - 28), Color("6a4529"))
		x += 70


func _aplicar_emocion(emocion: String, con_imagen: bool) -> void:
	if _tween_emocion and _tween_emocion.is_valid():
		_tween_emocion.kill()
	var base: Vector2 = _retratos.get_meta("base", _retratos.position)
	_retratos.position = base
	_retratos.scale = Vector2.ONE
	_retratos.rotation = 0.0
	_retratos.modulate = Color.WHITE
	_icono.hide()
	var icono := ""
	_tween_emocion = create_tween()
	match emocion:
		"nervioso":
			icono = "emo_sudor"
			_tween_emocion.set_loops(6)
			_tween_emocion.tween_property(_retratos, "position:x", base.x + 5, 0.05)
			_tween_emocion.tween_property(_retratos, "position:x", base.x - 5, 0.05)
		"enojado":
			icono = "emo_enojo"
			_retratos.modulate = Color(1.15, 0.82, 0.82)
			_tween_emocion.tween_property(_retratos, "scale", Vector2(1.06, 1.06), 0.08)
			_tween_emocion.tween_property(_retratos, "scale", Vector2.ONE, 0.12)
		"sorprendido":
			icono = "emo_sorpresa"
			_tween_emocion.tween_property(_retratos, "position:y", base.y - 28, 0.1).set_ease(Tween.EASE_OUT)
			_tween_emocion.tween_property(_retratos, "position:y", base.y, 0.18).set_ease(Tween.EASE_IN)
		"seguro":
			_tween_emocion.tween_property(_retratos, "scale", Vector2(1.04, 1.04), 0.25)
		"triste":
			icono = "emo_triste"
			_retratos.modulate = Color(0.78, 0.84, 1.0)
			_tween_emocion.tween_property(_retratos, "position:y", base.y + 14, 0.4)
		_:
			_tween_emocion.tween_interval(0.01)
	if icono != "" and not con_imagen:
		_icono.texture = Util.icono(icono)
		_icono.show()
		_icono.scale = Vector2(0.2, 0.2)
		_icono.pivot_offset = _icono.size / 2.0
		create_tween().tween_property(_icono, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
