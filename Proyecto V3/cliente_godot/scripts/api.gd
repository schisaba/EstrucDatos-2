## Autoload "Api": puente entre Godot y el servidor C++.
##
## El servidor atiende una petición a la vez, así que las rutas se encolan y
## se envían en orden. Cada respuesta trae el estado COMPLETO del juego en JSON
## y se publica a toda la interfaz con la señal [signal estado_actualizado].
##
## Si al iniciar no hay servidor escuchando, se intenta abrir automáticamente
## "servidor.exe" (o "servidor" en Linux) que está en la carpeta "Proyecto V3".
extends Node

signal estado_actualizado(estado: Dictionary)
signal conexion_cambiada(conectado: bool, mensaje: String)

const URL_BASE := "http://127.0.0.1:8081"
const INTENTOS_MAXIMOS := 15

var estado: Dictionary = {}
var conectado := false

var _http: HTTPRequest
var _cola: Array[Dictionary] = []
var _ocupado := false
var _pid_servidor := -1
var _intentos := 0


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 6.0
	add_child(_http)
	_http.request_completed.connect(_al_completar)
	pedir("/")


func _exit_tree() -> void:
	# Si el juego abrió el servidor, también lo cierra.
	if _pid_servidor > 0:
		OS.kill(_pid_servidor)


## Envía una ruta GET al servidor, por ejemplo "/inspeccionar?idx=2".
func pedir(ruta: String) -> void:
	_cola.append({"ruta": ruta, "metodo": HTTPClient.METHOD_GET, "cuerpo": ""})
	_procesar_cola()


## Envía un formulario POST (se usa para crear casos personalizados).
func publicar(ruta: String, cuerpo: String) -> void:
	_cola.append({"ruta": ruta, "metodo": HTTPClient.METHOD_POST, "cuerpo": cuerpo})
	_procesar_cola()


func reintentar() -> void:
	_intentos = 0
	pedir("/")


func caso() -> Dictionary:
	var c: Variant = estado.get("casoActivo")
	return c if c is Dictionary else {}


func _procesar_cola() -> void:
	if _ocupado or _cola.is_empty():
		return
	var peticion: Dictionary = _cola.pop_front()
	var cabeceras := PackedStringArray()
	if peticion["metodo"] == HTTPClient.METHOD_POST:
		cabeceras.append("Content-Type: application/x-www-form-urlencoded; charset=UTF-8")
	_ocupado = true
	var error := _http.request(URL_BASE + peticion["ruta"], cabeceras, peticion["metodo"], peticion["cuerpo"])
	if error != OK:
		_ocupado = false
		_fallo_conexion()


func _al_completar(resultado: int, codigo: int, _cabeceras: PackedStringArray, cuerpo: PackedByteArray) -> void:
	_ocupado = false
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		_fallo_conexion()
		return
	var datos: Variant = JSON.parse_string(cuerpo.get_string_from_utf8())
	if not datos is Dictionary:
		_fallo_conexion()
		return
	_intentos = 0
	if not conectado:
		conectado = true
		conexion_cambiada.emit(true, "")
	estado = datos
	estado_actualizado.emit(estado)
	_procesar_cola()


func _fallo_conexion() -> void:
	conectado = false
	_cola.clear()
	_intentos += 1
	if _intentos == 1 and _pid_servidor == -1:
		_lanzar_servidor()
	if _intentos <= INTENTOS_MAXIMOS:
		conexion_cambiada.emit(false, "Conectando con el servidor del juego... (intento %d)" % _intentos)
		await get_tree().create_timer(0.6).timeout
		pedir("/")
	else:
		conexion_cambiada.emit(false, "No se pudo conectar con el servidor en %s.\nCompila y ejecuta servidor.cpp (ver README) y pulsa Reintentar." % URL_BASE)


func _lanzar_servidor() -> void:
	var nombre := "servidor.exe" if OS.get_name() == "Windows" else "servidor"
	var candidatos: Array[String] = [
		OS.get_executable_path().get_base_dir().path_join(nombre),
		ProjectSettings.globalize_path("res://").path_join("..").path_join(nombre).simplify_path(),
	]
	for ruta in candidatos:
		if FileAccess.file_exists(ruta):
			_pid_servidor = OS.create_process(ruta, [])
			if _pid_servidor > 0:
				print("Servidor iniciado automáticamente: ", ruta)
				return
	print("No se encontró el ejecutable del servidor; se espera que ya esté abierto.")
