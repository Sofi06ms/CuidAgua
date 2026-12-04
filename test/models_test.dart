import 'package:cuidagua_app/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Reporte lee la respuesta publica de la API', () {
    final reporte = Reporte.fromJson({
      'id': 12,
      'folio': 'CA-2026-000012',
      'categoria': 'fuga',
      'zona': {'id': 2, 'nombre': 'Zona Centro'},
      'estado': 'pendiente',
    });
    expect(reporte.id, 12);
    expect(reporte.zonaNombre, 'Zona Centro');
    expect(reporte.descripcion, isNull);
  });

  test('AvisoSuministro lee tipo y nombre de zona', () {
    final aviso = AvisoSuministro.fromJson({
      'id': 7,
      'titulo': 'Corte programado',
      'mensaje': 'Mantenimiento de la red',
      'tipo': 'corte',
      'zona': {'id': 2, 'nombre': 'Zona Centro'},
    });
    expect(aviso.tipoApi, 'corte');
    expect(aviso.zonaId, 2);
    expect(aviso.zonaNombre, 'Zona Centro');
  });

  test('los modelos toleran campos faltantes', () {
    expect(Reporte.fromJson({}).id, 0);
    expect(AvisoSuministro.fromJson({}).titulo, 'Sin título');
  });
}
