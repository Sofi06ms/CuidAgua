import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:cuidagua_app/main.dart';
import 'package:cuidagua_app/main_admin.dart';
import 'package:cuidagua_app/services/api_service.dart';

/// Backend falso con el mismo formato que la API (PR #20):
/// `{ "exito": true, "mensaje": "...", "datos": ... }` y valores en minúsculas.
class BackendFalso {
  final peticiones = <http.Request>[];

  final reportes = <Map<String, dynamic>>[
    _reporte(8, 'Fuga constante frente a la escuela', 'fuga', 'pendiente',
        'alta', 'Centro', 'María González'),
    _reporte(7, 'Llevamos dos días sin agua', 'falta_suministro',
        'en_revision', 'alta', 'Las Flores', 'José Ramírez'),
    _reporte(6, 'El agua sale color café', 'agua_turbia', 'en_proceso',
        'media', 'Centro', 'María González'),
    _reporte(3, 'Tubería rota en banqueta', 'tuberia_danada', 'resuelto',
        'alta', 'San Rafael', 'María González'),
  ];

  final avisos = <Map<String, dynamic>>[
    {
      'id': 3,
      'titulo': 'Corte programado',
      'mensaje': 'Sustitución de válvula en la red principal.',
      'detalle': 'Sustitución de válvula en la red principal.',
      'tipo': 'corte',
      'colonia': 'Centro',
      'coloniaAfectada': 'Centro',
      'zona': {'id': 1, 'nombre': 'Zona Centro'},
      'horario': 'Jue 20 nov · 08:00 – 14:00',
    },
    {
      'id': 1,
      'titulo': 'Servicio restablecido',
      'mensaje': 'Se concluyó el mantenimiento del tanque.',
      'detalle': 'Se concluyó el mantenimiento del tanque.',
      'tipo': 'restablecimiento',
      'colonia': 'San Rafael',
      'coloniaAfectada': 'San Rafael',
      'horario': 'Desde ayer 19:30',
    },
  ];

  static Map<String, dynamic> _reporte(int id, String descripcion,
          String categoria, String estado, String prioridad, String colonia,
          String ciudadano) =>
      {
        'id': id,
        'folio': 'CA-2026-${id.toString().padLeft(6, '0')}',
        'categoria': categoria,
        'tipo': categoria,
        'descripcion': descripcion,
        'zona': {'id': 1, 'nombre': 'Zona Centro'},
        'estado': estado,
        'prioridad': prioridad,
        'colonia': colonia,
        'ubicacion': 'Calle $id',
        'ciudadano': ciudadano,
        'usuario': ciudadano,
        'fecha': '2026-11-${10 + id}',
        'fechaCreacion': '2026-11-${10 + id}T10:00:00',
      };

  static Map<String, dynamic> _sesion(Map<String, dynamic> usuario) => {
        'accessToken': 'token-${usuario['rol']}',
        'tipoToken': 'Bearer',
        'refreshToken': 'refresh',
        'usuario': usuario,
      };

  http.Response _ok(Object? datos, [int codigo = 200]) => http.Response(
        jsonEncode({'exito': true, 'mensaje': 'ok', 'datos': datos}),
        codigo,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  Future<http.Response> responder(http.Request req) async {
    peticiones.add(req);
    final ruta = req.url.path.replaceFirst('/api/', '');
    final cuerpo = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body);

    switch ((req.method, ruta)) {
      case ('POST', 'auth/login'):
        final correo = cuerpo['correo'] as String;
        final admin = correo.startsWith('admin');
        return _ok(_sesion({
          'id': admin ? 100 : 1,
          'nombre': admin ? 'Laura Méndez' : 'María González',
          'correo': correo,
          'rol': admin ? 'administrador' : 'ciudadano',
          'coloniaId': admin ? null : 1,
          'colonia': admin ? null : 'Centro',
        }));
      case ('POST', 'auth/registro'):
        return _ok(
          _sesion({
            'id': 200,
            'nombre': cuerpo['nombre'],
            'correo': cuerpo['correo'],
            'rol': 'ciudadano',
            'colonia': cuerpo['colonia'],
          }),
          201,
        );
      case ('GET', 'reportes'):
        return _ok(reportes);
      case ('GET', 'reportes/mios'):
        return _ok(reportes
            .where((r) => r['ciudadano'] == 'María González')
            .toList());
      case ('POST', 'reportes'):
        return _ok({'id': 99}, 201);
      case ('GET', 'avisos'):
        return _ok(avisos);
      case ('POST', 'avisos'):
        return _ok({'id': 10}, 201);
    }
    if (req.method == 'PATCH' && ruta.startsWith('reportes/')) {
      final id = int.parse(ruta.split('/')[1]);
      final r = reportes.firstWhere((x) => x['id'] == id);
      if (cuerpo['estado'] != null) r['estado'] = cuerpo['estado'];
      if (cuerpo['prioridad'] != null) r['prioridad'] = cuerpo['prioridad'];
      return _ok(r);
    }
    return http.Response('{"exito":false,"mensaje":"No encontrado"}', 404);
  }

  ApiService api() =>
      ApiService(baseUrl: 'http://prueba/api', client: MockClient(responder));

  Map<String, dynamic> cuerpoDe(String metodo, String ruta) => jsonDecode(
        peticiones
            .lastWhere((r) => r.method == metodo && r.url.path == '/api/$ruta')
            .body,
      );
}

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

Future<void> abrir(WidgetTester tester, BackendFalso backend,
    {required bool admin}) async {
  final api = backend.api();
  await tester.pumpWidget(admin
      ? CuidAguaAdminApp(api: api, recordarSesion: false)
      : CuidAguaCiudadanoApp(api: api, recordarSesion: false));
  await avanzar(tester, 300);
}

Future<void> entrar(WidgetTester tester, BackendFalso backend,
    {required bool admin, String? correo}) async {
  await abrir(tester, backend, admin: admin);
  final campos = find.byType(TextFormField);
  await tester.enterText(
      campos.at(0), correo ?? (admin ? 'admin@cuidagua.mx' : 'maria@correo.mx'));
  await tester.enterText(campos.at(1), 'secreta1');
  await tester.tap(find.text(admin ? 'Entrar al panel' : 'Entrar'));
  await avanzar(tester, 2500);
}

void main() {
  setUp(() {
    Sesion.cerrar();
    Sesion.alCambiar = null;
  });

  // App móvil del ciudadano: tamaños de teléfono.
  for (final (nombre, size) in [
    ('celular', const Size(390, 844)),
    ('celular pequeño', const Size(360, 740)),
  ]) {
    group('App ciudadano en $nombre', () {
      testWidgets('ciudadano: inicio, reportar, avisos, reportes, perfil', (
        tester,
      ) async {
        await tamano(tester, size);
        final backend = BackendFalso();
        await entrar(tester, backend, admin: false);

        // Inicio de sesión real: credenciales al endpoint y token guardado.
        expect(backend.cuerpoDe('POST', 'auth/login')['correo'],
            'maria@correo.mx');
        expect(Sesion.accessToken, 'token-ciudadano');

        expect(find.text('Avisos activos'), findsOneWidget);
        expect(find.text('Col. Centro · Corte programado'), findsOneWidget);
        expect(find.text('Corte programado'), findsWidgets);

        // Formulario: validación de campos obligatorios.
        await tester.ensureVisible(find.text('Reportar ahora'));
        await tester.pump();
        await tester.tap(find.text('Reportar ahora'));
        await avanzar(tester, 600);
        expect(find.text('Nuevo reporte'), findsOneWidget);
        await tester.ensureVisible(find.text('Enviar reporte'));
        await tester.tap(find.text('Enviar reporte'));
        await tester.pump();
        expect(find.text('Selecciona un tipo de problema'), findsOneWidget);
        expect(find.text('Indica la ubicación del problema'), findsOneWidget);
        await tester.tapAt(const Offset(5, 5)); // cerrar hoja
        await avanzar(tester, 600);

        await tester.tap(find.text('Avisos').last);
        await avanzar(tester, 300);
        await tester.tap(find.text('Todas'));
        await avanzar(tester, 300);
        expect(find.text('Servicio restablecido'), findsOneWidget);

        // Mis reportes viene de GET /reportes/mios con el token.
        await tester.tap(find.text('Mis reportes').last);
        await avanzar(tester, 300);
        expect(find.text('Activos (2)'), findsOneWidget);
        final mios = backend.peticiones
            .lastWhere((r) => r.url.path == '/api/reportes/mios');
        expect(mios.headers['Authorization'], 'Bearer token-ciudadano');

        await tester.tap(find.text('Perfil'));
        await avanzar(tester, 300);
        expect(find.text('Cerrar sesión'), findsOneWidget);
      });
    });
  }

  testWidgets('ciudadano: enviar un reporte manda la categoría de la API', (
    tester,
  ) async {
    await tamano(tester, const Size(390, 844));
    final backend = BackendFalso();
    await entrar(tester, backend, admin: false);

    await tester.ensureVisible(find.text('Reportar ahora'));
    await tester.pump();
    await tester.tap(find.text('Reportar ahora'));
    await avanzar(tester, 600);
    await tester.tap(find.text('Agua turbia').last);
    await tester.pump();
    final ubicacion = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(ubicacion.last, 'Calle Pino #33');
    await tester.ensureVisible(find.text('Enviar reporte'));
    await tester.tap(find.text('Enviar reporte'));
    await avanzar(tester, 1500);

    final cuerpo = backend.cuerpoDe('POST', 'reportes');
    expect(cuerpo['categoria'], 'agua_turbia');
    expect(cuerpo['colonia'], 'Centro');
    expect(cuerpo['ubicacion'], 'Calle Pino #33');
  });

  testWidgets('crear cuenta usa el registro de la API e inicia sesión', (
    tester,
  ) async {
    await tamano(tester, const Size(390, 844));
    final backend = BackendFalso();
    await abrir(tester, backend, admin: false);

    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await avanzar(tester, 600);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Ana López Pérez');
    await tester.enterText(campos.at(1), 'ana@correo.mx');
    await tester.enterText(campos.at(2), 'secreta1');
    await tester.enterText(campos.at(3), 'secreta1');
    final crear = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(crear);
    await tester.tap(crear);
    await avanzar(tester, 2500);

    final cuerpo = backend.cuerpoDe('POST', 'auth/registro');
    expect(cuerpo['nombre'], 'Ana López Pérez');
    expect(cuerpo['correo'], 'ana@correo.mx');
    expect(cuerpo['contrasena'], 'secreta1');
    expect(cuerpo['colonia'], 'Centro');
    expect(cuerpo.containsKey('rol'), isFalse);
    expect(Sesion.accessToken, 'token-ciudadano');
    expect(find.text('Avisos activos'), findsOneWidget);
  });

  testWidgets('el panel rechaza cuentas de ciudadano', (tester) async {
    await tamano(tester, const Size(1440, 900));
    final backend = BackendFalso();
    await entrar(tester, backend,
        admin: true, correo: 'maria@correo.mx');

    expect(find.text('Esta cuenta no tiene acceso al panel administrativo'),
        findsOneWidget);
    expect(Sesion.activa, isFalse);
  });

  // Panel web del administrador: escritorio y ventana angosta.
  for (final (nombre, size) in [
    ('escritorio', const Size(1440, 900)),
    ('ventana angosta', const Size(800, 900)),
  ]) {
    group('Panel admin en $nombre', () {
      testWidgets('administrador: panel, reportes y avisos', (tester) async {
        await tamano(tester, size);
        final backend = BackendFalso();
        await entrar(tester, backend, admin: true);

        expect(find.text('Reportes totales'), findsOneWidget);
        expect(find.text('Reportes por estado'), findsOneWidget);

        await tester.tap(find.text('Reportes').first);
        await avanzar(tester, 300);
        expect(find.text('Mostrando 4 de 4 reportes'), findsOneWidget);

        await tester.tap(find.textContaining('Pendiente (').first);
        await avanzar(tester, 300);
        expect(find.text('Mostrando 1 de 4 reportes'), findsOneWidget);
        await tester.tap(find.textContaining('Todos (').first);
        await avanzar(tester, 300);

        // Abrir detalle y pasar el reporte pendiente a "En revisión".
        await tester.ensureVisible(find.textContaining('Fuga constante').first);
        await tester.pump();
        await Scrollable.ensureVisible(
          tester.element(find.textContaining('Fuga constante').first),
          alignment: 0.4,
        );
        await avanzar(tester, 300);
        await tester.tap(find.textContaining('Fuga constante').first);
        await avanzar(tester, 500);
        expect(find.text('Guardar cambios'), findsOneWidget);
        final revision = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ChoiceChip, 'En revisión'),
        );
        await tester.ensureVisible(revision);
        await tester.tap(revision);
        await tester.pump();
        await tester.tap(find.text('Guardar cambios'));
        await avanzar(tester, 2000);
        expect(find.text('Reporte #8 actualizado'), findsOneWidget);

        final patch = backend.peticiones
            .lastWhere((r) => r.method == 'PATCH');
        expect(patch.url.path, '/api/reportes/8');
        expect(patch.headers['Authorization'], 'Bearer token-administrador');
        expect(jsonDecode(patch.body), {'estado': 'en_revision'});

        await tester.tap(find.text('Avisos').first);
        await avanzar(tester, 300);
        await tester.tap(find.text('Nuevo aviso'));
        await avanzar(tester, 500);
        await tester.tap(find.text('Publicar'));
        await tester.pump();
        expect(find.text('Campo obligatorio'), findsWidgets);
      });
    });
  }
}
