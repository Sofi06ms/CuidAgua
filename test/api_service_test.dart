import 'dart:convert';

import 'package:cuidagua_app/models/models.dart';
import 'package:cuidagua_app/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiService servicio(MockClientHandler handler) =>
    ApiService(baseUrl: 'http://prueba/api', client: MockClient(handler));

void main() {
  test('login con error 401 lanza excepcion', () async {
    final api = servicio((_) async => http.Response('no autorizado', 401));
    await expectLater(api.login('a@b.mx', 'mala'), throwsException);
  });

  test('enviarReporte manda el token Bearer', () async {
    String? autorizacion;
    final api = servicio((req) async {
      autorizacion = req.headers['Authorization'];
      return http.Response('{}', 201);
    });
    expect(await api.enviarReporte('Fuga', 'fuga', 1, 'abc'), isTrue);
    expect(autorizacion, 'Bearer abc');
  });

  test('obtenerZonas lee la llave datos', () async {
    final api = servicio((_) async => http.Response(
        jsonEncode({
          'datos': [
            {'id': 1, 'nombre': 'Centro'}
          ]
        }),
        200));
    final zonas = await api.obtenerZonas();
    expect(zonas.single.nombre, 'Centro');
  });

  test('obtenerZonas falla si el servidor falla', () async {
    final api = servicio((_) async => http.Response('error', 500));
    await expectLater(api.obtenerZonas(), throwsException);
  });

  group('integración con las interfaces', () {
    setUp(Sesion.cerrar);

    test('por defecto usa la API real en el puerto 8080', () {
      expect(ApiService().baseUrl, endsWith(':8080/api'));
    });

    test('sin servidor lanza ApiException 0, no inventa datos', () async {
      final api = servicio((_) async => throw http.ClientException('sin red'));
      await expectLater(
        api.obtenerAvisosSuministro(),
        throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 0)),
      );
    });

    test('iniciarSesion en el panel rechaza a un ciudadano', () async {
      final api = servicio((_) async => http.Response(
          jsonEncode({
            'datos': {
              'accessToken': 'abc',
              'usuario': {'id': 1, 'nombre': 'Ana', 'rol': 'ciudadano'}
            }
          }),
          200));
      await expectLater(
        api.iniciarSesion('a@b.mx', 'clave1', RolUsuario.administrador),
        throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 403)),
      );
      expect(Sesion.activa, isFalse);
    });

    test('iniciarSesion con 401 da un mensaje para mostrar', () async {
      final api = servicio((_) async => http.Response('{}', 401));
      await expectLater(
        api.iniciarSesion('a@b.mx', 'mala', RolUsuario.ciudadano),
        throwsA(isA<ApiException>()
            .having((e) => e.mensaje, 'mensaje', 'Correo o contraseña incorrectos')),
      );
    });

    test('actualizarReporte manda estado y prioridad en minúsculas', () async {
      Sesion.accessToken = 'abc';
      late http.Request peticion;
      final api = servicio((req) async {
        peticion = req;
        return http.Response('{}', 200);
      });
      await api.actualizarReporte(4,
          estado: EstadoReporte.enProceso, prioridad: Prioridad.alta);
      expect(peticion.method, 'PATCH');
      expect(peticion.url.path, '/api/reportes/4');
      expect(jsonDecode(peticion.body),
          {'estado': 'en_proceso', 'prioridad': 'alta'});
    });

    test('actualizarReporte informa el motivo de un 409', () async {
      Sesion.accessToken = 'abc';
      final api = servicio((_) async => http.Response(
          jsonEncode({'mensaje': 'No se puede cambiar de resuelto'}), 409));
      await expectLater(
        api.actualizarReporte(4, estado: EstadoReporte.pendiente),
        throwsA(isA<ApiException>()
            .having((e) => e.mensaje, 'mensaje', 'No se puede cambiar de resuelto')),
      );
    });

    test('crearAviso del panel manda horario y colonia', () async {
      Sesion.accessToken = 'abc';
      late Map<String, dynamic> cuerpo;
      final api = servicio((req) async {
        cuerpo = jsonDecode(req.body);
        return http.Response('{}', 201);
      });
      await api.crearAviso(
        titulo: 'Corte programado',
        mensaje: 'Sustitución de válvula',
        tipo: TipoAviso.corte.valorApi,
        horario: 'Jue 20 nov · 08:00 – 14:00',
        colonia: 'Centro',
      );
      expect(cuerpo, {
        'titulo': 'Corte programado',
        'mensaje': 'Sustitución de válvula',
        'tipo': 'corte',
        'colonia': 'Centro',
        'horario': 'Jue 20 nov · 08:00 – 14:00',
      });
    });

    test('registrarCiudadano manda la colonia y devuelve el usuario', () async {
      late Map<String, dynamic> cuerpo;
      final api = servicio((req) async {
        cuerpo = jsonDecode(req.body);
        // El backend responde en UTF-8; sin charset, http.Response usaría latin1.
        return http.Response.bytes(
            utf8.encode(jsonEncode({
              'datos': {
                'accessToken': 'abc',
                'refreshToken': 'ref',
                'usuario': {
                  'id': 9,
                  'nombre': 'Ana López',
                  'rol': 'ciudadano',
                  'colonia': 'Jardines'
                }
              }
            })),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });
      final usuario = await api.registrarCiudadano(
          nombre: 'Ana López',
          correo: 'ana@b.mx',
          colonia: 'Jardines',
          contrasena: 'secreta1');
      expect(cuerpo, {
        'nombre': 'Ana López',
        'correo': 'ana@b.mx',
        'contrasena': 'secreta1',
        'colonia': 'Jardines',
      });
      expect(usuario.colonia, 'Jardines');
      expect(Sesion.accessToken, 'abc');
    });
  });
}
