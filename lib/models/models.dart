import 'package:flutter/material.dart';

/// Normaliza un valor de catálogo de la API para compararlo sin importar
/// mayúsculas, espacios ni guiones ("en_proceso", "EN_PROCESO", "enProceso").
String _normalizar(String? valor) =>
    (valor ?? '').toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');

String? _texto(dynamic valor) {
  final t = valor?.toString().trim();
  return (t == null || t.isEmpty) ? null : t;
}

int _entero(dynamic valor) => int.tryParse(valor?.toString() ?? '') ?? 0;

String? _nombreZona(dynamic zona) => zona is Map ? _texto(zona['nombre']) : null;

// ───────────────────────────── USUARIO ─────────────────────────────

/// Roles que devuelve la API: ciudadano, personal o administrador.
enum RolUsuario { ciudadano, personal, administrador }

class Usuario {
  final int id;
  final String nombre;
  final String correo;
  final String colonia;
  final int? coloniaId;
  final RolUsuario rol;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.colonia = 'Sin colonia',
    this.coloniaId,
  });

  bool get esAdmin => rol == RolUsuario.administrador;

  /// Personal y administradores entran al panel web.
  bool get accedePanel => rol != RolUsuario.ciudadano;

  String get iniciales {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    return partes
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0])
        .join()
        .toUpperCase();
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final rol = _normalizar(json['rol']?.toString());
    return Usuario(
      id: _entero(json['id']),
      nombre: _texto(json['nombre']) ?? 'Usuario',
      correo: _texto(json['correo']) ?? '',
      colonia: _texto(json['colonia']) ?? 'Sin colonia',
      coloniaId: int.tryParse(json['coloniaId']?.toString() ?? ''),
      rol: switch (rol) {
        'administrador' || 'admin' => RolUsuario.administrador,
        'personal' => RolUsuario.personal,
        _ => RolUsuario.ciudadano,
      },
    );
  }
}

// ───────────────────────────── REPORTES ─────────────────────────────

/// Estados del reporte. [valorApi] es el valor que usa el backend.
enum EstadoReporte {
  pendiente('Pendiente', 'pendiente', Icons.schedule_rounded, Color(0xFF8A6D00)),
  enRevision(
    'En revisión',
    'en_revision',
    Icons.manage_search_rounded,
    Color(0xFF6A4BC4),
  ),
  enProceso(
    'En proceso',
    'en_proceso',
    Icons.construction_rounded,
    Color(0xFF0077B6),
  ),
  resuelto(
    'Resuelto',
    'resuelto',
    Icons.check_circle_rounded,
    Color(0xFF2E7D32),
  ),
  rechazado('Rechazado', 'rechazado', Icons.cancel_rounded, Color(0xFF8E2424));

  final String etiqueta;
  final String valorApi;
  final IconData icono;
  final Color color;

  const EstadoReporte(this.etiqueta, this.valorApi, this.icono, this.color);

  static EstadoReporte desdeTexto(String? valor) {
    final buscado = _normalizar(valor);
    return EstadoReporte.values.firstWhere(
      (e) => _normalizar(e.valorApi) == buscado,
      orElse: () => EstadoReporte.pendiente,
    );
  }

  /// Resuelto y rechazado ya no cambian.
  bool get esFinal =>
      this == EstadoReporte.resuelto || this == EstadoReporte.rechazado;

  /// Mismo flujo que el backend (EstadoReporte.siguientesPermitidos).
  bool puedeCambiarA(EstadoReporte nuevo) => switch (this) {
    EstadoReporte.pendiente => nuevo != EstadoReporte.pendiente,
    EstadoReporte.enRevision =>
      nuevo != EstadoReporte.pendiente && nuevo != EstadoReporte.enRevision,
    EstadoReporte.enProceso =>
      nuevo == EstadoReporte.resuelto || nuevo == EstadoReporte.rechazado,
    EstadoReporte.resuelto || EstadoReporte.rechazado => false,
  };

  /// Estados que el panel puede asignar desde este. "Rechazado" no se ofrece
  /// porque la API exige una observación al rechazar.
  bool seleccionableDesde(EstadoReporte actual) =>
      this == actual ||
      (this != EstadoReporte.rechazado && actual.puedeCambiarA(this));
}

enum Prioridad {
  baja('Baja', Color(0xFF607D8B)),
  media('Media', Color(0xFFEF6C00)),
  alta('Alta', Color(0xFFC62828));

  final String etiqueta;
  final Color color;

  const Prioridad(this.etiqueta, this.color);

  /// baja, media o alta.
  String get valorApi => name;

  static Prioridad desdeTexto(String? valor) => Prioridad.values.firstWhere(
    (p) => p.name == _normalizar(valor),
    orElse: () => Prioridad.media,
  );
}

/// Categorías de reporte. [valorApi] coincide con CategoriaReporte del backend.
enum TipoProblema {
  fuga('Fuga de agua', 'fuga', Icons.water_drop_rounded),
  tuberiaDanada('Tubería dañada', 'tuberia_danada', Icons.build_rounded),
  sinSuministro(
    'Sin suministro',
    'falta_suministro',
    Icons.format_color_reset_rounded,
  ),
  bajaPresion('Baja presión', 'baja_presion', Icons.speed_rounded),
  aguaTurbia('Agua turbia', 'agua_turbia', Icons.blur_on_rounded),
  drenaje('Drenaje', 'drenaje', Icons.plumbing_rounded),
  otro('Otro', 'otro', Icons.help_outline_rounded);

  final String etiqueta;
  final String valorApi;
  final IconData icono;

  const TipoProblema(this.etiqueta, this.valorApi, this.icono);

  static TipoProblema desdeTexto(String? valor) {
    final buscado = _normalizar(valor);
    return TipoProblema.values.firstWhere(
      (t) =>
          _normalizar(t.valorApi) == buscado ||
          _normalizar(t.name) == buscado,
      orElse: () => TipoProblema.otro,
    );
  }
}

class Reporte {
  final int id;
  final String? folio;
  final String descripcion;
  final String ubicacion;
  final String fecha;
  final TipoProblema tipo;
  final EstadoReporte estado;
  final Prioridad prioridad;
  final String colonia;
  final String? zonaNombre;
  final String ciudadano;
  final String? fechaCreacion;

  Reporte({
    required this.id,
    required this.descripcion,
    required this.ubicacion,
    required this.fecha,
    this.folio,
    this.tipo = TipoProblema.otro,
    this.estado = EstadoReporte.pendiente,
    this.prioridad = Prioridad.media,
    this.colonia = 'Sin colonia',
    this.zonaNombre,
    this.ciudadano = 'Anónimo',
    this.fechaCreacion,
  });

  Reporte copyWith({EstadoReporte? estado, Prioridad? prioridad}) {
    return Reporte(
      id: id,
      folio: folio,
      descripcion: descripcion,
      ubicacion: ubicacion,
      fecha: fecha,
      tipo: tipo,
      estado: estado ?? this.estado,
      prioridad: prioridad ?? this.prioridad,
      colonia: colonia,
      zonaNombre: zonaNombre,
      ciudadano: ciudadano,
      fechaCreacion: fechaCreacion,
    );
  }

  /// Lee el reporte completo (panel, "mis reportes") o el resumen público,
  /// que no trae descripción, ubicación ni ciudadano.
  factory Reporte.fromJson(Map<String, dynamic> json) {
    final zona = _nombreZona(json['zona']);
    final colonia = _texto(json['colonia']);
    final fechaCreacion = _texto(json['fechaCreacion']);
    return Reporte(
      id: _entero(json['id']),
      folio: _texto(json['folio']),
      descripcion: _texto(json['descripcion']) ?? 'Sin descripción',
      ubicacion: _texto(json['ubicacion']) ?? colonia ?? zona ?? 'Desconocida',
      fecha:
          _texto(json['fecha']) ??
          (fechaCreacion != null && fechaCreacion.length >= 10
              ? fechaCreacion.substring(0, 10)
              : 'Sin fecha'),
      tipo: TipoProblema.desdeTexto(
        (json['tipo'] ?? json['categoria'])?.toString(),
      ),
      estado: EstadoReporte.desdeTexto(json['estado']?.toString()),
      prioridad: Prioridad.desdeTexto(json['prioridad']?.toString()),
      colonia: colonia ?? 'Sin colonia',
      zonaNombre: zona,
      ciudadano:
          _texto(json['ciudadano']) ?? _texto(json['usuario']) ?? 'Anónimo',
      fechaCreacion: fechaCreacion,
    );
  }
}

// ───────────────────────────── AVISOS ─────────────────────────────

/// Tipos de aviso. [valorApi] coincide con TipoAviso del backend.
enum TipoAviso {
  corte('Corte programado', 'corte', Icons.block_rounded, Color(0xFFC62828)),
  bajaPresion(
    'Baja presión',
    'baja_presion',
    Icons.speed_rounded,
    Color(0xFFEF6C00),
  ),
  mantenimiento(
    'Mantenimiento',
    'mantenimiento',
    Icons.engineering_rounded,
    Color(0xFF6A4BC4),
  ),
  restablecido(
    'Restablecido',
    'restablecimiento',
    Icons.check_circle_rounded,
    Color(0xFF2E7D32),
  );

  final String etiqueta;
  final String valorApi;
  final IconData icono;
  final Color color;

  const TipoAviso(this.etiqueta, this.valorApi, this.icono, this.color);

  static TipoAviso desdeTexto(String? valor) {
    final buscado = _normalizar(valor);
    return TipoAviso.values.firstWhere(
      (t) =>
          _normalizar(t.valorApi) == buscado ||
          _normalizar(t.name) == buscado,
      orElse: () => TipoAviso.mantenimiento,
    );
  }
}

class AvisoSuministro {
  final int id;
  final String titulo;
  final String detalle;
  final String coloniaAfectada;
  final int? zonaId;
  final String? zonaNombre;
  final TipoAviso tipo;
  final String horario;
  final String? fechaPublicacion;

  AvisoSuministro({
    required this.id,
    required this.titulo,
    required this.detalle,
    required this.coloniaAfectada,
    this.zonaId,
    this.zonaNombre,
    this.tipo = TipoAviso.mantenimiento,
    this.horario = 'Por confirmar',
    this.fechaPublicacion,
  });

  factory AvisoSuministro.fromJson(Map<String, dynamic> json) {
    final zona = json['zona'];
    final zonaNombre = _nombreZona(zona);
    return AvisoSuministro(
      id: _entero(json['id']),
      titulo: _texto(json['titulo']) ?? 'Sin título',
      detalle: _texto(json['detalle']) ?? _texto(json['mensaje']) ?? 'Sin detalle',
      coloniaAfectada:
          _texto(json['coloniaAfectada']) ??
          _texto(json['colonia']) ??
          zonaNombre ??
          'General',
      zonaId: int.tryParse(
        (json['zonaId'] ?? (zona is Map ? zona['id'] : null))?.toString() ?? '',
      ),
      zonaNombre: zonaNombre,
      tipo: TipoAviso.desdeTexto(json['tipo']?.toString()),
      horario: _texto(json['horario']) ?? 'Por confirmar',
      fechaPublicacion: _texto(json['fechaPublicacion']),
    );
  }
}

// ───────────────────────────── ZONAS ─────────────────────────────

class Zona {
  final int id;
  final String nombre;

  Zona({required this.id, required this.nombre});

  factory Zona.fromJson(Map<String, dynamic> json) {
    return Zona(
      id: _entero(json['id']),
      nombre:
          _texto(json['nombre']) ??
          _texto(json['nombreZona']) ??
          _texto(json['nombre_zona']) ??
          'Zona ${json['id']}',
    );
  }
}

/// Colonias del catálogo inicial (migración V3 del backend, GET /api/colonias).
const coloniasDisponibles = [
  'Centro',
  'Las Flores',
  'San Rafael',
  'Del Valle',
  'Jardines',
];
