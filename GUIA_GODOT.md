# Guía del cliente en Godot (para el equipo)

Esta guía explica cómo está armado `Proyecto V3/cliente_godot`, pensada para quien nunca ha usado Godot.

## 1. Idea general

```text
 Godot (cliente_godot)                          C++ (servidor.exe)
 ┌───────────────────────┐   GET /conectar?...   ┌──────────────────────────────┐
 │ El jugador hace clic   │ ───────────────────▶ │ Valida con las estructuras    │
 │ o arrastra un hilo     │                      │ (tabla hash, grafo, árbol...) │
 │                        │ ◀─────────────────── │ Responde TODO el estado (JSON)│
 │ Se redibuja la pantalla│        JSON          └──────────────────────────────┘
 └───────────────────────┘
```

- **Godot nunca decide nada.** Solo envía la acción y dibuja lo que responde el servidor.
- Toda la lógica y **todas las estructuras de datos están en C++.** En la sustentación, lo que importa del curso está en `Estructuras.h` y `servidor.cpp`.

## 2. Conceptos mínimos de Godot

| Concepto | Qué es | Ejemplo en el proyecto |
| :--- | :--- | :--- |
| **Nodo** | Pieza de la interfaz (botón, etiqueta, imagen, contenedor...) | `Button`, `Label`, `TextureRect` |
| **Escena (`.tscn`)** | Árbol de nodos guardado en un archivo | `escenas/noche.tscn` |
| **Script (`.gd`)** | Código GDScript pegado a un nodo | `scripts/noche.gd` |
| **Autoload** | Script global, siempre cargado | `Api` (`scripts/api.gd`) |
| **Señal** | Aviso que un nodo emite y otro escucha | `Api.estado_actualizado` |
| **Contenedores** | Nodos que acomodan solos a sus hijos | `VBoxContainer`, `HBoxContainer` |
| **`%Nombre`** | Acceso a un nodo marcado como "nombre único" | `%BotonPasarDia` |
| **Tema (`.tres`)** | Colores, fuentes y estilos compartidos | `tema/tema.tres` |
| **Tween** | Animación por código (mover, escalar, desvanecer) | sello, hilos, objeción |

## 3. Archivos

| Archivo | Responsabilidad |
| :--- | :--- |
| `scripts/api.gd` | **Autoload `Api`.** Encola las peticiones HTTP a `127.0.0.1:8081`, convierte el JSON y emite `estado_actualizado`. Si no hay servidor, abre `servidor.exe` solo. |
| `escenas/principal.tscn` + `scripts/principal.gd` | Barra superior (detectives), mensajes, cambio Noche/Día, transiciones, ventanas (modales), papeletas de amonestación y ayuda. |
| `escenas/noche.tscn` + `scripts/noche.gd` | Noche: cabina de interrogatorio, fila de implicados y **mesa** con documentos arrastrables (expediente, ficha con sellos, coartada, evidencias y libreta). Pestaña con el corcho. |
| `scripts/documento.gd` | Clase `Documento`: un papel que se arrastra sobre la mesa, pasa al frente al hacer clic y emite `abierto` con doble clic. |
| `escenas/corcho.tscn` + `scripts/corcho.gd` | **Vista del grafo.** Dibuja notas (evidencias con su icono), fotos (personas) e hilos (aristas). Maneja el arrastre para crear hilos y el clic derecho para quitarlos. |
| `escenas/dia.tscn` + `scripts/dia.gd` | Día: sala en primera persona, personajes con perfil, 8 cartas del estrado, expediente (ranking), objeción y sentencia. |
| `scripts/sala.gd` | Dibuja la sala por código: pared, puerta, alfombra, bancas con público y baranda. |
| `scripts/dialogo_juicio.gd` | Escena de diálogo: retrato grande, placa, texto letra por letra y **emociones por bloque** (imagen de la emoción si existe; si no, movimiento, color e icono). |
| `scripts/efectos.gd` | Efectos propios: estallido "¡OBJECIÓN!" (abogados y contradicciones) y corte dramático "¡TE EQUIVOCAS!" (acusaciones). Se usan con `await`. |
| `shaders/pixelado.gdshader`, `shaders/retrato_suave.gdshader` | Pixelado y colores apagados de la noche; bordes difuminados de los retratos en los diálogos. |
| `iconos/*.svg` | Evidencias gráficas (una por rasgo), iconos de emociones, mazo, expediente y corcho. |
| `sprites/expresiones/` | Variantes por emoción: `<sprite>_<emocion>.png` o `.svg` (el profesor ya trae las suyas). |
| `scripts/panel_tecnico.gd` | Panel F1 con el estado interno de las estructuras. |
| `scripts/util.gd` | Utilidades: retratos, colores, cajas de estilo. |
| `herramientas/autoprueba.gd` | Juega una partida sola y guarda capturas (solo para pruebas). |

## 4. Recorrido de un clic: tender un hilo

1. El jugador arrastra desde la nota "Fotografía Forense" hasta la foto de Carlos (`corcho.gd` → `_soltar`).
2. `Api.pedir("/conectar?pista=0&ind=2")`.
3. En C++, `accionConectar` llama a `verificarHilo`, que consulta la tabla hash: `indiceRasgos.contiene(rasgoPista, 2)`.
   - Si es verdadero: `corcho.agregarArista(...)` y +5 pts.
   - Si es falso: amonestación −10 pts.
4. El servidor responde con el JSON completo: `corcho.vertices`, `corcho.aristas`, `corcho.cadenas` (BFS), etc.
5. `Api` emite `estado_actualizado`. `principal.gd` se lo pasa a `noche.gd`, y este a `corcho.gd`.
6. `corcho.gd` compara las aristas nuevas con las anteriores, anima el hilo nuevo y, si hubo amonestación, muestra el hilo roto.

## 5. Probar el juego

- **En el editor:** abre `cliente_godot/project.godot` con Godot 4.7 y pulsa **F5**.
- **Prueba automática con capturas** (desde la carpeta `cliente_godot`):

  ```powershell
  & "C:\Users\Cristian\Herramientas\Godot\Godot_v4.7.2-stable_win64_console.exe" --path . -- --autoprueba --capturas=C:/ruta/capturas
  ```

## 6. Cambios típicos

- **Colores y fuentes:** `tema/tema.tres` (en el editor: doble clic → panel Tema) o las constantes de `scripts/util.gd`.
- **Textos de la ayuda:** constante `TEXTO_AYUDA` en `scripts/principal.gd`.
- **Retratos:** reemplaza los PNG de `cliente_godot/sprites/` (512 × 512).
- **Expresiones:** agrega `sprites/expresiones/personaje_N_nervioso.png` (también `seguro`, `enojado`, `sorprendido` o `triste`). El juego las usa solas.
- **Escenas de diálogo del juicio:** se escriben en C++, en `NodoCaso::prepararDialogosJuicio`. Cada bloque lleva actor, hablante, emoción, efecto y texto.
- **Reglas, pistas o textos del juicio:** se cambian en C++ (`Estructuras.h`, `NodoCaso::configurarArgumentosJuzgadoPorDefecto`). Después hay que recompilar `servidor.exe`.

## 7. Herramientas instaladas en este equipo

- **Godot 4.7.2:** `C:\Users\Cristian\Herramientas\Godot\`
- **g++ 16 (MSYS2 UCRT64):** `C:\Users\Cristian\Herramientas\msys64\ucrt64\bin\g++.exe`

Para compilar desde PowerShell:

```powershell
$env:PATH = "C:\Users\Cristian\Herramientas\msys64\ucrt64\bin;$env:PATH"
g++ -std=c++14 -O2 servidor.cpp -o servidor.exe -lws2_32 -static
```
