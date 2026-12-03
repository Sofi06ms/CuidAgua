import 'package:flutter/material.dart';

import 'models.dart';

/// Capa visual de las pantallas.
///
/// `models.dart` y `api_service.dart` pertenecen a la integración con la API
/// (PR #20). Aquí solo se traducen esos datos a lo que muestran las
/// pantallas (etiquetas, íconos y colores), sin modificar esos archivos.

// ───────────────────────────── SESIÓN ─────────────────────────────

/// Roles que devuelve el backend en `datos.usuario.rol`.
enum RolUsuario {
  ciudadano,
  personal,
  administrador;

  static RolUsuario desdeTexto(String? valor) => switch (valor?.toLowerCase()) {
    'administrador' => RolUsuario.administrador,
    'personal' => RolUsuario.personal,
    _ => RolUsuario.ciudadano,
  };

  /// Personal y administradores entran al panel web.
  bool get usaPanel => this != RolUsuario.ciudadano;
}

/// Usuario con sesión iniciada: datos de `datos.usuario` y los tokens.
class SesionUsuario {
  final int id;
  final String nombre;
  final String correo;
  final RolUsuario rol;
  final String accessToken;
  final String? refreshToken;

  const SesionUsuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.accessToken,
    this.refreshToken,
  });

  /// Construye la sesión con lo que devuelve `ApiService.login`
  /// (`{ accessToken, refreshToken, usuario: { id, nombre, correo, rol } }`).
  factory SesionUsuario.desdeLogin(Map<String, dynamic> datos) {
    final usuario = Map<String, dynamic>.from(
      (datos['usuario'] as Map?) ?? const {},
    );
    return SesionUsuario(
      id: int.tryParse(usuario['id']?.toString() ?? '') ?? 0,
      nombre: usuario['nombre']?.toString() ?? 'Usuario',
      correo: usuario['correo']?.toString() ?? '',
      rol: RolUsuario.desdeTexto(usuario['rol']?.toString()),
      accessToken: datos['accessToken']?.toString() ?? '',
      refreshToken: datos['refreshToken']?.toString(),
    );
  }

  bool get usaPanel => rol.usaPanel;

  String get iniciales {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    return partes
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0])
        .join()
        .toUpperCase();
  }
}

// ───────────────────────────── ZONAS ─────────────────────────────

/// Nombres de las zonas (GET /api/zonas) para mostrar el nombre de la zona
/// de un aviso, que solo trae `zonaId`.
class ZonasCache {
  ZonasCache._();

  static final Map<int, Zona> _zonas = {};

  static void guardar(List<Zona> zonas) {
    for (final z in zonas) {
      _zonas[z.id] = z;
    }
  }

  static List<Zona> get todas => _zonas.values.toList();

  static String? nombre(int? id) => id == null ? null : _zonas[id]?.nombre;
}

// ───────────────────────────── REPORTES ─────────────────────────────

/// Estados de `EstadoReporte` del backend.
enum EstadoReporte {
  pendiente('Pendiente', Icons.schedule_rounded, Color(0xFF8A6D00)),
  enRevision('En revisión', Icons.manage_search_rounded, Color(0xFF6A4BC4)),
  enProceso('En proceso', Icons.construction_rounded, Color(0xFF0077B6)),
  resuelto('Resuelto', Icons.check_circle_rounded, Color(0xFF2E7D32)),
  rechazado('Rechazado', Icons.cancel_rounded, Color(0xFFC62828));

  final String etiqueta;
  final IconData icono;
  final Color color;

  const EstadoReporte(this.etiqueta, this.icono, this.color);

  /// Valor que usa la API (`pendiente`, `en_revision`, …).
  String get valorApi => switch (this) {
    EstadoReporte.pendiente => 'pendiente',
    EstadoReporte.enRevision => 'en_revision',
    EstadoReporte.enProceso => 'en_proceso',
    EstadoReporte.resuelto => 'resuelto',
    EstadoReporte.rechazado => 'rechazado',
  };

  static EstadoReporte desdeTexto(String? valor) =>
      EstadoReporte.values.firstWhere(
        (e) => e.valorApi == valor?.toLowerCase(),
        orElse: () => EstadoReporte.pendiente,
      );

  /// Ya no cambia de estado.
  bool get esFinal =>
      this == EstadoReporte.resuelto || this == EstadoReporte.rechazado;

  /// Etapas de la línea de seguimiento (rechazado no es una etapa).
  static const etapas = [
    EstadoReporte.pendiente,
    EstadoReporte.enRevision,
    EstadoReporte.enProceso,
    EstadoReporte.resuelto,
  ];
}

enum Prioridad {
  baja('Baja', Color(0xFF607D8B)),
  media('Media', Color(0xFFEF6C00)),
  alta('Alta', Color(0xFFC62828));

  final String etiqueta;
  final Color color;

  const Prioridad(this.etiqueta, this.color);

  /// `null` si el reporte no trae prioridad.
  static Prioridad? desdeTexto(String? valor) {
    for (final p in Prioridad.values) {
      if (p.name == valor?.toLowerCase()) return p;
    }
    return null;
  }
}

/// Categorías de `CategoriaReporte` del backend.
enum TipoProblema {
  fuga('Fuga de agua', Icons.water_drop_rounded, 'fuga'),
  tuberiaDanada('Tubería dañada', Icons.plumbing_rounded, 'tuberia_danada'),
  faltaSuministro(
    'Sin suministro',
    Icons.format_color_reset_rounded,
    'falta_suministro',
  ),
  bajaPresion('Baja presión', Icons.speed_rounded, 'baja_presion'),
  otro('Otro', Icons.help_outline_rounded, 'otro');

  final String etiqueta;
  final IconData icono;
  final String valorApi;

  const TipoProblema(this.etiqueta, this.icono, this.valorApi);

  static TipoProblema desdeTexto(String? valor) =>
      TipoProblema.values.firstWhere(
        (t) => t.valorApi == valor?.toLowerCase(),
        orElse: () => TipoProblema.otro,
      );
}

/// Datos del [Reporte] listos para mostrar.
extension ReporteVista on Reporte {
  EstadoReporte get estadoVista => EstadoReporte.desdeTexto(estado);

  TipoProblema get tipo => TipoProblema.desdeTexto(categoria);

  Prioridad? get prioridadVista => Prioridad.desdeTexto(prioridad);

  String get colonia => zonaNombre ?? 'Sin zona';

  /// La consulta pública no trae la descripción: se muestra el folio.
  String get titulo => folio ?? 'Reporte #$id';
}

// ───────────────────────────── AVISOS ─────────────────────────────

/// Tipos de `TipoAviso` del backend.
enum TipoAviso {
  corte('Corte programado', Icons.block_rounded, Color(0xFFC62828)),
  bajaPresion('Baja presión', Icons.speed_rounded, Color(0xFFEF6C00)),
  mantenimiento('Mantenimiento', Icons.engineering_rounded, Color(0xFF6A4BC4)),
  restablecimiento(
    'Restablecido',
    Icons.check_circle_rounded,
    Color(0xFF2E7D32),
  );

  final String etiqueta;
  final IconData icono;
  final Color color;

  const TipoAviso(this.etiqueta, this.icono, this.color);
}

/// Datos del [AvisoSuministro] listos para mostrar.
extension AvisoVista on AvisoSuministro {
  /// El modelo todavía no trae `tipo`; se deduce del título y el mensaje.
  TipoAviso get tipo {
    final texto = '$titulo $mensaje'.toLowerCase();
    if (texto.contains('restablec')) return TipoAviso.restablecimiento;
    if (texto.contains('presión') || texto.contains('presion')) {
      return TipoAviso.bajaPresion;
    }
    if (texto.contains('corte') || texto.contains('suspen')) {
      return TipoAviso.corte;
    }
    return TipoAviso.mantenimiento;
  }

  String get detalle => mensaje;

  String get coloniaAfectada => zonaId == null
      ? 'Toda la ciudad'
      : (ZonasCache.nombre(zonaId) ?? 'Zona $zonaId');

  String get horarioVista => horario ?? 'Por confirmar';
}
