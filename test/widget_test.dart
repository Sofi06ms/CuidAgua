import 'package:flutter_test/flutter_test.dart';

import 'package:cuidagua_app/models/models.dart';

void main() {
  group('Modelos de la API', () {
    test('Reporte.fromJson convierte campos y valores numéricos', () {
      final reporte = Reporte.fromJson({
        'id': 12,
        'descripcion': 'Fuga de agua',
        'ubicacion': 'Colonia Centro',
        'fecha': '2026-12-03',
      });

      expect(reporte.id, 12);
      expect(reporte.descripcion, 'Fuga de agua');
      expect(reporte.ubicacion, 'Colonia Centro');
      expect(reporte.fecha, '2026-12-03');
    });

    test('AvisoSuministro.fromJson convierte los datos del aviso', () {
      final aviso = AvisoSuministro.fromJson({
        'id': '7',
        'titulo': 'Corte programado',
        'detalle': 'Mantenimiento de la red',
        'coloniaAfectada': 'Las Flores',
      });

      expect(aviso.id, 7);
      expect(aviso.titulo, 'Corte programado');
      expect(aviso.detalle, 'Mantenimiento de la red');
      expect(aviso.coloniaAfectada, 'Las Flores');
    });

    test('los modelos aplican valores seguros cuando faltan campos', () {
      final reporte = Reporte.fromJson({});
      final aviso = AvisoSuministro.fromJson({});

      expect(reporte.id, 0);
      expect(reporte.descripcion, 'Sin descripción');
      expect(aviso.id, 0);
      expect(aviso.titulo, 'Sin título');
      expect(aviso.coloniaAfectada, 'General');
    });
  });
}
