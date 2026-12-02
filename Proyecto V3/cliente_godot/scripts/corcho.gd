## Tablero de corcho: dibuja el GRAFO que mantiene el servidor (GrafoCorcho).
##
## - Vértices: las pistas (notas de papel, arriba) y las 5 personas (fotos).
## - Aristas: los hilos rojos. El jugador los crea arrastrando desde una pista
##   hasta una foto (o al revés). El servidor valida cada hilo consultando el
##   diccionario de rasgos; si es falso, el jugador recibe una amonestación.
## - El análisis inferior usa el grado de cada vértice y la cadena BFS entre
##   pistas que calcula el servidor.
extends VBoxContainer

signal persona_seleccionada(indice: int)
signal pista_seleccionada(id_pista: int)

const TAM_NOTA := Vector2(200, 78)
const COLOR_CORCHO := Color("9c7a52")
const COLOR_NOTA := Color("e6d8b0")
const COLOR_NOTA_TESTIMONIO := Color("f6e08a")

@onready var tablero: Control = %Tablero
@onready var items: Control = %Items
@onready var capa_hilos: Control = %CapaHilos
@onready var analisis_todas: Label = %AnalisisTodas
@onready var analisis_cadena: Label = %AnalisisCadena

var _caso: Dictionary = {}
var _notas := {}  # id de pista -> PanelContainer
var _fotos := {}  # índice de persona -> PanelContainer
var _hilos: Array[Vector2i] = []  # (pista, persona)
var _progreso := {}  # Vector2i -> 0..1 (animación al tender un hilo)
var _en_cadena := {}  # Vector2i -> true si el hilo está en la cadena BFS
var _resaltados: Array = []  # personas resaltadas por la libreta
var _arrastre := {}  # {"tipo", "ref", "inicio"}
var _mouse := Vector2.ZERO
var _objetivo_hover := -1
var _hilo_roto := {}  # {"hilo": Vector2i, "t": float}
var _ultimo_intento := Vector2i(-1, -1)
var _motas := PackedVector3Array()
var _primera_carga := true


func _ready() -> void:
	tablero.draw.connect(_dibujar_fondo)
	capa_hilos.draw.connect(_dibujar_hilos)
	tablero.resized.connect(_reacomodar)
	tablero.gui_input.connect(_input_tablero)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201
	for i in 1400:
		_motas.append(Vector3(rng.randf(), rng.randf(), rng.randf()))


## Recibe el caso activo del servidor y redibuja el tablero.
func actualizar(caso: Dictionary, alerta: String) -> void:
	var cambio_caso: bool = _caso.is_empty() or int(_caso.get("id", -1)) != int(caso.get("id", -2))
	_caso = caso
	if cambio_caso:
		_limpiar()
		_primera_carga = true
	_sincronizar_notas()
	_sincronizar_fotos()
	_sincronizar_hilos()
	_actualizar_analisis()
	_actualizar_estilos_fotos()
	_reacomodar()
	if alerta == "AMONESTACION" and _ultimo_intento.x >= 0:
		_animar_hilo_roto(_ultimo_intento)
	_ultimo_intento = Vector2i(-1, -1)
	_primera_carga = false
	tablero.queue_redraw()
	capa_hilos.queue_redraw()


## Resalta las fotos de las personas que devolvió una consulta a la libreta.
func resaltar(indices: Array) -> void:
	_resaltados = indices.map(func(x): return int(x))
	_actualizar_estilos_fotos()


func _limpiar() -> void:
	for n in items.get_children():
		items.remove_child(n)
		n.queue_free()
	_notas.clear()
	_fotos.clear()
	_hilos.clear()
	_progreso.clear()
	_resaltados.clear()


# ---------------------------------------------------------------- elementos --

func _sincronizar_notas() -> void:
	for ev in _caso.get("evidencias", []):
		var k := int(ev["idPista"])
		if _notas.has(k):
			continue
		var nota := PanelContainer.new()
		var color := COLOR_NOTA_TESTIMONIO if k == 2 else COLOR_NOTA
		var estilo := Util.caja(color, color.darkened(0.25), 1, 2, 8)
		estilo.shadow_color = Color(0, 0, 0, 0.35)
		estilo.shadow_size = 4
		estilo.shadow_offset = Vector2(2, 3)
		nota.add_theme_stylebox_override("panel", estilo)
		nota.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		nota.tooltip_text = ev["descripcion"]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nota.add_child(h)
		var icono := Util.imagen(Util.icono(ev.get("icono", "desconocido")), Vector2(56, 56))
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(icono)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var titulo := Util.etiqueta(str(ev["titulo"]).to_upper(), "LabelMaquina", 12)
		v.add_child(titulo)
		# El testimonio es verbal: dice el rasgo. Las evidencias solo muestran el objeto.
		var texto_nota: String = ("El culpable " + str(ev["rasgo"]) + ".") if k == 2 else str(ev.get("objeto", ""))
		var texto := Util.etiqueta(texto_nota, "LabelPapel", 12)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.max_lines_visible = 3
		# Ancho fijo: sin él, la nota calcula su alto como una palabra por línea.
		texto.custom_minimum_size.x = TAM_NOTA.x - 56 - 6 - 18
		v.add_child(texto)
		titulo.clip_text = true
		titulo.custom_minimum_size.x = TAM_NOTA.x - 56 - 6 - 18
		nota.gui_input.connect(_input_elemento.bind("P", k))
		items.add_child(nota)
		_notas[k] = nota
		nota.rotation_degrees = [-3.0, 2.0, -1.5][k]
		if not _primera_carga:
			nota.scale = Vector2(1.6, 1.6)
			nota.modulate.a = 0.0
			var tw := create_tween().set_parallel()
			tw.tween_property(nota, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(nota, "modulate:a", 1.0, 0.2)


func _sincronizar_fotos() -> void:
	var individuos: Array = _caso.get("individuos", [])
	for ind in individuos:
		var i := int(ind["indice"])
		var foto: PanelContainer
		if _fotos.has(i):
			foto = _fotos[i]
		else:
			foto = PanelContainer.new()
			foto.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 1)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			foto.add_child(v)
			var tex := TextureRect.new()
			tex.name = "Retrato"
			tex.material = Util.material_pixelado()
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(tex)
			var nombre := Util.etiqueta("", "LabelPapel", 12)
			nombre.name = "Nombre"
			nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nombre.clip_text = true
			v.add_child(nombre)
			var estado := Util.etiqueta("", "LabelPapel", 11)
			estado.name = "Estado"
			estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(estado)
			foto.gui_input.connect(_input_elemento.bind("I", i))
			items.add_child(foto)
			_fotos[i] = foto
			foto.rotation_degrees = [2.0, -2.5, 1.0, -1.5, 2.5][i]
		var caja_v: VBoxContainer = foto.get_child(0)
		(caja_v.get_node("Retrato") as TextureRect).texture = Util.textura_individuo(ind)
		(caja_v.get_node("Nombre") as Label).text = Util.nombre_corto(ind["nombre"])
		foto.tooltip_text = "%s\nPistas conectadas: %d" % [ind["nombre"], int(ind["pistasConectadas"])]


func _sincronizar_hilos() -> void:
	var tipo_vertice := {}  # id de vértice -> Vector2i(tipo, ref)  tipo 0=pista 1=persona
	var corcho: Dictionary = _caso.get("corcho", {})
	for v in corcho.get("vertices", []):
		tipo_vertice[int(v["id"])] = Vector2i(0 if v["tipo"] == "PISTA" else 1, int(v["ref"]))
	var nuevos: Array[Vector2i] = []
	for a in corcho.get("aristas", []):
		var va: Vector2i = tipo_vertice.get(int(a["a"]), Vector2i(-1, -1))
		var vb: Vector2i = tipo_vertice.get(int(a["b"]), Vector2i(-1, -1))
		if va.x == 0 and vb.x == 1:
			nuevos.append(Vector2i(va.y, vb.y))
		elif va.x == 1 and vb.x == 0:
			nuevos.append(Vector2i(vb.y, va.y))
	for h in nuevos:
		if not _hilos.has(h) and not _primera_carga:
			_animar_hilo_nuevo(h)
	_hilos = nuevos

	# Cadenas BFS entre pistas: se marcan sus hilos en dorado.
	_en_cadena.clear()
	for cadena in corcho.get("cadenas", []):
		var camino: Array = cadena.get("camino", [])
		for idx in range(camino.size() - 1):
			var va: Vector2i = tipo_vertice.get(int(camino[idx]), Vector2i(-1, -1))
			var vb: Vector2i = tipo_vertice.get(int(camino[idx + 1]), Vector2i(-1, -1))
			if va.x == 0:
				_en_cadena[Vector2i(va.y, vb.y)] = true
			else:
				_en_cadena[Vector2i(vb.y, va.y)] = true


func _actualizar_analisis() -> void:
	var corcho: Dictionary = _caso.get("corcho", {})
	var total := int(corcho.get("totalPistas", 0))
	var nombres: Array[String] = []
	for ind in _caso.get("individuos", []):
		if ind.get("conectaTodas", false):
			nombres.append(ind["nombre"])
	if total == 0:
		analisis_todas.text = "El corcho está vacío: recolecta evidencias para clavar pistas."
	elif nombres.is_empty():
		analisis_todas.text = "Nadie conecta todavía con las %d pistas." % total
	else:
		analisis_todas.text = "Conectan con las %d pistas: %s" % [total, ", ".join(PackedStringArray(nombres))]

	var etiquetas := {}
	for v in corcho.get("vertices", []):
		etiquetas[int(v["id"])] = Util.nombre_corto(str(v["etiqueta"])) if v["tipo"] == "INDIVIDUO" else str(v["etiqueta"])
	var textos: Array[String] = []
	for cadena in corcho.get("cadenas", []):
		var camino: Array = cadena.get("camino", [])
		if camino.is_empty():
			continue
		var partes := PackedStringArray()
		for v in camino:
			partes.append(str(etiquetas.get(int(v), "?")))
		textos.append(" → ".join(partes))
	if textos.is_empty():
		analisis_cadena.text = "Sin cadena entre pistas: ninguna persona une dos pistas todavía."
	else:
		analisis_cadena.text = "Cadena entre pistas: " + "   |   ".join(PackedStringArray(textos))


func _actualizar_estilos_fotos() -> void:
	for ind in _caso.get("individuos", []):
		var i := int(ind["indice"])
		if not _fotos.has(i):
			continue
		var foto: PanelContainer = _fotos[i]
		var borde := Color("d9d2c0")
		var ancho := 1
		if ind.get("conectaTodas", false):
			borde = Util.COLOR_DORADO
			ancho = 4
		if _resaltados.has(i):
			borde = Color("ffd84a")
			ancho = 5
		if i == _objetivo_hover:
			borde = Util.COLOR_HILO
			ancho = 5
		var estilo := Util.caja(Color("fbfaf5"), borde, ancho, 2, 5)
		estilo.content_margin_bottom = 4
		estilo.shadow_color = Color(0, 0, 0, 0.35)
		estilo.shadow_size = 4
		estilo.shadow_offset = Vector2(2, 3)
		foto.add_theme_stylebox_override("panel", estilo)
		var estado: Label = foto.get_child(0).get_node("Estado")
		var conectadas := int(ind["pistasConectadas"])
		var total := int(_caso.get("corcho", {}).get("totalPistas", 0))
		var texto := "%d/%d pistas" % [conectadas, total]
		if int(ind["rolNoche"]) == 1:
			texto += " · SOSP."
		estado.text = texto
		estado.add_theme_color_override("font_color", Util.COLOR_SOSPECHOSO if ind.get("conectaTodas", false) else Util.COLOR_TINTA)


func _reacomodar() -> void:
	var w := tablero.size.x
	var h := tablero.size.y
	if w <= 0 or h <= 0:
		return
	var ancho_slot := w / 3.0
	var tam_nota := Vector2(minf(TAM_NOTA.x, ancho_slot - 18), TAM_NOTA.y)
	for k in _notas:
		var nota: Control = _notas[k]
		nota.size = tam_nota
		nota.position = Vector2(ancho_slot * k + (ancho_slot - tam_nota.x) / 2.0, 16)
		nota.pivot_offset = tam_nota / 2.0
	var slot_foto := w / 5.0
	var ancho_foto := minf(slot_foto - 14, 112)
	var alto_foto := minf(ancho_foto + 42, h * 0.48)
	for i in _fotos:
		var foto: Control = _fotos[i]
		foto.size = Vector2(ancho_foto, alto_foto)
		foto.position = Vector2(slot_foto * i + (slot_foto - ancho_foto) / 2.0, h - alto_foto - 14)
		foto.pivot_offset = foto.size / 2.0
	tablero.queue_redraw()
	capa_hilos.queue_redraw()


# ------------------------------------------------------------------ dibujo --

func _dibujar_fondo() -> void:
	var r := Rect2(Vector2.ZERO, tablero.size)
	tablero.draw_rect(r, COLOR_CORCHO)
	for m in _motas:
		var p := Vector2(m.x * r.size.x, m.y * r.size.y)
		var c := COLOR_CORCHO.darkened(0.12 + m.z * 0.25) if m.z > 0.35 else COLOR_CORCHO.lightened(0.12)
		tablero.draw_circle(p, 0.8 + m.z * 1.6, c)
	# Huecos de las pistas que aún no se han clavado
	var ancho_slot := r.size.x / 3.0
	var tam_nota := Vector2(minf(TAM_NOTA.x, ancho_slot - 18), TAM_NOTA.y)
	var fuente := get_theme_default_font()
	for k in 3:
		if _notas.has(k):
			continue
		var pos := Vector2(ancho_slot * k + (ancho_slot - tam_nota.x) / 2.0, 16)
		tablero.draw_rect(Rect2(pos, tam_nota), Color(0.3, 0.2, 0.1, 0.35), false, 2.0)
		var texto := "Testimonio (Día)" if k == 2 else "Pista %d pendiente" % (k + 1)
		tablero.draw_string(fuente, pos + Vector2(10, tam_nota.y / 2 + 5), texto, HORIZONTAL_ALIGNMENT_CENTER, tam_nota.x - 20, 13, Color(0.25, 0.15, 0.08, 0.7))


func _dibujar_hilos() -> void:
	for h in _hilos:
		if not (_notas.has(h.x) and _fotos.has(h.y)):
			continue
		var t: float = _progreso.get(h, 1.0)
		var puntos := _curva(_pin_nota(h.x), _pin_foto(h.y), t)
		var sombra := PackedVector2Array()
		for p in puntos:
			sombra.append(p + Vector2(2, 3))
		capa_hilos.draw_polyline(sombra, Color(0, 0, 0, 0.3), 4.0, true)
		var color := Color("e0b52c") if _en_cadena.has(h) else Util.COLOR_HILO
		capa_hilos.draw_polyline(puntos, color, 3.0, true)

	if not _hilo_roto.is_empty():
		var hr: Vector2i = _hilo_roto["hilo"]
		var t: float = _hilo_roto["t"]
		if _notas.has(hr.x) and _fotos.has(hr.y):
			var a := _pin_nota(hr.x)
			var b := _pin_foto(hr.y)
			var medio := (a + b) / 2.0
			var caida := Vector2(0, 60 * t)
			capa_hilos.draw_polyline(_curva(a, medio + caida + Vector2(-10, 0), 1.0), Color(1, 0.2, 0.2, 1.0 - t), 3.0, true)
			capa_hilos.draw_polyline(_curva(b, medio + caida + Vector2(10, 0), 1.0), Color(1, 0.2, 0.2, 1.0 - t), 3.0, true)

	if not _arrastre.is_empty():
		var origen := _pin_nota(_arrastre["ref"]) if _arrastre["tipo"] == "P" else _pin_foto(_arrastre["ref"])
		capa_hilos.draw_polyline(_curva(origen, _mouse, 1.0), Color(Util.COLOR_HILO, 0.75), 3.0, true)

	for k in _notas:
		_dibujar_chincheta(_pin_nota(k))
	for i in _fotos:
		_dibujar_chincheta(_pin_foto(i))


func _dibujar_chincheta(p: Vector2) -> void:
	capa_hilos.draw_circle(p + Vector2(1.5, 2), 6.5, Color(0, 0, 0, 0.35))
	capa_hilos.draw_circle(p, 6.5, Color("a3171e"))
	capa_hilos.draw_circle(p + Vector2(-2, -2), 2.2, Color(1, 0.75, 0.75, 0.9))


func _curva(a: Vector2, b: Vector2, t: float) -> PackedVector2Array:
	var control := (a + b) / 2.0 + Vector2(0, 30 + a.distance_to(b) * 0.08)
	var puntos := PackedVector2Array()
	var pasos := 22
	for s in pasos + 1:
		var u := (float(s) / pasos) * t
		puntos.append(a.lerp(control, u).lerp(control.lerp(b, u), u))
	return puntos


func _a_capa(global: Vector2) -> Vector2:
	return capa_hilos.get_global_transform().affine_inverse() * global


func _pin_nota(k: int) -> Vector2:
	var n: Control = _notas[k]
	return _a_capa(n.get_global_transform() * Vector2(n.size.x / 2.0, n.size.y - 4))


func _pin_foto(i: int) -> Vector2:
	var f: Control = _fotos[i]
	return _a_capa(f.get_global_transform() * Vector2(f.size.x / 2.0, 4))


# ------------------------------------------------------------- interacción --

func _input_elemento(evento: InputEvent, tipo: String, ref: int) -> void:
	if evento is InputEventMouseButton:
		var e := evento as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_arrastre = {"tipo": tipo, "ref": ref, "inicio": e.global_position}
				_mouse = _a_capa(e.global_position)
			elif not _arrastre.is_empty():
				_soltar(e.global_position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_quitar_hilo_en(_a_capa(e.global_position))
	elif evento is InputEventMouseMotion and not _arrastre.is_empty():
		_mouse = _a_capa((evento as InputEventMouseMotion).global_position)
		_objetivo_hover = _persona_en(evento.global_position) if _arrastre["tipo"] == "P" else -1
		_actualizar_estilos_fotos()
		capa_hilos.queue_redraw()


func _input_tablero(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT:
		_quitar_hilo_en(_a_capa(evento.global_position))


func _soltar(global: Vector2) -> void:
	var tipo: String = _arrastre["tipo"]
	var ref: int = _arrastre["ref"]
	var distancia: float = (global - _arrastre["inicio"]).length()
	_arrastre = {}
	_objetivo_hover = -1
	_actualizar_estilos_fotos()
	capa_hilos.queue_redraw()
	if distancia < 6.0:
		# Fue un clic, no un arrastre.
		if tipo == "P":
			pista_seleccionada.emit(ref)
		else:
			persona_seleccionada.emit(ref)
		return
	var pista := -1
	var persona := -1
	if tipo == "P":
		pista = ref
		persona = _persona_en(global)
	else:
		persona = ref
		for k in _notas:
			if (_notas[k] as Control).get_global_rect().has_point(global):
				pista = k
	if pista >= 0 and persona >= 0:
		_ultimo_intento = Vector2i(pista, persona)
		Api.pedir("/conectar?pista=%d&ind=%d" % [pista, persona])


func _persona_en(global: Vector2) -> int:
	for i in _fotos:
		if (_fotos[i] as Control).get_global_rect().has_point(global):
			return i
	return -1


func _quitar_hilo_en(p: Vector2) -> void:
	for h in _hilos:
		var puntos := _curva(_pin_nota(h.x), _pin_foto(h.y), 1.0)
		for s in range(puntos.size() - 1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, puntos[s], puntos[s + 1])) < 9.0:
				Api.pedir("/desconectar?pista=%d&ind=%d" % [h.x, h.y])
				return


# ------------------------------------------------------------- animaciones --

func _animar_hilo_nuevo(h: Vector2i) -> void:
	_progreso[h] = 0.0
	var paso := func(v: float) -> void:
		_progreso[h] = v
		capa_hilos.queue_redraw()
	var tw := create_tween()
	tw.tween_method(paso, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _progreso.erase(h))


func _animar_hilo_roto(h: Vector2i) -> void:
	_hilo_roto = {"hilo": h, "t": 0.0}
	var paso := func(v: float) -> void:
		_hilo_roto["t"] = v
		capa_hilos.queue_redraw()
	var fin := func() -> void:
		_hilo_roto = {}
		capa_hilos.queue_redraw()
	var tw := create_tween()
	tw.tween_method(paso, 0.0, 1.0, 0.8)
	tw.tween_callback(fin)
	if _fotos.has(h.y):
		var foto: Control = _fotos[h.y]
		var x := foto.position.x
		var sacudida := create_tween()
		for d in [8.0, -8.0, 5.0, -5.0, 0.0]:
			sacudida.tween_property(foto, "position:x", x + d, 0.05)
