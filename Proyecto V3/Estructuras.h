/**
 * @file Estructuras.h
 * @authors Sebastian Chisaba Cruz
 *          Ariadna Valentina Ramirez Santeliz
 *          Jeronimo Pascuas Barroso
 * @brief Estructuras de datos del juego "Investigacion Forense y Juzgado Penal".
 *
 * Entrega 1: registros, arreglos, cola con prioridad, pila, cola circular.
 * Entrega 2: arbol del juicio, cola circular de turnos, monticulo de maximos.
 * Entrega 3: TablaHashRasgos (diccionario / indice invertido de rasgos) y
 *            GrafoCorcho (grafo no dirigido del tablero de corcho).
 *
 * Todas las estructuras estan programadas a mano con memoria dinamica
 * (new / delete). No se usa ningun contenedor de la STL.
 */

#ifndef ESTRUCTURAS_H
#define ESTRUCTURAS_H

#include <cstddef>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <string>

using namespace std;

// ============================================================================
// 0. UTILIDADES
// ============================================================================

inline int aleatorioEntre(int a, int b) { return a + rand() % (b - a + 1); }

// Redondea hacia abajo a multiplos de 5 minutos (las horas se ven "limpias").
inline int redondear5(int minutos) { return (minutos / 5) * 5; }

// Convierte minutos desde la medianoche (puede pasar de 24h) a "HH:MM".
inline string formatoHora(int minutos) {
  int m = ((minutos % 1440) + 1440) % 1440;
  int h = m / 60;
  int mm = m % 60;
  string s;
  if (h < 10)
    s += "0";
  s += to_string(h) + ":";
  if (mm < 10)
    s += "0";
  s += to_string(mm);
  return s;
}

// "de" + lugar con contraccion: "de el cine" -> "del cine".
inline string deLugar(const string &lugar) {
  if (lugar.compare(0, 3, "el ") == 0)
    return "del " + lugar.substr(3);
  return "de " + lugar;
}

// ============================================================================
// 1. REGISTROS (STRUCT) PARA INDIVIDUOS Y DETECTIVES
// ============================================================================

struct Individuo {
  string nombre;
  string contextoEscena;
  string rasgos[4];
  string coartada;
  bool esCulpable;
  int rolNoche;  // 0: Testigo, 1: Sospechoso
  int spriteId;  // 1 a 5 (sprites/personaje_N.png)
  string imagen; // Imagen personalizada opcional (data URL en base64)

  // Entrega 3: relacion con la victima y movil (profundidad del caso)
  string relacion;
  string movil;
  bool movilFuerte;
  bool esMujer;

  // Entrega 3: horarios para verificar coartadas
  string lugarCoartada;
  int coartadaDesde;   // Horario que el individuo DECLARA (minutos)
  int coartadaHasta;
  int registroEntrada; // Horario REAL segun el registro del lugar
  int registroSalida;

  // Argumentos del juicio (Dia)
  string testimonioTestigos; // Carta fase 1
  int pesoTestigos;
  string evidenciaAbogado1; // Carta fase 2 (registro de horario)
  int pesoAbogado1;
  string evidenciaAbogado2; // Carta fase 2 (referencias)
  int pesoAbogado2;
  string acusacionCruzada; // Carta fase 3 (declaracion del acusado)
  int pesoAcusacion;
};

struct Detective {
  string nombre;
  bool disponible;
  int casosResueltos;
};

// Catalogo base de 16 perfiles. Los campos no escritos quedan en cero/vacio.
Individuo CatalogoIndividuos[16] = {
    {"Carlos Mendoza",
     "Visto cerca de la caja fuerte con las manos manchadas de tinta.",
     {"tiene acento costeño", "usa un llavero de Petro", "usa perfume de vainilla",
      "no utiliza redes sociales"}},
    {"Elena Suárez",
     "Encontrada en el pasillo trasero guardando un frasco pequeño.",
     {"es otaku", "bebe alcohol", "usa un llavero de Petro",
      "no utiliza redes sociales"}},
    {"Roberto Silva",
     "Discutía acaloradamente con la víctima diez minutos antes del suceso.",
     {"usa un llavero de Petro", "colecciona monedas antiguas", "tiene un perro",
      "va al gimnasio"}},
    {"Sofía Gómez",
     "Salía por la puerta de emergencia con su bolso entreabierto.",
     {"usa bicicleta", "bebe alcohol", "colecciona monedas antiguas",
      "tiene acento costeño"}},
    {"Diego Álvarez",
     "Estaba junto al interruptor eléctrico cuando se cortó la luz.",
     {"bebe alcohol", "usa perfume de vainilla", "usa un llavero de Petro",
      "es de baja estatura"}},
    {"Valeria Ríos",
     "Revisaba documentos confidenciales en el escritorio principal.",
     {"usa un llavero de Petro", "tiene acento costeño", "colecciona monedas antiguas",
      "frecuenta la biblioteca"}},
    {"Gabriel Torres",
     "Tenía barro fresco en los zapatos, igual al de la ventana rota.",
     {"es de baja estatura", "bebe alcohol", "no utiliza redes sociales",
      "colecciona monedas antiguas"}},
    {"Isabella Vega",
     "Intentaba borrar las grabaciones de la cámara de seguridad.",
     {"no utiliza redes sociales", "va al gimnasio", "es de baja estatura",
      "es otaku"}},
    {"Lucas Morales",
     "Escondía un recibo bancario arrugado en el bolsillo del abrigo.",
     {"va al gimnasio", "bebe alcohol", "tiene un perro", "es otaku"}},
    {"Camila Ramírez",
     "Fue la primera persona en dar aviso a la patrulla nocturna.",
     {"tiene acento costeño", "tiene un perro", "colecciona monedas antiguas",
      "es otaku"}},
    {"Mateo Benítez",
     "Permanecía nervioso junto al vehículo estacionado en el callejón.",
     {"va al gimnasio", "usa perfume de vainilla", "usa bicicleta", "tiene un perro"}},
    {"María Santeliz",
     "Sostenía una llave maestra que abre las oficinas del segundo piso.",
     {"es de baja estatura", "va al gimnasio", "frecuenta la biblioteca",
      "no utiliza redes sociales"}},
    {"Tomás Castro",
     "Presentaba un rasguño reciente en el antebrazo derecho.",
     {"tiene un perro", "es de baja estatura", "usa un llavero de Petro",
      "frecuenta la biblioteca"}},
    {"Mariana Paredes",
     "Aseguraba buscar sus lentes cerca del lugar donde hallaron el arma.",
     {"usa bicicleta", "usa perfume de vainilla", "frecuenta la biblioteca",
      "va al gimnasio"}},
    {"Javier Blanco",
     "Tenía en su poder el teléfono móvil de uno de los asistentes.",
     {"frecuenta la biblioteca", "usa perfume de vainilla", "es otaku",
      "tiene acento costeño"}},
    // Personaje especial: el profesor (retrato propio: sprites/personaje_6).
    {"Profesor Hernán Robledo",
     "Calificaba parciales a la luz de una lámpara a pocos metros de la escena.",
     {"frecuenta la biblioteca", "usa reloj dorado", "colecciona monedas antiguas",
      "tiene acento costeño"}}};

const int TOTAL_CATALOGO = 16;
const int INDICE_PROFESOR = 15;
const int SPRITE_PROFESOR = 6;

// Genero de cada perfil del catalogo (para asignar un retrato acorde).
const bool CATALOGO_ES_MUJER[TOTAL_CATALOGO] = {
    false, true,  false, true,  false, true,  false, true,
    false, true,  false, true,  false, true,  false, false};

// Banco de rasgos para generar variaciones en cada caso.
// (Se evitan rasgos visibles en los retratos, como lentes o color de pelo.)
const int TOTAL_RASGOS_POOL = 18;
const string POOL_RASGOS[TOTAL_RASGOS_POOL] = {
    "tiene acento costeño",     "usa un llavero de Petro",
    "usa perfume de vainilla",                "no utiliza redes sociales",
    "es otaku",                  "bebe alcohol",
    "colecciona monedas antiguas",         "tiene un perro",
    "va al gimnasio",            "usa bicicleta",
    "es de baja estatura",       "frecuenta la biblioteca",
    "tiene un tatuaje en el brazo", "tiene una moto",
    "es zurdo",                  "fuma",
    "tiene una cicatriz en la mano", "usa reloj dorado"};

// Cada rasgo deja en la escena un OBJETO que se ve como grafico (icono SVG en
// el cliente). El jugador debe deducir el rasgo a partir del objeto.
const string ICONO_RASGO[TOTAL_RASGOS_POOL] = {
    "audio",    "llavero",     "perfume",  "celular",  "figura",
    "botella",  "moneda",      "pelos",    "toalla",   "bicicleta",
    "huella",   "libro",       "tatuaje",  "casco",    "mano",
    "colilla",  "dactilar",    "reloj"};

const string OBJETO_RASGO[TOTAL_RASGOS_POOL] = {
    "Nota de voz en el contestador",
    "Llavero de campaña política",
    "Frasco de perfume roto",
    "Celular viejo de teclas",
    "Figura de anime rota",
    "Botella de aguardiente",
    "Moneda antigua de 1890",
    "Pelos de perro en la alfombra",
    "Toalla con logo de gimnasio",
    "Marcas de llanta de bicicleta",
    "Huella de zapato talla 35",
    "Libro de la biblioteca municipal",
    "Cámara: brazo con tatuaje",
    "Casco de moto abandonado",
    "Golpe dado con la mano izquierda",
    "Colilla de cigarrillo tibia",
    "Huella dactilar cortada por una línea",
    "Eslabón de reloj dorado"};

const string NOTA_RASGO[TOTAL_RASGOS_POOL] = {
    "La voz del agresor tiene un marcado acento de la costa.",
    "Se desprendió durante el forcejeo; la víctima no lo reconocía.",
    "Toda la habitación huele a vainilla.",
    "No tiene ninguna aplicación instalada: solo llamadas y mensajes.",
    "Edición limitada; cayó de un bolso durante la huida.",
    "Casi vacía y con huellas frescas.",
    "Pieza de colección; no circula desde hace más de un siglo.",
    "La víctima no tenía mascotas.",
    "Todavía estaba húmeda de sudor.",
    "Alguien llegó y huyó pedaleando por el callejón.",
    "Por el tamaño del pie, su dueño es de baja estatura.",
    "Prestado hace tres días con el carné de un lector habitual.",
    "El agresor se cubrió la cara, pero no el brazo.",
    "La visera está rayada y aún tiene vaho por dentro.",
    "Según el forense, el golpe vino de una persona zurda.",
    "La víctima nunca fumó.",
    "La línea indica una cicatriz en la mano del culpable.",
    "Se rompió durante el forcejeo."};

inline int indiceRasgoPool(const string &rasgo) {
  for (int i = 0; i < TOTAL_RASGOS_POOL; i++)
    if (POOL_RASGOS[i] == rasgo)
      return i;
  return -1;
}

inline string iconoDeRasgo(const string &rasgo) {
  int i = indiceRasgoPool(rasgo);
  return (i < 0) ? "desconocido" : ICONO_RASGO[i];
}

inline string objetoDeRasgo(const string &rasgo) {
  int i = indiceRasgoPool(rasgo);
  return (i < 0) ? "Indicio" : OBJETO_RASGO[i];
}

inline string notaDeRasgo(const string &rasgo) {
  int i = indiceRasgoPool(rasgo);
  return (i < 0) ? ("El análisis indica que el culpable " + rasgo + ".")
                 : NOTA_RASGO[i];
}

// Relaciones y moviles para dar profundidad a cada implicado.
const int TOTAL_RELACIONES = 10;
const string RELACIONES[TOTAL_RELACIONES] = {
    "socio de la víctima en un negocio",
    "empleado del lugar",
    "ex pareja de la víctima",
    "cliente frecuente del lugar",
    "vecino del edificio",
    "proveedor del lugar",
    "competidor comercial de la víctima",
    "primo lejano de la víctima",
    "guardia de seguridad del turno de noche",
    "amigo de la infancia de la víctima"};

const string RELACIONES_F[TOTAL_RELACIONES] = {
    "socia de la víctima en un negocio",
    "empleada del lugar",
    "ex pareja de la víctima",
    "clienta frecuente del lugar",
    "vecina del edificio",
    "proveedora del lugar",
    "competidora comercial de la víctima",
    "prima lejana de la víctima",
    "guardia de seguridad del turno de noche",
    "amiga de la infancia de la víctima"};

const int TOTAL_MOVILES_FUERTES = 8;
const string MOVILES_FUERTES[TOTAL_MOVILES_FUERTES] = {
    "le debía una gran suma de dinero a la víctima",
    "perdió su empleo por culpa de la víctima la semana pasada",
    "la víctima amenazaba con denunciar sus negocios turbios",
    "perdió una herencia por culpa de la víctima",
    "quería quedarse con el negocio de la víctima",
    "la víctima le arruinó un ascenso que llevaba años esperando",
    "tenía una deuda de juego que la víctima se negó a perdonar",
    "la víctima descubrió un secreto que podía arruinarle"};

const int TOTAL_MOVILES_DEBILES = 6;
const string MOVILES_DEBILES[TOTAL_MOVILES_DEBILES] = {
    "discutió con la víctima hace años, pero se reconciliaron",
    "casi no conocía a la víctima",
    "le debía a la víctima un favor sin importancia",
    "solo saludaba a la víctima de vez en cuando",
    "no tenía ningún problema conocido con la víctima",
    "trabajó con la víctima hace mucho tiempo"};

// Plantillas que convierten cada titulo de caso en una historia completa.
struct PlantillaCaso {
  const char *titulo;
  const char *afectado;
  const char *rolAfectado;
  const char *lugar;
  const char *metodo;
  const char *hallazgo;
};

const int TOTAL_PLANTILLAS = 9;
const PlantillaCaso PLANTILLAS_CASO[TOTAL_PLANTILLAS] = {
    {"Homicidio en el Club Nocturno", "Andrés Peñaloza", "dueño del club",
     "la oficina del segundo piso", "un golpe con un trofeo de bronce",
     "El personal de limpieza lo encontró junto a la caja fuerte abierta."},
    {"Robo de Evidencia en el Archivo Central", "Rosa Quintana",
     "archivista jefe", "la bóveda del archivo",
     "el robo de las pruebas de un juicio por corrupción",
     "La bóveda estaba abierta sin señales de forzamiento y Rosa fue "
     "encerrada en el baño."},
    {"Envenenamiento en la Cafetería", "Julián Herrera",
     "gerente de la empresa", "la cafetería del edificio",
     "veneno disuelto en su café",
     "Se desplomó minutos después de su descanso; la taza seguía tibia."},
    {"Robo en la Galería de Arte", "Clara Montoya", "curadora de la galería",
     "la sala de exposiciones",
     "el robo de un cuadro valorado en 800 millones de pesos",
     "La alarma se desactivó desde adentro y el marco quedó vacío."},
    {"Sabotaje en el Laboratorio Central", "Felipe Arango",
     "director científico", "el laboratorio de química",
     "la manipulación del sistema de ventilación",
     "Tres años de investigación se perdieron en una sola noche."},
    {"Desaparición en el Hotel Mirador", "Lucía Bernal",
     "huésped de la suite 504", "el piso cinco del hotel",
     "la desaparición de la huésped sin dejar rastro",
     "Su equipaje seguía en la habitación y la puerta tenía seguro por "
     "dentro."},
    {"Incidente en la Estación Norte", "Ramiro Ospina", "jefe de estación",
     "el andén de carga", "un empujón hacia las vías",
     "Sobrevivió de milagro, pero no logró ver el rostro del agresor."},
    {"Fraude en la Notaría Segunda", "Elvira Cárdenas", "notaria titular",
     "el despacho de la notaría",
     "la falsificación de su firma en un testamento millonario",
     "El documento falso apareció registrado a medianoche."},
    {"Incendio en la Bodega del Puerto", "Óscar Villamil",
     "propietario de la bodega", "la bodega número 7",
     "un incendio provocado con gasolina",
     "Las cámaras se apagaron diez minutos antes de las llamas."}};

// Busca la plantilla por titulo; los casos personalizados usan una generica.
inline PlantillaCaso buscarPlantilla(const string &titulo) {
  for (int i = 0; i < TOTAL_PLANTILLAS; i++)
    if (titulo == PLANTILLAS_CASO[i].titulo)
      return PLANTILLAS_CASO[i];
  PlantillaCaso generica = {"", "la víctima", "persona afectada",
                            "el lugar de los hechos", "el delito investigado",
                            "Los primeros agentes aseguraron la escena."};
  return generica;
}

// ============================================================================
// 2. COLAS CIRCULARES (COARTADAS Y TURNOS DEL JUZGADO)
// ============================================================================

struct Coartada {
  string declaracion;
  string lugar;
};

class ColaCircularCoartadas {
public:
  Coartada elementos[10];
  int cabeza;
  int ultimo;
  int tamano;

  ColaCircularCoartadas() {
    cabeza = 0;
    ultimo = -1;
    tamano = 0;

    encolar("Asegura que estaba cenando solo en un restaurante de comida "
            "rápida.",
            "el restaurante de comida rápida");
    encolar("Afirma que estaba viendo una batalla de rap en el parque.",
            "la tarima del parque");
    encolar("Declara que estuvo paseando a su pez por el malecón.",
            "el malecón");
    encolar("Sostiene que estaba en el cine viendo la función de medianoche.",
            "el cine");
    encolar("Manifiesta que asistía a una conferencia de negocios.",
            "el centro de convenciones");
    encolar("Afirma que estaba haciendo mercado en el supermercado.",
            "el supermercado");
    encolar("Asegura que se encontraba entrenando en el gimnasio.",
            "el gimnasio");
    encolar("Sostiene que estaba en la terminal esperando un bus.",
            "la terminal de transporte");
    encolar("Dice que estaba jugando bolos con unos amigos.", "la bolera");
    encolar("Jura que estaba estudiando en la biblioteca.", "la biblioteca");
  }

  void encolar(const string &declaracion, const string &lugar) {
    if (tamano == 10)
      return;
    ultimo = (ultimo + 1) % 10;
    elementos[ultimo].declaracion = declaracion;
    elementos[ultimo].lugar = lugar;
    tamano++;
  }

  // Saca la coartada del frente y la vuelve a poner al final: O(1).
  Coartada desencolarYRotar() {
    if (tamano == 0) {
      Coartada vacia;
      vacia.declaracion = "Sin coartada.";
      vacia.lugar = "ningún lugar";
      return vacia;
    }
    Coartada dato = elementos[cabeza];
    cabeza = (cabeza + 1) % 10;
    ultimo = (ultimo + 1) % 10;
    elementos[ultimo] = dato;
    return dato;
  }
};

ColaCircularCoartadas CoartadasCirculares;

class ColaCircularTurnos {
public:
  int etapas[3];
  string nombresEtapa[3];
  int cabeza;

  ColaCircularTurnos() {
    etapas[0] = 1;
    nombresEtapa[0] = "Fase 1: Testimonios de los Testigos";
    etapas[1] = 2;
    nombresEtapa[1] = "Fase 2: Evidencias de los Abogados";
    etapas[2] = 3;
    nombresEtapa[2] = "Fase 3: Declaraciones de los Acusados";
    cabeza = 0;
  }

  void reiniciar() { cabeza = 0; }
  int etapaActual() { return etapas[cabeza]; }
  string descripcionActual() { return nombresEtapa[cabeza]; }
  void avanzarTurnoCircular() { cabeza = (cabeza + 1) % 3; }
};

// ============================================================================
// 3. PILA DE EVIDENCIAS (EXPEDIENTE: 2 PISTAS NOCTURNAS + TESTIMONIO CLAVE)
// ============================================================================

struct NodoPila {
  string tipoForma;
  string tituloPista;
  string descripcionEvidencia;
  string rasgo;  // Rasgo del culpable que revela la pista
  int idPista;   // 0, 1 (noche) o 2 (testimonio del juicio)
  NodoPila *sig;

  NodoPila(const string &_forma, const string &_titulo, const string &_desc,
           const string &_rasgo, int _id)
      : tipoForma(_forma), tituloPista(_titulo), descripcionEvidencia(_desc),
        rasgo(_rasgo), idPista(_id), sig(NULL) {}
};

class PilaEvidencias {
public:
  NodoPila *cabeza;
  int tamano;

  PilaEvidencias() {
    cabeza = NULL;
    tamano = 0;
  }

  ~PilaEvidencias() {
    while (cabeza != NULL) {
      desapilar();
    }
  }

  void apilar(const string &forma, const string &titulo,
              const string &evidencia, const string &rasgo, int idPista) {
    NodoPila *nuevo = new NodoPila(forma, titulo, evidencia, rasgo, idPista);
    nuevo->sig = cabeza;
    cabeza = nuevo;
    tamano++;
  }

  void desapilar() {
    if (cabeza != NULL) {
      NodoPila *temp = cabeza;
      cabeza = cabeza->sig;
      delete temp;
      tamano--;
    }
  }
};

// ============================================================================
// 4. DICCIONARIO: TABLA HASH CON ENCADENAMIENTO (INDICE INVERTIDO DE RASGOS)
//
//    clave  = rasgo (string), por ejemplo "usa perfume de vainilla"
//    valor  = lista enlazada ORDENADA de indices de individuos (0..4)
//
//    - Funcion hash djb2 sobre los bytes de la clave.
//    - Colisiones resueltas por encadenamiento separado (lista por cubeta).
//    - Si el factor de carga supera 0.75 se hace rehash a 2*cap + 1.
//
//    Complejidades (n = claves, m = cubetas, k = valores de una clave):
//      insertar  O(1) promedio + O(k) para mantener la lista ordenada
//      buscar    O(1) promedio
//      contiene  O(1) promedio + O(k)
//      rehash    O(n + m)
//      espacio   O(n + m + total de valores)
// ============================================================================

struct NodoValorHash {
  int valor;
  NodoValorHash *sig;
  NodoValorHash(int v) : valor(v), sig(NULL) {}
};

struct EntradaHash {
  string clave;
  NodoValorHash *valores;
  int cantidad;
  EntradaHash *sig; // Siguiente entrada en la misma cubeta
  EntradaHash(const string &c) : clave(c), valores(NULL), cantidad(0), sig(NULL) {}
};

class TablaHashRasgos {
private:
  EntradaHash **cubetas;
  int capacidad;
  int numClaves;

  // No se permite copiar la tabla (evita doble liberacion de memoria).
  TablaHashRasgos(const TablaHashRasgos &);
  TablaHashRasgos &operator=(const TablaHashRasgos &);

  static unsigned long funcionHash(const string &clave) {
    unsigned long h = 5381;
    for (size_t i = 0; i < clave.length(); i++) {
      h = ((h << 5) + h) + static_cast<unsigned char>(clave[i]); // h * 33 + c
    }
    return h;
  }

  static int indiceCubeta(const string &clave, int cap) {
    return static_cast<int>(funcionHash(clave) %
                            static_cast<unsigned long>(cap));
  }

  static void liberarValores(NodoValorHash *nodo) {
    while (nodo != NULL) {
      NodoValorHash *temp = nodo;
      nodo = nodo->sig;
      delete temp;
    }
  }

  // Redistribuye las entradas existentes en un arreglo de cubetas mas grande.
  void rehash() {
    int nuevaCap = capacidad * 2 + 1;
    EntradaHash **nuevas = new EntradaHash *[nuevaCap];
    for (int i = 0; i < nuevaCap; i++)
      nuevas[i] = NULL;

    for (int i = 0; i < capacidad; i++) {
      EntradaHash *e = cubetas[i];
      while (e != NULL) {
        EntradaHash *siguiente = e->sig;
        int j = indiceCubeta(e->clave, nuevaCap);
        e->sig = nuevas[j];
        nuevas[j] = e;
        e = siguiente;
      }
    }
    delete[] cubetas;
    cubetas = nuevas;
    capacidad = nuevaCap;
  }

public:
  TablaHashRasgos(int capacidadInicial = 7) {
    capacidad = (capacidadInicial < 1) ? 7 : capacidadInicial;
    numClaves = 0;
    cubetas = new EntradaHash *[capacidad];
    for (int i = 0; i < capacidad; i++)
      cubetas[i] = NULL;
  }

  ~TablaHashRasgos() {
    vaciar();
    delete[] cubetas;
  }

  // Libera todas las entradas pero conserva el arreglo de cubetas.
  void vaciar() {
    for (int i = 0; i < capacidad; i++) {
      EntradaHash *e = cubetas[i];
      while (e != NULL) {
        EntradaHash *siguiente = e->sig;
        liberarValores(e->valores);
        delete e;
        e = siguiente;
      }
      cubetas[i] = NULL;
    }
    numClaves = 0;
  }

  EntradaHash *buscarEntrada(const string &clave) const {
    EntradaHash *e = cubetas[indiceCubeta(clave, capacidad)];
    while (e != NULL) {
      if (e->clave == clave)
        return e;
      e = e->sig;
    }
    return NULL;
  }

  // Agrega "valor" a la lista de la clave (sin duplicados, en orden).
  void insertar(const string &clave, int valor) {
    EntradaHash *e = buscarEntrada(clave);
    if (e == NULL) {
      e = new EntradaHash(clave);
      int i = indiceCubeta(clave, capacidad);
      e->sig = cubetas[i];
      cubetas[i] = e;
      numClaves++;
      if (numClaves * 4 > capacidad * 3) // factor de carga > 0.75
        rehash();                        // "e" sigue siendo valido
    }

    NodoValorHash **p = &e->valores;
    while (*p != NULL && (*p)->valor < valor)
      p = &((*p)->sig);
    if (*p != NULL && (*p)->valor == valor)
      return;
    NodoValorHash *nuevo = new NodoValorHash(valor);
    nuevo->sig = *p;
    *p = nuevo;
    e->cantidad++;
  }

  // Devuelve la lista de individuos con ese rasgo (NULL si no existe).
  NodoValorHash *buscar(const string &clave) const {
    EntradaHash *e = buscarEntrada(clave);
    return (e == NULL) ? NULL : e->valores;
  }

  bool contiene(const string &clave, int valor) const {
    NodoValorHash *n = buscar(clave);
    while (n != NULL && n->valor <= valor) {
      if (n->valor == valor)
        return true;
      n = n->sig;
    }
    return false;
  }

  int cantidad(const string &clave) const {
    EntradaHash *e = buscarEntrada(clave);
    return (e == NULL) ? 0 : e->cantidad;
  }

  bool eliminarClave(const string &clave) {
    int i = indiceCubeta(clave, capacidad);
    EntradaHash **p = &cubetas[i];
    while (*p != NULL) {
      if ((*p)->clave == clave) {
        EntradaHash *borrar = *p;
        *p = borrar->sig;
        liberarValores(borrar->valores);
        delete borrar;
        numClaves--;
        return true;
      }
      p = &((*p)->sig);
    }
    return false;
  }

  int obtenerCapacidad() const { return capacidad; }
  int obtenerNumClaves() const { return numClaves; }

  int longitudCubeta(int i) const {
    if (i < 0 || i >= capacidad)
      return 0;
    int n = 0;
    for (EntradaHash *e = cubetas[i]; e != NULL; e = e->sig)
      n++;
    return n;
  }

  // Copia las claves a "salida" ordenadas alfabeticamente (insercion).
  int obtenerClavesOrdenadas(string salida[], int maximo) const {
    int n = 0;
    for (int i = 0; i < capacidad; i++) {
      for (EntradaHash *e = cubetas[i]; e != NULL; e = e->sig) {
        if (n >= maximo)
          return n;
        int j = n;
        while (j > 0 && salida[j - 1] > e->clave) {
          salida[j] = salida[j - 1];
          j--;
        }
        salida[j] = e->clave;
        n++;
      }
    }
    return n;
  }
};

// ============================================================================
// 5. GRAFO DEL TABLERO DE CORCHO (LISTAS DE ADYACENCIA, NO DIRIGIDO)
//
//    Vertices: los 5 individuos del caso y las pistas recolectadas.
//    Aristas : los "hilos rojos" que el jugador tiende entre una pista y un
//              individuo que encaja con ella.
//
//    Complejidades (V = vertices, E = aristas):
//      agregarVertice O(1) | agregarArista O(grado) | eliminarArista O(grado)
//      BFS (camino mas corto) O(V + E) | DFS (componentes) O(V + E)
//      espacio O(V + E)
// ============================================================================

const int MAX_VERTICES_CORCHO = 16;
const int VERTICE_INDIVIDUO = 0;
const int VERTICE_PISTA = 1;

struct NodoAdyacencia {
  int destino;
  NodoAdyacencia *sig;
  NodoAdyacencia(int d) : destino(d), sig(NULL) {}
};

struct VerticeCorcho {
  int tipo;       // VERTICE_INDIVIDUO o VERTICE_PISTA
  int referencia; // indice del individuo (0..4) o de la pista (0..2)
  string etiqueta;
  NodoAdyacencia *adyacentes;
  int grado;
};

class GrafoCorcho {
private:
  VerticeCorcho vertices[MAX_VERTICES_CORCHO];
  int numVertices;
  int numAristas;

  GrafoCorcho(const GrafoCorcho &);
  GrafoCorcho &operator=(const GrafoCorcho &);

  void insertarEnLista(int u, int v) {
    NodoAdyacencia *nuevo = new NodoAdyacencia(v);
    nuevo->sig = vertices[u].adyacentes;
    vertices[u].adyacentes = nuevo;
    vertices[u].grado++;
  }

  bool quitarDeLista(int u, int v) {
    NodoAdyacencia **p = &vertices[u].adyacentes;
    while (*p != NULL) {
      if ((*p)->destino == v) {
        NodoAdyacencia *borrar = *p;
        *p = borrar->sig;
        delete borrar;
        vertices[u].grado--;
        return true;
      }
      p = &((*p)->sig);
    }
    return false;
  }

  // DFS recursivo que marca todo el componente de "v" con "idComp".
  void dfsMarcar(int v, int comp[], int idComp) const {
    comp[v] = idComp;
    for (NodoAdyacencia *a = vertices[v].adyacentes; a != NULL; a = a->sig) {
      if (comp[a->destino] == -1)
        dfsMarcar(a->destino, comp, idComp);
    }
  }

public:
  GrafoCorcho() {
    numVertices = 0;
    numAristas = 0;
    for (int i = 0; i < MAX_VERTICES_CORCHO; i++) {
      vertices[i].adyacentes = NULL;
      vertices[i].grado = 0;
      vertices[i].tipo = VERTICE_INDIVIDUO;
      vertices[i].referencia = -1;
    }
  }

  ~GrafoCorcho() { vaciar(); }

  void vaciar() {
    for (int i = 0; i < numVertices; i++) {
      NodoAdyacencia *a = vertices[i].adyacentes;
      while (a != NULL) {
        NodoAdyacencia *temp = a;
        a = a->sig;
        delete temp;
      }
      vertices[i].adyacentes = NULL;
      vertices[i].grado = 0;
    }
    numVertices = 0;
    numAristas = 0;
  }

  int agregarVertice(int tipo, int referencia, const string &etiqueta) {
    if (numVertices >= MAX_VERTICES_CORCHO)
      return -1;
    int id = numVertices++;
    vertices[id].tipo = tipo;
    vertices[id].referencia = referencia;
    vertices[id].etiqueta = etiqueta;
    vertices[id].adyacentes = NULL;
    vertices[id].grado = 0;
    return id;
  }

  bool verticeValido(int v) const { return v >= 0 && v < numVertices; }

  bool existeArista(int u, int v) const {
    if (!verticeValido(u) || !verticeValido(v))
      return false;
    for (NodoAdyacencia *a = vertices[u].adyacentes; a != NULL; a = a->sig) {
      if (a->destino == v)
        return true;
    }
    return false;
  }

  bool agregarArista(int u, int v) {
    if (!verticeValido(u) || !verticeValido(v) || u == v || existeArista(u, v))
      return false;
    insertarEnLista(u, v);
    insertarEnLista(v, u);
    numAristas++;
    return true;
  }

  bool eliminarArista(int u, int v) {
    if (!verticeValido(u) || !verticeValido(v))
      return false;
    bool a = quitarDeLista(u, v);
    bool b = quitarDeLista(v, u);
    if (a && b) {
      numAristas--;
      return true;
    }
    return false;
  }

  int obtenerNumVertices() const { return numVertices; }
  int obtenerNumAristas() const { return numAristas; }
  int grado(int v) const { return verticeValido(v) ? vertices[v].grado : 0; }
  int tipo(int v) const { return verticeValido(v) ? vertices[v].tipo : -1; }
  int referencia(int v) const {
    return verticeValido(v) ? vertices[v].referencia : -1;
  }
  string etiqueta(int v) const {
    return verticeValido(v) ? vertices[v].etiqueta : "";
  }
  void cambiarEtiqueta(int v, const string &e) {
    if (verticeValido(v))
      vertices[v].etiqueta = e;
  }
  NodoAdyacencia *adyacentes(int v) const {
    return verticeValido(v) ? vertices[v].adyacentes : NULL;
  }

  int contarVerticesTipo(int t) const {
    int n = 0;
    for (int i = 0; i < numVertices; i++)
      if (vertices[i].tipo == t)
        n++;
    return n;
  }

  // Cantidad de vecinos de "v" que son del tipo "t".
  int vecinosDeTipo(int v, int t) const {
    int n = 0;
    for (NodoAdyacencia *a = adyacentes(v); a != NULL; a = a->sig)
      if (vertices[a->destino].tipo == t)
        n++;
    return n;
  }

  // DFS: asigna a cada vertice el numero de su componente conexo.
  int componentesConexas(int comp[]) const {
    for (int i = 0; i < numVertices; i++)
      comp[i] = -1;
    int total = 0;
    for (int i = 0; i < numVertices; i++) {
      if (comp[i] == -1) {
        dfsMarcar(i, comp, total);
        total++;
      }
    }
    return total;
  }

  // BFS: camino mas corto (en numero de hilos) entre dos vertices.
  // Devuelve cuantos vertices tiene el camino (0 si no estan conectados).
  int caminoMasCorto(int origen, int destino, int camino[]) const {
    if (!verticeValido(origen) || !verticeValido(destino))
      return 0;
    int padre[MAX_VERTICES_CORCHO];
    bool visitado[MAX_VERTICES_CORCHO];
    int cola[MAX_VERTICES_CORCHO];
    for (int i = 0; i < numVertices; i++) {
      padre[i] = -1;
      visitado[i] = false;
    }
    int frente = 0, fin = 0;
    cola[fin++] = origen;
    visitado[origen] = true;
    while (frente < fin) {
      int u = cola[frente++];
      if (u == destino)
        break;
      for (NodoAdyacencia *a = vertices[u].adyacentes; a != NULL; a = a->sig) {
        if (!visitado[a->destino]) {
          visitado[a->destino] = true;
          padre[a->destino] = u;
          cola[fin++] = a->destino;
        }
      }
    }
    if (!visitado[destino])
      return 0;

    int invertido[MAX_VERTICES_CORCHO];
    int n = 0;
    for (int v = destino; v != -1; v = padre[v])
      invertido[n++] = v;
    for (int i = 0; i < n; i++)
      camino[i] = invertido[n - 1 - i];
    return n;
  }
};

// ============================================================================
// 6. ARBOL JERARQUICO DE BUSQUEDA POR RANGOS DEL JUZGADO (DIA)
//    Busqueda dirigida con busqueda binaria por nivel: O(log V)
// ============================================================================

// Un bloque de dialogo del juicio: quien habla, con que emocion y que dice.
// actor: JUEZ, TESTIGOS, SOSPECHOSO_A, ABOGADO_A, ABOGADO_B, SOSPECHOSO_B
// emocion: neutral, seguro, nervioso, enojado, sorprendido, triste
// efecto: "" | OBJECION (abogados) | CORTE (acusaciones) | CONTRADICCION
struct BloqueDialogo {
  string actor;
  string hablante;
  string emocion;
  string efecto;
  string texto;
};

const int MAX_BLOQUES = 8;

struct NodoArbolJuicio {
  BloqueDialogo bloques[MAX_BLOQUES]; // Escena que se reproduce al abrir la carta
  int numBloques;

  void agregarBloque(const string &actor, const string &hablante,
                     const string &emocion, const string &efecto,
                     const string &texto) {
    if (numBloques >= MAX_BLOQUES)
      return;
    bloques[numBloques].actor = actor;
    bloques[numBloques].hablante = hablante;
    bloques[numBloques].emocion = emocion;
    bloques[numBloques].efecto = efecto;
    bloques[numBloques].texto = texto;
    numBloques++;
  }

  int idCarta;
  int idMin; // Limite inferior de IDs en este subarbol
  int idMax; // Limite superior de IDs en este subarbol
  int numeroEtapa;
  string grupo;
  string autor;
  string tituloCarta;
  string detalle;
  int pesoIncriminatorio; // Relevancia probatoria (ordena el monticulo)
  string acusadoObjetivo;
  bool revelada;
  bool esDeclaracion;  // Entrega 3: se puede objetar
  int idContradiccion; // Carta que demuestra que esta carta miente (-1: ninguna)

  NodoArbolJuicio *hijos[4];
  int numHijos;

  NodoArbolJuicio(int _id, int _etapa, const string &_grupo,
                  const string &_autor, const string &_titulo,
                  const string &_detalle, int _peso, const string &_objetivo) {
    idCarta = _id;
    idMin = _id;
    idMax = _id;
    numeroEtapa = _etapa;
    grupo = _grupo;
    autor = _autor;
    tituloCarta = _titulo;
    detalle = _detalle;
    pesoIncriminatorio = _peso;
    acusadoObjetivo = _objetivo;
    revelada = false;
    esDeclaracion = false;
    idContradiccion = -1;
    numBloques = 0;
    numHijos = 0;
    for (int i = 0; i < 4; i++) {
      hijos[i] = NULL;
    }
  }

  // Inserta el hijo manteniendo orden creciente por intervalo [idMin, idMax]
  void agregarHijo(NodoArbolJuicio *hijo) {
    if (hijo == NULL || numHijos >= 4)
      return;

    int pos = numHijos;
    while (pos > 0 && hijos[pos - 1]->idMin > hijo->idMin) {
      hijos[pos] = hijos[pos - 1];
      pos--;
    }
    hijos[pos] = hijo;
    numHijos++;

    if (numHijos == 1) {
      idMin = hijo->idMin;
      idMax = hijo->idMax;
    } else {
      if (hijo->idMin < idMin)
        idMin = hijo->idMin;
      if (hijo->idMax > idMax)
        idMax = hijo->idMax;
    }
  }
};

class ArbolJuicio {
public:
  NodoArbolJuicio *raiz;

  ArbolJuicio() { raiz = NULL; }

  ~ArbolJuicio() { limpiarSubarbol(raiz); }

  void limpiarSubarbol(NodoArbolJuicio *nodo) {
    if (nodo == NULL)
      return;
    for (int i = 0; i < nodo->numHijos; i++) {
      limpiarSubarbol(nodo->hijos[i]);
    }
    delete nodo;
  }

  void reiniciar() {
    limpiarSubarbol(raiz);
    raiz = NULL;
  }

  void construirArbol(const string &nombreCaso, const Individuo &sospA,
                      const Individuo &sospB, const string &nombresTestigos) {
    reiniciar();
    raiz = new NodoArbolJuicio(-1, 0, "RAIZ", "Juzgado Penal", nombreCaso,
                               "Expediente en audiencia oral", 0, "");

    NodoArbolJuicio *grupoA = new NodoArbolJuicio(
        -1, 0, "GRUPO_A", "Defensa A", "Sospechoso A y su Abogado",
        "Estrado izquierdo: " + sospA.nombre, 0, sospA.nombre);
    NodoArbolJuicio *grupoTestigos = new NodoArbolJuicio(
        -1, 0, "GRUPO_TESTIGOS", "Panel de 3 Testigos",
        "3 Testigos Presenciales", "Testigos: " + nombresTestigos, 0, "Ambos");
    NodoArbolJuicio *grupoB = new NodoArbolJuicio(
        -1, 0, "GRUPO_B", "Defensa B", "Sospechoso B y su Abogado",
        "Estrado derecho: " + sospB.nombre, 0, sospB.nombre);

    // Grupo A: rango [0, 2]
    NodoArbolJuicio *declaracionA = new NodoArbolJuicio(
        0, 3, "SOSPECHOSO_A", sospA.nombre, "Declaración de " + sospA.nombre,
        sospA.acusacionCruzada, sospA.pesoAcusacion, sospB.nombre);
    declaracionA->esDeclaracion = true;
    if (sospA.esCulpable)
      declaracionA->idContradiccion = 1; // El registro horario lo desmiente
    grupoA->agregarHijo(declaracionA);

    grupoA->agregarHijo(new NodoArbolJuicio(
        1, 2, "ABOGADO_A", "Abogado de " + sospA.nombre,
        "Registro horario de " + sospA.nombre, sospA.evidenciaAbogado1,
        sospA.pesoAbogado1, sospA.nombre));

    grupoA->agregarHijo(new NodoArbolJuicio(
        2, 2, "ABOGADO_A", "Abogado de " + sospA.nombre,
        "Referencias de " + sospA.nombre, sospA.evidenciaAbogado2,
        sospA.pesoAbogado2, sospA.nombre));

    // Grupo Testigos: rango [3, 4]
    grupoTestigos->agregarHijo(new NodoArbolJuicio(
        3, 1, "TESTIGOS_A", "Testigos (" + nombresTestigos + ")",
        "Testigos sobre " + sospA.nombre, sospA.testimonioTestigos,
        sospA.pesoTestigos, sospA.nombre));

    grupoTestigos->agregarHijo(new NodoArbolJuicio(
        4, 1, "TESTIGOS_B", "Testigos (" + nombresTestigos + ")",
        "Testigos sobre " + sospB.nombre, sospB.testimonioTestigos,
        sospB.pesoTestigos, sospB.nombre));

    // Grupo B: rango [5, 7]
    grupoB->agregarHijo(new NodoArbolJuicio(
        5, 2, "ABOGADO_B", "Abogada de " + sospB.nombre,
        "Registro horario de " + sospB.nombre, sospB.evidenciaAbogado1,
        sospB.pesoAbogado1, sospB.nombre));

    grupoB->agregarHijo(new NodoArbolJuicio(
        6, 2, "ABOGADO_B", "Abogada de " + sospB.nombre,
        "Referencias de " + sospB.nombre, sospB.evidenciaAbogado2,
        sospB.pesoAbogado2, sospB.nombre));

    NodoArbolJuicio *declaracionB = new NodoArbolJuicio(
        7, 3, "SOSPECHOSO_B", sospB.nombre, "Declaración de " + sospB.nombre,
        sospB.acusacionCruzada, sospB.pesoAcusacion, sospA.nombre);
    declaracionB->esDeclaracion = true;
    if (sospB.esCulpable)
      declaracionB->idContradiccion = 5;
    grupoB->agregarHijo(declaracionB);

    // Adjuntar los 3 grupos ordenados a la raiz (rango total [0, 7])
    raiz->agregarHijo(grupoA);
    raiz->agregarHijo(grupoTestigos);
    raiz->agregarHijo(grupoB);
  }

  /**
   * @brief Busqueda dirigida por rangos con busqueda binaria en cada nivel.
   * Complejidad temporal: O(h * log b) = O(log V). Espacio auxiliar O(1).
   */
  NodoArbolJuicio *buscarCarta(NodoArbolJuicio *nodo, int idBuscado) {
    NodoArbolJuicio *actual = nodo;
    while (actual != NULL) {
      if (idBuscado < actual->idMin || idBuscado > actual->idMax)
        return NULL;
      if (actual->idCarta == idBuscado)
        return actual;
      if (actual->numHijos == 0)
        return NULL;

      int izq = 0;
      int der = actual->numHijos - 1;
      NodoArbolJuicio *siguiente = NULL;
      while (izq <= der) {
        int mid = izq + (der - izq) / 2;
        NodoArbolJuicio *hijo = actual->hijos[mid];
        if (idBuscado < hijo->idMin) {
          der = mid - 1;
        } else if (idBuscado > hijo->idMax) {
          izq = mid + 1;
        } else {
          siguiente = hijo;
          break;
        }
      }
      actual = siguiente;
    }
    return NULL;
  }

  NodoArbolJuicio *buscarCarta(int idBuscado) {
    return buscarCarta(raiz, idBuscado);
  }
};

// ============================================================================
// 7. MONTICULO BINARIO DE MAXIMOS PARA RANKING DE PRUEBAS REVELADAS
// ============================================================================

struct ElementoMonticulo {
  int idCarta;
  int numeroEtapa;
  string autor;
  string titulo;
  string detalle;
  string acusadoObjetivo;
  int peso;
};

class MonticuloBinario {
public:
  ElementoMonticulo arreglo[16];
  int tamano;

  MonticuloBinario() { tamano = 0; }

  void vaciar() { tamano = 0; }

  bool yaExiste(int idCarta) {
    for (int i = 0; i < tamano; i++) {
      if (arreglo[i].idCarta == idCarta)
        return true;
    }
    return false;
  }

  void intercambiar(int i, int j) {
    ElementoMonticulo temp = arreglo[i];
    arreglo[i] = arreglo[j];
    arreglo[j] = temp;
  }

  void subir(int idx) {
    while (idx > 0) {
      int padre = (idx - 1) / 2;
      if (arreglo[idx].peso > arreglo[padre].peso) {
        intercambiar(idx, padre);
        idx = padre;
      } else {
        break;
      }
    }
  }

  void bajar(int idx, int n) {
    while (true) {
      int mayor = idx;
      int izq = 2 * idx + 1;
      int der = 2 * idx + 2;

      if (izq < n && arreglo[izq].peso > arreglo[mayor].peso)
        mayor = izq;
      if (der < n && arreglo[der].peso > arreglo[mayor].peso)
        mayor = der;

      if (mayor != idx) {
        intercambiar(idx, mayor);
        idx = mayor;
      } else {
        break;
      }
    }
  }

  void insertar(NodoArbolJuicio *carta) {
    if (carta == NULL || tamano >= 16 || yaExiste(carta->idCarta))
      return;
    ElementoMonticulo nuevo;
    nuevo.idCarta = carta->idCarta;
    nuevo.numeroEtapa = carta->numeroEtapa;
    nuevo.autor = carta->autor;
    nuevo.titulo = carta->tituloCarta;
    nuevo.detalle = carta->detalle;
    nuevo.acusadoObjetivo = carta->acusadoObjetivo;
    nuevo.peso = carta->pesoIncriminatorio;

    arreglo[tamano] = nuevo;
    subir(tamano);
    tamano++;
  }

  // HeapSort sobre una copia: O(k log k) sin destruir el monticulo activo.
  void obtenerRankingOrdenado(ElementoMonticulo salida[], int &cantidad) {
    cantidad = tamano;
    MonticuloBinario copia = *this;
    for (int i = 0; i < cantidad; i++) {
      salida[i] = copia.arreglo[0];
      copia.arreglo[0] = copia.arreglo[copia.tamano - 1];
      copia.tamano--;
      copia.bajar(0, copia.tamano);
    }
  }
};

// ============================================================================
// 8. EXPEDIENTE (NODO DEL CASO) Y COLA CON PRIORIDAD (MIN-HEAP)
// ============================================================================

class NodoCaso {
public:
  int idCaso;
  string descripcion;
  int prioridad;
  Individuo individuos[5];
  int indiceCulpable;
  int indiceSenuelo; // Inocente que encaja con las 2 pistas nocturnas
  int individuoInspeccionado;
  bool fichaRevisada[5];

  // Historia del caso (plantilla)
  string afectado;
  string rolAfectado;
  string lugarCrimen;
  string metodoCrimen;
  string hallazgo;

  // Pistas: 0 y 1 se recolectan en la noche, 2 es el testimonio del juicio.
  string pistasPersonalizadas[3];
  string titulosPistas[3];
  string formasPistas[3];
  string rasgosPista[3];
  int evidenciasMostradas; // Pistas nocturnas recolectadas (0..2)
  bool testimonioClaveRevelado;
  int idDetectiveAsignado;

  int horaCrimen; // minutos desde la medianoche del dia anterior
  int amonestaciones;
  int puntosCaso;
  bool contradiccionHallada;
  int intentosNoche; // Intentos fallidos de pasar al dia (maximo 2)

  string faseActual; // "NOCHE" o "DIA"
  int idxSospechosoA;
  int idxSospechosoB;
  string actorAnimado;
  string textoModalPrueba;
  string tituloModalPrueba;
  string rasgoConsultado; // Ultima consulta hecha a la libreta

  // Escena de dialogo que el cliente debe reproducir (cambia de id).
  BloqueDialogo dialogoActual[MAX_BLOQUES];
  int numBloquesDialogo;
  int idDialogo;

  int verticeIndividuo[5]; // Vertice del corcho de cada individuo
  int verticePista[3];     // Vertice del corcho de cada pista (-1 si no hay)
  bool hiloPremiado[3][5]; // Evita sumar puntos dos veces por el mismo hilo

  PilaEvidencias historialEvidencias;
  ArbolJuicio arbolJuzgado;
  MonticuloBinario monticuloPruebas;
  ColaCircularTurnos turnosJuzgado;
  TablaHashRasgos indiceRasgos;     // Verdad del caso: rasgo -> individuos
  TablaHashRasgos libretaDetective; // Lo que el detective ya anoto
  GrafoCorcho corcho;

  NodoCaso(int _id, const string &_desc, int _prio) {
    static int casosGenerados = 0;
    idCaso = _id;
    descripcion = _desc;
    prioridad = _prio;
    evidenciasMostradas = 0;
    testimonioClaveRevelado = false;
    idDetectiveAsignado = -1;
    individuoInspeccionado = 0;
    faseActual = "NOCHE";
    idxSospechosoA = -1;
    idxSospechosoB = -1;
    actorAnimado = "NINGUNO";
    tituloModalPrueba = "";
    textoModalPrueba = "";
    rasgoConsultado = "";
    amonestaciones = 0;
    puntosCaso = 0;
    contradiccionHallada = false;
    intentosNoche = 0;
    numBloquesDialogo = 0;
    idDialogo = 0;
    for (int k = 0; k < 3; k++) {
      verticePista[k] = -1;
      for (int i = 0; i < 5; i++)
        hiloPremiado[k][i] = false;
    }

    PlantillaCaso p = buscarPlantilla(descripcion);
    afectado = p.afectado;
    rolAfectado = p.rolAfectado;
    lugarCrimen = p.lugar;
    metodoCrimen = p.metodo;
    hallazgo = p.hallazgo;

    // Cada caso tiene 3 hombres y 2 mujeres para que cada uno tenga un
    // retrato distinto y acorde (sprites 1, 3, 5: hombres; 2, 4: mujeres).
    bool posicionMujer[5] = {false, false, false, false, false};
    int marcadas = 0;
    while (marcadas < 2) {
      int pos = rand() % 5;
      if (!posicionMujer[pos]) {
        posicionMujer[pos] = true;
        marcadas++;
      }
    }
    int spritesHombre[3] = {1, 3, 5};
    int spritesMujer[2] = {2, 4};
    for (int i = 2; i > 0; i--) {
      int j = rand() % (i + 1);
      int t = spritesHombre[i];
      spritesHombre[i] = spritesHombre[j];
      spritesHombre[j] = t;
    }
    if (rand() % 2 == 0) {
      spritesMujer[0] = 4;
      spritesMujer[1] = 2;
    }
    int usadosH = 0, usadosM = 0;

    // El profesor aparece en el primer caso y luego en la mitad de los casos.
    bool incluirProfesor = (casosGenerados == 0) || (rand() % 2 == 0);
    casosGenerados++;
    int posicionProfesor = -1;
    if (incluirProfesor) {
      do {
        posicionProfesor = rand() % 5;
      } while (posicionMujer[posicionProfesor]);
    }

    bool yaElegido[TOTAL_CATALOGO] = {false};
    yaElegido[INDICE_PROFESOR] = true; // Solo entra por posicionProfesor
    for (int i = 0; i < 5; i++) {
      int r = INDICE_PROFESOR;
      if (i != posicionProfesor) {
        do {
          r = rand() % TOTAL_CATALOGO;
        } while (yaElegido[r] || CATALOGO_ES_MUJER[r] != posicionMujer[i]);
        yaElegido[r] = true;
      }

      individuos[i] = CatalogoIndividuos[r];
      Coartada c = CoartadasCirculares.desencolarYRotar();
      individuos[i].coartada = c.declaracion;
      individuos[i].lugarCoartada = c.lugar;
      individuos[i].rolNoche = 0;
      individuos[i].esMujer = CATALOGO_ES_MUJER[r];
      if (r == INDICE_PROFESOR)
        individuos[i].spriteId = SPRITE_PROFESOR;
      else
        individuos[i].spriteId = posicionMujer[i] ? spritesMujer[usadosM++]
                                                  : spritesHombre[usadosH++];
      individuos[i].imagen = "";
      fichaRevisada[i] = false;
      verticeIndividuo[i] =
          corcho.agregarVertice(VERTICE_INDIVIDUO, i, individuos[i].nombre);
    }

    indiceCulpable = rand() % 5;
    generarMisterio();
  }

  bool tieneRasgo(const Individuo &ind, const string &rasgo) const {
    for (int j = 0; j < 4; j++)
      if (ind.rasgos[j] == rasgo)
        return true;
    return false;
  }

  bool esRasgoDePista(const string &rasgo) const {
    return rasgo == rasgosPista[0] || rasgo == rasgosPista[1] ||
           rasgo == rasgosPista[2];
  }

  // Rasgo del banco que el individuo no tenga y que no sea de ninguna pista.
  string rasgoAlternativo(const Individuo &ind) const {
    for (int intento = 0; intento < 200; intento++) {
      const string &r = POOL_RASGOS[rand() % TOTAL_RASGOS_POOL];
      if (!tieneRasgo(ind, r) && !esRasgoDePista(r))
        return r;
    }
    return "usa reloj dorado";
  }

  void reemplazarRasgo(Individuo &ind, const string &viejo,
                       const string &nuevo) {
    for (int j = 0; j < 4; j++)
      if (ind.rasgos[j] == viejo)
        ind.rasgos[j] = nuevo;
  }

  /**
   * Ajusta los rasgos para que el caso tenga una sola solucion justa:
   *  - El culpable tiene los 3 rasgos de las pistas.
   *  - El senuelo (inocente) tiene los 2 rasgos nocturnos pero NO el tercero.
   *  - Nadie mas tiene los 2 rasgos nocturnos a la vez ni el tercero.
   */
  void prepararRasgos() {
    Individuo &C = individuos[indiceCulpable];
    int orden[4] = {0, 1, 2, 3};
    for (int i = 3; i > 0; i--) {
      int j = rand() % (i + 1);
      int t = orden[i];
      orden[i] = orden[j];
      orden[j] = t;
    }
    for (int k = 0; k < 3; k++)
      rasgosPista[k] = C.rasgos[orden[k]];

    Individuo &D = individuos[indiceSenuelo];
    if (tieneRasgo(D, rasgosPista[2]))
      reemplazarRasgo(D, rasgosPista[2], rasgoAlternativo(D));
    for (int k = 0; k < 2; k++) {
      if (!tieneRasgo(D, rasgosPista[k])) {
        int candidatos[4];
        int n = 0;
        for (int j = 0; j < 4; j++)
          if (D.rasgos[j] != rasgosPista[0] && D.rasgos[j] != rasgosPista[1])
            candidatos[n++] = j;
        D.rasgos[candidatos[rand() % n]] = rasgosPista[k];
      }
    }

    int conUnaSola = 0;
    for (int i = 0; i < 5; i++) {
      if (i == indiceCulpable || i == indiceSenuelo)
        continue;
      Individuo &O = individuos[i];
      if (tieneRasgo(O, rasgosPista[2]))
        reemplazarRasgo(O, rasgosPista[2], rasgoAlternativo(O));
      bool t0 = tieneRasgo(O, rasgosPista[0]);
      bool t1 = tieneRasgo(O, rasgosPista[1]);
      if (t0 && t1) {
        reemplazarRasgo(O, rasgosPista[1], rasgoAlternativo(O));
        t1 = false;
      }
      if (t0 != t1)
        conUnaSola++;
    }

    // Al menos un inocente mas encaja con UNA pista (para que haya que pensar).
    if (conUnaSola == 0) {
      int otros[3];
      int n = 0;
      for (int i = 0; i < 5; i++)
        if (i != indiceCulpable && i != indiceSenuelo)
          otros[n++] = i;
      Individuo &O = individuos[otros[rand() % n]];
      for (int j = 0; j < 4; j++) {
        if (!esRasgoDePista(O.rasgos[j])) {
          O.rasgos[j] = rasgosPista[rand() % 2];
          break;
        }
      }
    }
  }

  // Relacion con la victima y movil. Culpable y senuelo tienen moviles
  // fuertes (distintos): el movil por si solo no delata al culpable.
  void prepararMoviles() {
    int fuertes[TOTAL_MOVILES_FUERTES];
    for (int i = 0; i < TOTAL_MOVILES_FUERTES; i++)
      fuertes[i] = i;
    for (int i = TOTAL_MOVILES_FUERTES - 1; i > 0; i--) {
      int j = rand() % (i + 1);
      int t = fuertes[i];
      fuertes[i] = fuertes[j];
      fuertes[j] = t;
    }
    bool relacionUsada[TOTAL_RELACIONES] = {false};
    int siguienteFuerte = 0;
    for (int i = 0; i < 5; i++) {
      int r;
      do {
        r = rand() % TOTAL_RELACIONES;
      } while (relacionUsada[r]);
      relacionUsada[r] = true;
      individuos[i].relacion =
          individuos[i].esMujer ? RELACIONES_F[r] : RELACIONES[r];

      // Ademas del culpable y el senuelo, a veces un tercero tiene movil fuerte.
      bool fuerte = (i == indiceCulpable || i == indiceSenuelo ||
                     rand() % 4 == 0);
      individuos[i].movilFuerte = fuerte;
      if (fuerte && siguienteFuerte < TOTAL_MOVILES_FUERTES)
        individuos[i].movil = MOVILES_FUERTES[fuertes[siguienteFuerte++]];
      else
        individuos[i].movil = MOVILES_DEBILES[rand() % TOTAL_MOVILES_DEBILES];
    }
  }

  // Inserta en el diccionario todos los rasgos de los 5 individuos.
  void reconstruirIndice() {
    indiceRasgos.vaciar();
    for (int i = 0; i < 5; i++)
      for (int j = 0; j < 4; j++)
        indiceRasgos.insertar(individuos[i].rasgos[j], i);
  }

  void sincronizarEtiquetas() {
    for (int i = 0; i < 5; i++)
      corcho.cambiarEtiqueta(verticeIndividuo[i], individuos[i].nombre);
  }

  // Genera culpable/senuelo, horarios, moviles, pistas y textos del juicio.
  void generarMisterio() {
    if (indiceCulpable < 0 || indiceCulpable > 4)
      indiceCulpable = 0;
    indiceSenuelo = (indiceCulpable + 1 + rand() % 4) % 5;
    for (int i = 0; i < 5; i++)
      individuos[i].esCulpable = (i == indiceCulpable);

    prepararRasgos();
    prepararMoviles();

    horaCrimen = 22 * 60 + redondear5(rand() % 240); // entre 22:00 y 01:55
    for (int i = 0; i < 5; i++) {
      Individuo &ind = individuos[i];
      ind.coartadaDesde = horaCrimen - redondear5(aleatorioEntre(30, 90));
      ind.coartadaHasta = horaCrimen + redondear5(aleatorioEntre(30, 90));
      if (ind.esCulpable) {
        // El registro real muestra que salio ANTES del crimen.
        ind.registroSalida = horaCrimen - redondear5(aleatorioEntre(20, 50));
        ind.registroEntrada =
            ind.registroSalida - redondear5(aleatorioEntre(40, 90));
      } else {
        ind.registroEntrada = horaCrimen - redondear5(aleatorioEntre(15, 60));
        ind.registroSalida = horaCrimen + redondear5(aleatorioEntre(15, 60));
      }
    }

    // Las pistas nocturnas son OBJETOS (graficos); el jugador deduce el rasgo.
    for (int k = 0; k < 2; k++) {
      formasPistas[k] = iconoDeRasgo(rasgosPista[k]);
      titulosPistas[k] = "Evidencia Nº" + to_string(k + 1);
      pistasPersonalizadas[k] = objetoDeRasgo(rasgosPista[k]) + ". " +
                                notaDeRasgo(rasgosPista[k]);
    }
    formasPistas[2] = "testimonio";
    titulosPistas[2] = "Testimonio Clave";
    pistasPersonalizadas[2] =
        "Los testigos recuerdan que la persona que huyó " + rasgosPista[2] +
        ".";

    reconstruirIndice();
    sincronizarEtiquetas();
    configurarArgumentosJuzgadoPorDefecto();
  }

  string rasgoDeReferencia(const Individuo &ind) const {
    for (int j = 0; j < 4; j++)
      if (!esRasgoDePista(ind.rasgos[j]))
        return ind.rasgos[j];
    return ind.rasgos[3];
  }

  // Textos del juicio. La relevancia NO depende de quien es culpable.
  void configurarArgumentosJuzgadoPorDefecto() {
    for (int i = 0; i < 5; i++) {
      Individuo &ind = individuos[i];

      ind.testimonioTestigos =
          "Los testigos ubican a " + ind.nombre + " en la escena: \"" +
          ind.contextoEscena + "\" Sobre su relación con la víctima: " +
          ind.relacion + ", y " + ind.movil +
          ". Además, uno de ellos recuerda que la persona que huyó " +
          rasgosPista[2] + ".";
      ind.pesoTestigos = aleatorioEntre(55, 85);

      ind.evidenciaAbogado1 = "Registro " + deLugar(ind.lugarCoartada) + ": " +
                              ind.nombre + " entró a las " +
                              formatoHora(ind.registroEntrada) +
                              " y salió a las " +
                              formatoHora(ind.registroSalida) + ".";
      ind.pesoAbogado1 = aleatorioEntre(65, 95);

      ind.evidenciaAbogado2 =
          "Cartas de referencia describen a " + ind.nombre +
          " como alguien que " + rasgoDeReferencia(ind) +
          " y sin antecedentes penales.";
      ind.pesoAbogado2 = aleatorioEntre(15, 45);

      if (ind.esCulpable) {
        ind.acusacionCruzada =
            "Estuve en " + ind.lugarCoartada + " desde las " +
            formatoHora(ind.coartadaDesde) + " hasta las " +
            formatoHora(ind.coartadaHasta) +
            ", lo juro. Quien estaba cerca de la escena era el otro acusado.";
      } else {
        ind.acusacionCruzada =
            "A las " + formatoHora(horaCrimen) + " yo seguía en " +
            ind.lugarCoartada +
            " y el registro lo confirma. El otro acusado es quien debe "
            "explicar dónde estaba.";
      }
      ind.pesoAcusacion = aleatorioEntre(40, 75);
    }
  }

  // ------------------------------------------------------------ dialogos --

  string nombreAbogado(char lado, const Individuo &cliente) const {
    return string(lado == 'A' ? "Abogado de " : "Abogada de ") + cliente.nombre;
  }

  static string primerNombre(const string &nombre) {
    return nombre.substr(0, nombre.find(' '));
  }

  // Reemplaza todas las marcas {X}, {x}, {Y}, {y}, {lugar}, ... de un texto.
  static string rellenar(string texto, const string &marca,
                         const string &valor) {
    size_t p = texto.find(marca);
    while (p != string::npos) {
      texto.replace(p, marca.length(), valor);
      p = texto.find(marca, p + valor.length());
    }
    return texto;
  }

  string plantilla(const string &texto, const Individuo &X,
                   const Individuo &Y) const {
    string t = rellenar(texto, "{X}", X.nombre);
    t = rellenar(t, "{x}", primerNombre(X.nombre));
    t = rellenar(t, "{Y}", Y.nombre);
    t = rellenar(t, "{y}", primerNombre(Y.nombre));
    t = rellenar(t, "{lugar}", X.lugarCoartada);
    t = rellenar(t, "{relX}", X.relacion);
    t = rellenar(t, "{relY}", Y.relacion);
    t = rellenar(t, "{movilX}", X.movil);
    t = rellenar(t, "{movilY}", Y.movil);
    t = rellenar(t, "{afectado}", afectado);
    t = rellenar(t, "{hora}", formatoHora(horaCrimen));
    return t;
  }

  static string elegir(const string opciones[], int n) {
    return opciones[rand() % n];
  }

  // Escribe la escena de cada carta (bloques con emociones y efectos).
  // Cada situacion elige al azar entre varias frases y emociones, para que
  // los acusados no repitan siempre lo mismo. El culpable a veces suena
  // evasivo, pero tambien puede sonar indignado como un inocente.
  void prepararDialogosJuicio() {
    // ---- Bancos de frases ----
    const string juezTestigos[4] = {
        "Que declaren los testigos. ¿Qué vieron de {X}?",
        "El panel de testigos tiene la palabra. Hablen sobre {X}.",
        "Testigos: cuéntenle al tribunal lo que saben de {X}.",
        "Escuchemos a los testigos. ¿Dónde estaba {X} esa noche?"};
    const string testigosRelacion[4] = {
        "Todos saben que es {relX}, y que {movilX}.",
        "Conocemos bien su historia: es {relX}. Y {movilX}.",
        "No es ningún secreto que {movilX}. Al fin y al cabo, es {relX}.",
        "Es {relX}... y se comenta en todo el barrio que {movilX}."};
    const string reaccionTestigos[12] = {
        "¡Eso no prueba nada!",
        "¡Están exagerando todo!",
        "¡Yo no tuve nada que ver!",
        "¿Y eso qué? Medio mundo estaba ahí esa noche.",
        "Sí, estuve allí... pero eso no me convierte en culpable.",
        "¡Esos testigos ni siquiera me conocen!",
        "¿Mi relación con {afectado}? Eso no es asunto de nadie.",
        "Lo admito, teníamos problemas. Pero yo jamás haría algo así.",
        "¿Ahora resulta que todos me vieron? Qué conveniente.",
        "Su señoría, esto es una cacería de brujas.",
        "¡Están confundiendo a la persona! ¡Yo no huí de ningún lado!",
        "Que hablen lo que quieran. La verdad va a salir."};
    const string emocionTestigos[4] = {"nervioso", "enojado", "triste",
                                       "sorprendido"};

    const string abogadoAbreRegistro[4] = {
        "¡Objeción! La defensa tiene una prueba decisiva.",
        "¡Objeción! Su señoría, mire este documento.",
        "¡Objeción! Mi cliente puede demostrar dónde estaba.",
        "¡Objeción! Exijo que el tribunal revise esta evidencia."};
    const string abogadoCierraRegistro[4] = {
        "Mi cliente declaró estar en {lugar}. ¡Este registro lo respalda!",
        "El registro de {lugar} no miente, su señoría.",
        "Con esto, la coartada de mi cliente queda en pie.",
        "Le pido al tribunal que compare estas horas con la hora del crimen."};
    const string clienteTrasRegistroSeguro[4] = {
        "¿Lo ven? Yo les dije la verdad.",
        "Ahí está. Ya pueden dejar de mirarme así.",
        "Estaba donde dije que estaba. Fin de la discusión.",
        "Ese papel habla por mí."};
    const string clienteTrasRegistroEvasivo[3] = {
        "Eh... sí, exacto. Justo como dije.",
        "Las horas... bueno, más o menos. Pero sí, estaba allí.",
        "¿Para qué revisar tanto un papel? Ya dije dónde estaba."};

    const string abogadoAbreReferencias[4] = {
        "¡Objeción! Pido que se tenga en cuenta quién es mi cliente.",
        "¡Objeción! Este tribunal debe conocer el carácter de mi cliente.",
        "¡Objeción! Tenemos testimonios de quienes conocen a mi cliente.",
        "¡Objeción! Antes de juzgar, escuchen esto."};
    const string abogadoCierraReferencias[4] = {
        "Ser {relX} no convierte a nadie en criminal.",
        "Una persona así no comete un delito de la noche a la mañana.",
        "Que {movilX} no basta para acusar a nadie, su señoría.",
        "La fiscalía tiene sospechas. Nosotros tenemos hechos."};
    const string clienteTrasReferencias[6] = {
        "Solo quiero que esta pesadilla termine...",
        "Mi familia está en la sala... por favor.",
        "Llevo años construyendo mi reputación.",
        "No sé por qué me están haciendo esto.",
        "Gracias... de verdad lo necesitaba.",
        "Que conste: nunca le he hecho daño a nadie."};
    const string emocionReferencias[3] = {"triste", "seguro", "nervioso"};

    // Corte dramatico: texto del corte | primera frase
    const string corteTexto[6] = {"¡TE EQUIVOCAS!", "¡MENTIRA!",
                                  "¡ESO NO ES CIERTO!", "¡BASTA!",
                                  "¡NO FUI YO!", "¡MÍRAME A LOS OJOS!"};
    const string corteFrase[6] = {
        "¡{y}, deja de mentir!",
        "¡{y}, todo lo que dices es mentira!",
        "¡No voy a cargar con la culpa de {y}!",
        "¡Ya basta, {y}! ¡Di la verdad de una vez!",
        "¡Su señoría, yo no fui! ¡Miren a {y}!",
        "¡{y}, mírame a los ojos y dime que no fuiste tú!"};
    const string acusaMovil[5] = {
        "¡Todos saben que {Y} {movilY}! ¡Tenía motivos de sobra!",
        "¿Quieren un móvil? Ahí lo tienen: {Y} {movilY}.",
        "Pregúntenle a {y} por qué {movilY}. ¡Vamos, pregúntenle!",
        "{Y} es {relY}. ¿De verdad creen que no tenía razones?",
        "Yo no tenía nada que ganar. En cambio {y}... {movilY}."};
    const string reaccionAcusado[7] = {
        "¡¿Qué?! ¡Eso no tiene nada que ver con el crimen!",
        "¡Cómo te atreves!",
        "Eso fue hace mucho... ¡y no prueba nada!",
        "¡Me acusas para salvarte, eso es todo!",
        "Su señoría, no voy a responder a semejante calumnia.",
        "Qué bajo has caído, {y}.",
        "¡Mentiroso! ¡Todo el mundo sabe lo que hiciste tú!"};
    const string emocionReaccion[3] = {"sorprendido", "enojado", "nervioso"};

    for (int lado = 0; lado < 2; lado++) {
      char L = (lado == 0) ? 'A' : 'B';
      int idxX = (lado == 0) ? idxSospechosoA : idxSospechosoB;
      int idxY = (lado == 0) ? idxSospechosoB : idxSospechosoA;
      const Individuo &X = individuos[idxX];
      const Individuo &Y = individuos[idxY];
      string actorX = (lado == 0) ? "SOSPECHOSO_A" : "SOSPECHOSO_B";
      string actorY = (lado == 0) ? "SOSPECHOSO_B" : "SOSPECHOSO_A";
      string actorAbogado = (lado == 0) ? "ABOGADO_A" : "ABOGADO_B";
      string abogado = nombreAbogado(L, X);
      bool evasivo = X.esCulpable && rand() % 2 == 0;

      // Fase 1: testigos sobre X
      NodoArbolJuicio *t = arbolJuzgado.buscarCarta(lado == 0 ? 3 : 4);
      if (t != NULL) {
        t->agregarBloque("JUEZ", "Juez", "neutral", "",
                         plantilla(elegir(juezTestigos, 4), X, Y));
        t->agregarBloque("TESTIGOS", "Testigos", "neutral", "",
                         "Vimos a " + X.nombre + " en la escena: \"" +
                             X.contextoEscena + "\"");
        t->agregarBloque("TESTIGOS", "Testigos", "seguro", "",
                         plantilla(elegir(testigosRelacion, 4), X, Y));
        t->agregarBloque("TESTIGOS", "Testigos", "sorprendido", "",
                         "Y algo más: uno de nosotros vio que la persona que "
                         "huyó " +
                             rasgosPista[2] + ".");
        t->agregarBloque(actorX, X.nombre, elegir(emocionTestigos, 4), "",
                         plantilla(elegir(reaccionTestigos, 12), X, Y));
      }

      // Fase 2: registro horario (el abogado presenta con "¡Objeción!")
      NodoArbolJuicio *r = arbolJuzgado.buscarCarta(lado == 0 ? 1 : 5);
      if (r != NULL) {
        r->agregarBloque(actorAbogado, abogado, "seguro", "OBJECION",
                         elegir(abogadoAbreRegistro, 4));
        r->agregarBloque(actorAbogado, abogado, "seguro", "",
                         X.evidenciaAbogado1);
        r->agregarBloque(actorAbogado, abogado, "seguro", "",
                         plantilla(elegir(abogadoCierraRegistro, 4), X, Y));
        if (evasivo)
          r->agregarBloque(actorX, X.nombre, "nervioso", "",
                           elegir(clienteTrasRegistroEvasivo, 3));
        else
          r->agregarBloque(actorX, X.nombre, "seguro", "",
                           elegir(clienteTrasRegistroSeguro, 4));
      }

      // Fase 2: referencias
      NodoArbolJuicio *c = arbolJuzgado.buscarCarta(lado == 0 ? 2 : 6);
      if (c != NULL) {
        c->agregarBloque(actorAbogado, abogado, "seguro", "OBJECION",
                         elegir(abogadoAbreReferencias, 4));
        c->agregarBloque(actorAbogado, abogado, "neutral", "",
                         X.evidenciaAbogado2);
        c->agregarBloque(actorAbogado, abogado, "seguro", "",
                         plantilla(elegir(abogadoCierraReferencias, 4), X, Y));
        c->agregarBloque(actorX, X.nombre, elegir(emocionReferencias, 3), "",
                         elegir(clienteTrasReferencias, 6));
      }

      // Fase 3: declaracion de X y acusacion contra Y (corte dramatico)
      NodoArbolJuicio *d = arbolJuzgado.buscarCarta(lado == 0 ? 0 : 7);
      if (d != NULL) {
        int k = rand() % 6;
        d->agregarBloque(actorX, X.nombre, "enojado", "CORTE:" + corteTexto[k],
                         plantilla(corteFrase[k], X, Y));
        d->agregarBloque(actorX, X.nombre, evasivo ? "nervioso" : "seguro", "",
                         X.acusacionCruzada);
        d->agregarBloque(actorX, X.nombre, "enojado", "",
                         plantilla(elegir(acusaMovil, 5), X, Y));
        d->agregarBloque(actorY, Y.nombre, elegir(emocionReaccion, 3), "",
                         plantilla(elegir(reaccionAcusado, 7), Y, X));
      }
    }
  }

  void fijarDialogo(const BloqueDialogo bloques[], int n) {
    numBloquesDialogo = (n > MAX_BLOQUES) ? MAX_BLOQUES : n;
    for (int i = 0; i < numBloquesDialogo; i++)
      dialogoActual[i] = bloques[i];
    idDialogo++;
  }

  void dialogoDeCarta(NodoArbolJuicio *carta) {
    if (carta != NULL)
      fijarDialogo(carta->bloques, carta->numBloques);
  }

  void dialogoApertura() {
    const string cierre[3] = {
        "Escucharemos primero a los testigos (cartas amarillas).",
        "Orden en la sala. Empezamos con los testigos.",
        "Que pase el panel de testigos. Silencio, por favor."};
    BloqueDialogo b[3];
    b[0] = {"JUEZ", "Juez", "neutral", "",
            "Se abre la audiencia del caso #" + to_string(idCaso) + ": " +
                descripcion + "."};
    b[1] = {"JUEZ", "Juez", "seguro", "",
            "Los hechos: " + metodoCrimen + " en " + lugarCrimen +
                ". Afectado: " + afectado + ", " + rolAfectado +
                ". Hora del crimen: " + formatoHora(horaCrimen) + "."};
    b[2] = {"JUEZ", "Juez", "neutral", "",
            "Los acusados son " + individuos[idxSospechosoA].nombre + " y " +
                individuos[idxSospechosoB].nombre + ". " + elegir(cierre, 3)};
    fijarDialogo(b, 3);
  }

  void dialogoContradiccion(int idxMentiroso) {
    const string excusas[5] = {
        "Yo... yo solo salí un momento... ¡No es lo que parece!",
        "¡Ese registro está mal! ¡Las máquinas fallan!",
        "Yo... necesito hablar con mi abogado.",
        "¡No! ¡Esto es una trampa!",
        "Está bien... salí antes. Pero no fui a la escena, ¡lo juro!"};
    const string abogadoCae[3] = {
        "Su señoría... la defensa solicita un receso.",
        "Yo... no tenía conocimiento de esta inconsistencia.",
        "¡Mi cliente no me dijo nada de esto!"};
    const Individuo &ind = individuos[idxMentiroso];
    bool esA = (idxMentiroso == idxSospechosoA);
    string actor = esA ? "SOSPECHOSO_A" : "SOSPECHOSO_B";
    string actorAbogado = esA ? "ABOGADO_A" : "ABOGADO_B";
    BloqueDialogo b[4];
    b[0] = {"JUEZ", "Juez", "sorprendido", "CONTRADICCION", "¡Un momento!"};
    b[1] = {"JUEZ", "Juez", "enojado", "",
            ind.nombre + " juró estar en " + ind.lugarCoartada +
                " hasta las " + formatoHora(ind.coartadaHasta) +
                ", pero el registro muestra que salió a las " +
                formatoHora(ind.registroSalida) + ", antes del crimen (" +
                formatoHora(horaCrimen) + ")."};
    b[2] = {actor, ind.nombre, "nervioso", "", elegir(excusas, 5)};
    b[3] = {actorAbogado, nombreAbogado(esA ? 'A' : 'B', ind), "sorprendido",
            "", elegir(abogadoCae, 3)};
    fijarDialogo(b, 4);
  }

  void dialogoObjecionDenegada() {
    const string denegada[4] = {
        "Objeción denegada. Esa prueba no contradice la declaración.",
        "No ha lugar. Esa prueba no demuestra ninguna mentira.",
        "Denegada. Revise mejor el expediente antes de interrumpir.",
        "Esa prueba no tiene relación con lo declarado. Continuemos."};
    BloqueDialogo b[1];
    b[0] = {"JUEZ", "Juez", "enojado", "", elegir(denegada, 4)};
    fijarDialogo(b, 1);
  }

  // ----------------------------------------------------------- acciones --

  // Recolecta la siguiente pista nocturna (maximo 2) y la clava en el corcho.
  bool solicitarNuevaEvidencia() {
    if (evidenciasMostradas >= 2)
      return false;
    int k = evidenciasMostradas;
    historialEvidencias.apilar(formasPistas[k], titulosPistas[k],
                               pistasPersonalizadas[k], rasgosPista[k], k);
    verticePista[k] = corcho.agregarVertice(VERTICE_PISTA, k, titulosPistas[k]);
    evidenciasMostradas++;
    return true;
  }

  // Durante el juicio aparece la tercera pista (testimonio clave).
  bool revelarTestimonioClave() {
    if (testimonioClaveRevelado)
      return false;
    historialEvidencias.apilar(formasPistas[2], titulosPistas[2],
                               pistasPersonalizadas[2], rasgosPista[2], 2);
    verticePista[2] = corcho.agregarVertice(VERTICE_PISTA, 2, titulosPistas[2]);
    testimonioClaveRevelado = true;
    return true;
  }

  bool pistaDisponible(int k) const {
    return k >= 0 && k < 3 && verticePista[k] != -1;
  }

  // Consulta O(1) promedio al diccionario: el individuo tiene el rasgo?
  bool verificarHilo(int k, int idxInd) const {
    if (!pistaDisponible(k) || idxInd < 0 || idxInd > 4)
      return false;
    return indiceRasgos.contiene(rasgosPista[k], idxInd);
  }

  // Al revisar una ficha, el detective anota sus rasgos en la libreta.
  bool anotarEnLibreta(int idxInd) {
    if (idxInd < 0 || idxInd > 4 || fichaRevisada[idxInd])
      return false;
    for (int j = 0; j < 4; j++)
      libretaDetective.insertar(individuos[idxInd].rasgos[j], idxInd);
    fichaRevisada[idxInd] = true;
    return true;
  }

  void reiniciarInvestigacionNocturna() {
    faseActual = "NOCHE";
    idxSospechosoA = -1;
    idxSospechosoB = -1;
    for (int i = 0; i < 5; i++) {
      individuos[i].rolNoche = 0;
    }
  }
};

class ColaPrioridadCasos {
private:
  NodoCaso **heap;
  int tamano;
  int capacidad;

  bool esMasUrgente(NodoCaso *a, NodoCaso *b) {
    if (a->prioridad != b->prioridad)
      return a->prioridad < b->prioridad;
    return a->idCaso < b->idCaso; // Desempate FIFO por orden de llegada
  }

  void intercambiar(int i, int j) {
    NodoCaso *temp = heap[i];
    heap[i] = heap[j];
    heap[j] = temp;
  }

  void redimensionar() {
    int nuevaCap = capacidad * 2;
    NodoCaso **nuevoHeap = new NodoCaso *[nuevaCap];
    for (int i = 0; i < tamano; i++) {
      nuevoHeap[i] = heap[i];
    }
    delete[] heap;
    heap = nuevoHeap;
    capacidad = nuevaCap;
  }

  // Reajuste ascendente: O(log n)
  void subir(int idx) {
    while (idx > 0) {
      int padre = (idx - 1) / 2;
      if (esMasUrgente(heap[idx], heap[padre])) {
        intercambiar(idx, padre);
        idx = padre;
      } else {
        break;
      }
    }
  }

  // Reajuste descendente: O(log n)
  void bajar(int idx) {
    while (true) {
      int menor = idx;
      int izq = 2 * idx + 1;
      int der = 2 * idx + 2;

      if (izq < tamano && esMasUrgente(heap[izq], heap[menor]))
        menor = izq;
      if (der < tamano && esMasUrgente(heap[der], heap[menor]))
        menor = der;

      if (menor != idx) {
        intercambiar(idx, menor);
        idx = menor;
      } else {
        break;
      }
    }
  }

  void actualizarCabeza() { cabeza = (tamano > 0) ? heap[0] : NULL; }

public:
  NodoCaso *cabeza; // Caso de mayor urgencia (heap[0]) en O(1)

  ColaPrioridadCasos() {
    capacidad = 8;
    tamano = 0;
    heap = new NodoCaso *[capacidad];
    cabeza = NULL;
  }

  ~ColaPrioridadCasos() {
    for (int i = 0; i < tamano; i++) {
      delete heap[i];
    }
    delete[] heap;
    cabeza = NULL;
  }

  // Insercion en O(log n) amortizado
  void insertarNodoConPrioridad(NodoCaso *nuevo) {
    if (nuevo == NULL)
      return;
    if (tamano >= capacidad)
      redimensionar();
    heap[tamano] = nuevo;
    subir(tamano);
    tamano++;
    actualizarCabeza();
  }

  void insertarConPrioridad(int id, const string &desc, int prio) {
    NodoCaso *nuevo = new NodoCaso(id, desc, prio);
    insertarNodoConPrioridad(nuevo);
  }

  // Extraccion del caso mas urgente en O(log n) con liberacion en cascada
  void eliminarPrimero() {
    if (tamano == 0)
      return;
    delete heap[0];
    tamano--;
    if (tamano > 0) {
      heap[0] = heap[tamano];
      bajar(0);
    }
    actualizarCabeza();
  }

  NodoCaso *obtenerFrente() { return cabeza; }
  int obtenerTamano() { return tamano; }
  bool estaVacia() { return tamano == 0; }

  // Acceso de solo lectura al arreglo del monticulo (para mostrar la cola).
  NodoCaso *obtenerEnPosicion(int i) {
    return (i >= 0 && i < tamano) ? heap[i] : NULL;
  }
};

#endif
