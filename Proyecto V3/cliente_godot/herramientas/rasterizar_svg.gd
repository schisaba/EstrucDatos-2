# Herramienta de desarrollo: convierte SVG a PNG para revisarlos rápido.
# Uso: godot --headless --path . --script res://herramientas/rasterizar_svg.gd -- <carpeta_svg> <carpeta_png> [escala]
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var origen: String = args[0]
	var destino: String = args[1]
	var escala := float(args[2]) if args.size() > 2 else 1.0
	DirAccess.make_dir_recursive_absolute(destino)
	for archivo in DirAccess.get_files_at(origen):
		if not archivo.ends_with(".svg"):
			continue
		var img := Image.new()
		var error := img.load_svg_from_string(FileAccess.get_file_as_string(origen.path_join(archivo)), escala)
		if error != OK:
			print("ERROR ", archivo)
			continue
		img.save_png(destino.path_join(archivo.get_basename() + ".png"))
	print("listo")
	quit()
