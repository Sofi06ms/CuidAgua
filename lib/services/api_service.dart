import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

/// Sesión del usuario autenticado. Se comparte entre todas las instancias de
/// [ApiService]. Para conservarla al cerrar la app, ver `SesionGuardada`.
class Sesion {
  static String? accessToken;
  static String? refreshToken;
  static Map<String, dynamic>? usuario;

  /// Se llama cada vez que la sesión cambia (inicio, renovación o cierre).
  static void Function()? alCambiar;

  static bool get activa => accessToken != null;

  static void cerrar() {
    accessToken = null;
    refreshToken = null;
    usuario = null;
    alCambiar?.call();
  }
}

/// Error de la API. [codigo] es el código HTTP, o 0 si no hubo conexión.
class ApiException implements Exception {
  final int codigo;
  final String mensaje;

  ApiException(this.codigo, this.mensaje);

  @override
  String toString() => 'HTTP $codigo: $mensaje';
}

class ApiService {
  /// Dirección de la API. Se puede cambiar al compilar:
  /// `flutter run --dart-define=API_URL=http://192.168.1.10:8080/api`
  static const _urlConfigurada = String.fromEnvironment('API_URL');

  final String baseUrl;
  final http.Client _client;

  ApiService({String? baseUrl, http.Client? client})
    : baseUrl =
          baseUrl ??
          (_urlConfigurada.isNotEmpty
              ? _urlConfigurada
              : kIsWeb
              ? 'http://localhost:8080/api'
              : 'http://10.0.2.2:8080/api'),
      _client = client ?? http.Client();

  static const _espera = Duration(seconds: 10);
  static Future<bool>? _renovacion;

  // ───────────── SESIÓN ─────────────

  /// Devuelve `datos` (accessToken, refreshToken, usuario) y guarda la sesión.
  Future<Map<String, dynamic>> login(String correo, String contrasena) async {
    Sesion.cerrar();
    final response = await _publica('auth/login', {
      'correo': correo,
      'contrasena': contrasena,
    });
    if (response.statusCode != 200) throw _error(response);
    return _guardarSesion(response);
  }

  /// Inicia sesión desde la app indicada por [app] y devuelve el usuario.
  ///
  /// La app del ciudadano solo acepta ciudadanos y el panel solo personal o
  /// administradores. Lanza [ApiException] con un mensaje para mostrar.
  Future<Usuario> iniciarSesion(
    String correo,
    String contrasena,
    RolUsuario app,
  ) async {
    try {
      await login(correo, contrasena);
    } on ApiException catch (e) {
      if (e.codigo == 401) {
        throw ApiException(401, 'Correo o contraseña incorrectos');
      }
      rethrow;
    } on TimeoutException {
      throw ApiException(0, 'El servidor tardó demasiado, intenta de nuevo');
    } catch (_) {
      throw ApiException(0, 'No hay conexión con el servidor');
    }

    final usuario = usuarioActual;
    if (usuario == null) {
      Sesion.cerrar();
      throw ApiException(0, 'La respuesta del servidor no es válida');
    }
    final esPanel = app != RolUsuario.ciudadano;
    if (usuario.accedePanel != esPanel) {
      Sesion.cerrar();
      throw ApiException(
        403,
        esPanel
            ? 'Esta cuenta no tiene acceso al panel administrativo'
            : 'Usa el panel web para entrar con esta cuenta',
      );
    }
    return usuario;
  }

  /// Usuario de la sesión activa, o null si no hay sesión.
  Usuario? get usuarioActual {
    final datos = Sesion.usuario;
    if (!Sesion.activa || datos == null) return null;
    return Usuario.fromJson(datos);
  }

  /// Crea la cuenta de ciudadano y deja la sesión iniciada. Lanza
  /// [ApiException] con el motivo si falla (409 correo repetido, 400 dato
  /// inválido, 0 sin conexión). Sin [apellidos], el backend los toma del
  /// nombre completo.
  Future<Map<String, dynamic>> registrar({
    required String nombre,
    String? apellidos,
    required String correo,
    required String contrasena,
    String? colonia,
  }) async {
    final http.Response response;
    try {
      response = await _publica('auth/registro', {
        'nombre': nombre,
        'apellidos': ?apellidos,
        'correo': correo,
        'contrasena': contrasena,
        'colonia': ?colonia,
      });
    } on TimeoutException {
      throw ApiException(0, 'El servidor tardó demasiado, intenta de nuevo');
    } catch (_) {
      throw ApiException(0, 'No hay conexión con el servidor');
    }
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw _error(response);
    }
    return _guardarSesion(response);
  }

  /// Registro desde la app del ciudadano: devuelve el usuario ya con sesión.
  Future<Usuario> registrarCiudadano({
    required String nombre,
    required String correo,
    required String colonia,
    required String contrasena,
  }) async {
    await registrar(
      nombre: nombre,
      correo: correo,
      contrasena: contrasena,
      colonia: colonia,
    );
    final usuario = usuarioActual;
    if (usuario == null) {
      throw ApiException(0, 'La respuesta del servidor no es válida');
    }
    return usuario;
  }

  /// Versión anterior de [registrar]: solo dice si se pudo.
  Future<bool> registrarUsuario(
    String nombre,
    String apellidos,
    String correo,
    String contrasena,
  ) async {
    try {
      await registrar(
        nombre: nombre,
        apellidos: apellidos,
        correo: correo,
        contrasena: contrasena,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pide tokens nuevos. Si varias peticiones la necesitan, se hace una vez.
  Future<bool> renovarSesion() {
    return _renovacion ??= _pedirRenovacion().whenComplete(() {
      _renovacion = null;
    });
  }

  void cerrarSesion() => Sesion.cerrar();

  Future<bool> _pedirRenovacion() async {
    final token = Sesion.refreshToken;
    if (token == null) return false;
    try {
      final response = await _publica('auth/refresh', {'refreshToken': token});
      if (response.statusCode == 200) {
        _guardarSesion(response);
        return true;
      }
      if (response.statusCode == 401) Sesion.cerrar();
      return false;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _guardarSesion(http.Response response) {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final datos = decoded is Map ? decoded['datos'] : null;
    if (datos is! Map) return {};
    final sesion = Map<String, dynamic>.from(datos);
    final acceso = sesion['accessToken'];
    if (acceso is String) {
      Sesion.accessToken = acceso;
      Sesion.refreshToken = sesion['refreshToken'] as String?;
      final usuario = sesion['usuario'];
      if (usuario is Map) {
        Sesion.usuario = Map<String, dynamic>.from(usuario);
      }
      Sesion.alCambiar?.call();
    }
    return sesion;
  }

  // ───────────── REPORTES ─────────────

  /// Registra un reporte desde la app del ciudadano. La zona la deduce el
  /// backend a partir de la colonia. Lanza [ApiException] con el motivo.
  Future<void> reportar({
    required String descripcion,
    required TipoProblema tipo,
    required String colonia,
    String? ubicacion,
    double? latitud,
    double? longitud,
  }) async {
    final ubicacionLimpia = ubicacion?.trim();
    final response = await _protegida(
      (h) => _client.post(
        Uri.parse('$baseUrl/reportes'),
        headers: h,
        body: jsonEncode({
          'descripcion': descripcion,
          'categoria': tipo.valorApi,
          'colonia': colonia,
          if (ubicacionLimpia != null && ubicacionLimpia.isNotEmpty)
            'ubicacion': ubicacionLimpia,
          // Coordenadas del GPS del dispositivo (opcionales), con 6 decimales
          // (~10 cm), dentro de la precisión de las columnas de la base.
          if (latitud != null && longitud != null) ...{
            'latitud': double.parse(latitud.toStringAsFixed(6)),
            'longitud': double.parse(longitud.toStringAsFixed(6)),
          },
        }),
      ),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw _error(response);
    }
  }

  Future<bool> enviarReporte(
    String descripcion,
    String categoria,
    int zonaId,
    String token,
  ) async {
    try {
      await crearReporte(descripcion, categoria, zonaId, token: token);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Igual que [enviarReporte], pero lanza [ApiException] con el motivo.
  Future<void> crearReporte(
    String descripcion,
    String categoria,
    int zonaId, {
    String? token,
  }) async {
    final response = await _protegida(
      (h) => _client.post(
        Uri.parse('$baseUrl/reportes'),
        headers: h,
        body: jsonEncode({
          'descripcion': descripcion,
          'categoria': categoria,
          'zonaId': zonaId,
        }),
      ),
      token: token,
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw _error(response);
    }
  }

  /// Si el reporte pasa a "rechazado", la API exige [observacion].
  Future<bool> actualizarEstadoReporte(
    int reporteId,
    String nuevoEstado,
    String token, {
    String? observacion,
  }) async {
    try {
      final response = await _protegida(
        (h) => _client.patch(
          Uri.parse('$baseUrl/reportes/$reporteId/estado'),
          headers: h,
          body: jsonEncode({'estado': nuevoEstado, 'observacion': ?observacion}),
        ),
        token: token,
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Panel: cambia estado y/o prioridad (PATCH /reportes/{id}).
  /// Lanza [ApiException] con el motivo (ej. 409 si el cambio no se permite).
  Future<void> actualizarReporte(
    int id, {
    EstadoReporte? estado,
    Prioridad? prioridad,
    String? observacion,
  }) async {
    final response = await _protegida(
      (h) => _client.patch(
        Uri.parse('$baseUrl/reportes/$id'),
        headers: h,
        body: jsonEncode({
          'estado': ?estado?.valorApi,
          'prioridad': ?prioridad?.valorApi,
          'observacion': ?observacion,
        }),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw _error(response);
    }
  }

  /// Con sesión de personal o administrador la API devuelve el reporte
  /// completo; sin sesión, solo los datos públicos.
  Future<List<Reporte>> consultarReportes() async {
    final datos = await _obtenerLista('reportes', conSesion: Sesion.activa);
    return datos.map(Reporte.fromJson).toList();
  }

  /// Solo los reportes del usuario autenticado.
  Future<List<Reporte>> consultarMisReportes() async {
    final datos = await _obtenerLista('reportes/mios', conSesion: true);
    return datos.map(Reporte.fromJson).toList();
  }

  // ───────────── AVISOS Y ZONAS ─────────────

  Future<List<AvisoSuministro>> obtenerAvisosSuministro() async {
    final datos = await _obtenerLista('avisos');
    return datos.map(AvisoSuministro.fromJson).toList();
  }

  /// Solo administrador. [tipo]: corte, restablecimiento, mantenimiento o
  /// baja_presion. Debe venir [fechaRestablecimiento] o [horario]. Sin
  /// [zonaId] ni [colonia] el aviso es general. Lanza [ApiException] si falla.
  Future<void> crearAviso({
    required String titulo,
    required String mensaje,
    required String tipo,
    DateTime? fechaRestablecimiento,
    String? horario,
    String? colonia,
    int? zonaId,
  }) async {
    final response = await _protegida(
      (h) => _client.post(
        Uri.parse('$baseUrl/avisos'),
        headers: h,
        body: jsonEncode({
          'titulo': titulo,
          'mensaje': mensaje,
          'tipo': tipo,
          'zonaId': ?zonaId,
          'colonia': ?colonia,
          'horario': ?horario,
          'fechaRestablecimiento': ?fechaRestablecimiento
              ?.toLocal()
              .toIso8601String(),
        }),
      ),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw _error(response);
    }
  }

  /// Solo administrador. Lanza [ApiException] si falla.
  Future<void> eliminarAviso(int id) async {
    final response = await _protegida(
      (h) => _client.delete(Uri.parse('$baseUrl/avisos/$id'), headers: h),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw _error(response);
    }
  }

  /// Si falla lanza error, no inventa datos.
  Future<List<Zona>> obtenerZonas() async {
    final datos = await _obtenerLista('zonas');
    return datos.map(Zona.fromJson).toList();
  }

  // ───────────── AUXILIARES ─────────────

  Future<http.Response> _publica(String ruta, Map<String, String> cuerpo) {
    return _client
        .post(
          Uri.parse('$baseUrl/$ruta'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(cuerpo),
        )
        .timeout(_espera);
  }

  /// Manda el token de la sesión; si venció (401) lo renueva y reintenta.
  /// Sin conexión lanza [ApiException] con código 0.
  Future<http.Response> _protegida(
    Future<http.Response> Function(Map<String, String>) enviar, {
    String? token,
  }) async {
    Map<String, String> encabezados() {
      final actual = Sesion.accessToken ?? token;
      return {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': ?(actual == null ? null : 'Bearer $actual'),
      };
    }

    try {
      var response = await enviar(encabezados()).timeout(_espera);
      if (response.statusCode == 401 && await renovarSesion()) {
        response = await enviar(encabezados()).timeout(_espera);
      }
      return response;
    } on TimeoutException {
      throw ApiException(0, 'El servidor tardó demasiado, intenta de nuevo');
    } on http.ClientException {
      throw ApiException(0, 'No hay conexión con el servidor');
    }
  }

  Future<List<Map<String, dynamic>>> _obtenerLista(
    String ruta, {
    bool conSesion = false,
  }) async {
    final uri = Uri.parse('$baseUrl/$ruta');
    final http.Response response;
    if (conSesion) {
      response = await _protegida((h) => _client.get(uri, headers: h));
    } else {
      try {
        response = await _client
            .get(uri, headers: {'Accept': 'application/json'})
            .timeout(_espera);
      } on TimeoutException {
        throw ApiException(0, 'El servidor tardó demasiado, intenta de nuevo');
      } on http.ClientException {
        throw ApiException(0, 'No hay conexión con el servidor');
      }
    }

    if (response.statusCode != 200) throw _error(response);

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final lista = decoded is Map ? (decoded['datos'] ?? []) : decoded;
    return (lista as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  /// Toma el motivo que manda el backend en `errores` o en `mensaje`.
  ApiException _error(http.Response response) {
    var mensaje = 'No se pudo completar la operación';
    try {
      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
      final errores = cuerpo['errores'];
      if (errores is Map && errores.isNotEmpty) {
        mensaje = errores.values.join('. ');
      } else if (cuerpo['mensaje'] != null) {
        mensaje = cuerpo['mensaje'].toString();
      }
    } catch (_) {
      // La respuesta no es JSON: se deja el mensaje general.
    }
    return ApiException(response.statusCode, mensaje);
  }

  void dispose() {
    _client.close();
  }
}
