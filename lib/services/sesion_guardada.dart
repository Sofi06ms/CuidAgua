import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api_service.dart';

/// Conserva el refreshToken en el almacenamiento seguro del dispositivo.
class SesionGuardada {
  static const _clave = 'refreshToken';
  static const _almacen = FlutterSecureStorage();
  static Future<void> _cola = Future.value();

  /// Recupera la sesión anterior y guarda los cambios que vengan después.
  static Future<void> restaurar(ApiService api) async {
    try {
      Sesion.refreshToken ??= await _almacen.read(key: _clave);
    } catch (_) {
      // Sin almacenamiento disponible: se pedirá iniciar sesión.
    }
    Sesion.alCambiar = _guardar;
    if (!Sesion.activa) await api.renovarSesion();
  }

  static void _guardar() {
    final token = Sesion.refreshToken;
    _cola = _cola.then((_) async {
      if (token == null) {
        await _almacen.delete(key: _clave);
      } else {
        await _almacen.write(key: _clave, value: token);
      }
    }).catchError((_) {});
  }
}
