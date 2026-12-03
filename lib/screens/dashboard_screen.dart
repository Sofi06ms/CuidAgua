import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Reporte>> _futureReportes;
  late Future<List<AvisoSuministro>> _futureAvisos;

  final _descripcionController = TextEditingController();
  bool _enviando = false;

  String _categoria = 'fuga';
  int? _zonaId;
  List<Zona> _zonas = [];
  String? _token;

  final Color primaryColor = const Color(0xFF0077B6);

  static const Map<String, String> _categorias = {
    'fuga': 'Fuga',
    'tuberia_danada': 'Tubería dañada',
    'falta_suministro': 'Falta de suministro',
    'baja_presion': 'Baja presión',
    'otro': 'Otro',
  };

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _cargarZonas();
    _iniciarSesion();
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    _apiService.dispose();
    super.dispose();
  }

  // Temporal, hasta que exista la pantalla de login
  Future<void> _iniciarSesion() async {
    const correo = String.fromEnvironment('DEMO_CORREO');
    const contrasena = String.fromEnvironment('DEMO_CONTRASENA');
    if (correo.isEmpty || contrasena.isEmpty) return;

    try {
      final datos = await _apiService.login(correo, contrasena);
      if (!mounted) return;
      setState(() => _token = datos['accessToken']);
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje('Error de login: $e', Colors.red);
    }
  }

  void _cargarDatos() {
    setState(() {
      _futureReportes = _apiService.consultarReportes();
      _futureAvisos = _apiService.obtenerAvisosSuministro();
    });
  }

  Future<void> _cargarZonas() async {
    try {
      final zonas = await _apiService.obtenerZonas();
      if (!mounted) return;
      setState(() {
        _zonas = zonas;
        _zonaId = zonas.isNotEmpty ? zonas.first.id : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _zonas = [];
        _zonaId = null;
      });
      _mostrarMensaje('Error al cargar zonas: $e', Colors.red);
    }
  }

  void _mostrarMensaje(String texto, Color color, {int segundos = 4}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: color,
        duration: Duration(seconds: segundos),
      ),
    );
  }

  Future<void> _enviarReporte() async {
    if (_descripcionController.text.trim().isEmpty) {
      _mostrarMensaje('⚠️ Escribe la descripción', Colors.orange);
      return;
    }
    if (_zonaId == null) {
      _mostrarMensaje('⚠️ Elige una zona', Colors.orange);
      return;
    }
    if (_token == null) {
      _mostrarMensaje('⚠️ No has iniciado sesión', Colors.orange);
      return;
    }

    setState(() => _enviando = true);
    final exito = await _apiService.enviarReporte(
      _descripcionController.text.trim(),
      _categoria,
      _zonaId!,
      _token!,
    );
    if (!mounted) return;
    setState(() => _enviando = false);

    if (exito) {
      _mostrarMensaje('✅ Reporte enviado con éxito', Colors.green);
      _descripcionController.clear();
      _cargarDatos();
    } else {
      _mostrarMensaje('❌ Error al enviar. Intenta de nuevo.', Colors.red,
          segundos: 8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('CuidAgua',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _cargarDatos();
          if (_zonas.isEmpty) await _cargarZonas();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle(
                      'Enviar Reporte Ciudadano', Icons.edit_document),
                  _buildFormulario(),
                  const SizedBox(height: 30),
                  _buildSectionTitle('Avisos de Suministro', Icons.campaign),
                  _buildAvisos(),
                  const SizedBox(height: 30),
                  _buildSectionTitle('Reportes Recientes', Icons.assignment),
                  _buildReportes(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoracion(String etiqueta, IconData icono) {
    return InputDecoration(
      labelText: etiqueta,
      prefixIcon: Icon(icono),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildFormulario() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _descripcionController,
              decoration:
                  _decoracion('Descripción del problema', Icons.description),
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              initialValue: _categoria,
              decoration: _decoracion('Categoría', Icons.category),
              items: _categorias.entries
                  .map((e) =>
                      DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) => setState(() => _categoria = v!),
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<int>(
              initialValue: _zonaId,
              decoration: _decoracion('Zona', Icons.location_on),
              items: _zonas
                  .map((z) =>
                      DropdownMenuItem(value: z.id, child: Text(z.nombre)))
                  .toList(),
              onChanged: (v) => setState(() => _zonaId = v),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: _enviando
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: _enviarReporte,
                      icon: const Icon(Icons.send),
                      label: const Text('Enviar Reporte',
                          style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvisos() {
    return FutureBuilder<List<AvisoSuministro>>(
      future: _futureAvisos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildCargando();
        }
        if (snapshot.hasError) {
          return _buildErrorWidget('Error al cargar avisos');
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyWidget('No hay avisos hoy');
        }

        return Column(
          children: snapshot.data!.map((aviso) {
            final tieneHorario =
                aviso.horario != null && aviso.horario!.isNotEmpty;
            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange.shade100,
                  child: const Icon(Icons.warning_amber_rounded,
                      color: Colors.orange),
                ),
                title: Text(aviso.titulo,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(tieneHorario
                    ? '${aviso.mensaje}\n🕒 ${aviso.horario}'
                    : aviso.mensaje),
                isThreeLine: tieneHorario,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildReportes() {
    return FutureBuilder<List<Reporte>>(
      future: _futureReportes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildCargando();
        }
        if (snapshot.hasError) {
          return _buildErrorWidget('Error al cargar reportes');
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyWidget('No hay reportes registrados');
        }

        return Column(
            children: snapshot.data!.map(_buildReporteCard).toList());
      },
    );
  }

  Widget _buildReporteCard(Reporte r) {
    final subtitulo = [r.categoria, r.zonaNombre, r.estado]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' · ');

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: const Icon(Icons.water_damage, color: Colors.blue),
        ),
        title: Text(r.folio ?? 'Reporte #${r.id}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitulo),
        trailing: _buildEstadoChip(r.estado ?? 'pendiente'),
      ),
    );
  }

  Widget _buildEstadoChip(String estado) {
    const colores = {
      'pendiente': Colors.orange,
      'en_revision': Colors.blue,
      'resuelto': Colors.green,
      'rechazado': Colors.red,
    };
    final color = colores[estado] ?? Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado.replaceAll('_', ' '),
        style: TextStyle(
            color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  Widget _buildCargando() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: primaryColor, size: 22),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor)),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(String mensaje) {
    return _buildAviso(mensaje, Icons.error, Colors.red, Colors.red.shade50);
  }

  Widget _buildEmptyWidget(String mensaje) {
    return _buildAviso(
        mensaje, Icons.info, Colors.grey, Colors.grey.shade200);
  }

  Widget _buildAviso(String mensaje, IconData icono, Color color, Color fondo) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: fondo, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(mensaje, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}