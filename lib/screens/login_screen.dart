import 'package:flutter/material.dart';

import '../models/vista.dart';
import '../services/api_config.dart';
import '../theme/app_theme.dart';
import '../widgets/ilustraciones.dart';
import 'admin/admin_shell.dart';
import 'ciudadano/ciudadano_shell.dart';
import 'registro_screen.dart';

/// Inicio de sesión. Cada app usa el suyo:
/// - Ciudadano (app móvil): diseño de celular siempre.
/// - Panel web (personal y administradores): dos columnas en pantallas anchas.
///
/// El rol no se elige aquí: lo decide el backend (`datos.usuario.rol`) y cada
/// app rechaza las cuentas que no le corresponden.
class LoginScreen extends StatefulWidget {
  final bool panel;

  const LoginScreen({super.key, this.panel = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _apiService = crearApiService();

  bool _ocultarContrasena = true;
  bool _cargando = false;

  bool get _esAdmin => widget.panel;

  @override
  void dispose() {
    _correoController.dispose();
    _contrasenaController.dispose();
    _apiService.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate() || _cargando) return;
    setState(() => _cargando = true);

    SesionUsuario? sesion;
    String? error;
    try {
      final datos = await _apiService.login(
        _correoController.text.trim(),
        _contrasenaController.text,
      );
      sesion = SesionUsuario.desdeLogin(datos);
      if (sesion.usaPanel != _esAdmin) {
        error = _esAdmin
            ? 'Esta cuenta es de ciudadano. Usa la app móvil de CuidAgua.'
            : 'Esta cuenta es del personal. Entra desde el panel web.';
      }
    } catch (e) {
      error = e.toString().contains('HTTP 401')
          ? 'Correo o contraseña incorrectos'
          : 'No pudimos conectar con el servidor. Intenta de nuevo.';
    }

    if (!mounted) return;
    setState(() => _cargando = false);

    if (error != null || sesion == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error ?? 'Error inesperado')));
      return;
    }

    final usuario = sesion;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => usuario.usaPanel
            ? AdminShell(usuario: usuario)
            : CiudadanoShell(usuario: usuario),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          // Solo el panel web del administrador usa dos columnas.
          if (_esAdmin && c.maxWidth >= 900) {
            return Row(
              children: [
                const Expanded(child: _PanelMarca(admin: true)),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: _formulario(context),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 320,
                      child: _PanelMarca(compacto: true, admin: _esAdmin),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -36),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Card(
                          elevation: 8,
                          shadowColor: const Color(0x330B2350),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: _formulario(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _formulario(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_esAdmin) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.azul.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 16,
                      color: AppTheme.azul,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'PANEL ADMINISTRATIVO',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.azul,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            '¡Hola de nuevo!',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _esAdmin
                ? 'Acceso para personal autorizado'
                : 'Entra para reportar y consultar el agua de tu colonia',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _correoController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Escribe tu correo'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _contrasenaController,
            obscureText: _ocultarContrasena,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _entrar(),
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _ocultarContrasena ? 'Mostrar' : 'Ocultar',
                onPressed: () =>
                    setState(() => _ocultarContrasena = !_ocultarContrasena),
                icon: Icon(
                  _ocultarContrasena
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Escribe tu contraseña' : null,
          ),
          const SizedBox(height: 22),
          FilledButton(
            style: FilledButton.styleFrom(shape: const StadiumBorder()),
            onPressed: _cargando ? null : _entrar,
            child: _cargando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _esAdmin ? 'Entrar al panel' : 'Entrar',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded),
                    ],
                  ),
          ),
          if (!_esAdmin) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '¿No tienes cuenta?',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                TextButton(
                  onPressed: _cargando
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RegistroScreen(),
                          ),
                        ),
                  child: const Text(
                    'Crear cuenta',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _esAdmin
                        ? 'Pruebas: admin1 / admin123 · personal1 / personal123'
                        : 'Pruebas: ciudadano1 / ciudadano123',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelMarca extends StatelessWidget {
  final bool compacto;
  final bool admin;

  const _PanelMarca({this.compacto = false, this.admin = false});

  @override
  Widget build(BuildContext context) {
    final isDark = context.esOscuro;
    final tinta = isDark ? Colors.white : AppTheme.tinta;
    final titulo = admin ? 'Gestiona cada\ngota.' : 'Cada gota\ncuenta.';
    final descripcion = admin
        ? 'Atiende reportes, prioriza incidencias y publica avisos '
              'para cada colonia.'
        : 'Reporta fugas, consulta cortes de suministro y da '
              'seguimiento a los problemas de agua en tu colonia.';
    final beneficios = admin
        ? const [
            (
              Icons.assignment_turned_in_rounded,
              'Da seguimiento a cada reporte',
            ),
            (Icons.campaign_rounded, 'Publica avisos de cortes y horarios'),
            (Icons.insights_rounded, 'Consulta indicadores por colonia'),
          ]
        : const [
            (Icons.bolt_rounded, 'Reporta un problema en menos de un minuto'),
            (
              Icons.notifications_active_rounded,
              'Recibe avisos de cortes en tu zona',
            ),
            (Icons.timeline_rounded, 'Sigue el avance de cada reporte'),
          ];

    return Stack(
      children: [
        const Positioned.fill(child: CieloFondo()),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AspectRatio(
            aspectRatio: 2.1,
            child: PaisajeFondo(conCielo: false),
          ),
        ),
        Positioned(
          right: compacto ? 12 : 60,
          bottom: compacto ? 50 : 70,
          child: GotaMascota(alto: compacto ? 120 : 230),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(compacto ? 22 : 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: compacto
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                LogoCuidAgua(tamano: compacto ? 24 : 32, claro: isDark),
                SizedBox(height: compacto ? 18 : 40),
                Text(
                  titulo,
                  style: TextStyle(
                    color: tinta,
                    fontSize: compacto ? 30 : 56,
                    height: 1.02,
                    letterSpacing: -1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: compacto ? 210 : 420),
                  child: Text(
                    descripcion,
                    style: TextStyle(
                      color: tinta.withValues(alpha: 0.8),
                      fontSize: compacto ? 13.5 : 17,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (!compacto) ...[
                  const SizedBox(height: 32),
                  for (final (icono, texto) in beneficios)
                    _Beneficio(icono: icono, texto: texto),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Beneficio extends StatelessWidget {
  final IconData icono;
  final String texto;

  const _Beneficio({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    final isDark = context.esOscuro;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: Icon(icono, size: 18, color: AppTheme.azul),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              texto,
              style: TextStyle(
                color: isDark ? Colors.white : AppTheme.tinta,
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
