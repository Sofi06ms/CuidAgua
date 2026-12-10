# APK de la app ciudadana (CuidAgua)

`CuidAgua-ciudadano.apk`: app móvil para ciudadanos (`lib/main.dart`), versión release.

- Compilada desde `develop` (commit e30400e, que incluye los PR #16 y #20) el 2026-12-09.
- Paquete: `com.example.cuidagua_app`. Firmada con la clave de depuración, así que es solo para pruebas.
- La API está fija en `http://192.168.1.80:8080/api`, la PC donde corre el backend. El celular tiene que estar en la misma red Wi-Fi y el backend tiene que estar encendido.

## Instalar

1. Descarga el APK en el celular y ábrelo. Acepta "instalar apps de origen desconocido".
2. Otra opción, por USB: `adb install -r CuidAgua-ciudadano.apk`.

## Volver a compilar con otra dirección de la API

```
flutter build apk --release -t lib/main.dart --dart-define=API_URL=http://<IP de la PC>:8080/api
```
