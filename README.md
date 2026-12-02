# Investigación Forense y Juzgado Penal — Entrega 3

![C++](https://img.shields.io/badge/C%2B%2B-14-00599C?style=for-the-badge&logo=cplusplus&logoColor=white)
![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![Platform](https://img.shields.io/badge/SO-Windows%20%7C%20Linux-2ea44f?style=for-the-badge)

Juego de deducción forense y simulación judicial para la asignatura **Estructuras de Datos** (Universidad Nacional de Colombia).
Toda la lógica y **todas las estructuras de datos** están programadas a mano en **C++** (`Estructuras.h` + `servidor.cpp`).
La parte visual es un cliente en **Godot 4.7** (`cliente_godot/`) que solo dibuja el estado que le envía el servidor.

> [!NOTE]
> Novedades de la entrega 3: un **grafo** (tablero de corcho con hilos rojos) y un **diccionario** (tabla hash: índice invertido de rasgos), y la nueva interfaz en Godot.

---

## Tabla de contenidos

1. [Cómo se juega](#cómo-se-juega)
2. [Estructuras de datos](#estructuras-de-datos)
3. [Estructura del proyecto](#estructura-del-proyecto)
4. [Compilar y ejecutar](#compilar-y-ejecutar)
5. [Rutas del servidor](#rutas-del-servidor)
6. [Cambios respecto a la entrega 2](#cambios-respecto-a-la-entrega-2)
7. [Autores](#autores)

---

## Cómo se juega

Cada caso tiene una historia: afectado, lugar, método y hallazgo. Cada implicado tiene además relación con la víctima, un posible móvil, una coartada con horario y 4 rasgos. Dos implicados tienen móviles fuertes, así que el móvil solo no delata al culpable.

**Noche — investigador** (estética de escritorio de inspección de documentos):

1. Asigna un detective (barra superior). El **expediente** del caso aparece sobre la mesa.
2. Llama a cada implicado a la **cabina de interrogatorio** desde la fila de la izquierda. Su **ficha de identidad** y su **declaración de coartada** caen sobre la mesa. Todos los documentos se arrastran y se acomodan a gusto; "Ordenar mesa" los devuelve a su lugar.
3. Cada ficha revisada se anota en la **libreta** (diccionario rasgo → personas).
4. **Recolectar evidencia** trae **objetos gráficos** hallados en la escena: pelos de perro, una colilla, marcas de llanta... El jugador deduce qué rasgo del culpable revela cada uno. Doble clic para ampliar.
5. En el **tablero de corcho**, arrastra desde una evidencia hasta la foto de quien encaje con ella para tender un **hilo rojo** (arista del grafo). Un hilo falso es una **amonestación** (−10 pts).
6. Sella a **2 sospechosos** y pasa al día. Solo hay **2 intentos**: si el culpable queda libre dos veces, el caso se **archiva sin resolver**.

**Día — juez** (estilo juicio con diálogos y objeciones):

1. La sala se ve en primera persona desde el estrado. Clic en un personaje para ver su perfil y las pruebas que ya presentó.
2. Las 8 cartas del estrado se abren en orden: fase 1 testigos → fase 2 abogados → fase 3 acusaciones. Cada carta reproduce una **escena de diálogo**: retrato grande, placa con el nombre y caja de texto, con **expresiones por bloque** (seguro, nervioso, enojado, sorprendido, triste).
   - Cuando un abogado presenta pruebas aparece el estallido **"¡OBJECIÓN!"**.
   - Cuando un sospechoso acusa al otro aparece el **corte dramático "¡TE EQUIVOCAS!"** (banda naranja, líneas de velocidad y el retrato entrando de lado).
3. Los testigos revelan una pista nueva (testimonio clave). Llévala al corcho: solo el culpable conecta con todas.
4. El culpable miente sobre su horario. Vuelve a abrir su acusación, pulsa **¡Objeción!** y presenta el registro que lo contradice (+50 pts).
5. **Sentencia** (el mazo): elige al culpable. Cada caso termina con una calificación (S, A, B, C o F).

`F1` abre un **panel técnico** que muestra el estado interno de todas las estructuras (útil para la sustentación).

### El profesor

El **Profesor Hernán Robledo** es un personaje especial dibujado en el estilo del juego, con 6 expresiones propias: `sprites/personaje_6.svg` y `sprites/expresiones/personaje_6_*.svg`. Aparece en el primer caso y luego en la mitad de los casos, a veces como culpable. Para cambiar su nombre o rasgos, edita la última entrada de `CatalogoIndividuos` en `Estructuras.h`.

### Expresiones de los demás personajes

El juego busca automáticamente `cliente_godot/sprites/expresiones/<sprite>_<emocion>.png` (o `.svg`). Por ejemplo: `personaje_3_nervioso.png`, `abogado_a_seguro.png`.

- **Emociones:** `seguro`, `nervioso`, `enojado`, `sorprendido`, `triste`.
- **Si la imagen no existe**, la emoción se simula con movimiento, color y un icono (sudor, enojo, sorpresa, tristeza).

Basta con agregar las imágenes en esa carpeta; no hay que tocar código.

---

## Estructuras de datos

| Estructura | Clase | Entrega | Uso en el juego | Complejidad |
| :--- | :--- | :---: | :--- | :--- |
| Registros y arreglos | `Individuo`, `Detective[4]`, `CatalogoIndividuos[15]` | 1 | Catálogo de personas y detectives | Acceso `O(1)` |
| Cola con prioridad (min-heap) | `ColaPrioridadCasos` | 1 | Expedientes ordenados por urgencia | Frente `O(1)`, insertar/extraer `O(log n)` |
| Pila | `PilaEvidencias` | 1 | Expediente de pistas (2 nocturnas + testimonio) | Apilar `O(1)` |
| Cola circular | `ColaCircularCoartadas` | 1 | Reparte coartadas (declaración + lugar) | Rotar `O(1)` |
| Árbol por rangos | `ArbolJuicio` | 2 | Tribunal: raíz → 3 grupos → 8 cartas | Búsqueda `O(log V)` |
| Cola circular de turnos | `ColaCircularTurnos` | 2 | Orden de las 3 fases del juicio | `O(1)` |
| Montículo de máximos | `MonticuloBinario` | 2 | Ranking de pruebas por relevancia | Insertar `O(log k)`, ranking `O(k log k)` |
| **Diccionario (tabla hash)** | `TablaHashRasgos` | **3** | Índice invertido rasgo → personas: valida hilos y alimenta la libreta | Insertar/buscar `O(1)` promedio, rehash `O(n + m)` |
| **Grafo no dirigido** | `GrafoCorcho` | **3** | Tablero de corcho: vértices = pistas y personas, aristas = hilos | Arista `O(grado)`, BFS/DFS `O(V + E)` |

### Diccionario: `TablaHashRasgos`

- **Clave:** un rasgo (`"usa bicicleta"`). **Valor:** lista enlazada **ordenada** con los índices de las personas que lo tienen.
- **Hash djb2** (`h = h * 33 + c`) módulo el número de cubetas. Las colisiones se resuelven por **encadenamiento separado**.
- Si el **factor de carga** pasa de 0,75 se hace **rehash** a `2m + 1` cubetas (7 → 15 → 31).
- Cada caso usa dos instancias:
  - `indiceRasgos`: la verdad del caso. Se consulta en `O(1)` promedio para aceptar o rechazar cada hilo.
  - `libretaDetective`: se llena a medida que el jugador revisa fichas. Es lo que se ve en la pestaña "Libreta".

### Grafo: `GrafoCorcho`

- **Listas de adyacencia** hechas a mano. Grafo **no dirigido** y bipartito (pista ↔ persona).
- `agregarArista` / `eliminarArista`: tender o retirar un hilo.
- `grado` y `vecinosDeTipo`: cuántas pistas señalan a cada persona ("conecta con todas").
- **DFS** (`componentesConexas`): agrupa a las personas que comparten pistas.
- **BFS** (`caminoMasCorto`): cadena más corta entre dos pistas (por ejemplo `Fotografía → Carlos → Objeto`), dibujada en dorado.

---

## Estructura del proyecto

```text
.
├── README.md
├── GUIA_GODOT.md                 # Guía del cliente en Godot (para quien no conoce Godot)
├── Documento Explicativo ... .pdf # Documentación de la entrega 2
├── Manual de Usuario ... .pdf     # Manual de la entrega 2
├── Respaldo Entrega 2/           # Copia intacta del código de la entrega 2
└── Proyecto V3/
    ├── Estructuras.h             # TODAS las estructuras de datos (entregas 1, 2 y 3)
    ├── servidor.cpp              # Servidor HTTP local (127.0.0.1:8081) + reglas del juego
    ├── servidor.exe              # Servidor compilado para Windows
    ├── sprites/                  # Retratos originales (2048 px)
    ├── index.html, app.js, styles.css   # Cliente web de la entrega 2 (ya no se usa)
    └── cliente_godot/            # Proyecto de Godot 4.7 (interfaz nueva)
        ├── project.godot
        ├── escenas/              # principal, noche, dia, corcho (.tscn)
        ├── scripts/              # api.gd, principal.gd, noche.gd, dia.gd, corcho.gd, ...
        ├── tema/tema.tres        # Colores, fuentes y estilos
        ├── sprites/              # Retratos (512 px) y expresiones/ (variantes por emoción)
        ├── iconos/               # Evidencias y elementos gráficos en SVG
        ├── shaders/              # Pixelado nocturno y bordes suaves de los retratos
        └── herramientas/         # Scripts de desarrollo (prueba automática, reducir sprites)
```

---

## Compilar y ejecutar

### 1. Compilar el servidor (solo si cambias el C++)

Windows (MinGW / MSYS2):

```powershell
cd "Proyecto V3"
g++ -std=c++14 -O2 servidor.cpp -o servidor.exe -lws2_32 -static
```

Linux:

```bash
cd "Proyecto V3"
g++ -std=c++14 -O2 servidor.cpp -o servidor
```

### 2. Abrir el juego en Godot

1. Abre Godot 4.7, elige **Importar** y selecciona `Proyecto V3/cliente_godot/project.godot`.
2. Pulsa **F5** (Ejecutar proyecto).

El juego **abre el servidor automáticamente** (`Proyecto V3/servidor.exe`, o `servidor` en Linux) y lo cierra al salir. Si prefieres abrirlo tú, ejecútalo antes en una terminal y deja la terminal abierta.

> [!IMPORTANT]
> En Windows 11, si *Control inteligente de aplicaciones* bloquea `servidor.exe`, desactívalo en **Seguridad de Windows → Control de aplicaciones y navegador**, como en la entrega 2.

Los casos personalizados se guardan en `casos_guardados.txt`, en la misma carpeta del servidor.

---

## Rutas del servidor

Todas responden con el estado completo del juego en JSON.

| Ruta | Acción |
| :--- | :--- |
| `GET /` | Estado actual |
| `GET /asignar?id=0..3` | Asigna un detective al caso activo |
| `GET /inspeccionar?idx=0..4` | Revisa una ficha y anota sus rasgos en la libreta (**diccionario**) |
| `GET /evidencia` | Recolecta una pista: se apila (**pila**) y se clava en el corcho (**vértice**) |
| `GET /conectar?pista=K&ind=I` | Tiende un hilo. Se valida con `indiceRasgos` (**diccionario**) y se agrega la **arista** |
| `GET /desconectar?pista=K&ind=I` | Retira un hilo (elimina la arista) |
| `GET /consultar_rasgo?r=texto` | Consulta la libreta: rasgo → personas |
| `GET /sellar?idx=I&rol=0\|1` | Sella como testigo (0) o sospechoso (1); máximo 2 sospechosos |
| `GET /alternar_sospechoso?idx=I` | Igual que la entrega 2 (alterna el rol) |
| `GET /pasar_dia` | Valida la noche (2 intentos) y construye el árbol del juicio con sus escenas de diálogo |
| `GET /clic_carta?id=0..7` | Abre una carta (árbol + turnos + montículo) |
| `GET /objetar?carta=X&prueba=Y` | Presenta la prueba Y contra la declaración X |
| `GET /veredicto?idx=I` | Dicta sentencia, califica el caso y pasa al siguiente (cola con prioridad) |
| `POST /crear_caso` | Crea y guarda un caso personalizado |

---

## Cambios respecto a la entrega 2

- **Interfaz nueva en Godot 4.7.** Reemplaza la web. El servidor sigue siendo la única fuente de verdad.
- **Grafo y diccionario nuevos:** tablero de corcho con hilos rojos y libreta / índice invertido de rasgos.
- **Correcciones de jugabilidad:**
  - **El juicio ya no se resuelve solo.** Antes los pesos eran fijos y la prueba principal siempre señalaba al culpable. Ahora la relevancia es aleatoria y no depende de quién es culpable: hay que razonar con el testimonio clave, los registros horarios y las contradicciones.
  - **Cada caso tiene una solución justa.** Un señuelo inocente encaja con las 2 pistas nocturnas y solo el culpable tiene el rasgo del testimonio del juicio.
  - **Retratos coherentes.** Cada caso tiene 3 hombres y 2 mujeres, y cada persona recibe un retrato distinto y acorde. Antes podían salir caras que no correspondían.
  - **Rasgos no visibles.** Se cambiaron los rasgos que se ven en los retratos ("usa lentes", "tiene cabello castaño", "tiene ojos azules") por otros que no se ven, para que el dibujo no contradiga las pistas.
  - **Puntaje, amonestaciones y calificación** por caso.
- **Segunda iteración de la entrega 3:**
  - Noche con estética de escritorio: cabina de interrogatorio, documentos arrastrables y retratos pixelados.
  - Día en primera persona desde el estrado, escenas de diálogo con emociones, "¡OBJECIÓN!" y corte de acusación (diseños propios).
  - Evidencias gráficas: 18 objetos en SVG que el jugador interpreta.
  - Casos con historia (víctima, lugar, método, hallazgo), relaciones y móviles.
  - El profesor como personaje especial.
  - 2 intentos en la noche: al segundo fallo el caso se archiva.
- **Servidor:**
  - Escucha solo en `127.0.0.1`, así Windows no pide permiso de firewall.
  - Responde con `Content-Length`.
  - Guarda los casos junto al ejecutable.
  - Rutas organizadas en funciones.

---

## Autores

* **Sebastian Chisaba Cruz**
* **Ariadna Valentina Ramirez Santeliz**
* **Jeronimo Pascuas Barroso**

*Universidad Nacional de Colombia — Estructuras de Datos (2026)*
