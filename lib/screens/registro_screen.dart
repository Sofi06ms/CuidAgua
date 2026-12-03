import 'package:flutter/material.dart';

import '../models/vista.dart';
import '../services/api_config.dart';
import '../widgets/ilustraciones.dart';
import 'ciudadano/ciudadano_shell.dart';

/// Crear cuenta de ciudadano (app móvil). Al terminar, entra directo a la app.
class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarController = TextEditingController();
  final _apiService = crearApiService();

  bool _ocultarContrasena = true;
  bool _cargando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidosController.dispose();
    _correoController.dispose();
    _contrasenaController.dispose();
    _confirmarController.dispose();
    _apiService.dispose();
    super.dispose();
  }

  Future<void> _crearCuenta() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate() || _cargando) return;
    setState(() => _cargando = true);

    final correo = _correoController.text.trim();
    final contrasena = _contrasenaController.text;

    // POST /api/auth/registro: nombre, apellidos, correo y contraseña.
    final creada = await _apiService.registrarUsuario(
      _nombreController.text.trim(),
      _apellidosController.text.trim(),
      correo,
      contrasena,
    );
    if (!mounted) return;
    if (!creada) {
      return _error(
        'No pudimos crear la cuenta. Revisa tu conexión o prueba con '
        'otro correo (puede que ya esté registrado).',
      );
    }

    // La cuenta ya existe: se inicia sesión con los mismos datos.
    try {
      final sesion = SesionUsuario.desdeLogin(
        await _apiService.login(correo, contrasena),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('¡Bienvenido(a), ${sesion.nombre}!')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => CiudadanoShell(usuario: sesion)),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuenta creada. Ahora inicia sesión.')),
      );
    }
  }

  void _error(String mensaje) {
    setState(() => _cargando = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Card(
                elevation: 8,
                shadowColor: const Color(0x330B2350),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Únete a CuidAgua',
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Crea tu cuenta para reportar y recibir '
                                    'avisos de suministro',
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const GotaMascota(alto: 72),
                          ],
                        ),
                        const SizedBox(height: 22),
                        TextFormField(
                          controller: _nombreController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.givenName],
                          maxLength: 50,
                          decoration: const InputDecoration(
                            labelText: 'Nombre(s)',
                            counterText: '',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Escribe tu nombre'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _apellidosController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.familyName],
                          maxLength: 50,
                          decoration: const InputDecoration(
                            labelText: 'Apellidos',
                            counterText: '',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Escribe tus apellidos'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _correoController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (v) {
                            final correo = v?.trim() ?? '';
                            final valido = RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(correo);
                            if (!valido) return 'Escribe un correo válido';
                            return correo.length > 150
                                ? 'Máximo 150 caracteres'
                                : null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _contrasenaController,
                          obscureText: _ocultarContrasena,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            helperText: 'Entre 8 y 64 caracteres',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _ocultarContrasena
                                  ? 'Mostrar'
                                  : 'Ocultar',
                              onPressed: () => setState(
                                () => _ocultarContrasena = !_ocultarContrasena,
                              ),
                              icon: Icon(
                                _ocultarContrasena
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.length < 8 || v.length > 64)
                              ? 'Debe tener entre 8 y 64 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmarController,
                          obscureText: _ocultarContrasena,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _crearCuenta(),
                          decoration: const InputDecoration(
                            labelText: 'Confirmar contraseña',
                            prefixIcon: Icon(Icons.lock_reset_rounded),
                          ),
                          validator: (v) => v != _contrasenaController.text
                              ? 'Las contraseñas no coinciden'
                              : null,
                        ),
                        const SizedBox(height: 22),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                          onPressed: _cargando ? null : _crearCuenta,
                          child: _cargando
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Crear cuenta'),
                                    SizedBox(width: 8),
                                    Icon(Icons.person_add_alt_1_rounded),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _cargando
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('¿Ya tienes cuenta? Inicia sesión'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
