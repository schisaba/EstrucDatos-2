## Documento que se puede arrastrar libremente sobre la mesa (noche).
## Al hacer clic pasa al frente; se arrastra desde cualquier parte que no sea
## un botón. La mesa (padre) limita su posición.
class_name Documento
extends PanelContainer

signal abierto  # doble clic

var _arrastrando := false
var _inclinacion := 0.0


func _ready() -> void:
	# Cuando el contenido cambia, el papel se ajusta (también se encoge).
	minimum_size_changed.connect(_ajustar)


func _ajustar() -> void:
	reset_size.call_deferred()


func configurar(color: Color, inclinacion_grados := 0.0) -> void:
	var estilo := Util.caja(color, color.darkened(0.35), 2, 3, 10)
	estilo.shadow_color = Color(0, 0, 0, 0.45)
	estilo.shadow_size = 6
	estilo.shadow_offset = Vector2(3, 5)
	add_theme_stylebox_override("panel", estilo)
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	_inclinacion = inclinacion_grados
	rotation_degrees = inclinacion_grados


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			move_to_front()
			_arrastrando = true
			rotation_degrees = 0.0
			if evento.double_click:
				abierto.emit()
		else:
			_arrastrando = false
			rotation_degrees = _inclinacion * 0.4
		accept_event()
	elif evento is InputEventMouseMotion and _arrastrando:
		position += evento.relative
		_limitar()
		accept_event()


func _limitar() -> void:
	var padre := get_parent() as Control
	if padre == null:
		return
	position.x = clampf(position.x, -size.x * 0.5, padre.size.x - size.x * 0.5)
	position.y = clampf(position.y, 0.0, padre.size.y - 40.0)
