## Escenario nocturno: el jugador es el investigador.
##
## Izquierda: cabina de interrogatorio con el implicado llamado y la fila de
## implicados. Derecha: la MESA con documentos que se arrastran libremente
## (expediente, ficha, coartada, evidencias y libreta) y el tablero de corcho.
extends Control

signal mostrar_mensaje(titulo: String, texto: String, extra: Control)

@onready var cabina: PanelContainer = %Cabina
@onready var ventana: PanelContainer = %Ventana
@onready var retrato_cabina: TextureRect = %RetratoCabina
@onready var mostrador: PanelContainer = %Mostrador
@onready var nombre_cabina: Label = %NombreCabina
@onready var relacion_cabina: Label = %RelacionCabina
@onready var fila_implicados: HBoxContainer = %FilaImplicados
@onready var reloj: Label = %Reloj
@onready var intentos: Label = %Intentos
@onready var pestanas: TabContainer = %Pestanas
@onready var mesa: Control = %Mesa
@onready var corcho = %Corcho
@onready var info_caso: Label = %InfoCaso
@onready var info_detalle: Label = %InfoDetalle
@onready var boton_evidencia: Button = %BotonEvidencia
@onready var boton_pasar_dia: Button = %BotonPasarDia

## Posición inicial de cada documento sobre la mesa.
const POSICIONES := {
	"expediente": Vector2(12, 12), "evidencia0": Vector2(16, 262), "evidencia1": Vector2(176, 272),
	"ficha": Vector2(332, 12), "coartada": Vector2(648, 12), "libreta": Vector2(648, 196),
}
const INCLINACION := {
	"expediente": -1.5, "evidencia0": 3.0, "evidencia1": -2.5, "ficha": 1.0, "coartada": -1.0, "libreta": 1.5,
}

var _caso: Dictionary = {}
var _id_caso := -1
var _docs := {}  # clave -> Documento
var _sello_mostrado := ""
var _persona_en_cabina := -1


func _ready() -> void:
	boton_evidencia.pressed.connect(Api.pedir.bind("/evidencia"))
	boton_pasar_dia.pressed.connect(Api.pedir.bind("/pasar_dia"))
	%BotonOrdenar.pressed.connect(_ordenar_mesa)
	corcho.persona_seleccionada.connect(_inspeccionar)
	corcho.pista_seleccionada.connect(_ampliar_evidencia)
	pestanas.set_tab_title(0, "Mesa de trabajo")
	pestanas.set_tab_title(1, "Tablero de corcho")
	mesa.draw.connect(_dibujar_mesa)
	mesa.resized.connect(mesa.queue_redraw)

	cabina.add_theme_stylebox_override("panel", Util.caja(Util.NOCHE_PARED, Color("262b22"), 3, 4, 10))
	ventana.add_theme_stylebox_override("panel", Util.caja(Color("2d4a4a"), Color("161a14"), 6, 2, 0))
	mostrador.add_theme_stylebox_override("panel", Util.caja(Color("6b5640"), Color("3a2c20"), 3, 2, 6))
	retrato_cabina.material = Util.material_pixelado()


func actualizar(estado: Dictionary) -> void:
	var caso := Api.caso()
	if caso.is_empty():
		return
	if int(caso["id"]) != _id_caso:
		_id_caso = int(caso["id"])
		_crear_documentos()
	_caso = caso
	_actualizar_cabina()
	_actualizar_documentos()
	_actualizar_barra(estado)
	corcho.actualizar(_caso, estado.get("estadoAlerta", ""))
	if estado.get("estadoAlerta", "") == "NUEVA_EVIDENCIA":
		var k: int = int(_caso.get("evidenciasMostradas", 1)) - 1
		var doc: Documento = _docs.get("evidencia%d" % k)
		if doc:
			_animar_entrada(doc)


func _inspeccionar(indice: int) -> void:
	Api.pedir("/inspeccionar?idx=%d" % indice)


func _sellar(rol: int) -> void:
	Api.pedir("/sellar?idx=%d&rol=%d" % [int(_caso.get("individuoInspeccionado", 0)), rol])


# ------------------------------------------------------------------ cabina --

func _actualizar_cabina() -> void:
	var individuos: Array = _caso.get("individuos", [])
	var idx := clampi(int(_caso.get("individuoInspeccionado", 0)), 0, 4)
	var ind: Dictionary = individuos[idx]
	retrato_cabina.texture = Util.textura_individuo(ind)
	nombre_cabina.text = ind["nombre"]
	relacion_cabina.text = ind.get("relacion", "")
	if idx != _persona_en_cabina:
		_persona_en_cabina = idx
		retrato_cabina.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(retrato_cabina, "modulate:a", 1.0, 0.25)

	Util.vaciar(fila_implicados)
	for ind_fila in individuos:
		var i := int(ind_fila["indice"])
		var caja := PanelContainer.new()
		var borde := Util.COLOR_DORADO if i == idx else Color("1e221a")
		caja.add_theme_stylebox_override("panel", Util.caja(Color("262b22"), borde, 2, 2, 2))
		caja.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		caja.tooltip_text = ind_fila["nombre"]
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 1)
		caja.add_child(v)
		v.add_child(Util.imagen(Util.textura_individuo(ind_fila), Vector2(48, 48), true))
		var marca := "SOSP." if int(ind_fila["rolNoche"]) == 1 else ("✓" if ind_fila.get("revisada", false) else "·")
		var color_marca := Color("ff8a80") if int(ind_fila["rolNoche"]) == 1 else Color(0.75, 0.77, 0.63)
		var l := Util.etiqueta(marca, "LabelMaquina", 10, color_marca)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		caja.gui_input.connect(_clic_fila.bind(i))
		fila_implicados.add_child(caja)

	reloj.text = "CRIMEN %s" % _caso.get("horaCrimen", "--:--")
	var restantes := int(_caso.get("intentosRestantes", 2))
	intentos.text = "INTENTOS " + "●".repeat(restantes) + "○".repeat(maxi(0, 2 - restantes))
	intentos.tooltip_text = "Intentos para llevar al culpable a juicio. Si fallas los 2, el caso se archiva sin resolver."


func _clic_fila(evento: InputEvent, indice: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_inspeccionar(indice)


# -------------------------------------------------------------------- mesa --

func _dibujar_mesa() -> void:
	var r := Rect2(Vector2.ZERO, mesa.size)
	mesa.draw_rect(r, Util.NOCHE_MESA)
	var tablon := 46.0
	var y := 0.0
	var i := 0
	while y < r.size.y:
		var c := Util.NOCHE_MESA.darkened(0.06 if i % 2 == 0 else 0.0)
		mesa.draw_rect(Rect2(0, y, r.size.x, tablon), c)
		mesa.draw_line(Vector2(0, y), Vector2(r.size.x, y), Util.NOCHE_MESA_OSCURA, 2.0)
		y += tablon
		i += 1
	# Luz de la lámpara
	for paso in 6:
		var radio := 420.0 - paso * 60.0
		mesa.draw_circle(Vector2(r.size.x * 0.45, r.size.y * 0.35), radio, Color(1.0, 0.9, 0.6, 0.025))
	mesa.draw_rect(r, Color(0, 0, 0, 0.35), false, 6.0)


func _crear_documentos() -> void:
	for doc in _docs.values():
		doc.queue_free()
	_docs.clear()
	_sello_mostrado = ""
	var colores := {
		"expediente": Util.DOC_EXPEDIENTE, "ficha": Util.DOC_FICHA, "coartada": Util.DOC_COARTADA,
		"libreta": Util.DOC_LIBRETA, "evidencia0": Util.DOC_EVIDENCIA, "evidencia1": Util.DOC_EVIDENCIA,
	}
	var anchos := {"expediente": 304, "ficha": 300, "coartada": 280, "libreta": 280, "evidencia0": 150, "evidencia1": 150}
	for clave in ["expediente", "evidencia0", "evidencia1", "ficha", "coartada", "libreta"]:
		var doc := Documento.new()
		doc.configurar(colores[clave], INCLINACION[clave])
		doc.custom_minimum_size = Vector2(anchos[clave], 0)
		doc.position = POSICIONES[clave]
		doc.pivot_offset = Vector2(anchos[clave] / 2.0, 60)
		var v := VBoxContainer.new()
		v.name = "Contenido"
		v.custom_minimum_size = Vector2(anchos[clave] - 24, 0)
		v.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_theme_constant_override("separation", 4)
		doc.add_child(v)
		mesa.add_child(doc)
		_docs[clave] = doc
		if clave.begins_with("evidencia"):
			doc.abierto.connect(_ampliar_evidencia.bind(int(clave.right(1))))


func _ordenar_mesa() -> void:
	for clave in _docs:
		var doc: Documento = _docs[clave]
		var tw := create_tween()
		tw.tween_property(doc, "position", POSICIONES[clave], 0.3).set_trans(Tween.TRANS_SINE)


func _contenido(clave: String) -> VBoxContainer:
	var doc: Documento = _docs[clave]
	var v: VBoxContainer = doc.get_node("Contenido")
	Util.vaciar(v)
	return v


func _encabezado(v: VBoxContainer, texto: String) -> void:
	v.add_child(Util.etiqueta(texto, "LabelMaquina", 13))
	var linea := ColorRect.new()
	linea.color = Color(0.3, 0.25, 0.18, 0.6)
	linea.custom_minimum_size = Vector2(0, 2)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(linea)


func _texto(v: Control, texto: String, tam := 13, color := Util.COLOR_TINTA, ancho := -1.0) -> Label:
	var l := Util.etiqueta(texto, "LabelPapel", tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Un texto con salto de línea necesita saber su ancho de antemano; si no,
	# calcula su alto como si cupiera una palabra por línea y el papel se alarga.
	l.custom_minimum_size.x = ancho if ancho > 0 else v.custom_minimum_size.x
	v.add_child(l)
	return l


func _actualizar_documentos() -> void:
	var individuos: Array = _caso.get("individuos", [])
	var idx := clampi(int(_caso.get("individuoInspeccionado", 0)), 0, 4)
	var ind: Dictionary = individuos[idx]

	# Expediente del caso
	var v := _contenido("expediente")
	_encabezado(v, "EXPEDIENTE #%d · URGENCIA %s" % [int(_caso["id"]), Util.texto_urgencia(int(_caso["prioridad"]))])
	var titulo := Util.etiqueta(_caso["descripcion"], "LabelTituloPapel", 16)
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.custom_minimum_size.x = v.custom_minimum_size.x
	v.add_child(titulo)
	_texto(v, "Afectado: %s, %s." % [_caso.get("afectado", "?"), _caso.get("rolAfectado", "")])
	_texto(v, "Hechos: %s en %s." % [_caso.get("metodoCrimen", "?"), _caso.get("lugarCrimen", "?")])
	_texto(v, "Hora del crimen: %s" % _caso.get("horaCrimen", "?"), 14, Color("8a1f1f"))
	_texto(v, _caso.get("hallazgo", ""), 12, Color(0.3, 0.26, 0.2))

	# Ficha de identidad del implicado en la cabina
	v = _contenido("ficha")
	_encabezado(v, "FICHA DE IDENTIDAD · %d/5" % (idx + 1))
	var cabecera := HBoxContainer.new()
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecera.add_theme_constant_override("separation", 8)
	v.add_child(cabecera)
	cabecera.add_child(Util.imagen(Util.textura_individuo(ind), Vector2(84, 84), true))
	var datos := VBoxContainer.new()
	datos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	datos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(datos)
	var ancho_datos := v.custom_minimum_size.x - 84 - 8
	var nombre := Util.etiqueta(ind["nombre"], "LabelTituloPapel", 15)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.custom_minimum_size.x = ancho_datos
	datos.add_child(nombre)
	var relacion := str(ind.get("relacion", ""))
	_texto(datos, relacion.left(1).to_upper() + relacion.substr(1), 12, Util.COLOR_TINTA, ancho_datos)
	_texto(v, "MÓVIL POSIBLE: " + str(ind.get("movil", "")), 12, Color("6b2a22"))
	_texto(v, "En la escena: " + str(ind["contexto"]), 12)
	var rasgos: Array = ind.get("rasgos", [])
	if rasgos.is_empty():
		_texto(v, "RASGOS: (ficha sin revisar: llama a la persona desde la fila)", 12, Color(0.4, 0.35, 0.3))
	else:
		var lineas := PackedStringArray()
		for r in rasgos:
			lineas.append("• " + str(r))
		_texto(v, "RASGOS:\n" + "\n".join(lineas), 12)
	var sellos := HBoxContainer.new()
	sellos.alignment = BoxContainer.ALIGNMENT_CENTER
	sellos.add_theme_constant_override("separation", 8)
	v.add_child(sellos)
	var es_sospechoso := int(ind["rolNoche"]) == 1
	var b_sosp := Button.new()
	b_sosp.text = "SOSPECHOSO"
	b_sosp.theme_type_variation = &"BotonRojo"
	b_sosp.add_theme_font_size_override("font_size", 13)
	b_sosp.disabled = es_sospechoso
	b_sosp.pressed.connect(_sellar.bind(1))
	sellos.add_child(b_sosp)
	var b_test := Button.new()
	b_test.text = "TESTIGO"
	b_test.theme_type_variation = &"BotonVerde"
	b_test.add_theme_font_size_override("font_size", 13)
	b_test.disabled = not es_sospechoso
	b_test.pressed.connect(_sellar.bind(0))
	sellos.add_child(b_test)
	_actualizar_sello(_docs["ficha"], es_sospechoso, "%d:%d" % [int(_caso["id"]), idx])

	# Declaración de coartada
	v = _contenido("coartada")
	_encabezado(v, "DECLARACIÓN DE COARTADA")
	_texto(v, "\"%s\"" % ind["coartada"], 13)
	_texto(v, "Lugar: %s\nDe %s a %s" % [ind["lugarCoartada"], ind["coartadaDesde"], ind["coartadaHasta"]], 13, Color("1f3b6b"))
	_texto(v, "Firma: %s" % ind["nombre"], 11, Color(0.35, 0.3, 0.25))

	# Evidencias (gráficas)
	var evidencias := {}
	for ev in _caso.get("evidencias", []):
		evidencias[int(ev["idPista"])] = ev
	for k in 2:
		v = _contenido("evidencia%d" % k)
		_encabezado(v, "EVIDENCIA Nº%d" % (k + 1))
		if evidencias.has(k):
			var ev: Dictionary = evidencias[k]
			var img := Util.imagen(Util.icono(ev["icono"]), Vector2(110, 96))
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			v.add_child(img)
			var obj := _texto(v, ev["objeto"], 12)
			obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var pista := Util.etiqueta("doble clic: ampliar", "LabelPapel", 10, Color(0.35, 0.28, 0.2))
			pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(pista)
			_docs["evidencia%d" % k].visible = true
		else:
			_docs["evidencia%d" % k].visible = false

	# Libreta del detective (diccionario rasgo -> personas)
	v = _contenido("libreta")
	_encabezado(v, "LIBRETA DEL DETECTIVE")
	var libreta: Array = _caso.get("libreta", [])
	var consulta: Variant = _caso.get("consulta")
	var rasgo_consultado: String = consulta["rasgo"] if consulta is Dictionary else ""
	if libreta.is_empty():
		_texto(v, "Vacía. Cada ficha que revisas se anota aquí, ordenada por rasgo.", 12)
	else:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 140)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		var lista := VBoxContainer.new()
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lista.add_theme_constant_override("separation", 2)
		scroll.add_child(lista)
		for entrada in libreta:
			var rasgo: String = entrada["rasgo"]
			var b := Button.new()
			b.text = "%s (%d)" % [rasgo, entrada["individuos"].size()]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 12)
			b.clip_text = true
			if rasgo == rasgo_consultado:
				b.theme_type_variation = &"BotonPrincipal"
			b.pressed.connect(Api.pedir.bind("/consultar_rasgo?r=" + rasgo.uri_encode()))
			lista.add_child(b)
	for doc in _docs.values():
		doc.reset_size.call_deferred()
	if consulta is Dictionary:
		var nombres := PackedStringArray()
		for i in consulta["individuos"]:
			nombres.append(Util.nombre_corto(individuos[int(i)]["nombre"]))
		_texto(v, "→ %s: %s" % [rasgo_consultado, ", ".join(nombres) if not nombres.is_empty() else "nadie"], 12, Color("6b2a22"))
		corcho.resaltar(consulta["individuos"])
	else:
		corcho.resaltar([])


func _actualizar_sello(doc: Documento, es_sospechoso: bool, clave: String) -> void:
	# El sello se crea UNA sola vez por documento y luego solo se muestra u oculta.
	var sello: Label
	if not doc.has_meta("sello"):
		sello = Util.etiqueta("SOSPECHOSO", "LabelMaquina", 26, Color(0.7, 0.13, 0.16, 0.85))
		sello.name = "Sello"
		sello.add_theme_stylebox_override("normal", Util.caja(Color(0, 0, 0, 0), Color(0.7, 0.13, 0.16, 0.85), 4, 6, 4))
		sello.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sello.top_level = false
		var capa := Control.new()
		capa.name = "CapaSello"
		capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		doc.add_child(capa)
		capa.add_child(sello)
		sello.position = Vector2(120, 34)
		sello.rotation = -0.25
		doc.set_meta("sello", sello)
	sello = doc.get_meta("sello")
	sello.visible = es_sospechoso
	if es_sospechoso and _sello_mostrado != clave:
		_sello_mostrado = clave
		sello.pivot_offset = sello.size / 2.0
		sello.scale = Vector2(2.2, 2.2)
		sello.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(sello, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_IN)
		tw.tween_property(sello, "modulate:a", 1.0, 0.12)
	elif not es_sospechoso and _sello_mostrado == clave:
		_sello_mostrado = ""


func _animar_entrada(doc: Control) -> void:
	doc.move_to_front()
	var destino := doc.position
	doc.position = destino + Vector2(0, mesa.size.y)
	var tw := create_tween()
	tw.tween_property(doc, "position", destino, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _ampliar_evidencia(id_pista: int) -> void:
	for ev in _caso.get("evidencias", []):
		if int(ev["idPista"]) == id_pista:
			var caja := CenterContainer.new()
			var img := Util.imagen(Util.icono(ev["icono"]), Vector2(220, 220))
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			caja.add_child(img)
			mostrar_mensaje.emit("%s · %s" % [ev["titulo"], ev["objeto"]], ev["descripcion"], caja)


# -------------------------------------------------------------------- barra --

func _actualizar_barra(estado: Dictionary) -> void:
	var detective := "sin asignar (elige uno arriba)"
	var id_det := int(_caso.get("idDetective", -1))
	if id_det >= 0:
		detective = estado["detectives"][id_det]["nombre"]
	var revisadas := 0
	var sospechosos := 0
	for ind in _caso.get("individuos", []):
		if ind.get("revisada", false):
			revisadas += 1
		if int(ind["rolNoche"]) == 1:
			sospechosos += 1
	info_caso.text = "Caso #%d · %s" % [int(_caso["id"]), _caso["descripcion"]]
	info_detalle.text = "Detective: %s   Fichas: %d/5   Sospechosos: %d/2   Amonestaciones: %d   Intentos: %d" % [
		detective, revisadas, sospechosos, int(_caso["amonestaciones"]), int(_caso.get("intentosRestantes", 2))]
	var pistas := int(_caso.get("evidenciasMostradas", 0))
	boton_evidencia.text = "Recolectar evidencia (%d/2)" % pistas
	boton_evidencia.disabled = pistas >= 2
