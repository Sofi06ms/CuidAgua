import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/models.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

/// App móvil del ciudadano (Android / iOS).
///
///   flutter run                       → app del ciudadano
///   flutter run -t lib/main_admin.dart -d chrome → panel web del administrador
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const CuidAguaCiudadanoApp());
}

class CuidAguaCiudadanoApp extends StatelessWidget {
  const CuidAguaCiudadanoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CuidAgua',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const LoginScreen(rol: RolUsuario.ciudadano),
    );
  }
}
