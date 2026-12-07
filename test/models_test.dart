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
      'fecha': '2026-12-03',
    });
    expect(reporte.id, 12);
    expect(reporte.folio, 'CA-2026-000012');
    expect(reporte.zonaNombre, 'Zona Centro');
    expect(reporte.tipo, TipoProblema.fuga);
    expect(reporte.fecha, '2026-12-03');
    // La consulta pública no trae descripción ni ciudadano.
    expect(reporte.descripcion, 'Sin descripción');
    expect(reporte.ciudadano, 'Anónimo');
  });

  test('Reporte lee los valores en minúsculas del backend', () {
    final reporte = Reporte.fromJson({
      'id': '5',
      'descripcion': 'Presión muy baja',
      'categoria': 'falta_suministro',
      'estado': 'en_proceso',
      'prioridad': 'alta',
      'colonia': 'San Rafael',
      'ubicacion': 'Calle Pino #33',
      'ciudadano': 'Ana López',
      'fechaCreacion': '2026-11-14T09:30:00',
    });
    expect(reporte.id, 5);
    expect(reporte.tipo, TipoProblema.sinSuministro);
    expect(reporte.estado, EstadoReporte.enProceso);
    expect(reporte.prioridad, Prioridad.alta);
    expect(reporte.colonia, 'San Rafael');
    expect(reporte.ubicacion, 'Calle Pino #33');
    expect(reporte.ciudadano, 'Ana López');
    expect(reporte.fecha, '2026-11-14');
  });

  test('Reporte reconoce tuberia_danada y rechazado', () {
    final reporte = Reporte.fromJson({
      'categoria': 'tuberia_danada',
      'estado': 'rechazado',
    });
    expect(reporte.tipo, TipoProblema.tuberiaDanada);
    expect(reporte.estado, EstadoReporte.rechazado);
    expect(reporte.estado.esFinal, isTrue);
  });

  test('los valores que se envían coinciden con el backend', () {
    expect(EstadoReporte.enRevision.valorApi, 'en_revision');
    expect(TipoProblema.aguaTurbia.valorApi, 'agua_turbia');
    expect(TipoProblema.sinSuministro.valorApi, 'falta_suministro');
    expect(TipoAviso.restablecido.valorApi, 'restablecimiento');
    expect(TipoAviso.bajaPresion.valorApi, 'baja_presion');
    expect(Prioridad.media.valorApi, 'media');
  });

  test('el flujo de estados es el mismo que el del backend', () {
    expect(EstadoReporte.pendiente.puedeCambiarA(EstadoReporte.resuelto), isTrue);
    expect(EstadoReporte.enProceso.puedeCambiarA(EstadoReporte.enRevision),
        isFalse);
    expect(EstadoReporte.resuelto.puedeCambiarA(EstadoReporte.enProceso),
        isFalse);
    // El panel no ofrece "rechazado" porque la API pide una observación.
    expect(
        EstadoReporte.rechazado.seleccionableDesde(EstadoReporte.pendiente),
        isFalse);
  });

  test('AvisoSuministro lee tipo, colonia y zona', () {
    final aviso = AvisoSuministro.fromJson({
      'id': 7,
      'titulo': 'Corte programado',
      'mensaje': 'Mantenimiento de la red',
      'tipo': 'restablecimiento',
      'zona': {'id': 2, 'nombre': 'Zona Centro'},
      'colonia': 'Las Flores',
      'horario': 'Hasta el 25 nov 18:00',
    });
    expect(aviso.tipo, TipoAviso.restablecido);
    expect(aviso.detalle, 'Mantenimiento de la red');
    expect(aviso.coloniaAfectada, 'Las Flores');
    expect(aviso.zonaId, 2);
    expect(aviso.zonaNombre, 'Zona Centro');
    expect(aviso.horario, 'Hasta el 25 nov 18:00');
  });

  test('Usuario lee el rol en minúsculas', () {
    expect(Usuario.fromJson({'rol': 'administrador'}).esAdmin, isTrue);
    expect(Usuario.fromJson({'rol': 'personal'}).accedePanel, isTrue);
    final ciudadano = Usuario.fromJson({
      'id': 3,
      'nombre': 'María González',
      'rol': 'ciudadano',
      'colonia': 'Centro',
      'coloniaId': 1,
    });
    expect(ciudadano.accedePanel, isFalse);
    expect(ciudadano.colonia, 'Centro');
    expect(ciudadano.coloniaId, 1);
    expect(ciudadano.iniciales, 'MG');
  });

  test('los modelos toleran campos faltantes', () {
    final reporte = Reporte.fromJson({});
    final aviso = AvisoSuministro.fromJson({});
    expect(reporte.id, 0);
    expect(reporte.estado, EstadoReporte.pendiente);
    expect(aviso.titulo, 'Sin título');
    expect(aviso.coloniaAfectada, 'General');
    expect(Usuario.fromJson({}).colonia, 'Sin colonia');
  });
}
