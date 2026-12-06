import 'dart:convert';

import 'package:cuidagua_app/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiService servicio(MockClientHandler handler) =>
    ApiService(baseUrl: 'http://prueba/api', client: MockClient(handler));

http.Response sesion(String token, [int codigo = 200]) => http.Response(
    jsonEncode({
      'datos': {'accessToken': token, 'refreshToken': 'ref'}
    }),
    codigo);

void main() {
  setUp(Sesion.cerrar);

  test('login guarda los tokens', () async {
    await servicio((_) async => sesion('abc')).login('a@b.mx', 'clave1');
    expect(Sesion.accessToken, 'abc');
    expect(Sesion.refreshToken, 'ref');
  });

  test('registro exitoso guarda la sesion', () async {
    final api = servicio((_) async => sesion('nuevo', 201));
    await api.registrar(
        nombre: 'Ana', apellidos: 'Lopez', correo: 'a@b.mx', contrasena: '123456');
    expect(Sesion.accessToken, 'nuevo');
  });

  test('registro con correo repetido dice el motivo', () async {
    final api = servicio((_) async => http.Response(
        jsonEncode({
          'errores': {'correo': 'Ya existe una cuenta'}
        }),
        409));
    await expectLater(
      api.registrar(
          nombre: 'Ana', apellidos: 'Lopez', correo: 'a@b.mx', contrasena: '123456'),
      throwsA(isA<ApiException>()
          .having((e) => e.codigo, 'codigo', 409)
          .having((e) => e.mensaje, 'mensaje', 'Ya existe una cuenta')),
    );
  });

  test('envio fallido devuelve false', () async {
    final api = servicio((_) async => http.Response('error', 500));
    expect(await api.enviarReporte('Fuga', 'fuga', 1, 'abc'), isFalse);
  });

  test('con token vencido renueva y reintenta', () async {
    Sesion.accessToken = 'viejo';
    Sesion.refreshToken = 'ref';
    final api = servicio((req) async {
      if (req.url.path.endsWith('/auth/refresh')) return sesion('nuevo');
      final vigente = req.headers['Authorization'] == 'Bearer nuevo';
      return http.Response('{}', vigente ? 201 : 401);
    });
    expect(await api.enviarReporte('Fuga', 'fuga', 1, 'viejo'), isTrue);
  });

  test('si el refresh vence se cierra la sesion', () async {
    Sesion.accessToken = 'viejo';
    Sesion.refreshToken = 'ref';
    final api = servicio((_) async => http.Response('{}', 401));
    await expectLater(api.consultarMisReportes(), throwsA(isA<ApiException>()));
    expect(Sesion.activa, isFalse);
  });

  test('mis reportes usa la ruta mios y lee la descripcion', () async {
    Sesion.accessToken = 'abc';
    final api = servicio((req) async {
      expect(req.url.path, '/api/reportes/mios');
      expect(req.headers['Authorization'], 'Bearer abc');
      return http.Response(
          jsonEncode({
            'datos': [
              {'id': 1, 'descripcion': 'Fuga', 'fechaCreacion': '2026-12-03T10:00:00'}
            ]
          }),
          200);
    });
    final reporte = (await api.consultarMisReportes()).single;
    expect(reporte.descripcion, 'Fuga');
    expect(reporte.fechaCreacion, '2026-12-03T10:00:00');
  });

  test('crear y eliminar aviso mandan el token', () async {
    Sesion.accessToken = 'abc';
    final metodos = <String>[];
    final api = servicio((req) async {
      expect(req.headers['Authorization'], 'Bearer abc');
      metodos.add(req.method);
      return http.Response('{}', req.method == 'POST' ? 201 : 200);
    });
    await api.crearAviso(
        titulo: 'Corte programado',
        mensaje: 'Mantenimiento de la red',
        tipo: 'corte',
        fechaRestablecimiento: DateTime(2027));
    await api.eliminarAviso(1);
    expect(metodos, ['POST', 'DELETE']);
  });

  test('login extrae el usuario de datos', () async {
    final api = servicio((_) async => http.Response(
        jsonEncode({
          'datos': {
            'accessToken': 'abc',
            'usuario': {'nombre': 'Ana', 'rol': 'ciudadano'}
          }
        }),
        200));
    await api.login('a@b.mx', 'clave1');
    expect(Sesion.usuario?['nombre'], 'Ana');
  });

  test('lee reportes y avisos desde datos', () async {
    final api = servicio((req) async => http.Response(
        jsonEncode({
          'datos': [
            {'id': 5, 'titulo': 'Corte', 'mensaje': 'Aviso'}
          ]
        }),
        200));
    expect((await api.consultarReportes()).single.id, 5);
    expect((await api.obtenerAvisosSuministro()).single.titulo, 'Corte');
  });

  test('crear reporte exitoso manda el token de la sesion', () async {
    Sesion.accessToken = 'abc';
    final api = servicio((req) async {
      expect(req.headers['Authorization'], 'Bearer abc');
      return http.Response('{}', 201);
    });
    await expectLater(api.crearReporte('Fuga', 'fuga', 1), completes);
  });

  test('cambiar estado usa PATCH con token', () async {
    Sesion.accessToken = 'abc';
    final api = servicio((req) async {
      expect(req.method, 'PATCH');
      expect(req.url.path, '/api/reportes/3/estado');
      expect(req.headers['Authorization'], 'Bearer abc');
      return http.Response('{}', 200);
    });
    expect(await api.actualizarEstadoReporte(3, 'en_revision', 'abc'), isTrue);
  });

  test('un 403 informa el codigo y conserva la sesion', () async {
    Sesion.accessToken = 'abc';
    final api = servicio((_) async => http.Response('{}', 403));
    await expectLater(
      api.eliminarAviso(1),
      throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 403)),
    );
    expect(Sesion.activa, isTrue);
  });
}
