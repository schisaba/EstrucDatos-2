## Dibuja la sala del juzgado vista desde el estrado del juez (primera
## persona): techo, pared verde con puerta, alfombra roja, bancas con
## público y la baranda frente al estrado.
extends Control

const TECHO := Color("2e2219")
const PARED := Color("4f7a68")
const PARED_LADO := Color("3f6556")
const PISO := Color("6b4a33")
const ALFOMBRA := Color("a8322d")
const MADERA := Color("7a5233")
const MADERA_CLARA := Color("9a6b42")
const PUBLICO := Color("1f1a17")


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var fondo_izq := w * 0.3
	var fondo_der := w * 0.7
	var fondo_arriba := h * 0.13
	var fondo_abajo := h * 0.5
	var baranda := h * 0.8

	draw_rect(Rect2(0, 0, w, h), TECHO)
	# Paredes laterales en perspectiva
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(fondo_izq, fondo_arriba), Vector2(fondo_izq, fondo_abajo), Vector2(0, baranda)]), PARED_LADO)
	draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(fondo_der, fondo_arriba), Vector2(fondo_der, fondo_abajo), Vector2(w, baranda)]), PARED_LADO)
	# Pared del fondo con paneles
	draw_rect(Rect2(fondo_izq, fondo_arriba, fondo_der - fondo_izq, fondo_abajo - fondo_arriba), PARED)
	var x := fondo_izq
	while x < fondo_der:
		draw_line(Vector2(x, fondo_arriba), Vector2(x, fondo_abajo), PARED.darkened(0.2), 2.0)
		x += 26.0
	draw_rect(Rect2(fondo_izq, fondo_abajo - 18, fondo_der - fondo_izq, 18), MADERA)
	# Lámparas del techo
	for i in 3:
		var t := i / 2.0
		var ancho := lerpf(w * 0.5, w * 0.24, t)
		var y := lerpf(fondo_arriba * 0.2, fondo_arriba * 0.85, t)
		draw_rect(Rect2(w / 2.0 - ancho / 2.0, y, ancho, 6 - i), Color("f3e6c0"))
	# Puerta roja del fondo
	var puerta := Rect2(w * 0.455, h * 0.27, w * 0.09, fondo_abajo - h * 0.27)
	draw_rect(puerta.grow(5), MADERA)
	draw_rect(puerta, Color("9b2b26"))
	draw_line(Vector2(puerta.get_center().x, puerta.position.y), Vector2(puerta.get_center().x, puerta.end.y), Color("5c1714"), 3.0)
	draw_rect(Rect2(w * 0.44, h * 0.19, w * 0.12, h * 0.05), Color("3b2618"))
	draw_string(get_theme_default_font(), Vector2(w * 0.44, h * 0.19 + h * 0.037), "JUZGADO PENAL", HORIZONTAL_ALIGNMENT_CENTER, w * 0.12, 13, Color("e8c766"))
	# Letrero "Silencio" en la pared izquierda
	var letrero := PackedVector2Array([Vector2(w * 0.06, h * 0.2), Vector2(w * 0.18, h * 0.24), Vector2(w * 0.18, h * 0.32), Vector2(w * 0.06, h * 0.3)])
	draw_colored_polygon(letrero, Color("e8e0cc"))
	draw_string(get_theme_default_font(), Vector2(w * 0.065, h * 0.285), "SILENCIO", HORIZONTAL_ALIGNMENT_CENTER, w * 0.11, 15, Color("7a1f1f"))
	# Cuadro en la pared derecha
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.82, h * 0.18), Vector2(w * 0.94, h * 0.13), Vector2(w * 0.94, h * 0.36), Vector2(w * 0.82, h * 0.37)]), Color("8a6a3a"))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.835, h * 0.2), Vector2(w * 0.928, h * 0.16), Vector2(w * 0.928, h * 0.34), Vector2(w * 0.835, h * 0.35)]), Color("c9b48a"))
	# Piso y alfombra
	draw_colored_polygon(PackedVector2Array([Vector2(0, baranda), Vector2(fondo_izq, fondo_abajo), Vector2(fondo_der, fondo_abajo), Vector2(w, baranda), Vector2(w, h), Vector2(0, h)]), PISO)
	var alfombra := PackedVector2Array([Vector2(w * 0.465, fondo_abajo), Vector2(w * 0.535, fondo_abajo), Vector2(w * 0.62, h), Vector2(w * 0.38, h)])
	draw_colored_polygon(alfombra, ALFOMBRA)
	draw_line(alfombra[0], alfombra[3], Color("e0b040"), 2.0)
	draw_line(alfombra[1], alfombra[2], Color("e0b040"), 2.0)
	draw_circle(Vector2(w * 0.5, h * 0.72), w * 0.035, Color(1, 0.9, 0.7, 0.18))
	# Bancas con público (3 filas a cada lado)
	for fila in 3:
		var t := fila / 2.0
		var y := lerpf(fondo_abajo + 8, baranda - 34, t)
		var alto := lerpf(10, 18, t)
		var cabeza := lerpf(6, 11, t)
		for lado in [-1, 1]:
			var desde := lerpf(fondo_izq + 6, w * 0.05, t) if lado == -1 else lerpf(w * 0.535 + 10, w * 0.57, t)
			var hasta := lerpf(w * 0.455, w * 0.43, t) if lado == -1 else lerpf(fondo_der - 6, w * 0.95, t)
			var px := desde + cabeza
			var semilla := fila * 7 + (3 if lado == 1 else 0)
			while px < hasta - cabeza:
				semilla = (semilla * 13 + 7) % 17
				if semilla % 5 != 0:
					draw_circle(Vector2(px, y - cabeza * 1.2), cabeza, PUBLICO)
					draw_rect(Rect2(px - cabeza * 1.1, y - cabeza * 0.4, cabeza * 2.2, cabeza * 1.2), PUBLICO)
				px += cabeza * 2.6
			draw_rect(Rect2(desde, y, hasta - desde, alto), MADERA)
			draw_rect(Rect2(desde, y, hasta - desde, 3), MADERA_CLARA)
	# Baranda frente al estrado (con hueco en el centro)
	for lado in [-1, 1]:
		var desde := 0.0 if lado == -1 else w * 0.6
		var hasta := w * 0.4 if lado == -1 else w
		draw_rect(Rect2(desde, baranda - 6, hasta - desde, 12), MADERA_CLARA)
		var bx := desde + 10
		while bx < hasta - 6:
			draw_rect(Rect2(bx, baranda + 6, 7, h - baranda - 12), MADERA)
			bx += 18
		draw_rect(Rect2(desde, h - 10, hasta - desde, 10), MADERA_CLARA)
