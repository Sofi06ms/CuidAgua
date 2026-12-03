import 'dart:convert';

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
}