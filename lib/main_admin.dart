import 'package:flutter/material.dart';

import 'models/models.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

/// Panel web del administrador.
///
///   flutter run -t lib/main_admin.dart -d chrome
///   flutter build web -t lib/main_admin.dart
void main() {
  runApp(const CuidAguaAdminApp());
}

class CuidAguaAdminApp extends StatelessWidget {
  const CuidAguaAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CuidAgua · Panel administrativo',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const LoginScreen(rol: RolUsuario.administrador),
    );
  }
}
