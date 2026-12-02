/**
 * @file servidor.cpp
 * @authors Sebastian Chisaba Cruz
 *          Ariadna Valentina Ramirez Santeliz
 *          Jeronimo Pascuas Barroso
 * @brief Servidor HTTP local (Windows y Linux) con toda la logica del juego.
 *
 * El cliente visual (Godot 4) solo envia peticiones GET y dibuja el JSON que
 * devuelve el servidor. Escucha unicamente en 127.0.0.1:8081.
 */

// 1. Sockets del sistema operativo (antes de la STL para evitar conflictos)
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
typedef SOCKET SocketType;
#define CLOSESOCKET closesocket
#else
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>
typedef int SocketType;
#define CLOSESOCKET close
#define INVALID_SOCKET -1
#endif

// 2. Estructuras de datos y librerias estandar
#include "Estructuras.h"
#include <cctype>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <fstream>

const int PUERTO = 8081;

// Puntaje (estilo "credito" del jugador)
const int PUNTOS_VEREDICTO_OK = 100;
const int PUNTOS_VEREDICTO_FALLO = -50;
const int PUNTOS_AMONESTACION = -10;
const int PUNTOS_HILO_CORRECTO = 5;
const int PUNTOS_CONTRADICCION = 50;

Detective detectives[4] = {{"Sebastian", true, 3},
                           {"Jeronimo", true, 5},
                           {"Valentina", true, 4},
                           {"Daniel", true, 2}};

ColaPrioridadCasos colaCasos;
int contadorCasos = 101;
int puntajeTotal = 0;
int casosCerrados = 0;
string ultimoMensaje =
    "Selecciona un detective para iniciar la investigación nocturna.";
string estadoAlerta = "NORMAL";
string archivoCasos = "casos_guardados.txt";

struct ResultadoCaso {
  bool hay;
  bool correcto;
  int idCaso;
  string descripcion;
  string elegido;
  string culpable;
  string calificacion;
  int puntos;
  int amonestaciones;
  bool contradiccion;
  bool perdidoEnNoche;
};
ResultadoCaso ultimoResultado = {false, false, 0,  "", "", "",
                                 "",    0,     0, false, false};

const int INTENTOS_NOCHE = 2; // Intentos para llevar al culpable a juicio

// ============================================================================
// UTILIDADES DE TEXTO, URL, JSON Y ARCHIVOS
// ============================================================================

string escaparJSON(const string &texto) {
  string limpio = "";
  for (size_t i = 0; i < texto.length(); i++) {
    char c = texto[i];
    if (c == '\"')
      limpio += "\\\"";
    else if (c == '\\')
      limpio += "\\\\";
    else if (c == '\n' || c == '\r' || c == '\t')
      limpio += " ";
    else if (static_cast<unsigned char>(c) < 0x20)
      continue;
    else
      limpio += c;
  }
  return limpio;
}

string limpiarLineaArchivo(const string &texto) {
  string limpio = "";
  for (size_t i = 0; i < texto.length(); i++) {
    char c = texto[i];
    limpio += (c == '\n' || c == '\r') ? ' ' : c;
  }
  return limpio;
}

string decodificarURL(const string &str) {
  string ret;
  for (size_t i = 0; i < str.length(); i++) {
    if (str[i] == '+') {
      ret += ' ';
    } else if (str[i] == '%' && i + 2 < str.length()) {
      int valor = 0;
      istringstream is(str.substr(i + 1, 2));
      if (is >> hex >> valor) {
        ret += static_cast<char>(valor);
        i += 2;
      } else {
        ret += str[i];
      }
    } else {
      ret += str[i];
    }
  }
  return ret;
}

// Extrae un parametro de una cadena URL-encoded (query GET o cuerpo POST).
string obtenerParametro(const string &datos, const string &clave) {
  string patron = clave + "=";
  size_t pos = 0;
  while (pos < datos.length()) {
    size_t encontrado = datos.find(patron, pos);
    if (encontrado == string::npos)
      return "";
    if (encontrado == 0 || datos[encontrado - 1] == '&' ||
        datos[encontrado - 1] == '?') {
      size_t inicio = encontrado + patron.length();
      size_t fin = datos.find('&', inicio);
      string crudo = (fin == string::npos) ? datos.substr(inicio)
                                           : datos.substr(inicio, fin - inicio);
      return decodificarURL(crudo);
    }
    pos = encontrado + 1;
  }
  return "";
}

int parametroEntero(const string &datos, const string &clave, int defecto) {
  string v = obtenerParametro(datos, clave);
  if (v.empty())
    return defecto;
  return atoi(v.c_str());
}

// Carpeta donde esta el ejecutable (para guardar casos junto a el).
string directorioEjecutable() {
  string ruta;
#ifdef _WIN32
  char buffer[MAX_PATH];
  DWORD n = GetModuleFileNameA(NULL, buffer, MAX_PATH);
  if (n > 0)
    ruta = string(buffer, n);
#else
  char buffer[4096];
  ssize_t n = readlink("/proc/self/exe", buffer, sizeof(buffer) - 1);
  if (n > 0)
    ruta = string(buffer, static_cast<size_t>(n));
#endif
  size_t pos = ruta.find_last_of("\\/");
  return (pos == string::npos) ? "" : ruta.substr(0, pos + 1);
}

// Lee la peticion HTTP completa (incluido el cuerpo POST).
string leerPeticionHTTP(SocketType client) {
  string req = "";
  char chunk[4096];
  size_t headerEnd = string::npos;
  size_t contentLength = 0;

  while (true) {
#ifdef _WIN32
    int bytes = recv(client, chunk, sizeof(chunk), 0);
#else
    int bytes = static_cast<int>(read(client, chunk, sizeof(chunk)));
#endif
    if (bytes <= 0)
      break;
    req.append(chunk, bytes);

    if (headerEnd == string::npos) {
      headerEnd = req.find("\r\n\r\n");
      if (headerEnd != string::npos) {
        string headersLower = req.substr(0, headerEnd);
        for (size_t i = 0; i < headersLower.length(); i++) {
          headersLower[i] = static_cast<char>(
              tolower(static_cast<unsigned char>(headersLower[i])));
        }
        size_t clPos = headersLower.find("content-length:");
        if (clPos != string::npos) {
          size_t valStart = clPos + 15;
          size_t valEnd = headersLower.find("\r\n", valStart);
          string valStr =
              (valEnd == string::npos)
                  ? headersLower.substr(valStart)
                  : headersLower.substr(valStart, valEnd - valStart);
          contentLength = static_cast<size_t>(atoi(valStr.c_str()));
        }
      }
    }

    if (headerEnd != string::npos &&
        req.length() >= headerEnd + 4 + contentLength)
      break;
    if (req.length() > 2 * 1024 * 1024) // Limite de seguridad (2 MB)
      break;
  }
  return req;
}

// ============================================================================
// CASOS PERSONALIZADOS (GUARDADO PERMANENTE EN ARCHIVO)
// ============================================================================

// Une el texto escrito por el usuario con el rasgo que valida el corcho.
void aplicarPistaPersonalizada(NodoCaso *c, int k, const string &cruda) {
  if (cruda.empty())
    return;
  c->pistasPersonalizadas[k] =
      cruda + " (El análisis confirma que el culpable " + c->rasgosPista[k] +
      ".)";
}

void guardarCasoEnArchivo(NodoCaso *c, const string pistasCrudas[2]) {
  if (c == NULL)
    return;
  ofstream out(archivoCasos.c_str(), ios::app);
  if (!out.is_open())
    return;

  out << "===CASO===" << "\n";
  out << limpiarLineaArchivo(c->descripcion) << "\n";
  out << c->prioridad << "\n";
  out << c->indiceCulpable << "\n";
  for (int k = 0; k < 2; k++) {
    out << limpiarLineaArchivo(pistasCrudas[k]) << "\n";
  }
  for (int i = 0; i < 5; i++) {
    out << limpiarLineaArchivo(c->individuos[i].nombre) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].contextoEscena) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].coartada) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].testimonioTestigos) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].evidenciaAbogado1) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].evidenciaAbogado2) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].acusacionCruzada) << "\n";
    out << limpiarLineaArchivo(c->individuos[i].imagen) << "\n";
  }
  out << "===FIN===" << "\n";
  out.close();
}

int cargarCasosGuardados() {
  ifstream in(archivoCasos.c_str());
  if (!in.is_open())
    return 0;

  int cargados = 0;
  string linea;
  while (getline(in, linea)) {
    if (!linea.empty() && linea[linea.length() - 1] == '\r')
      linea.erase(linea.length() - 1);
    if (linea != "===CASO===")
      continue;

    string titulo, prioStr, culpStr;
    if (!getline(in, titulo) || !getline(in, prioStr) || !getline(in, culpStr))
      break;

    int prio = atoi(prioStr.c_str());
    if (prio < 1 || prio > 3)
      prio = 1;
    int idxCulp = atoi(culpStr.c_str());
    if (idxCulp < 0 || idxCulp > 4)
      idxCulp = 0;

    NodoCaso *nuevo = new NodoCaso(contadorCasos++, titulo, prio);
    nuevo->indiceCulpable = idxCulp;
    nuevo->generarMisterio();

    string pistas[2];
    for (int k = 0; k < 2; k++)
      getline(in, pistas[k]);

    string tTest[5], eAb1[5], eAb2[5], acus[5];
    for (int i = 0; i < 5; i++) {
      string nom, ctx, coa, img;
      getline(in, nom);
      getline(in, ctx);
      getline(in, coa);
      getline(in, tTest[i]);
      getline(in, eAb1[i]);
      getline(in, eAb2[i]);
      getline(in, acus[i]);
      getline(in, img);

      if (!nom.empty())
        nuevo->individuos[i].nombre = nom;
      if (!ctx.empty())
        nuevo->individuos[i].contextoEscena = ctx;
      if (!coa.empty())
        nuevo->individuos[i].coartada = coa;
      nuevo->individuos[i].imagen = img;
    }

    for (int k = 0; k < 2; k++)
      aplicarPistaPersonalizada(nuevo, k, pistas[k]);
    nuevo->sincronizarEtiquetas();
    nuevo->configurarArgumentosJuzgadoPorDefecto();
    for (int i = 0; i < 5; i++) {
      if (!tTest[i].empty())
        nuevo->individuos[i].testimonioTestigos = tTest[i];
      if (!eAb1[i].empty())
        nuevo->individuos[i].evidenciaAbogado1 = eAb1[i];
      if (!eAb2[i].empty())
        nuevo->individuos[i].evidenciaAbogado2 = eAb2[i];
      if (!acus[i].empty())
        nuevo->individuos[i].acusacionCruzada = acus[i];
    }

    getline(in, linea); // ===FIN===
    colaCasos.insertarNodoConPrioridad(nuevo);
    cargados++;
  }

  in.close();
  return cargados;
}

void procesarCreacionCasoPersonalizado(const string &payload) {
  string titulo = obtenerParametro(payload, "titulo");
  if (titulo.empty())
    titulo = "Expediente Personalizado #" + to_string(contadorCasos);

  string prioStr = obtenerParametro(payload, "prioridad");
  int prio = 1;
  if (prioStr == "2")
    prio = 2;
  else if (prioStr == "3")
    prio = 3;

  int idxCulp = parametroEntero(payload, "culpable", 0);
  if (idxCulp < 0 || idxCulp > 4)
    idxCulp = 0;

  NodoCaso *nuevo = new NodoCaso(contadorCasos++, titulo, prio);
  nuevo->indiceCulpable = idxCulp;
  nuevo->generarMisterio();

  for (int i = 0; i < 5; i++) {
    string idxS = to_string(i);
    string nom = obtenerParametro(payload, "nom" + idxS);
    string ctx = obtenerParametro(payload, "ctx" + idxS);
    string coa = obtenerParametro(payload, "coa" + idxS);
    string img = obtenerParametro(payload, "img" + idxS);
    if (!nom.empty())
      nuevo->individuos[i].nombre = nom;
    if (!ctx.empty())
      nuevo->individuos[i].contextoEscena = ctx;
    if (!coa.empty())
      nuevo->individuos[i].coartada = coa;
    if (!img.empty())
      nuevo->individuos[i].imagen = img;
  }

  string pistasCrudas[2];
  for (int k = 0; k < 2; k++) {
    pistasCrudas[k] = obtenerParametro(payload, "pista" + to_string(k));
    aplicarPistaPersonalizada(nuevo, k, pistasCrudas[k]);
  }

  nuevo->sincronizarEtiquetas();
  nuevo->configurarArgumentosJuzgadoPorDefecto();
  for (int i = 0; i < 5; i++) {
    string idxS = to_string(i);
    string tTest = obtenerParametro(payload, "test" + idxS);
    string eAb1 = obtenerParametro(payload, "ab1_" + idxS);
    string eAb2 = obtenerParametro(payload, "ab2_" + idxS);
    string acus = obtenerParametro(payload, "acu" + idxS);
    if (!tTest.empty())
      nuevo->individuos[i].testimonioTestigos = tTest;
    if (!eAb1.empty())
      nuevo->individuos[i].evidenciaAbogado1 = eAb1;
    if (!eAb2.empty())
      nuevo->individuos[i].evidenciaAbogado2 = eAb2;
    if (!acus.empty())
      nuevo->individuos[i].acusacionCruzada = acus;
  }

  colaCasos.insertarNodoConPrioridad(nuevo);
  guardarCasoEnArchivo(nuevo, pistasCrudas);
  estadoAlerta = "NORMAL";
  ultimoMensaje = "Caso '" + titulo +
                  "' guardado permanentemente y agregado al juego (urgencia " +
                  to_string(prio) + ").";
}

// ============================================================================
// SERIALIZACION DEL ESTADO A JSON
// ============================================================================

string jsonListaValores(NodoValorHash *n) {
  stringstream ss;
  ss << "[";
  bool primero = true;
  while (n != NULL) {
    if (!primero)
      ss << ",";
    ss << n->valor;
    primero = false;
    n = n->sig;
  }
  ss << "]";
  return ss.str();
}

string calificar(int puntos) {
  if (puntos >= 150)
    return "S";
  if (puntos >= 110)
    return "A";
  if (puntos >= 70)
    return "B";
  if (puntos >= 0)
    return "C";
  return "F";
}

void serializarCorcho(stringstream &ss, NodoCaso *c) {
  GrafoCorcho &g = c->corcho;
  int comp[MAX_VERTICES_CORCHO];
  int numComp = g.componentesConexas(comp);

  ss << "\"corcho\":{";
  ss << "\"vertices\":[";
  for (int v = 0; v < g.obtenerNumVertices(); v++) {
    ss << "{\"id\":" << v << ",\"tipo\":\""
       << (g.tipo(v) == VERTICE_PISTA ? "PISTA" : "INDIVIDUO") << "\""
       << ",\"ref\":" << g.referencia(v) << ",\"etiqueta\":\""
       << escaparJSON(g.etiqueta(v)) << "\",\"grado\":" << g.grado(v)
       << ",\"componente\":" << comp[v] << "}"
       << (v < g.obtenerNumVertices() - 1 ? "," : "");
  }
  ss << "],";

  // Cada arista se lista una sola vez (u < v)
  ss << "\"aristas\":[";
  bool primera = true;
  for (int u = 0; u < g.obtenerNumVertices(); u++) {
    for (NodoAdyacencia *a = g.adyacentes(u); a != NULL; a = a->sig) {
      if (u < a->destino) {
        if (!primera)
          ss << ",";
        ss << "{\"a\":" << u << ",\"b\":" << a->destino << "}";
        primera = false;
      }
    }
  }
  ss << "],";
  ss << "\"numComponentes\":" << numComp << ",";
  ss << "\"totalPistas\":" << g.contarVerticesTipo(VERTICE_PISTA) << ",";

  // Cadenas (BFS) entre pares de pistas disponibles
  ss << "\"cadenas\":[";
  bool primeraCadena = true;
  for (int p = 0; p < 3; p++) {
    for (int q = p + 1; q < 3; q++) {
      if (!c->pistaDisponible(p) || !c->pistaDisponible(q))
        continue;
      int camino[MAX_VERTICES_CORCHO];
      int n = g.caminoMasCorto(c->verticePista[p], c->verticePista[q], camino);
      if (!primeraCadena)
        ss << ",";
      ss << "{\"desde\":" << p << ",\"hasta\":" << q << ",\"camino\":[";
      for (int i = 0; i < n; i++)
        ss << camino[i] << (i < n - 1 ? "," : "");
      ss << "]}";
      primeraCadena = false;
    }
  }
  ss << "]},";
}

string obtenerEstadoJSON() {
  stringstream ss;
  ss << "{";
  ss << "\"mensaje\":\"" << escaparJSON(ultimoMensaje) << "\",";
  ss << "\"estadoAlerta\":\"" << escaparJSON(estadoAlerta) << "\",";
  ss << "\"puntaje\":" << puntajeTotal << ",";
  ss << "\"casosCerrados\":" << casosCerrados << ",";

  ss << "\"detectives\":[";
  for (int i = 0; i < 4; i++) {
    ss << "{\"id\":" << i << ",\"nombre\":\""
       << escaparJSON(detectives[i].nombre) << "\","
       << "\"disponible\":" << (detectives[i].disponible ? "true" : "false")
       << ",\"resueltos\":" << detectives[i].casosResueltos << "}"
       << (i < 3 ? "," : "");
  }
  ss << "],";

  // Expedientes en espera (orden del arreglo del min-heap)
  ss << "\"colaCasos\":[";
  for (int i = 0; i < colaCasos.obtenerTamano(); i++) {
    NodoCaso *n = colaCasos.obtenerEnPosicion(i);
    ss << "{\"id\":" << n->idCaso << ",\"descripcion\":\""
       << escaparJSON(n->descripcion) << "\",\"prioridad\":" << n->prioridad
       << "}" << (i < colaCasos.obtenerTamano() - 1 ? "," : "");
  }
  ss << "],";

  if (ultimoResultado.hay) {
    ss << "\"ultimoResultado\":{"
       << "\"correcto\":" << (ultimoResultado.correcto ? "true" : "false")
       << ",\"idCaso\":" << ultimoResultado.idCaso << ",\"descripcion\":\""
       << escaparJSON(ultimoResultado.descripcion) << "\",\"elegido\":\""
       << escaparJSON(ultimoResultado.elegido) << "\",\"culpable\":\""
       << escaparJSON(ultimoResultado.culpable) << "\",\"calificacion\":\""
       << ultimoResultado.calificacion << "\",\"puntos\":"
       << ultimoResultado.puntos
       << ",\"amonestaciones\":" << ultimoResultado.amonestaciones
       << ",\"contradiccion\":"
       << (ultimoResultado.contradiccion ? "true" : "false")
       << ",\"perdidoEnNoche\":"
       << (ultimoResultado.perdidoEnNoche ? "true" : "false") << "},";
  } else {
    ss << "\"ultimoResultado\":null,";
  }

  if (colaCasos.cabeza == NULL) {
    ss << "\"casoActivo\":null}";
    return ss.str();
  }

  NodoCaso *c = colaCasos.cabeza;
  ss << "\"casoActivo\":{";
  ss << "\"id\":" << c->idCaso << ",";
  ss << "\"descripcion\":\"" << escaparJSON(c->descripcion) << "\",";
  ss << "\"prioridad\":" << c->prioridad << ",";
  ss << "\"idDetective\":" << c->idDetectiveAsignado << ",";
  ss << "\"evidenciasMostradas\":" << c->evidenciasMostradas << ",";
  ss << "\"individuoInspeccionado\":" << c->individuoInspeccionado << ",";
  ss << "\"faseActual\":\"" << c->faseActual << "\",";
  ss << "\"idxSospechosoA\":" << c->idxSospechosoA << ",";
  ss << "\"idxSospechosoB\":" << c->idxSospechosoB << ",";
  ss << "\"actorAnimado\":\"" << escaparJSON(c->actorAnimado) << "\",";
  ss << "\"tituloModalPrueba\":\"" << escaparJSON(c->tituloModalPrueba)
     << "\",";
  ss << "\"textoModalPrueba\":\"" << escaparJSON(c->textoModalPrueba) << "\",";
  ss << "\"etapaTurno\":" << c->turnosJuzgado.etapaActual() << ",";
  ss << "\"descripcionTurno\":\""
     << escaparJSON(c->turnosJuzgado.descripcionActual()) << "\",";
  ss << "\"horaCrimen\":\"" << formatoHora(c->horaCrimen) << "\",";
  ss << "\"amonestaciones\":" << c->amonestaciones << ",";
  ss << "\"puntosCaso\":" << c->puntosCaso << ",";
  ss << "\"contradiccionHallada\":"
     << (c->contradiccionHallada ? "true" : "false") << ",";
  ss << "\"testimonioClaveRevelado\":"
     << (c->testimonioClaveRevelado ? "true" : "false") << ",";
  ss << "\"afectado\":\"" << escaparJSON(c->afectado) << "\",";
  ss << "\"rolAfectado\":\"" << escaparJSON(c->rolAfectado) << "\",";
  ss << "\"lugarCrimen\":\"" << escaparJSON(c->lugarCrimen) << "\",";
  ss << "\"metodoCrimen\":\"" << escaparJSON(c->metodoCrimen) << "\",";
  ss << "\"hallazgo\":\"" << escaparJSON(c->hallazgo) << "\",";
  ss << "\"intentosRestantes\":" << (INTENTOS_NOCHE - c->intentosNoche) << ",";

  // Escena de dialogo actual (el cliente la reproduce cuando cambia el id)
  ss << "\"dialogo\":{\"id\":" << c->idDialogo << ",\"bloques\":[";
  for (int b = 0; b < c->numBloquesDialogo; b++) {
    const BloqueDialogo &bl = c->dialogoActual[b];
    ss << "{\"actor\":\"" << escaparJSON(bl.actor) << "\",\"hablante\":\""
       << escaparJSON(bl.hablante) << "\",\"emocion\":\""
       << escaparJSON(bl.emocion) << "\",\"efecto\":\"" << escaparJSON(bl.efecto)
       << "\",\"texto\":\"" << escaparJSON(bl.texto) << "\"}"
       << (b < c->numBloquesDialogo - 1 ? "," : "");
  }
  ss << "]},";

  // Pila de evidencias (la mas reciente primero)
  ss << "\"evidencias\":[";
  for (NodoPila *p = c->historialEvidencias.cabeza; p != NULL; p = p->sig) {
    ss << "{\"idPista\":" << p->idPista << ",\"forma\":\""
       << escaparJSON(p->tipoForma) << "\",\"titulo\":\""
       << escaparJSON(p->tituloPista) << "\",\"descripcion\":\""
       << escaparJSON(p->descripcionEvidencia) << "\",\"rasgo\":\""
       << escaparJSON(p->rasgo) << "\",\"icono\":\""
       << escaparJSON(p->tipoForma) << "\",\"objeto\":\""
       << escaparJSON(p->idPista == 2 ? string("Testimonio de los testigos")
                                      : objetoDeRasgo(p->rasgo))
       << "\"}" << (p->sig != NULL ? "," : "");
  }
  ss << "],";

  // Individuos (los rasgos solo se envian si su ficha ya fue revisada)
  int totalPistas = c->corcho.contarVerticesTipo(VERTICE_PISTA);
  ss << "\"individuos\":[";
  for (int i = 0; i < 5; i++) {
    Individuo &ind = c->individuos[i];
    int conectadas =
        c->corcho.vecinosDeTipo(c->verticeIndividuo[i], VERTICE_PISTA);
    ss << "{\"indice\":" << i << ",\"nombre\":\"" << escaparJSON(ind.nombre)
       << "\",\"contexto\":\"" << escaparJSON(ind.contextoEscena)
       << "\",\"relacion\":\"" << escaparJSON(ind.relacion)
       << "\",\"movil\":\"" << escaparJSON(ind.movil)
       << "\",\"coartada\":\"" << escaparJSON(ind.coartada)
       << "\",\"lugarCoartada\":\"" << escaparJSON(ind.lugarCoartada)
       << "\",\"coartadaDesde\":\"" << formatoHora(ind.coartadaDesde)
       << "\",\"coartadaHasta\":\"" << formatoHora(ind.coartadaHasta)
       << "\",\"rolNoche\":" << ind.rolNoche << ",\"spriteId\":" << ind.spriteId
       << ",\"imagen\":\"" << escaparJSON(ind.imagen) << "\",\"revisada\":"
       << (c->fichaRevisada[i] ? "true" : "false")
       << ",\"vertice\":" << c->verticeIndividuo[i]
       << ",\"pistasConectadas\":" << conectadas << ",\"conectaTodas\":"
       << ((totalPistas > 0 && conectadas == totalPistas) ? "true" : "false")
       << ",\"rasgos\":[";
    if (c->fichaRevisada[i]) {
      for (int j = 0; j < 4; j++)
        ss << "\"" << escaparJSON(ind.rasgos[j]) << "\"" << (j < 3 ? "," : "");
    }
    ss << "]}" << (i < 4 ? "," : "");
  }
  ss << "],";

  ss << "\"verticesPista\":[" << c->verticePista[0] << ","
     << c->verticePista[1] << "," << c->verticePista[2] << "],";

  serializarCorcho(ss, c);

  // Libreta del detective (diccionario: rasgo -> individuos)
  string claves[64];
  int numClaves = c->libretaDetective.obtenerClavesOrdenadas(claves, 64);
  ss << "\"libreta\":[";
  for (int i = 0; i < numClaves; i++) {
    ss << "{\"rasgo\":\"" << escaparJSON(claves[i]) << "\",\"individuos\":"
       << jsonListaValores(c->libretaDetective.buscar(claves[i])) << "}"
       << (i < numClaves - 1 ? "," : "");
  }
  ss << "],";

  if (!c->rasgoConsultado.empty()) {
    ss << "\"consulta\":{\"rasgo\":\"" << escaparJSON(c->rasgoConsultado)
       << "\",\"individuos\":"
       << jsonListaValores(c->libretaDetective.buscar(c->rasgoConsultado))
       << "},";
  } else {
    ss << "\"consulta\":null,";
  }

  // Cartas del juicio (Dia)
  ss << "\"cartasMesa\":[";
  if (c->faseActual == "DIA" && c->arbolJuzgado.raiz != NULL) {
    bool primera = true;
    for (int idC = 0; idC < 8; idC++) {
      NodoArbolJuicio *carta = c->arbolJuzgado.buscarCarta(idC);
      if (carta == NULL)
        continue;
      if (!primera)
        ss << ",";
      primera = false;
      ss << "{\"idCarta\":" << carta->idCarta
         << ",\"numeroEtapa\":" << carta->numeroEtapa << ",\"grupo\":\""
         << escaparJSON(carta->grupo) << "\",\"autor\":\""
         << escaparJSON(carta->autor) << "\",\"titulo\":\""
         << escaparJSON(carta->tituloCarta) << "\",\"detalle\":\""
         << escaparJSON(carta->revelada ? carta->detalle : "")
         << "\",\"peso\":" << (carta->revelada ? carta->pesoIncriminatorio : 0)
         << ",\"objetivo\":\"" << escaparJSON(carta->acusadoObjetivo)
         << "\",\"esDeclaracion\":" << (carta->esDeclaracion ? "true" : "false")
         << ",\"revelada\":" << (carta->revelada ? "true" : "false") << "}";
    }
  }
  ss << "],";

  // Ranking de pruebas (HeapSort sobre copia del max-heap)
  ElementoMonticulo ranking[16];
  int cantRanking = 0;
  c->monticuloPruebas.obtenerRankingOrdenado(ranking, cantRanking);
  ss << "\"rankingPruebas\":[";
  for (int r = 0; r < cantRanking; r++) {
    ss << "{\"posicion\":" << (r + 1) << ",\"idCarta\":" << ranking[r].idCarta
       << ",\"numeroEtapa\":" << ranking[r].numeroEtapa << ",\"autor\":\""
       << escaparJSON(ranking[r].autor) << "\",\"titulo\":\""
       << escaparJSON(ranking[r].titulo) << "\",\"detalle\":\""
       << escaparJSON(ranking[r].detalle) << "\",\"objetivo\":\""
       << escaparJSON(ranking[r].acusadoObjetivo)
       << "\",\"peso\":" << ranking[r].peso << "}"
       << (r < cantRanking - 1 ? "," : "");
  }
  ss << "],";

  // Panel tecnico (para la sustentacion; el juego no lo muestra por defecto)
  ss << "\"tecnico\":{";
  ss << "\"hashCapacidad\":" << c->indiceRasgos.obtenerCapacidad()
     << ",\"hashClaves\":" << c->indiceRasgos.obtenerNumClaves()
     << ",\"cubetas\":[";
  for (int i = 0; i < c->indiceRasgos.obtenerCapacidad(); i++)
    ss << c->indiceRasgos.longitudCubeta(i)
       << (i < c->indiceRasgos.obtenerCapacidad() - 1 ? "," : "");
  ss << "],\"libretaCapacidad\":" << c->libretaDetective.obtenerCapacidad()
     << ",\"libretaClaves\":" << c->libretaDetective.obtenerNumClaves()
     << ",\"grafoVertices\":" << c->corcho.obtenerNumVertices()
     << ",\"grafoAristas\":" << c->corcho.obtenerNumAristas()
     << ",\"pilaTamano\":" << c->historialEvidencias.tamano
     << ",\"monticulo\":[";
  for (int i = 0; i < c->monticuloPruebas.tamano; i++)
    ss << "{\"idCarta\":" << c->monticuloPruebas.arreglo[i].idCarta
       << ",\"peso\":" << c->monticuloPruebas.arreglo[i].peso << "}"
       << (i < c->monticuloPruebas.tamano - 1 ? "," : "");
  ss << "],\"colaPrioridad\":" << colaCasos.obtenerTamano() << "}";

  ss << "}}";
  return ss.str();
}

// ============================================================================
// ACCIONES DEL JUEGO (UNA FUNCION POR RUTA)
// ============================================================================

void validacion(const string &mensaje) {
  estadoAlerta = "ERROR_VALIDACION";
  ultimoMensaje = mensaje;
}

void amonestar(NodoCaso *c, const string &mensaje, const string &alerta) {
  c->amonestaciones++;
  c->puntosCaso += PUNTOS_AMONESTACION;
  puntajeTotal += PUNTOS_AMONESTACION;
  estadoAlerta = alerta;
  ultimoMensaje = mensaje + " Amonestación #" + to_string(c->amonestaciones) +
                  " (" + to_string(PUNTOS_AMONESTACION) + " pts).";
}

void accionAsignar(NodoCaso *c, const string &q) {
  int idDet = parametroEntero(q, "id", -1);
  if (c->idDetectiveAsignado != -1) {
    ultimoMensaje = "El caso actual ya tiene un detective asignado.";
  } else if (idDet >= 0 && idDet < 4 && detectives[idDet].disponible) {
    c->idDetectiveAsignado = idDet;
    detectives[idDet].disponible = false;
    ultimoMensaje = "Detective " + detectives[idDet].nombre +
                    " asignado al Caso #" + to_string(c->idCaso) +
                    ". Revisa las fichas, recolecta pistas y tiende los hilos.";
  } else {
    ultimoMensaje = "El detective seleccionado no está disponible.";
  }
}

void accionEvidencia(NodoCaso *c) {
  if (c->faseActual != "NOCHE") {
    ultimoMensaje = "Las pistas de la escena solo se recolectan de noche.";
  } else if (c->idDetectiveAsignado == -1) {
    validacion("Asigna primero un detective para recolectar evidencias.");
  } else if (c->solicitarNuevaEvidencia()) {
    estadoAlerta = "NUEVA_EVIDENCIA";
    ultimoMensaje = "Nueva evidencia: " +
                    c->titulosPistas[c->evidenciasMostradas - 1] +
                    ". Ya está clavada en el corcho.";
  } else {
    ultimoMensaje = "Ya recolectaste las 2 evidencias de la escena.";
  }
}

void accionInspeccionar(NodoCaso *c, const string &q) {
  int idx = parametroEntero(q, "idx", -1);
  if (idx < 0 || idx > 4)
    return;
  c->individuoInspeccionado = idx;
  if (c->anotarEnLibreta(idx)) {
    ultimoMensaje = "Ficha de " + c->individuos[idx].nombre +
                    " revisada. Sus rasgos quedaron anotados en la libreta.";
  } else {
    ultimoMensaje = "Ficha de " + c->individuos[idx].nombre + ".";
  }
}

void fijarRol(NodoCaso *c, int idx, int rol) {
  if (rol == 0) {
    c->individuos[idx].rolNoche = 0;
    ultimoMensaje = c->individuos[idx].nombre + " sellado como TESTIGO.";
    return;
  }
  if (c->individuos[idx].rolNoche == 1) {
    ultimoMensaje = c->individuos[idx].nombre + " ya es sospechoso.";
    return;
  }
  int conteo = 0;
  for (int i = 0; i < 5; i++)
    if (c->individuos[i].rolNoche == 1)
      conteo++;
  if (conteo >= 2) {
    validacion("Ya sellaste 2 sospechosos. Sella a uno como testigo si "
               "quieres cambiar tu elección.");
    return;
  }
  c->individuos[idx].rolNoche = 1;
  ultimoMensaje = c->individuos[idx].nombre + " sellado como SOSPECHOSO.";
}

void accionSellar(NodoCaso *c, const string &q, bool alternar) {
  int idx = parametroEntero(q, "idx", -1);
  if (idx < 0 || idx > 4 || c->faseActual != "NOCHE")
    return;
  c->individuoInspeccionado = idx;
  int rol = alternar ? (c->individuos[idx].rolNoche == 1 ? 0 : 1)
                     : (parametroEntero(q, "rol", 0) == 1 ? 1 : 0);
  fijarRol(c, idx, rol);
}

void accionConectar(NodoCaso *c, const string &q) {
  int k = parametroEntero(q, "pista", -1);
  int idx = parametroEntero(q, "ind", -1);
  if (!c->pistaDisponible(k) || idx < 0 || idx > 4) {
    validacion("Ese hilo no se puede tender: la pista aún no está en el "
               "corcho.");
    return;
  }
  int u = c->verticePista[k];
  int v = c->verticeIndividuo[idx];
  if (c->corcho.existeArista(u, v)) {
    ultimoMensaje = "Ese hilo ya estaba tendido.";
    return;
  }
  if (c->verificarHilo(k, idx)) {
    c->corcho.agregarArista(u, v);
    estadoAlerta = "HILO_OK";
    ultimoMensaje = "Hilo tendido: " + c->individuos[idx].nombre + " " +
                    c->rasgosPista[k] + ".";
    if (!c->hiloPremiado[k][idx]) {
      c->hiloPremiado[k][idx] = true;
      c->puntosCaso += PUNTOS_HILO_CORRECTO;
      puntajeTotal += PUNTOS_HILO_CORRECTO;
    }
  } else {
    amonestar(c,
              "Hilo rechazado: " + c->individuos[idx].nombre +
                  " no encaja con la pista \"" + c->titulosPistas[k] + "\".",
              "AMONESTACION");
  }
}

void accionDesconectar(NodoCaso *c, const string &q) {
  int k = parametroEntero(q, "pista", -1);
  int idx = parametroEntero(q, "ind", -1);
  if (!c->pistaDisponible(k) || idx < 0 || idx > 4)
    return;
  if (c->corcho.eliminarArista(c->verticePista[k], c->verticeIndividuo[idx]))
    ultimoMensaje = "Hilo retirado del corcho.";
}

void accionConsultarRasgo(NodoCaso *c, const string &q) {
  string rasgo = obtenerParametro(q, "r");
  c->rasgoConsultado = rasgo;
  if (rasgo.empty())
    return;
  int n = c->libretaDetective.cantidad(rasgo);
  int revisadas = 0;
  for (int i = 0; i < 5; i++)
    if (c->fichaRevisada[i])
      revisadas++;
  ultimoMensaje = "Libreta: " + to_string(n) + " persona(s) que " + rasgo +
                  " (fichas revisadas: " + to_string(revisadas) + "/5).";
}

// Cierra el caso activo (veredicto o caso perdido en la noche), libera la
// memoria del expediente y carga el siguiente de la cola con prioridad.
void cerrarCaso(NodoCaso *c, bool correcto, int idxElegido,
                bool perdidoEnNoche) {
  int detIdx = c->idDetectiveAsignado;
  int puntos = correcto ? PUNTOS_VEREDICTO_OK : PUNTOS_VEREDICTO_FALLO;
  c->puntosCaso += puntos;
  puntajeTotal += puntos;

  ultimoResultado.hay = true;
  ultimoResultado.correcto = correcto;
  ultimoResultado.idCaso = c->idCaso;
  ultimoResultado.descripcion = c->descripcion;
  ultimoResultado.elegido =
      (idxElegido >= 0) ? c->individuos[idxElegido].nombre : "nadie";
  ultimoResultado.culpable = c->individuos[c->indiceCulpable].nombre;
  ultimoResultado.puntos = c->puntosCaso;
  ultimoResultado.calificacion = correcto ? calificar(c->puntosCaso) : "F";
  ultimoResultado.amonestaciones = c->amonestaciones;
  ultimoResultado.contradiccion = c->contradiccionHallada;
  ultimoResultado.perdidoEnNoche = perdidoEnNoche;

  if (perdidoEnNoche) {
    estadoAlerta = "CASO_PERDIDO";
    ultimoMensaje = "CASO ARCHIVADO: fallaste los " +
                    to_string(INTENTOS_NOCHE) +
                    " intentos y el culpable (" + ultimoResultado.culpable +
                    ") quedó libre.";
  } else if (correcto) {
    if (detIdx >= 0 && detIdx < 4)
      detectives[detIdx].casosResueltos++;
    estadoAlerta = "VEREDICTO_OK";
    ultimoMensaje = "VEREDICTO CORRECTO: " + ultimoResultado.elegido +
                    " era el culpable. Expediente cerrado.";
  } else {
    estadoAlerta = "VEREDICTO_FAIL";
    ultimoMensaje = "VEREDICTO ERRÓNEO: condenaste a " +
                    ultimoResultado.elegido + ", pero el culpable era " +
                    ultimoResultado.culpable + ".";
  }
  if (detIdx >= 0 && detIdx < 4)
    detectives[detIdx].disponible = true;
  casosCerrados++;
  colaCasos.eliminarPrimero(); // delete en cascada: pila, arbol, grafo, hash

  // Si se agotan los expedientes, se genera uno nuevo automaticamente.
  if (colaCasos.cabeza == NULL) {
    string delitos[] = {"Robo en la Galería de Arte",
                        "Sabotaje en el Laboratorio Central",
                        "Desaparición en el Hotel Mirador",
                        "Incidente en la Estación Norte",
                        "Fraude en la Notaría Segunda",
                        "Incendio en la Bodega del Puerto"};
    colaCasos.insertarConPrioridad(contadorCasos++, delitos[rand() % 6],
                                   (rand() % 3) + 1);
  }
}

void accionPasarDia(NodoCaso *c) {
  if (c->faseActual != "NOCHE")
    return;
  if (c->idDetectiveAsignado == -1) {
    validacion("Asigna primero un detective antes de pasar a la audiencia.");
    return;
  }
  if (c->evidenciasMostradas == 0) {
    validacion("Recolecta al menos una pista antes de enviar el caso al "
               "juzgado.");
    return;
  }

  int sA = -1, sB = -1;
  string nombresTestigos = "";
  for (int i = 0; i < 5; i++) {
    if (c->individuos[i].rolNoche == 1) {
      if (sA == -1)
        sA = i;
      else
        sB = i;
    } else {
      if (!nombresTestigos.empty())
        nombresTestigos += ", ";
      nombresTestigos += c->individuos[i].nombre;
    }
  }

  if (sA == -1 || sB == -1) {
    validacion("Debes sellar exactamente 2 sospechosos (los otros 3 pasarán "
               "como testigos).");
    return;
  }

  if (!c->individuos[sA].esCulpable && !c->individuos[sB].esCulpable) {
    c->intentosNoche++;
    if (c->intentosNoche >= INTENTOS_NOCHE) {
      cerrarCaso(c, false, -1, true);
      return;
    }
    string nA = c->individuos[sA].nombre;
    string nB = c->individuos[sB].nombre;
    c->reiniciarInvestigacionNocturna();
    amonestar(c,
              "El fiscal rechaza el caso: ni " + nA + " ni " + nB +
                  " encajan con las pruebas. Te queda 1 intento: si vuelves "
                  "a fallar, el caso se archiva sin resolver.",
              "FALLO_NOCHE");
    return;
  }

  c->faseActual = "DIA";
  c->idxSospechosoA = sA;
  c->idxSospechosoB = sB;
  c->actorAnimado = "TESTIGOS";
  c->turnosJuzgado.reiniciar();
  c->monticuloPruebas.vaciar();
  c->arbolJuzgado.construirArbol(c->descripcion, c->individuos[sA],
                                 c->individuos[sB], nombresTestigos);
  c->prepararDialogosJuicio();
  c->dialogoApertura();
  c->tituloModalPrueba = "Se abre la audiencia";
  c->textoModalPrueba = "El crimen ocurrió a las " +
                        formatoHora(c->horaCrimen) +
                        ". Abre las cartas amarillas (fase 1) para escuchar a "
                        "los testigos: " +
                        nombresTestigos + ".";
  ultimoMensaje = "Amanece. Comienza la audiencia en el juzgado: revisa "
                  "primero las cartas de la Fase 1.";
}

void accionClicCarta(NodoCaso *c, const string &q) {
  int idCarta = parametroEntero(q, "id", -1);
  if (c->faseActual != "DIA" || c->arbolJuzgado.raiz == NULL)
    return;
  NodoArbolJuicio *carta = c->arbolJuzgado.buscarCarta(idCarta);
  if (carta == NULL)
    return;

  int etapaActual = c->turnosJuzgado.etapaActual();
  if (carta->numeroEtapa > etapaActual && !carta->revelada) {
    validacion("Sigue el orden del juicio: estás en la Fase " +
               to_string(etapaActual) +
               ". Revisa primero las cartas de esa fase.");
    return;
  }

  carta->revelada = true;
  c->actorAnimado = carta->grupo;
  c->tituloModalPrueba = carta->tituloCarta;
  c->textoModalPrueba = carta->detalle;
  c->monticuloPruebas.insertar(carta);
  c->dialogoDeCarta(carta);
  ultimoMensaje = "Prueba de " + carta->autor + " registrada en el expediente.";

  if (carta->numeroEtapa == 1 && c->revelarTestimonioClave()) {
    estadoAlerta = "TESTIMONIO_CLAVE";
    ultimoMensaje = "Nueva pista en el corcho: Testimonio Clave. Los testigos "
                    "recuerdan que la persona que huyó " +
                    c->rasgosPista[2] + ".";
  }

  bool etapaCompleta = true;
  for (int k = 0; k < 8; k++) {
    NodoArbolJuicio *aux = c->arbolJuzgado.buscarCarta(k);
    if (aux != NULL && aux->numeroEtapa == etapaActual && !aux->revelada) {
      etapaCompleta = false;
      break;
    }
  }
  if (etapaCompleta && etapaActual < 3) {
    c->turnosJuzgado.avanzarTurnoCircular();
    if (estadoAlerta == "NORMAL")
      ultimoMensaje = "La audiencia avanza a la " +
                      c->turnosJuzgado.descripcionActual() + ".";
  }
}

void accionObjetar(NodoCaso *c, const string &q) {
  if (c->faseActual != "DIA" || c->arbolJuzgado.raiz == NULL)
    return;
  NodoArbolJuicio *declaracion =
      c->arbolJuzgado.buscarCarta(parametroEntero(q, "carta", -1));
  NodoArbolJuicio *prueba =
      c->arbolJuzgado.buscarCarta(parametroEntero(q, "prueba", -1));
  if (declaracion == NULL || prueba == NULL || !declaracion->revelada ||
      !prueba->revelada) {
    validacion("Para objetar, la declaración y la prueba deben estar "
               "abiertas sobre la mesa.");
    return;
  }
  if (!declaracion->esDeclaracion) {
    validacion("Solo puedes objetar las declaraciones de los acusados "
               "(cartas de la Fase 3).");
    return;
  }
  if (c->contradiccionHallada) {
    ultimoMensaje = "Ya demostraste la contradicción de este juicio.";
    return;
  }
  if (declaracion->idContradiccion == prueba->idCarta) {
    int idx = (declaracion->idCarta == 0) ? c->idxSospechosoA
                                          : c->idxSospechosoB;
    Individuo &ind = c->individuos[idx];
    c->contradiccionHallada = true;
    c->puntosCaso += PUNTOS_CONTRADICCION;
    puntajeTotal += PUNTOS_CONTRADICCION;
    c->actorAnimado = declaracion->grupo;
    c->tituloModalPrueba = "¡Contradicción!";
    c->textoModalPrueba =
        ind.nombre + " juró estar en " + ind.lugarCoartada + " hasta las " +
        formatoHora(ind.coartadaHasta) +
        ", pero el registro muestra que salió a las " +
        formatoHora(ind.registroSalida) + ", antes del crimen (" +
        formatoHora(c->horaCrimen) + ").";
    c->dialogoContradiccion(idx);
    estadoAlerta = "OBJECION_OK";
    ultimoMensaje = "¡Contradicción demostrada! (+" +
                    to_string(PUNTOS_CONTRADICCION) + " pts)";
  } else {
    c->dialogoObjecionDenegada();
    amonestar(c,
              "La objeción no se sostiene: \"" + prueba->tituloCarta +
                  "\" no contradice la " + declaracion->tituloCarta + ".",
              "OBJECION_FALLIDA");
  }
}

void accionVeredicto(NodoCaso *c, const string &q) {
  int idxElegido = parametroEntero(q, "idx", -1);
  if (c->faseActual != "DIA" ||
      (idxElegido != c->idxSospechosoA && idxElegido != c->idxSospechosoB))
    return;
  if (c->monticuloPruebas.tamano == 0) {
    validacion("Debes abrir al menos una prueba en la mesa del juzgado antes "
               "de declarar un culpable.");
    return;
  }
  cerrarCaso(c, c->individuos[idxElegido].esCulpable, idxElegido, false);
}

// ============================================================================
// PROGRAMA PRINCIPAL
// ============================================================================

void enviarRespuesta(SocketType client, const string &cuerpo) {
  string resp = "HTTP/1.1 200 OK\r\n"
                "Content-Type: application/json; charset=utf-8\r\n"
                "Access-Control-Allow-Origin: *\r\n"
                "Content-Length: " +
                to_string(cuerpo.length()) +
                "\r\n"
                "Connection: close\r\n\r\n" +
                cuerpo;
  size_t enviado = 0;
  while (enviado < resp.length()) {
    int n = send(client, resp.c_str() + enviado,
                 static_cast<int>(resp.length() - enviado), 0);
    if (n <= 0)
      break;
    enviado += static_cast<size_t>(n);
  }
}

int main() {
  srand(static_cast<unsigned int>(time(0)));

#ifdef _WIN32
  WSADATA wsaData;
  if (WSAStartup(MAKEWORD(2, 2), &wsaData) != 0) {
    cerr << "Error al inicializar Winsock." << endl;
    return 1;
  }
#endif

  archivoCasos = directorioEjecutable() + "casos_guardados.txt";
  int guardados = cargarCasosGuardados();

  colaCasos.insertarConPrioridad(contadorCasos++,
                                 "Homicidio en el Club Nocturno", 1);
  colaCasos.insertarConPrioridad(contadorCasos++,
                                 "Robo de Evidencia en el Archivo Central", 2);
  colaCasos.insertarConPrioridad(contadorCasos++,
                                 "Envenenamiento en la Cafetería", 3);

  SocketType server_fd = socket(AF_INET, SOCK_STREAM, 0);
  if (server_fd == INVALID_SOCKET) {
    cerr << "No se pudo crear el socket del servidor." << endl;
    return 1;
  }

  int opt = 1;
  setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR,
             reinterpret_cast<const char *>(&opt), sizeof(opt));

  sockaddr_in address;
  memset(&address, 0, sizeof(address));
  address.sin_family = AF_INET;
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK); // Solo este equipo
  address.sin_port = htons(PUERTO);

  if (::bind(server_fd, reinterpret_cast<sockaddr *>(&address),
             sizeof(address)) < 0) {
    cerr << "Error en bind: el puerto " << PUERTO << " ya esta en uso." << endl;
    CLOSESOCKET(server_fd);
    return 1;
  }
  listen(server_fd, 10);

  cout << "=========================================================" << endl;
  cout << " SERVIDOR DEL JUEGO ACTIVO EN: http://127.0.0.1:" << PUERTO << endl;
  cout << " Casos personalizados cargados de disco: " << guardados << endl;
  cout << " Abre el proyecto de Godot (cliente_godot) para jugar." << endl;
  cout << "=========================================================" << endl;

  while (true) {
    SocketType client = accept(server_fd, NULL, NULL);
    if (client == INVALID_SOCKET)
      continue;

    string req = leerPeticionHTTP(client);
    if (req.empty()) {
      CLOSESOCKET(client);
      continue;
    }

    if (req.compare(0, 8, "OPTIONS ") == 0) {
      string optResp = "HTTP/1.1 204 No Content\r\n"
                       "Access-Control-Allow-Origin: *\r\n"
                       "Access-Control-Allow-Methods: GET, POST, OPTIONS\r\n"
                       "Access-Control-Allow-Headers: Content-Type\r\n"
                       "Content-Length: 0\r\n"
                       "Connection: close\r\n\r\n";
      send(client, optResp.c_str(), static_cast<int>(optResp.length()), 0);
      CLOSESOCKET(client);
      continue;
    }

    // "GET /ruta?query HTTP/1.1" -> metodo, ruta y query
    size_t finLinea = req.find("\r\n");
    string primeraLinea =
        (finLinea != string::npos) ? req.substr(0, finLinea) : req;
    size_t esp1 = primeraLinea.find(' ');
    size_t esp2 = primeraLinea.find(' ', esp1 + 1);
    string metodo = primeraLinea.substr(0, esp1);
    string objetivo = (esp1 == string::npos)
                          ? "/"
                          : primeraLinea.substr(esp1 + 1, esp2 - esp1 - 1);
    size_t interrogacion = objetivo.find('?');
    string ruta = objetivo.substr(0, interrogacion);
    string query =
        (interrogacion == string::npos) ? "" : objetivo.substr(interrogacion + 1);
    size_t sepCuerpo = req.find("\r\n\r\n");
    string cuerpoPost =
        (sepCuerpo != string::npos) ? req.substr(sepCuerpo + 4) : "";

    estadoAlerta = "NORMAL";
    NodoCaso *c = colaCasos.cabeza;

    if (ruta == "/crear_caso") {
      procesarCreacionCasoPersonalizado(metodo == "POST" ? cuerpoPost : query);
    } else if (c != NULL) {
      if (ruta == "/asignar")
        accionAsignar(c, query);
      else if (ruta == "/evidencia")
        accionEvidencia(c);
      else if (ruta == "/inspeccionar")
        accionInspeccionar(c, query);
      else if (ruta == "/alternar_sospechoso")
        accionSellar(c, query, true);
      else if (ruta == "/sellar")
        accionSellar(c, query, false);
      else if (ruta == "/conectar")
        accionConectar(c, query);
      else if (ruta == "/desconectar")
        accionDesconectar(c, query);
      else if (ruta == "/consultar_rasgo")
        accionConsultarRasgo(c, query);
      else if (ruta == "/pasar_dia")
        accionPasarDia(c);
      else if (ruta == "/clic_carta")
        accionClicCarta(c, query);
      else if (ruta == "/objetar")
        accionObjetar(c, query);
      else if (ruta == "/veredicto")
        accionVeredicto(c, query);
    }

    enviarRespuesta(client, obtenerEstadoJSON());
    CLOSESOCKET(client);
  }

#ifdef _WIN32
  WSACleanup();
#endif
  return 0;
}
