## Panel técnico (F1): muestra el estado interno de las estructuras de datos
## del servidor. Pensado para la sustentación; el jugador no lo necesita.
extends PanelContainer

@onready var texto: RichTextLabel = %Texto


func alternar() -> void:
	visible = not visible
	if visible:
		actualizar(Api.estado)


func actualizar(estado: Dictionary) -> void:
	if not visible or estado.is_empty():
		return
	var t := ""
	t += _titulo("Cola con prioridad (min-heap de expedientes)")
	var celdas := PackedStringArray()
	for c in estado.get("colaCasos", []):
		celdas.append("[#%d p%d]" % [int(c["id"]), int(c["prioridad"])])
	t += "n = %d   arreglo: %s\n" % [celdas.size(), " ".join(celdas)]

	var caso: Variant = estado.get("casoActivo")
	if not caso is Dictionary:
		texto.text = t
		return
	var tec: Dictionary = caso.get("tecnico", {})

	t += _titulo("Pila de evidencias (tope primero)")
	var pila := PackedStringArray()
	for ev in caso.get("evidencias", []):
		pila.append(str(ev["titulo"]))
	t += ("vacía" if pila.is_empty() else " → ".join(pila)) + "\n"

	t += _titulo("Diccionario: índice de rasgos (tabla hash)")
	var capacidad := int(tec.get("hashCapacidad", 1))
	var claves := int(tec.get("hashClaves", 0))
	t += "cubetas m = %d   claves n = %d   factor de carga = %.2f\n" % [capacidad, claves, float(claves) / max(capacidad, 1)]
	var barras := PackedStringArray()
	for largo in tec.get("cubetas", []):
		barras.append(str(int(largo)))
	t += "largo de cada cubeta: [code]" + " ".join(barras) + "[/code]\n"
	t += _titulo("Libreta del detective (tabla hash)")
	t += "cubetas m = %d   claves n = %d\n" % [int(tec.get("libretaCapacidad", 0)), int(tec.get("libretaClaves", 0))]
	for entrada in caso.get("libreta", []):
		var nombres := PackedStringArray()
		for i in entrada["individuos"]:
			nombres.append(Util.nombre_corto(caso["individuos"][int(i)]["nombre"]))
		t += "  \"%s\" → %s\n" % [entrada["rasgo"], ", ".join(nombres)]

	var corcho: Dictionary = caso.get("corcho", {})
	t += _titulo("Grafo del corcho (listas de adyacencia)")
	t += "V = %d   E = %d   componentes conexas (DFS) = %d\n" % [int(tec.get("grafoVertices", 0)), int(tec.get("grafoAristas", 0)), int(corcho.get("numComponentes", 0))]
	var etiquetas := {}
	var vecinos := {}
	for v in corcho.get("vertices", []):
		etiquetas[int(v["id"])] = "v%d %s" % [int(v["id"]), Util.nombre_corto(str(v["etiqueta"])) if v["tipo"] == "INDIVIDUO" else str(v["etiqueta"])]
		vecinos[int(v["id"])] = PackedStringArray()
	for a in corcho.get("aristas", []):
		# PackedStringArray se copia por valor: se lee, se modifica y se guarda.
		var lista_a: PackedStringArray = vecinos[int(a["a"])]
		lista_a.append("v%d" % int(a["b"]))
		vecinos[int(a["a"])] = lista_a
		var lista_b: PackedStringArray = vecinos[int(a["b"])]
		lista_b.append("v%d" % int(a["a"]))
		vecinos[int(a["b"])] = lista_b
	for id in etiquetas:
		t += "  %s → [%s]\n" % [etiquetas[id], ", ".join(vecinos[id])]
	for cadena in corcho.get("cadenas", []):
		var camino := PackedStringArray()
		for v in cadena["camino"]:
			camino.append("v%d" % int(v))
		t += "  BFS pista %d → pista %d: %s\n" % [int(cadena["desde"]), int(cadena["hasta"]), " → ".join(camino) if not camino.is_empty() else "sin camino"]

	if caso.get("faseActual", "") == "DIA":
		t += _titulo("Cola circular de turnos")
		t += "%s\n" % caso.get("descripcionTurno", "")
		t += _titulo("Árbol del juicio (12 nodos, búsqueda por rangos)")
		var abiertas := PackedStringArray()
		for c in caso.get("cartasMesa", []):
			if c["revelada"]:
				abiertas.append(str(int(c["idCarta"])))
		t += "raíz [0,7] → A [0,2] · Testigos [3,4] · B [5,7]   abiertas: %s\n" % ", ".join(abiertas)
		t += _titulo("Montículo binario de máximos (arreglo)")
		var monticulo := PackedStringArray()
		for e in tec.get("monticulo", []):
			monticulo.append("[c%d:%d]" % [int(e["idCarta"]), int(e["peso"])])
		t += " ".join(monticulo) + "\n"
	texto.text = t


func _titulo(texto_titulo: String) -> String:
	return "\n[b][color=#e8c766]%s[/color][/b]\n" % texto_titulo
