import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:cuidagua_app/main.dart';
import 'package:cuidagua_app/main_admin.dart';
import 'package:cuidagua_app/services/api_config.dart';
import 'package:cuidagua_app/services/api_service.dart';

// ─────────────────────── Backend simulado ───────────────────────
//
// Responde como la API de develop: todo va dentro de { exito, mensaje, datos }
// y las operaciones protegidas exigen Authorization: Bearer <token>.

class BackendFalso {
  final peticiones = <http.Request>[];

  static const _cuentas = {
    'ciudadano1': ('ciudadano123', 'Ana Ciudadana', 'ciudadano'),
    'admin1': ('admin123', 'Laura Admin', 'administrador'),
  };

  final _reportes = <Map<String, dynamic>>[
    {
      'id': 8,
      'folio': 'REP-0008',
      'categoria': 'fuga',
      'estado': 'pendiente',
      'prioridad': 'alta',
      'zona': {'id': 1, 'nombre': 'Centro'},
    },
    {
      'id': 9,
      'folio': 'REP-0009',
      'categoria': 'baja_presion',
      'estado': 'en_revision',
      'prioridad': 'media',
      'zona': {'id': 2, 'nombre': 'Las Flores'},
    },
    {
      'id': 10,
      'folio': 'REP-0010',
      'categoria': 'falta_suministro',
      'estado': 'resuelto',
      'zona': {'id': 1, 'nombre': 'Centro'},
    },
  ];

  static final _avisos = [
    {
      'id': 1,
      'titulo': 'Corte programado',
      'mensaje': 'Sustitución de válvula en la red principal',
      'zona': {'id': 1, 'nombre': 'Centro'},
      'horario': 'Jue 20 nov · 08:00 – 14:00',
    },
    {
      'id': 2,
      'titulo': 'Servicio restablecido',
      'mensaje': 'El suministro volvió a la normalidad',
      'zona': {'id': 2, 'nombre': 'Las Flores'},
    },
  ];

  static const _zonas = [
    {'id': 1, 'nombre': 'Centro'},
    {'id': 2, 'nombre': 'Las Flores'},
  ];

  http.Response _ok(Object? datos, [int codigo = 200]) => http.Response(
    jsonEncode({'exito': true, 'mensaje': 'ok', 'datos': datos}),
    codigo,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  http.Response _error(int codigo) => http.Response(
    jsonEncode({'exito': false, 'mensaje': 'error', 'datos': null}),
    codigo,
  );

  bool _autorizado(http.Request r) =>
      r.headers['Authorization']?.startsWith('Bearer token-') ?? false;

  Future<http.Response> responder(http.Request r) async {
    peticiones.add(r);
    final ruta = r.url.path;
    final cuerpo = r.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(r.body) as Map<String, dynamic>;

    if (r.method == 'POST' && ruta == '/api/auth/login') {
      final cuenta = _cuentas[cuerpo['correo']] ??
          (cuerpo['correo'] == 'nuevo@correo.mx'
              ? ('contrasena123', 'Nuevo Vecino', 'ciudadano')
              : null);
      if (cuenta == null || cuenta.$1 != cuerpo['contrasena']) {
        return _error(401);
      }
      return _ok({
        'accessToken': 'token-${cuerpo['correo']}',
        'tipoToken': 'Bearer',
        'expiraEn': 300,
        'refreshToken': 'refresh',
        'refreshExpiraEn': 1800,
        'usuario': {
          'id': 1,
          'nombre': cuenta.$2,
          'correo': cuerpo['correo'],
          'rol': cuenta.$3,
        },
      });
    }
    if (r.method == 'POST' && ruta == '/api/auth/registro') {
      return _ok({}, 201);
    }
    if (r.method == 'GET' && ruta == '/api/reportes') return _ok(_reportes);
    if (r.method == 'GET' && ruta == '/api/avisos') return _ok(_avisos);
    if (r.method == 'GET' && ruta == '/api/zonas') return _ok(_zonas);
    if (r.method == 'POST' && ruta == '/api/reportes') {
      return _autorizado(r) ? _ok({}, 201) : _error(401);
    }
    final estado = RegExp(r'^/api/reportes/(\d+)/estado$').firstMatch(ruta);
    if (r.method == 'PATCH' && estado != null) {
      if (!_autorizado(r)) return _error(401);
      final id = int.parse(estado.group(1)!);
      _reportes.firstWhere((x) => x['id'] == id)['estado'] = cuerpo['estado'];
      return _ok({});
    }
    return _error(404);
  }
}

// ─────────────────────── Utilidades ───────────────────────

// La mascota del encabezado se anima sin fin, así que se avanza el reloj
// con pump(duración) en lugar de pumpAndSettle().
Future<void> avanzar(WidgetTester tester, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tamano(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

BackendFalso usarBackendFalso() {
  final backend = BackendFalso();
  crearApiService = () => ApiService(
    baseUrl: 'http://prueba/api',
    client: MockClient(backend.responder),
  );
  addTearDown(() => crearApiService = () => ApiService());
  return backend;
}

Future<void> iniciarSesion(
  WidgetTester tester, {
  required bool panel,
  required String usuario,
  required String contrasena,
}) async {
  await tester.pumpWidget(
    panel ? const CuidAguaAdminApp() : const CuidAguaCiudadanoApp(),
  );
  await avanzar(tester, 300);
  await tester.enterText(find.byType(TextFormField).at(0), usuario);
  await tester.enterText(find.byType(TextFormField).at(1), contrasena);
  await tester.tap(find.text(panel ? 'Entrar al panel' : 'Entrar'));
  await avanzar(tester, 1500);
}

// ─────────────────────── Pruebas ───────────────────────

void main() {
  group('Inicio de sesión con la API', () {
    testWidgets('contraseña incorrecta muestra el error 401', (tester) async {
      await tamano(tester, const Size(390, 844));
      final backend = usarBackendFalso();
      await iniciarSesion(
        tester,
        panel: false,
        usuario: 'ciudadano1',
        contrasena: 'mala',
      );

      expect(find.text('Correo o contraseña incorrectos'), findsOneWidget);
      final login = backend.peticiones.single;
      expect(login.url.path, '/api/auth/login');
      // El rol ya no se manda: lo decide el backend.
      expect(jsonDecode(login.body), {
        'correo': 'ciudadano1',
        'contrasena': 'mala',
      });
    });

    testWidgets('la app del ciudadano rechaza cuentas del personal', (
      tester,
    ) async {
      await tamano(tester, const Size(390, 844));
      usarBackendFalso();
      await iniciarSesion(
        tester,
        panel: false,
        usuario: 'admin1',
        contrasena: 'admin123',
      );

      expect(find.textContaining('Entra desde el panel web'), findsOneWidget);
      expect(find.text('Avisos activos'), findsNothing);
    });

    testWidgets('el panel rechaza cuentas de ciudadano', (tester) async {
      await tamano(tester, const Size(1440, 900));
      usarBackendFalso();
      await iniciarSesion(
        tester,
        panel: true,
        usuario: 'ciudadano1',
        contrasena: 'ciudadano123',
      );

      expect(find.textContaining('Usa la app móvil'), findsOneWidget);
    });
  });

  testWidgets('registro manda nombre, apellidos, correo y contraseña', (
    tester,
  ) async {
    await tamano(tester, const Size(390, 844));
    final backend = usarBackendFalso();
    await tester.pumpWidget(const CuidAguaCiudadanoApp());
    await avanzar(tester, 300);
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await avanzar(tester, 600);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Nuevo');
    await tester.enterText(campos.at(1), 'Vecino López');
    await tester.enterText(campos.at(2), 'nuevo@correo.mx');
    await tester.enterText(campos.at(3), 'corta');
    await tester.enterText(campos.at(4), 'corta');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pump();
    expect(find.text('Debe tener entre 8 y 64 caracteres'), findsOneWidget);

    await tester.enterText(campos.at(3), 'contrasena123');
    await tester.enterText(campos.at(4), 'contrasena123');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await avanzar(tester, 1500);

    final registro = backend.peticiones.firstWhere(
      (r) => r.url.path == '/api/auth/registro',
    );
    expect(jsonDecode(registro.body), {
      'nombre': 'Nuevo',
      'apellidos': 'Vecino López',
      'correo': 'nuevo@correo.mx',
      'contrasena': 'contrasena123',
    });
    // Después del registro inicia sesión y entra a la app.
    expect(find.text('Avisos activos'), findsOneWidget);
  });

  for (final (nombre, size) in [
    ('celular', const Size(390, 844)),
    ('celular pequeño', const Size(360, 740)),
  ]) {
    testWidgets('ciudadano en $nombre: inicio, reportar, avisos, perfil', (
      tester,
    ) async {
      await tamano(tester, size);
      final backend = usarBackendFalso();
      await iniciarSesion(
        tester,
        panel: false,
        usuario: 'ciudadano1',
        contrasena: 'ciudadano123',
      );

      expect(find.text('Avisos activos'), findsOneWidget);
      expect(find.text('Centro · Corte programado'), findsOneWidget);

      // Formulario: validación con las reglas del backend.
      await tester.ensureVisible(find.text('Reportar ahora'));
      await tester.pump();
      await tester.tap(find.text('Reportar ahora'));
      await avanzar(tester, 800);
      expect(find.text('Nuevo reporte'), findsOneWidget);
      await tester.ensureVisible(find.text('Enviar reporte'));
      await tester.tap(find.text('Enviar reporte'));
      await tester.pump();
      expect(find.text('Selecciona un tipo de problema'), findsOneWidget);
      expect(
        find.text('Describe el problema (mínimo 10 caracteres)'),
        findsOneWidget,
      );
      expect(find.text('Indica la zona del problema'), findsOneWidget);

      // Llenar y enviar: POST /api/reportes con token.
      await tester.tap(find.text('Fuga de agua').last);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Fuga frente a la tienda desde la mañana',
      );
      await tester.ensureVisible(find.text('Zona'));
      await tester.tap(find.text('Zona'));
      await avanzar(tester, 400);
      await tester.tap(find.text('Las Flores').last);
      await avanzar(tester, 400);
      await tester.ensureVisible(find.text('Enviar reporte'));
      await tester.tap(find.text('Enviar reporte'));
      await avanzar(tester, 1500);

      final envio = backend.peticiones.firstWhere(
        (r) => r.method == 'POST' && r.url.path == '/api/reportes',
      );
      expect(envio.headers['Authorization'], 'Bearer token-ciudadano1');
      expect(jsonDecode(envio.body), {
        'descripcion': 'Fuga frente a la tienda desde la mañana',
        'categoria': 'fuga',
        'zonaId': 2,
      });

      await tester.tap(find.text('Avisos').last);
      await avanzar(tester, 300);
      await tester.tap(find.text('Todas'));
      await avanzar(tester, 300);
      expect(find.text('Servicio restablecido'), findsOneWidget);

      await tester.tap(find.text('Reportes').last);
      await avanzar(tester, 300);
      expect(find.textContaining('Activos ('), findsOneWidget);

      await tester.tap(find.text('Perfil'));
      await avanzar(tester, 300);
      expect(find.text('Ana Ciudadana'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    });
  }

  for (final (nombre, size) in [
    ('escritorio', const Size(1440, 900)),
    ('ventana angosta', const Size(800, 900)),
  ]) {
    testWidgets('panel en $nombre: indicadores, cambio de estado y avisos', (
      tester,
    ) async {
      await tamano(tester, size);
      final backend = usarBackendFalso();
      await iniciarSesion(
        tester,
        panel: true,
        usuario: 'admin1',
        contrasena: 'admin123',
      );

      expect(find.text('Reportes totales'), findsOneWidget);
      expect(find.text('Reportes por estado'), findsOneWidget);

      await tester.tap(find.text('Reportes').first);
      await avanzar(tester, 300);
      expect(find.text('Mostrando 3 de 3 reportes'), findsOneWidget);

      await tester.tap(find.textContaining('Pendiente (').first);
      await avanzar(tester, 300);
      expect(find.text('Mostrando 1 de 3 reportes'), findsOneWidget);

      // Detalle del reporte #8 y cambio a "En revisión".
      await tester.tap(find.text('REP-0008').first);
      await avanzar(tester, 500);
      expect(find.text('Guardar cambios'), findsOneWidget);
      final enRevision = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(ChoiceChip, 'En revisión'),
      );
      await tester.ensureVisible(enRevision);
      await tester.tap(enRevision);
      await tester.pump();
      await tester.tap(find.text('Guardar cambios'));
      await avanzar(tester, 1500);
      expect(find.text('Reporte #8 actualizado'), findsOneWidget);

      final patch = backend.peticiones.firstWhere(
        (r) => r.method == 'PATCH',
      );
      expect(patch.url.path, '/api/reportes/8/estado');
      expect(patch.headers['Authorization'], 'Bearer token-admin1');
      expect(jsonDecode(patch.body), {'estado': 'en_revision'});

      await tester.tap(find.text('Avisos').first);
      await avanzar(tester, 300);
      await tester.tap(find.text('Nuevo aviso'));
      await avanzar(tester, 500);
      await tester.tap(find.text('Publicar'));
      await tester.pump();
      expect(find.text('Campo obligatorio'), findsWidgets);
    });
  }
}
