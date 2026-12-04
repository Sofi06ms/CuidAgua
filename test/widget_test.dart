import 'dart:convert';

import 'package:cuidagua_app/screens/dashboard_screen.dart';
import 'package:cuidagua_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

bool fallanZonas = false;

Future<http.Response> backend(http.Request req) async {
  Object datos = [];
  if (req.url.path.endsWith('/auth/login')) {
    datos = {'accessToken': 'abc', 'refreshToken': 'ref'};
  } else if (req.url.path.endsWith('/zonas')) {
    if (fallanZonas) return http.Response('error', 500);
    datos = [
      {'id': 1, 'nombre': 'Centro'}
    ];
  }
  return http.Response(jsonEncode({'datos': datos}), 200);
}

Future<void> abrir(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: DashboardScreen(
      api: ApiService(
          baseUrl: 'http://prueba/api', client: MockClient(backend)),
      recordarSesion: false,
    ),
  ));
  await tester.pumpAndSettle();
}

bool puedeEnviar(WidgetTester tester) =>
    tester.widget<ButtonStyleButton>(find.byKey(const Key('enviar'))).enabled;

void main() {
  setUp(() {
    Sesion.cerrar();
    fallanZonas = false;
  });

  testWidgets('iniciar y cerrar sesion', (tester) async {
    await abrir(tester);
    expect(find.byKey(const Key('enviar')), findsNothing);

    await tester.enterText(find.byKey(const Key('correo')), 'a@b.mx');
    await tester.enterText(find.byKey(const Key('contrasena')), 'clave1');
    await tester.tap(find.byKey(const Key('entrar')));
    await tester.pumpAndSettle();
    expect(puedeEnviar(tester), isTrue);

    await tester.tap(find.byKey(const Key('salir')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entrar')), findsOneWidget);
  });

  testWidgets('permite reintentar las zonas', (tester) async {
    Sesion.accessToken = 'abc';
    fallanZonas = true;
    await abrir(tester);
    expect(puedeEnviar(tester), isFalse);

    fallanZonas = false;
    await tester.tap(find.byKey(const Key('reintentar')));
    await tester.pumpAndSettle();
    expect(puedeEnviar(tester), isTrue);
  });
}
