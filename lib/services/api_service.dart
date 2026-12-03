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

  // 1. LOGIN DINÁMICO (Tokens de autenticación)
  Future<String> _obtenerToken(String correo, String password) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'correo': correo,
        'password': password,
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Error en login: ${response.body}');
    }
    
    final Map<String, dynamic> data = jsonDecode(response.body);
    return data['datos']['accessToken']; 
  }

  // 2. REGISTRO CON APELLIDOS
  Future<bool> registrarUsuario(String nombre, String apellidos, String correo, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/usuarios/registro'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'apellidos': apellidos, // <-- AGREGADO
          'correo': correo,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 3. ENVIAR REPORTE CON TOKEN 
  Future<bool> enviarReporte(String descripcion, String categoria, int zonaId) async {
    if (useMockData) {
      await Future.delayed(const Duration(seconds: 1));
      return true;
    }

    try {
      final token = await _obtenerToken('maria@correo.mx', '1234');
      final response = await _client.post(
        Uri.parse('$baseUrl/reportes'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token', // <-- TOKEN AGREGADO
        },
        body: jsonEncode({
          'descripcion': descripcion,
          'categoria': categoria,
          'zonaId': zonaId,
        }),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 4. ACTUALIZAR ESTADO (Ruta correcta)
  Future<bool> actualizarEstadoReporte(int reporteId, String nuevoEstado) async {
    try {
      final token = await _obtenerToken('admin@cuidagua.mx', 'admin123');
      final response = await _client.patch(
        Uri.parse('$baseUrl/reportes/$reporteId/estado'), // <-- RUTA CORREGIDA
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'estado': nuevoEstado}),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 5. CONSULTAR REPORTES (Llave 'datos')
  Future<List<Reporte>> consultarReportes() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/reportes'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        final List<dynamic> listaDatos = body['datos'] ?? []; // <-- LLAVE DATOS
        return listaDatos.map((item) => Reporte.fromJson(Map<String, dynamic>.from(item as Map))).toList();
      }
      throw Exception('Error del servidor: HTTP ${response.statusCode}');
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // 6. OBTENER AVISOS
  Future<List<AvisoSuministro>> obtenerAvisosSuministro() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/avisos'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        final List<dynamic> listaDatos = body['datos'] ?? []; // <-- LLAVE DATOS
        return listaDatos.map((item) => AvisoSuministro.fromJson(Map<String, dynamic>.from(item as Map))).toList();
      }
      throw Exception('Error al cargar avisos: HTTP ${response.statusCode}');
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // 7. OBTENER ZONAS
  Future<List<Zona>> obtenerZonas() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/zonas'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final lista = decoded is Map ? (decoded['datos'] ?? []) : decoded;
        return (lista as List).map((e) => Zona.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
    } catch (_) {}
    return [
      Zona(id: 1, nombre: 'Zona Norte'),
      Zona(id: 2, nombre: 'Zona Centro'),
      Zona(id: 3, nombre: 'Zona Sur'),
    ];
  }

  void dispose() {
    _client.close();
  }
}