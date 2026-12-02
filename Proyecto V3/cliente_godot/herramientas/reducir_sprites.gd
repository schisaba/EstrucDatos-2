# Herramienta de desarrollo (no forma parte del juego).
# Reduce los retratos originales de 2048 px a 512 px para el cliente.
# Uso: godot --headless --path . --script res://herramientas/reducir_sprites.gd -- <carpeta_origen> <carpeta_destino>
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Uso: -- <carpeta_origen> <carpeta_destino>")
		quit(1)
		return
	var origen: String = args[0]
	var destino: String = args[1]
	DirAccess.make_dir_recursive_absolute(destino)
	for nombre in ["personaje_1", "personaje_2", "personaje_3", "personaje_4", "personaje_5", "abogado_a", "abogado_b"]:
		var img := Image.load_from_file(origen.path_join(nombre + ".png"))
		if img == null:
			push_error("No se pudo leer " + nombre)
			continue
		img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		img.save_png(destino.path_join(nombre + ".png"))
		print("OK ", nombre)
	quit()
