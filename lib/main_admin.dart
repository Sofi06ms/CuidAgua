import 'package:flutter/material.dart';

import 'models/models.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

/// Panel web del administrador.
///
///   flutter run -t lib/main_admin.dart -d chrome
///   flutter build web -t lib/main_admin.dart
void main() {
  runApp(const CuidAguaAdminApp());
}

class CuidAguaAdminApp extends StatelessWidget {
  /// Servicio compartido (pruebas). Si es null, cada pantalla crea el suyo.
  final ApiService? api;

  /// Recuperar la sesión guardada al abrir la app.
  final bool recordarSesion;

  const CuidAguaAdminApp({super.key, this.api, this.recordarSesion = true});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CuidAgua · Panel administrativo',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: LoginScreen(
        rol: RolUsuario.administrador,
        api: api,
        recordarSesion: recordarSesion,
      ),
    );
  }
}
