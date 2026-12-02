# Herramienta de desarrollo (no forma parte del juego).
# Juega una partida completa sola y guarda capturas de pantalla.
# Uso: godot --path . -- --autoprueba --capturas=<carpeta>
extends Node

var _carpeta := ""
var _principal: Control


func _ready() -> void:
	_principal = get_parent()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_carpeta = arg.substr(11)
	if _carpeta == "":
		_carpeta = OS.get_user_data_dir().path_join("capturas")
	DirAccess.make_dir_recursive_absolute(_carpeta)
	_jugar()


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _pedir(ruta: String) -> void:
	Api.pedir(ruta)
	await Api.estado_actualizado
	await _esperar(0.15)


func _captura(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_carpeta.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


func _avanzar_dialogos(dia) -> void:
	await _esperar(0.2)
	var limite := 200
	while dia.esta_reproduciendo() and limite > 0:
		dia.dialogo._pulsar()
		await _esperar(0.12)
		limite -= 1


func _jugar() -> void:
	while not Api.conectado:
		await _esperar(0.2)
	await _esperar(0.6)
	_principal.get_node("%Ayuda").hide()
	var noche = _principal.get_node("%Noche")
	var dia = _principal.get_node("%Dia")

	var libre := 0
	for d in Api.estado["detectives"]:
		if d["disponible"]:
			libre = int(d["id"])
			break
	await _pedir("/asignar?id=%d" % libre)
	for i in [0, 1, 2, 3, 4]:
		await _pedir("/inspeccionar?idx=%d" % i)
	await _pedir("/evidencia")
	await _pedir("/evidencia")
	# Mostrar al profesor en la cabina si está en el caso
	var caso := Api.caso()
	for ind in caso["individuos"]:
		if int(ind["spriteId"]) == 6:
			await _pedir("/inspeccionar?idx=%d" % int(ind["indice"]))
	await _esperar(0.7)
	await _captura("01_noche_mesa")

	caso = Api.caso()
	var rasgos := {}
	for ev in caso["evidencias"]:
		rasgos[int(ev["idPista"])] = ev["rasgo"]
	var candidatos: Array[int] = []
	for ind in caso["individuos"]:
		var tiene0: bool = ind["rasgos"].has(rasgos[0])
		var tiene1: bool = ind["rasgos"].has(rasgos[1])
		if tiene0:
			await _pedir("/conectar?pista=0&ind=%d" % int(ind["indice"]))
		if tiene1:
			await _pedir("/conectar?pista=1&ind=%d" % int(ind["indice"]))
		if tiene0 and tiene1:
			candidatos.append(int(ind["indice"]))
	noche.pestanas.current_tab = 1
	for ind in caso["individuos"]:
		if not ind["rasgos"].has(rasgos[0]):
			noche.corcho._ultimo_intento = Vector2i(0, int(ind["indice"]))
			await _pedir("/conectar?pista=0&ind=%d" % int(ind["indice"]))
			break
	await _esperar(0.6)
	await _captura("02_noche_corcho")
	noche.pestanas.current_tab = 0

	await _pedir("/consultar_rasgo?r=" + str(rasgos[0]).uri_encode())
	for s in candidatos:
		await _pedir("/sellar?idx=%d&rol=1" % s)
	await _esperar(0.5)
	await _captura("03_noche_sello")
	# La ficha de alguien que NO es sospechoso no debe mostrar el sello.
	for ind in caso["individuos"]:
		if not candidatos.has(int(ind["indice"])):
			await _pedir("/inspeccionar?idx=%d" % int(ind["indice"]))
			break
	await _esperar(0.4)
	await _captura("03b_noche_ficha_testigo")
	noche._ampliar_evidencia(0)
	await _esperar(0.4)
	await _captura("04_evidencia_ampliada")
	_principal._cerrar_modal(false)

	await _pedir("/pasar_dia")
	await _esperar(2.4)
	await _captura("05_dialogo_apertura")
	await _avanzar_dialogos(dia)
	await _esperar(0.4)
	await _captura("06_sala_juez")

	for id in [3, 4, 1, 2, 5, 6, 0, 7]:
		dia.abrir_carta(id)
		await Api.estado_actualizado
		if id == 3:
			await _esperar(1.6)
			await _captura("07_dialogo_testigos")
		elif id == 1:
			await _esperar(0.35)
			await _captura("08_objecion_abogado")
			await _esperar(1.6)
			await _captura("09_dialogo_abogado")
		elif id == 0:
			await _esperar(0.45)
			await _captura("10_corte_acusacion")
			await _esperar(1.8)
			await _captura("11_acusacion_emocion")
		await _avanzar_dialogos(dia)

	caso = Api.caso()
	var culpable := -1
	for s in candidatos:
		if caso["individuos"][s]["rasgos"].has(_rasgo_testimonio(caso)):
			culpable = s
	await _pedir("/conectar?pista=2&ind=%d" % culpable)
	_principal.get_node("%CapaCorchoDia").show()
	await _esperar(0.8)
	await _captura("12_dia_corcho")
	_principal.get_node("%CapaCorchoDia").hide()

	var es_a: bool = culpable == int(caso["idxSospechosoA"])
	var decl := 0 if es_a else 7
	var registro := 1 if es_a else 5
	dia.abrir_carta(decl)
	await Api.estado_actualizado
	await _avanzar_dialogos(dia)
	dia._abrir_objecion()
	await _esperar(0.3)
	await _captura("13_objecion_elegir")
	dia.presentar_prueba(registro)
	await Api.estado_actualizado
	await _esperar(1.0)
	await _captura("14_contradiccion")
	await _esperar(1.2)
	await _captura("15_dialogo_contradiccion")
	await _avanzar_dialogos(dia)

	dia._abrir_expediente()
	await _esperar(0.3)
	await _captura("16_expediente")
	dia.get_node("%CapaExpediente").hide()

	_principal.get_node("%PanelTecnico").alternar()
	await _esperar(0.3)
	await _captura("17_panel_tecnico")
	_principal.get_node("%PanelTecnico").alternar()

	dia._abrir_sentencia()
	await _esperar(0.3)
	await _captura("18_sentencia")
	dia._confirmar_veredicto(culpable, caso["individuos"][culpable]["nombre"])
	await _esperar(0.3)
	_principal._cerrar_modal(true)
	await Api.estado_actualizado
	await _esperar(0.6)
	await _captura("19_resultado")
	_principal._cerrar_modal(true)
	await _esperar(2.4)
	await _captura("20_nuevo_caso")
	print("AUTOPRUEBA TERMINADA")
	get_tree().quit()


func _rasgo_testimonio(caso: Dictionary) -> String:
	for ev in caso["evidencias"]:
		if int(ev["idPista"]) == 2:
			return ev["rasgo"]
	return ""
