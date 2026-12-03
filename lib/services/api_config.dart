import 'api_service.dart';

/// Crea el [ApiService] que usan las pantallas.
///
/// Las pruebas lo reemplazan por uno con un cliente HTTP simulado, sin
/// modificar `api_service.dart`.
ApiService Function() crearApiService = () => ApiService();
