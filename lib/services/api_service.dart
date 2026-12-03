import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiService {
  final String baseUrl;
  final bool useMockData;
  final http.Client _client;

  ApiService({
    String? baseUrl,
    this.useMockData = false,
    http.Client? client,
  })  : baseUrl = baseUrl ??
            (kIsWeb
                ? 'http://localhost:8080/api'
                : 'http://10.0.2.2:8080/api'),
        _client = client ?? http.Client();

  static const _espera = Duration(seconds: 10);

  // 1. LOGIN
  Future<Map<String, dynamic>> login(String correo, String contrasena) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'correo': correo, 'contrasena': contrasena}),
        )
        .timeout(_espera);

    if (response.statusCode != 200) {
      throw Exception('Error en login: HTTP ${response.statusCode}');
    }

    final Map<String, dynamic> data = jsonDecode(response.body);
    return data['datos']; // { accessToken, refreshToken, usuario }
  }

  // 2. REGISTRO
  Future<bool> registrarUsuario(
      String nombre, String apellidos, String correo, String contrasena) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/auth/registro'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nombre': nombre,
              'apellidos': apellidos,
              'correo': correo,
              'contrasena': contrasena,
            }),
          )
          .timeout(_espera);
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 3. ENVIAR REPORTE
  Future<bool> enviarReporte(
      String descripcion, String categoria, int zonaId, String token) async {
    if (useMockData) {
      await Future.delayed(const Duration(seconds: 1));
      return true;
    }

    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/reportes'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'descripcion': descripcion,
              'categoria': categoria,
              'zonaId': zonaId,
            }),
          )
          .timeout(_espera);
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 4. ACTUALIZAR ESTADO
  Future<bool> actualizarEstadoReporte(
      int reporteId, String nuevoEstado, String token) async {
    try {
      final response = await _client
          .patch(
            Uri.parse('$baseUrl/reportes/$reporteId/estado'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'estado': nuevoEstado}),
          )
          .timeout(_espera);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 5. CONSULTAR REPORTES
  Future<List<Reporte>> consultarReportes() async {
    final datos = await _obtenerLista('reportes');
    return datos.map(Reporte.fromJson).toList();
  }

  // 6. OBTENER AVISOS
  Future<List<AvisoSuministro>> obtenerAvisosSuministro() async {
    final datos = await _obtenerLista('avisos');
    return datos.map(AvisoSuministro.fromJson).toList();
  }

  // 7. OBTENER ZONAS (si falla lanza error, no inventa datos)
  Future<List<Zona>> obtenerZonas() async {
    final datos = await _obtenerLista('zonas');
    return datos.map(Zona.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> _obtenerLista(String ruta) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/$ruta'),
      headers: {'Accept': 'application/json'},
    ).timeout(_espera);

    if (response.statusCode != 200) {
      throw Exception('Error al cargar $ruta: HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    final lista = decoded is Map ? (decoded['datos'] ?? []) : decoded;
    return (lista as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  void dispose() {
    _client.close();
  }
}