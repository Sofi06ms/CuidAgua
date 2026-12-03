import 'package:flutter_test/flutter_test.dart';

import 'package:cuidagua_app/main.dart';

void main() {
  testWidgets('la aplicación muestra el panel principal de CuidAgua',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('CuidAgua'), findsOneWidget);
    expect(find.text('Enviar Reporte Ciudadano'), findsOneWidget);
    expect(find.text('Descripción del problema'), findsOneWidget);
    expect(find.text('Ubicación'), findsOneWidget);
    expect(find.text('Enviar Reporte'), findsOneWidget);
  });
}
