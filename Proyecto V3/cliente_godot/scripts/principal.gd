## Escena principal: barra superior, cambio Noche/Día, ventanas y avisos.
##
## Escucha a [Api] y reparte el estado del servidor a las vistas. También
## muestra las amonestaciones (papeletas), los resultados de cada caso y las
## transiciones entre la noche y el día.
extends Control

const TEXTO_AYUDA := """[b][color=#f4e6b8]NOCHE — Eres el investigador[/color][/b]
1. Asigna un detective (barra superior) y lee el [b]expediente[/b] del caso sobre la mesa.
2. Llama a cada implicado a la [b]cabina[/b] (fila de la izquierda): su ficha y su coartada caen sobre la mesa. Cada ficha revisada se anota en la [b]libreta[/b], ordenada por rasgo. Los documentos se pueden arrastrar y acomodar.
3. Pulsa [b]Recolectar evidencia[/b]: aparecen objetos hallados en la escena (doble clic para ampliar). Deduce qué rasgo del culpable revela cada uno.
4. En el [b]tablero de corcho[/b], arrastra desde una evidencia hasta la foto de quien encaje con ella para tender un [color=#ff6b6b]hilo rojo[/color]. Un hilo falso es una [b]amonestación[/b] (−10 pts). Clic derecho sobre un hilo para retirarlo.
5. Sella a [b]2 sospechosos[/b] y pasa al día. Solo tienes [b]2 intentos[/b]: si el culpable queda libre dos veces, el caso se archiva.

[b][color=#f4e6b8]DÍA — Eres el juez[/color][/b]
1. Abre las cartas del estrado en orden: [color=#e3b83c]Fase 1 testigos[/color] → [color=#7fa8e6]Fase 2 abogados[/color] → [color=#f0a060]Fase 3 acusaciones[/color]. Clic o espacio para avanzar el diálogo.
2. Los testigos revelan una pista nueva: llévala al [b]Corcho[/b]. Solo el culpable conecta con todas.
3. Compara los registros horarios con la [b]hora del crimen[/b]. Si un acusado miente en su acusación, vuelve a abrirla y pulsa [b]¡Objeción![/b] para presentar la prueba que lo contradice (+50 pts). Haz clic en los personajes para ver su perfil.
4. Dicta sentencia. Veredicto correcto +100 pts · hilo correcto +5 · amonestación −10 · veredicto erróneo −50.

[color=#a9a391]F1 abre el panel técnico con el estado de las estructuras de datos (para la sustentación).[/color]"""

@onready var detectives_box: HBoxContainer = %Detectives
@onready var puntaje: Label = %Puntaje
@onready var placa_fase: PanelContainer = %PlacaFase
@onready var label_fase: Label = %LabelFase
@onready var mensaje: Label = %Mensaje
@onready var cola: Label = %Cola
@onready var noche = %Noche
@onready var dia = %Dia
@onready var capa_corcho_dia: Control = %CapaCorchoDia
@onready var corcho_dia = %CorchoDia
@onready var panel_tecnico = %PanelTecnico
@onready var avisos: Control = %Avisos
@onready var modal: Control = %Modal
@onready var titulo_modal: Label = %TituloModal
@onready var texto_modal: Label = %TextoModal
@onready var extra_modal: VBoxContainer = %ExtraModal
@onready var boton_modal_ok: Button = %BotonModalOk
@onready var boton_modal_cancelar: Button = %BotonModalCancelar
@onready var ayuda: Control = %Ayuda
@onready var conexion: Control = %Conexion
@onready var texto_conexion: Label = %TextoConexion
@onready var transicion: ColorRect = %Transicion
@onready var texto_transicion: Label = %TextoTransicion

var _fase_anterior := ""
var _caso_anterior := -1
var _accion_modal: Callable
var _al_cerrar_modal: Callable
var _modales_pendientes: Array[Dictionary] = []
var _en_transicion := false
var _pila_avisos: VBoxContainer


func _ready() -> void:
	Api.estado_actualizado.connect(_al_recibir_estado)
	Api.conexion_cambiada.connect(_al_cambiar_conexion)
	noche.mostrar_mensaje.connect(mostrar_modal)
	dia.mostrar_mensaje.connect(mostrar_modal)
	dia.pedir_confirmacion.connect(mostrar_confirmacion)
	dia.abrir_corcho.connect(capa_corcho_dia.show)
	corcho_dia.pista_seleccionada.connect(_mostrar_pista)
	%BotonCerrarCorcho.pressed.connect(capa_corcho_dia.hide)
	boton_modal_ok.pressed.connect(_cerrar_modal.bind(true))
	boton_modal_cancelar.pressed.connect(_cerrar_modal.bind(false))
	%BotonAyuda.pressed.connect(ayuda.show)
	%BotonCerrarAyuda.pressed.connect(ayuda.hide)
	%BotonTecnico.pressed.connect(panel_tecnico.alternar)
	%BotonReintentar.pressed.connect(Api.reintentar)
	%TextoAyuda.text = TEXTO_AYUDA
	%BotonReintentar.hide()
	ayuda.show()
	if "--autoprueba" in OS.get_cmdline_user_args():
		var prueba: Node = load("res://herramientas/autoprueba.gd").new()
		add_child(prueba)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode == KEY_F1:
			panel_tecnico.alternar()
		elif evento.keycode == KEY_ESCAPE:
			if modal.visible:
				_cerrar_modal(false)
			elif capa_corcho_dia.visible:
				capa_corcho_dia.hide()
			elif ayuda.visible:
				ayuda.hide()


# ------------------------------------------------------------------- estado --

func _al_cambiar_conexion(conectado: bool, texto: String) -> void:
	conexion.visible = not conectado
	texto_conexion.text = texto
	%BotonReintentar.visible = not conectado and texto.begins_with("No se pudo")


func _al_recibir_estado(estado: Dictionary) -> void:
	mensaje.text = estado.get("mensaje", "")
	_actualizar_barra(estado)
	panel_tecnico.actualizar(estado)
	var caso := Api.caso()
	if caso.is_empty():
		return
	var alerta: String = estado.get("estadoAlerta", "NORMAL")
	var fase: String = caso["faseActual"]
	var id := int(caso["id"])

	match alerta:
		"ERROR_VALIDACION":
			mostrar_modal("Requisito faltante", estado["mensaje"])
		"FALLO_NOCHE":
			mostrar_modal("El fiscal rechaza el caso", estado["mensaje"])
			_mostrar_papeleta(int(caso["amonestaciones"]), estado["mensaje"])
		"AMONESTACION", "OBJECION_FALLIDA":
			_mostrar_papeleta(int(caso["amonestaciones"]), estado["mensaje"])
		"NUEVA_EVIDENCIA", "TESTIMONIO_CLAVE", "OBJECION_OK":
			_mostrar_aviso(estado["mensaje"])

	if alerta in ["VEREDICTO_OK", "VEREDICTO_FAIL", "CASO_PERDIDO"]:
		capa_corcho_dia.hide()
		_mostrar_resultado(estado)
	elif fase == "DIA" and _fase_anterior == "NOCHE" and id == _caso_anterior:
		_transicion("AMANECE", "Comienza la audiencia del caso #%d" % id)
	else:
		_aplicar_vista()
	_fase_anterior = fase
	_caso_anterior = id


func _aplicar_vista() -> void:
	var estado := Api.estado
	var caso := Api.caso()
	if caso.is_empty():
		return
	var es_dia: bool = caso["faseActual"] == "DIA"
	noche.visible = not es_dia
	dia.visible = es_dia
	if es_dia:
		dia.actualizar(estado)
		corcho_dia.actualizar(caso, estado.get("estadoAlerta", ""))
		label_fase.text = "DÍA · JUEZ PENAL"
		label_fase.add_theme_color_override("font_color", Color(0.1, 0.08, 0.03))
		placa_fase.add_theme_stylebox_override("panel", Util.caja(Util.COLOR_DORADO, Color.TRANSPARENT, 0, 4, 4))
		%Fondo.color = Color(0.1, 0.07, 0.05)
	else:
		noche.actualizar(estado)
		label_fase.text = "NOCHE · INVESTIGADOR"
		label_fase.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
		placa_fase.add_theme_stylebox_override("panel", Util.caja(Color("2c4a85"), Color("6d8fd1"), 1, 4, 4))
		%Fondo.color = Color(0.06, 0.07, 0.1)


func _actualizar_barra(estado: Dictionary) -> void:
	for hijo in detectives_box.get_children():
		detectives_box.remove_child(hijo)
		hijo.queue_free()
	for d in estado.get("detectives", []):
		var b := Button.new()
		b.text = "%s (%d)" % [d["nombre"], int(d["resueltos"])]
		b.icon = Util.punto(Color("3ccf6e") if d["disponible"] else Color("e0453e"))
		b.tooltip_text = "Casos resueltos: %d\n%s" % [int(d["resueltos"]), "Disponible: clic para asignarlo al caso actual." if d["disponible"] else "Ocupado en un caso."]
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(Api.pedir.bind("/asignar?id=%d" % int(d["id"])))
		detectives_box.add_child(b)
	puntaje.text = "Puntaje: %d" % int(estado.get("puntaje", 0))
	var en_espera: int = estado.get("colaCasos", []).size()
	cola.text = "Casos cerrados: %d · En cola: %d" % [int(estado.get("casosCerrados", 0)), en_espera]


func _mostrar_pista(id_pista: int) -> void:
	for ev in Api.caso().get("evidencias", []):
		if int(ev["idPista"]) == id_pista:
			mostrar_modal(ev["titulo"], ev["descripcion"])


# ------------------------------------------------------------------ modales --

func mostrar_modal(titulo: String, texto: String, extra: Control = null, al_cerrar := Callable()) -> void:
	_encolar_modal({"titulo": titulo, "texto": texto, "extra": extra, "accion": Callable(), "al_cerrar": al_cerrar})


func mostrar_confirmacion(titulo: String, texto: String, accion: Callable) -> void:
	_encolar_modal({"titulo": titulo, "texto": texto, "extra": null, "accion": accion, "al_cerrar": Callable()})


func _encolar_modal(datos: Dictionary) -> void:
	if modal.visible:
		_modales_pendientes.append(datos)
		return
	titulo_modal.text = datos["titulo"]
	texto_modal.text = datos["texto"]
	texto_modal.visible = datos["texto"] != ""
	for hijo in extra_modal.get_children():
		extra_modal.remove_child(hijo)
		hijo.queue_free()
	if datos["extra"] != null:
		extra_modal.add_child(datos["extra"])
	_accion_modal = datos["accion"]
	_al_cerrar_modal = datos["al_cerrar"]
	boton_modal_cancelar.visible = _accion_modal.is_valid()
	boton_modal_ok.text = "Confirmar" if _accion_modal.is_valid() else "Entendido"
	modal.show()
	var panel: Control = %Panel
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.9, 0.9)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	boton_modal_ok.grab_focus()


func _cerrar_modal(aceptado: bool) -> void:
	modal.hide()
	var accion := _accion_modal
	var al_cerrar := _al_cerrar_modal
	_accion_modal = Callable()
	_al_cerrar_modal = Callable()
	if aceptado and accion.is_valid():
		accion.call()
	if al_cerrar.is_valid():
		al_cerrar.call()
	if not _modales_pendientes.is_empty():
		_encolar_modal(_modales_pendientes.pop_front())


func _mostrar_resultado(estado: Dictionary) -> void:
	var r: Dictionary = estado.get("ultimoResultado", {})
	var correcto: bool = r.get("correcto", false)
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", 18)
	var nota := Util.etiqueta(r.get("calificacion", "-"), "LabelTituloPapel", 72)
	var colores := {"S": Color("b8860b"), "A": Color("2f6b3a"), "B": Color("3b6fb6"), "C": Color("8a6a3a"), "F": Color("b3262d")}
	nota.add_theme_color_override("font_color", colores.get(r.get("calificacion", "F"), Util.COLOR_TINTA))
	nota.custom_minimum_size = Vector2(90, 0)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(nota)
	var lineas := Util.etiqueta("Condenaste a: %s\nCulpable real: %s\nPuntos del caso: %d\nAmonestaciones: %d\nContradicción demostrada: %s" % [
		r.get("elegido", "?"), r.get("culpable", "?"), int(r.get("puntos", 0)),
		int(r.get("amonestaciones", 0)), "sí" if r.get("contradiccion", false) else "no"], "LabelPapel", 15)
	caja.add_child(lineas)
	var titulo := "Veredicto correcto" if correcto else "Veredicto erróneo"
	if r.get("perdidoEnNoche", false):
		titulo = "Caso archivado sin resolver"
		lineas.text = "Fallaste los 2 intentos de llevar al culpable a juicio.\nCulpable real: %s\nPuntos del caso: %d\nAmonestaciones: %d" % [
			r.get("culpable", "?"), int(r.get("puntos", 0)), int(r.get("amonestaciones", 0))]
	var texto := "Caso #%d · %s" % [int(r.get("idCaso", 0)), r.get("descripcion", "")]
	mostrar_modal(titulo, texto, caja, _transicion_a_nuevo_caso)


func _transicion_a_nuevo_caso() -> void:
	var caso := Api.caso()
	_transicion("NOCHE", "Caso #%d · %s" % [int(caso.get("id", 0)), caso.get("descripcion", "")])


# ----------------------------------------------------------- efectos ------

func _transicion(titulo: String, subtitulo: String) -> void:
	if _en_transicion:
		_aplicar_vista()
		return
	_en_transicion = true
	transicion.mouse_filter = Control.MOUSE_FILTER_STOP
	texto_transicion.text = titulo + "\n" + subtitulo
	var tw := create_tween()
	tw.tween_property(transicion, "color:a", 1.0, 0.35)
	tw.parallel().tween_property(texto_transicion, "modulate:a", 1.0, 0.35)
	tw.tween_callback(_aplicar_vista)
	tw.tween_interval(0.9)
	tw.tween_property(transicion, "color:a", 0.0, 0.45)
	tw.parallel().tween_property(texto_transicion, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_fin_transicion)


func _fin_transicion() -> void:
	transicion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_en_transicion = false


## Papeleta de amonestación que sube desde la esquina inferior derecha.
func _mostrar_papeleta(numero: int, texto: String) -> void:
	var papeleta := PanelContainer.new()
	var estilo := Util.caja(Color("f2dcd2"), Color("a3171e"), 2, 2, 12)
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 8
	papeleta.add_theme_stylebox_override("panel", estilo)
	papeleta.custom_minimum_size = Vector2(360, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	papeleta.add_child(v)
	v.add_child(Util.etiqueta("AMONESTACIÓN Nº %d" % numero, "LabelMaquina", 17, Color("a3171e")))
	var linea := ColorRect.new()
	linea.color = Color("a3171e")
	linea.custom_minimum_size = Vector2(0, 2)
	v.add_child(linea)
	var cuerpo := Util.etiqueta(texto, "LabelPapel", 13)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.custom_minimum_size = Vector2(336, 0)
	v.add_child(cuerpo)
	v.add_child(Util.etiqueta("Sanción: −10 pts", "LabelMaquina", 13, Color("a3171e")))
	avisos.add_child(papeleta)
	await get_tree().process_frame
	var destino := Vector2(size.x - papeleta.size.x - 18, size.y - papeleta.size.y - 82)
	papeleta.position = Vector2(destino.x, size.y + 10)
	papeleta.rotation_degrees = -2.0
	var tw := create_tween()
	tw.tween_property(papeleta, "position", destino, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.6)
	tw.tween_property(papeleta, "position:y", size.y + 10, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(papeleta.queue_free)


## Aviso breve en la esquina superior derecha (se apilan hacia abajo).
func _mostrar_aviso(texto: String) -> void:
	if _pila_avisos == null:
		_pila_avisos = VBoxContainer.new()
		_pila_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pila_avisos.add_theme_constant_override("separation", 6)
		avisos.add_child(_pila_avisos)
		_pila_avisos.anchor_left = 1.0
		_pila_avisos.anchor_right = 1.0
		_pila_avisos.offset_left = -368.0
		_pila_avisos.offset_right = -18.0
		_pila_avisos.offset_top = 84.0
	while _pila_avisos.get_child_count() >= 3:
		var viejo := _pila_avisos.get_child(0)
		_pila_avisos.remove_child(viejo)
		viejo.queue_free()
	var aviso := PanelContainer.new()
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.add_theme_stylebox_override("panel", Util.caja(Color(0.06, 0.07, 0.1, 0.95), Util.COLOR_DORADO, 2, 6, 10))
	var l := Util.etiqueta(texto, "", 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(326, 0)
	aviso.add_child(l)
	_pila_avisos.add_child(aviso)
	aviso.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(aviso, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(aviso, "modulate:a", 0.0, 0.4)
	tw.tween_callback(aviso.queue_free)
