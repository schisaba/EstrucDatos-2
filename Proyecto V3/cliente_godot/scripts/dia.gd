## Escenario diurno: el jugador es el juez y ve la sala en primera persona.
##
## - Sala: acusados, abogados y testigos (clic sobre ellos = ver su perfil).
## - Estrado: 8 cartas en 3 fases (árbol del juicio + cola circular de turnos).
##   Al abrir una carta se reproduce su escena de diálogo (emociones por bloque,
##   "¡Objeción!" de los abogados y corte dramático en las acusaciones).
## - Expediente: pruebas ordenadas por el montículo de máximos y evidencias.
## - Objeción del juez: presentar la prueba que contradice una declaración.
extends Control

signal mostrar_mensaje(titulo: String, texto: String, extra: Control)
signal pedir_confirmacion(titulo: String, texto: String, accion: Callable)
signal abrir_corcho

const COLOR_CARTA := {
	0: Color("d9772b"), 1: Color("3b6fb6"), 2: Color("3b6fb6"), 3: Color("e3b83c"),
	4: Color("e3b83c"), 5: Color("c0577f"), 6: Color("c0577f"), 7: Color("d9772b"),
}
const NOMBRES_FASE := {1: "1 · Testigos", 2: "2 · Abogados", 3: "3 · Acusaciones"}
## Posición de cada actor en la sala: [x relativa, base y relativa, tamaño]
const POSICION_ACTOR := {
	"SOSPECHOSO_A": [0.1, 0.98, 150.0], "ABOGADO_A": [0.255, 0.95, 132.0],
	"TESTIGOS": [0.5, 0.72, 70.0], "ABOGADO_B": [0.745, 0.95, 132.0], "SOSPECHOSO_B": [0.9, 0.98, 150.0],
}

@onready var sala: Control = %Sala
@onready var actores: Control = %Actores
@onready var letrero: PanelContainer = %Letrero
@onready var titulo_caso: Label = %TituloCaso
@onready var fases: HBoxContainer = %Fases
@onready var label_hora: Label = %LabelHora
@onready var cartas: HBoxContainer = %Cartas
@onready var boton_expediente: Button = %BotonExpediente
@onready var boton_corcho: Button = %BotonCorcho
@onready var boton_objetar: Button = %BotonObjetar
@onready var boton_sentencia: Button = %BotonSentencia
@onready var capa_expediente: Control = %CapaExpediente
@onready var lista_ranking: VBoxContainer = %ListaRanking
@onready var lista_pruebas: VBoxContainer = %ListaPruebas
@onready var capa_elegir: Control = %CapaElegir
@onready var titulo_elegir: Label = %TituloElegir
@onready var texto_elegir: Label = %TextoElegir
@onready var opciones: VBoxContainer = %Opciones
@onready var dialogo = %Dialogo
@onready var efectos = %Efectos

var _caso: Dictionary = {}
var _caso_construido := -1
var _actores := {}  # clave -> Control
var _carta_seleccionada := -1
var _id_dialogo := -1
var _reproduciendo := false
var _bloques_pendientes: Array = []


func _ready() -> void:
	boton_expediente.icon = Util.icono("expediente")
	boton_sentencia.icon = Util.icono("mazo")
	boton_corcho.icon = Util.icono("corcho")
	boton_corcho.expand_icon = true
	boton_corcho.custom_minimum_size = Vector2(150, 54)
	boton_objetar.custom_minimum_size = Vector2(150, 0)
	boton_expediente.pressed.connect(_abrir_expediente)
	boton_corcho.pressed.connect(func(): abrir_corcho.emit())
	boton_objetar.pressed.connect(_abrir_objecion)
	boton_sentencia.pressed.connect(_abrir_sentencia)
	%BotonCerrarExpediente.pressed.connect(capa_expediente.hide)
	%BotonCancelarElegir.pressed.connect(capa_elegir.hide)
	letrero.add_theme_stylebox_override("panel", Util.caja(Color("2a1a10"), Util.COLOR_DORADO, 3, 8, 8))
	dialogo.efectos = efectos
	dialogo.obtener_retratos = _retratos_de
	dialogo.tiene_imagen = _tiene_imagen
	actores.resized.connect(_acomodar_actores)


func actualizar(estado: Dictionary) -> void:
	_caso = Api.caso()
	if _caso.is_empty() or _caso.get("faseActual", "") != "DIA":
		return
	if _caso_construido != int(_caso["id"]):
		_caso_construido = int(_caso["id"])
		_carta_seleccionada = -1
		_id_dialogo = -1
		_construir_actores()
	titulo_caso.text = "· CASO #%d · %s ·" % [int(_caso["id"]), str(_caso["descripcion"]).to_upper()]
	label_hora.text = "Hora del crimen: " + str(_caso["horaCrimen"])
	_actualizar_fases()
	_actualizar_cartas()
	_actualizar_botones()
	_resaltar_actor(str(_caso.get("actorAnimado", "")))
	if capa_expediente.visible:
		_llenar_expediente()

	var dlg: Dictionary = _caso.get("dialogo", {})
	var id := int(dlg.get("id", 0))
	if id != _id_dialogo:
		_id_dialogo = id
		var bloques: Array = dlg.get("bloques", [])
		if not bloques.is_empty():
			_reproducir(bloques)


func _reproducir(bloques: Array) -> void:
	if _reproduciendo:
		_bloques_pendientes = bloques
		return
	_reproduciendo = true
	await dialogo.reproducir(bloques)
	while not _bloques_pendientes.is_empty():
		var siguientes := _bloques_pendientes
		_bloques_pendientes = []
		await dialogo.reproducir(siguientes)
	_reproduciendo = false


func esta_reproduciendo() -> bool:
	return _reproduciendo


func _sospechoso(lado: String) -> Dictionary:
	var idx := int(_caso.get("idxSospechosoA" if lado == "A" else "idxSospechosoB", -1))
	var individuos: Array = _caso.get("individuos", [])
	return individuos[idx] if idx >= 0 and idx < individuos.size() else {}


func _testigos() -> Array:
	var lista: Array = []
	for ind in _caso.get("individuos", []):
		if int(ind["indice"]) != int(_caso["idxSospechosoA"]) and int(ind["indice"]) != int(_caso["idxSospechosoB"]):
			lista.append(ind)
	return lista


# ----------------------------------------------------------- retratos -----

func _retratos_de(actor: String, emocion: String) -> Array:
	match actor:
		"SOSPECHOSO_A":
			return [Util.textura_individuo(_sospechoso("A"), emocion)]
		"SOSPECHOSO_B":
			return [Util.textura_individuo(_sospechoso("B"), emocion)]
		"ABOGADO_A":
			return [Util.textura_abogado("A", emocion)]
		"ABOGADO_B":
			return [Util.textura_abogado("B", emocion)]
		"TESTIGOS":
			return _testigos().map(func(t): return Util.textura_individuo(t, emocion))
	return [Util.icono("mazo")]


func _tiene_imagen(actor: String, emocion: String) -> bool:
	match actor:
		"SOSPECHOSO_A":
			return Util.tiene_expresion(Util.base_individuo(_sospechoso("A")), emocion)
		"SOSPECHOSO_B":
			return Util.tiene_expresion(Util.base_individuo(_sospechoso("B")), emocion)
		"ABOGADO_A":
			return Util.tiene_expresion("abogado_a", emocion)
		"ABOGADO_B":
			return Util.tiene_expresion("abogado_b", emocion)
		"TESTIGOS":
			return false
	return true


# ------------------------------------------------------------------- sala --

func _construir_actores() -> void:
	Util.vaciar(actores)
	_actores.clear()
	var sosp_a := _sospechoso("A")
	var sosp_b := _sospechoso("B")
	_crear_actor("SOSPECHOSO_A", [Util.textura_individuo(sosp_a)], sosp_a.get("nombre", "A"), COLOR_CARTA[0])
	_crear_actor("ABOGADO_A", [Util.textura_abogado("A")], "Abogado de " + Util.nombre_corto(sosp_a.get("nombre", "A")), COLOR_CARTA[1])
	_crear_actor("TESTIGOS", _testigos().map(func(t): return Util.textura_individuo(t)), "Testigos", COLOR_CARTA[3])
	_crear_actor("ABOGADO_B", [Util.textura_abogado("B")], "Abogada de " + Util.nombre_corto(sosp_b.get("nombre", "B")), COLOR_CARTA[5])
	_crear_actor("SOSPECHOSO_B", [Util.textura_individuo(sosp_b)], sosp_b.get("nombre", "B"), COLOR_CARTA[7])
	_acomodar_actores.call_deferred()


func _crear_actor(clave: String, texturas: Array, nombre: String, color: Color) -> void:
	var lado: float = POSICION_ACTOR[clave][2]
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", -6)
	caja.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	caja.tooltip_text = "Ver perfil"
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", Util.caja(color.darkened(0.2), Color("1a120c"), 3, 6, 3))
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 2)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(fila)
	for tex in texturas:
		fila.add_child(Util.imagen(tex, Vector2(lado, lado)))
	caja.add_child(marco)
	var placa := PanelContainer.new()
	placa.theme_type_variation = &"PlacaNombre"
	placa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(Util.etiqueta(nombre, "", 12, Color(0.1, 0.08, 0.03)))
	caja.add_child(placa)
	caja.gui_input.connect(_clic_actor.bind(clave))
	actores.add_child(caja)
	_actores[clave] = caja


func _acomodar_actores() -> void:
	var w := actores.size.x
	var h := actores.size.y
	for clave in _actores:
		var caja: Control = _actores[clave]
		caja.reset_size()
		var pos: Array = POSICION_ACTOR[clave]
		caja.position = Vector2(w * pos[0] - caja.size.x / 2.0, h * pos[1] - caja.size.y)
		caja.pivot_offset = Vector2(caja.size.x / 2.0, caja.size.y)


func _clave_actor(actor: String) -> String:
	return "TESTIGOS" if actor.begins_with("TESTIGOS") else actor


func _resaltar_actor(actor: String) -> void:
	var activo := _clave_actor(actor)
	for clave in _actores:
		var nodo: Control = _actores[clave]
		var es_activo: bool = clave == activo
		var tw := create_tween().set_parallel()
		tw.tween_property(nodo, "scale", Vector2(1.08, 1.08) if es_activo else Vector2.ONE, 0.25)
		tw.tween_property(nodo, "modulate", Color.WHITE if es_activo else Color(0.75, 0.75, 0.78), 0.25)


func _clic_actor(evento: InputEvent, clave: String) -> void:
	if not (evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT):
		return
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	var titulo := ""
	match clave:
		"SOSPECHOSO_A", "SOSPECHOSO_B":
			var s := _sospechoso("A" if clave.ends_with("A") else "B")
			titulo = s["nombre"]
			var fila := HBoxContainer.new()
			fila.add_theme_constant_override("separation", 12)
			fila.add_child(Util.imagen(Util.textura_individuo(s), Vector2(120, 120)))
			var datos := Util.etiqueta("Relación: %s\nMóvil: %s\nCoartada: %s\nDice que estuvo en %s de %s a %s." % [
				s.get("relacion", ""), s.get("movil", ""), s["coartada"], s["lugarCoartada"], s["coartadaDesde"], s["coartadaHasta"]], "LabelPapel", 13)
			datos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			datos.custom_minimum_size = Vector2(380, 0)
			fila.add_child(datos)
			caja.add_child(fila)
		"TESTIGOS":
			titulo = "Panel de testigos"
			var nombres := PackedStringArray()
			for t in _testigos():
				nombres.append("%s (%s)" % [t["nombre"], t.get("relacion", "")])
			var l := Util.etiqueta("\n".join(nombres), "LabelPapel", 13)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(480, 0)
			caja.add_child(l)
		_:
			var s := _sospechoso("A" if clave.ends_with("A") else "B")
			titulo = ("Abogado de " if clave.ends_with("A") else "Abogada de ") + str(s.get("nombre", ""))
	# Pruebas ya presentadas por este actor
	var grupo_cartas := {"SOSPECHOSO_A": [0], "ABOGADO_A": [1, 2], "TESTIGOS": [3, 4], "ABOGADO_B": [5, 6], "SOSPECHOSO_B": [7]}
	for id in grupo_cartas[clave]:
		var c := _carta(id)
		if c.get("revelada", false):
			var l := Util.etiqueta("• %s: %s" % [c["titulo"], c["detalle"]], "LabelPapel", 12)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(480, 0)
			caja.add_child(l)
	mostrar_mensaje.emit(titulo, "", caja)


# ----------------------------------------------------------- fases/cartas --

func _actualizar_fases() -> void:
	Util.vaciar(fases)
	var actual := int(_caso.get("etapaTurno", 1))
	var todas := true
	for c in _caso.get("cartasMesa", []):
		if not c["revelada"]:
			todas = false
	for n in [1, 2, 3]:
		var chip := Util.etiqueta(NOMBRES_FASE[n], "", 12)
		var color: Color = Util.COLOR_FASE[n]
		if n < actual or (n == actual and todas):
			chip.text += " ✓"
			chip.add_theme_stylebox_override("normal", Util.caja(color.darkened(0.55), Color.TRANSPARENT, 0, 10, 4))
			chip.add_theme_color_override("font_color", Color(0.8, 0.78, 0.7))
		elif n == actual:
			chip.add_theme_stylebox_override("normal", Util.caja(color, Color.WHITE, 2, 10, 4))
			chip.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03))
		else:
			chip.add_theme_stylebox_override("normal", Util.caja(Color(0, 0, 0, 0), color.darkened(0.3), 2, 10, 4))
			chip.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
		fases.add_child(chip)


func _actualizar_cartas() -> void:
	Util.vaciar(cartas)
	var etapa := int(_caso.get("etapaTurno", 1))
	for carta in _caso.get("cartasMesa", []):
		var id := int(carta["idCarta"])
		var fase := int(carta["numeroEtapa"])
		var revelada: bool = carta["revelada"]
		var disponible := revelada or fase <= etapa
		var color: Color = COLOR_CARTA.get(id, Color.GRAY)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(98, 0)
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.tooltip_text = "Volver a ver la escena" if revelada else ("Abrir" if disponible else "Disponible en la fase %d" % fase)
		var fondo := color.lerp(Color("efe6cf"), 0.55) if revelada else (color if disponible else color.darkened(0.6))
		var borde := Util.COLOR_DORADO if id == _carta_seleccionada else (Color.WHITE if disponible and not revelada else color.darkened(0.5))
		panel.add_theme_stylebox_override("panel", Util.caja(fondo, borde, 4 if id == _carta_seleccionada else 2, 8, 5))
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		panel.add_child(v)
		var tinta := Color(0.1, 0.08, 0.05) if disponible else Color(0.75, 0.72, 0.65)
		var titulo := Util.etiqueta(carta["titulo"], "", 10, tinta)
		titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo.custom_minimum_size = Vector2(86, 28)
		titulo.max_lines_visible = 2
		v.add_child(titulo)
		var numero := Util.etiqueta(str(fase), "LabelTitulo", 30, tinta)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(numero)
		var estado := Util.etiqueta("✓ Ver de nuevo" if revelada else ("Abrir" if disponible else "Fase %d" % fase), "", 10, tinta)
		estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(estado)
		panel.gui_input.connect(_clic_carta.bind(id))
		cartas.add_child(panel)
		if disponible and not revelada:
			var pulso := panel.create_tween().set_loops()
			pulso.tween_property(panel, "modulate", Color(1.15, 1.15, 1.15), 0.6)
			pulso.tween_property(panel, "modulate", Color.WHITE, 0.6)


func _clic_carta(evento: InputEvent, id: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		abrir_carta(id)


func abrir_carta(id: int) -> void:
	_carta_seleccionada = id
	Api.pedir("/clic_carta?id=%d" % id)


func _carta(id: int) -> Dictionary:
	for c in _caso.get("cartasMesa", []):
		if int(c["idCarta"]) == id:
			return c
	return {}


func _actualizar_botones() -> void:
	var carta := _carta(_carta_seleccionada)
	var puede: bool = not carta.is_empty() and carta.get("esDeclaracion", false) and carta.get("revelada", false) and not _caso.get("contradiccionHallada", false)
	boton_objetar.disabled = not puede
	boton_objetar.tooltip_text = "Ya demostraste la contradicción." if _caso.get("contradiccionHallada", false) else "Abre (o vuelve a abrir) una acusación de la fase 3 para objetarla."
	var vertice := int(_caso.get("verticesPista", [-1, -1, -1])[2])
	var conectado := false
	for a in _caso.get("corcho", {}).get("aristas", []):
		if int(a["a"]) == vertice or int(a["b"]) == vertice:
			conectado = true
	boton_corcho.text = "Corcho (¡nueva pista!)" if _caso.get("testimonioClaveRevelado", false) and not conectado else "Corcho"


# -------------------------------------------------------------- expediente --

func _abrir_expediente() -> void:
	_llenar_expediente()
	capa_expediente.show()


func _llenar_expediente() -> void:
	Util.vaciar(lista_ranking)
	Util.vaciar(lista_pruebas)
	lista_ranking.add_child(Util.etiqueta("PRUEBAS POR RELEVANCIA (de mayor a menor)", "LabelMaquina", 13))
	var ranking: Array = _caso.get("rankingPruebas", [])
	if ranking.is_empty():
		lista_ranking.add_child(Util.etiqueta("Aún no has abierto cartas.", "LabelPapel"))
	for i in ranking.size():
		var item: Dictionary = ranking[i]
		var panel := PanelContainer.new()
		var color: Color = COLOR_CARTA.get(int(item["idCarta"]), Color.GRAY)
		panel.add_theme_stylebox_override("panel", Util.caja(Color("f7f1e1"), Util.COLOR_DORADO if i == 0 else color, 3 if i == 0 else 2, 6, 8))
		var v := VBoxContainer.new()
		panel.add_child(v)
		var cab := HBoxContainer.new()
		v.add_child(cab)
		var t := Util.etiqueta(("PRUEBA PRINCIPAL" if i == 0 else "#%d" % int(item["posicion"])) + " · Fase %d · %s" % [int(item["numeroEtapa"]), item["titulo"]], "LabelPapel", 13)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		cab.add_child(t)
		var peso := Util.etiqueta("%d pts" % int(item["peso"]), "", 12, Color(0.08, 0.06, 0.03))
		peso.add_theme_stylebox_override("normal", Util.caja(color, Color.TRANSPARENT, 0, 8, 3))
		cab.add_child(peso)
		var d := Util.etiqueta(item["detalle"], "LabelPapel", 12)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		lista_ranking.add_child(panel)

	lista_pruebas.add_child(Util.etiqueta("EVIDENCIAS DEL CASO", "LabelMaquina", 13))
	for ev in _caso.get("evidencias", []):
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		var img := Util.imagen(Util.icono(ev["icono"]), Vector2(64, 64))
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fila.add_child(img)
		var l := Util.etiqueta("%s · %s\n%s" % [ev["titulo"], ev["objeto"], ev["descripcion"]], "LabelPapel", 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(l)
		lista_pruebas.add_child(fila)
	lista_pruebas.add_child(Util.etiqueta("ACUSADOS", "LabelMaquina", 13))
	for lado in ["A", "B"]:
		var s := _sospechoso(lado)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		fila.add_child(Util.imagen(Util.textura_individuo(s), Vector2(64, 64)))
		var l := Util.etiqueta("%s\n%s\nMóvil: %s" % [s["nombre"], s.get("relacion", ""), s.get("movil", "")], "LabelPapel", 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(l)
		lista_pruebas.add_child(fila)


# --------------------------------------------------- objeción y sentencia --

func _abrir_objecion() -> void:
	var declaracion := _carta(_carta_seleccionada)
	if declaracion.is_empty():
		return
	titulo_elegir.text = "¿Qué prueba contradice esta acusación?"
	texto_elegir.text = "%s:\n\"%s\"" % [declaracion["titulo"], declaracion["detalle"]]
	Util.vaciar(opciones)
	for c in _caso.get("cartasMesa", []):
		if not c["revelada"] or c["esDeclaracion"]:
			continue
		var b := Button.new()
		b.text = "%s  —  %s" % [c["titulo"], c["autor"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = c["detalle"]
		b.pressed.connect(presentar_prueba.bind(int(c["idCarta"])))
		opciones.add_child(b)
	capa_elegir.show()


func presentar_prueba(id_prueba: int) -> void:
	capa_elegir.hide()
	await efectos.objecion("¡OBJECIÓN!")
	Api.pedir("/objetar?carta=%d&prueba=%d" % [_carta_seleccionada, id_prueba])


func _abrir_sentencia() -> void:
	titulo_elegir.text = "Dictar sentencia"
	texto_elegir.text = "¿A quién declaras culpable? Esta decisión cierra el expediente."
	Util.vaciar(opciones)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 20)
	opciones.add_child(fila)
	for lado in ["A", "B"]:
		var s := _sospechoso(lado)
		var b := Button.new()
		b.text = "Culpable: " + str(s.get("nombre", lado))
		b.icon = Util.textura_individuo(s)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(240, 230)
		b.theme_type_variation = &"BotonRojo"
		b.pressed.connect(_confirmar_veredicto.bind(int(s["indice"]), str(s["nombre"])))
		fila.add_child(b)
	capa_elegir.show()


func _confirmar_veredicto(idx: int, nombre: String) -> void:
	capa_elegir.hide()
	pedir_confirmacion.emit("Dictar sentencia", "¿Declaras culpable a %s?" % nombre, Api.pedir.bind("/veredicto?idx=%d" % idx))
