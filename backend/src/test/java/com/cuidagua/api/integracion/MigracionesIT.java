package com.cuidagua.api.integracion;

import org.flywaydb.core.Flyway;
import org.flywaydb.core.api.MigrationVersion;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Prueba las migraciones de Flyway contra PostgreSQL, en esquemas propios
 * ({@code migracion_vacia} y {@code migracion_existente}) que se vacían en cada prueba:
 * nunca tocan el esquema {@code public} ni los datos de desarrollo.
 * <ul>
 *   <li>Base vacía: V1 → V2 → V3.</li>
 *   <li>Base existente: se aplica hasta V2, se cargan datos como los de un equipo que ya usaba la API
 *       y después se aplica V3 sin borrar nada.</li>
 * </ul>
 * Se ejecuta con {@code mvn verify} (ver README, sección "Pruebas automáticas").
 * La conexión se toma de {@code DB_URL_MIGRACIONES}, {@code DB_USER} y {@code DB_PASSWORD}.
 */
class MigracionesIT {

    private static final String URL = env("DB_URL_MIGRACIONES", "jdbc:postgresql://localhost:5432/cuidagua");
    private static final String USUARIO = env("DB_USER", "cuidagua");
    private static final String CONTRASENA = env("DB_PASSWORD", "cuidagua");

    private static String env(String nombre, String porDefecto) {
        String valor = System.getenv(nombre);
        return valor == null || valor.isBlank() ? porDefecto : valor;
    }

    private static Flyway flyway(String esquema, String hastaVersion) {
        var configuracion = Flyway.configure()
                .dataSource(URL, USUARIO, CONTRASENA)
                .schemas(esquema)
                .defaultSchema(esquema)
                .cleanDisabled(false);
        if (hastaVersion != null) {
            configuracion.target(MigrationVersion.fromVersion(hastaVersion));
        }
        return configuracion.load();
    }

    private static JdbcTemplate jdbc(String esquema) {
        DriverManagerDataSource ds = new DriverManagerDataSource(URL + (URL.contains("?") ? "&" : "?")
                + "currentSchema=" + esquema, USUARIO, CONTRASENA);
        return new JdbcTemplate(ds);
    }

    // ------------------------------------------------------------ Base vacía: V1 → V2 → V3

    @Test
    void desdeUnaBaseVaciaSeAplicanV1V2YV3() {
        Flyway flyway = flyway("migracion_vacia", null);
        flyway.clean();

        var resultado = flyway.migrate();

        assertThat(resultado.success).isTrue();
        assertThat(resultado.migrationsExecuted).isEqualTo(3);
        assertThat(flyway.info().current().getVersion().getVersion()).isEqualTo("3");
        validarEsquemaV3(jdbc("migracion_vacia"));
    }

    // ------------------------------------------------------------ Base existente con V1 y V2

    @Test
    void sobreUnaBaseConV1YV2YDatosSeAplicaV3SinPerderInformacion() {
        String esquema = "migracion_existente";
        Flyway hastaV2 = flyway(esquema, "2");
        hastaV2.clean();
        hastaV2.migrate();
        JdbcTemplate jdbc = jdbc(esquema);

        // Datos como los de una base que ya usaba la API antes de V3.
        jdbc.update("INSERT INTO usuarios (nombre, correo, credencial_hash, rol, keycloak_id) "
                + "VALUES ('Carla Ciudadana', 'ciudadano1@cuidagua.local', 'KEYCLOAK', 'ciudadano', 'sub-1')");
        jdbc.update("INSERT INTO usuarios (nombre, correo, credencial_hash, rol, keycloak_id) "
                + "VALUES ('Ana Admin', 'admin1@cuidagua.local', 'KEYCLOAK', 'administrador', 'sub-3')");
        jdbc.update("INSERT INTO reportes (folio, usuario_id, zona_id, categoria, descripcion, estado) "
                + "VALUES ('CA-2026-000001', 1, 2, 'fuga', 'Fuga en la banqueta', 'en_revision')");
        jdbc.update("INSERT INTO historial_estados (reporte_id, estado_anterior, estado_nuevo, responsable_id) "
                + "VALUES (1, 'pendiente', 'en_revision', 2)");
        jdbc.update("INSERT INTO avisos (zona_id, titulo, mensaje, tipo, fecha_restablecimiento, creado_por_id) "
                + "VALUES (1, 'Corte programado', 'Mantenimiento de la red', 'corte', now() + interval '1 day', 2)");

        var resultado = flyway(esquema, null).migrate();

        assertThat(resultado.success).isTrue();
        assertThat(resultado.migrationsExecuted).isEqualTo(1);
        validarEsquemaV3(jdbc);

        // Los datos anteriores se conservan y toman los valores por defecto de V3.
        Map<String, Object> reporte = jdbc.queryForMap(
                "SELECT folio, estado, categoria, zona_id, colonia_id, ubicacion, prioridad FROM reportes");
        assertThat(reporte)
                .containsEntry("folio", "CA-2026-000001")
                .containsEntry("estado", "en_revision")
                .containsEntry("zona_id", 2)
                .containsEntry("prioridad", "media");
        assertThat(reporte.get("colonia_id")).isNull();
        assertThat(reporte.get("ubicacion")).isNull();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM usuarios", Long.class)).isEqualTo(2);
        assertThat(jdbc.queryForObject("SELECT count(*) FROM historial_estados", Long.class)).isEqualTo(1);
        Map<String, Object> aviso = jdbc.queryForMap(
                "SELECT titulo, fecha_restablecimiento, colonia_id, horario FROM avisos");
        assertThat(aviso).containsEntry("titulo", "Corte programado");
        assertThat(aviso.get("fecha_restablecimiento")).isNotNull();
        assertThat(aviso.get("colonia_id")).isNull();

        // Lo nuevo de V3 funciona sobre los datos existentes.
        jdbc.update("UPDATE reportes SET estado = 'en_proceso', prioridad = 'alta', colonia_id = "
                + "(SELECT id FROM colonias WHERE nombre = 'Centro') WHERE folio = 'CA-2026-000001'");
        jdbc.update("INSERT INTO historial_estados (reporte_id, estado_anterior, estado_nuevo, responsable_id) "
                + "VALUES (1, 'en_revision', 'en_proceso', 2)");
        jdbc.update("UPDATE usuarios SET colonia_id = (SELECT id FROM colonias WHERE nombre = 'Las Flores') "
                + "WHERE correo = 'ciudadano1@cuidagua.local'");
        jdbc.update("INSERT INTO avisos (colonia_id, zona_id, titulo, mensaje, tipo, horario, creado_por_id) "
                + "VALUES ((SELECT id FROM colonias WHERE nombre = 'Centro'), 2, 'Baja presión', "
                + "'Revisión de la bomba', 'baja_presion', 'Hoy · 08:00 – 14:00', 2)");
        assertThat(jdbc.queryForObject("SELECT count(*) FROM avisos WHERE fecha_restablecimiento IS NULL",
                Long.class)).isEqualTo(1);
    }

    /** Tablas, columnas, restricciones, índices y catálogo de colonias que agrega V3. */
    private static void validarEsquemaV3(JdbcTemplate jdbc) {
        // Catálogo de colonias, cada una en su zona.
        List<Map<String, Object>> colonias = jdbc.queryForList(
                "SELECT c.nombre, z.nombre_zona FROM colonias c JOIN zonas z ON z.id = c.zona_id ORDER BY c.nombre");
        assertThat(colonias).extracting(c -> c.get("nombre") + " → " + c.get("nombre_zona")).containsExactly(
                "Centro → Zona Centro", "Del Valle → Zona Norte", "Jardines → Zona Sur",
                "Las Flores → Zona Norte", "San Rafael → Zona Sur");

        // Columnas nuevas.
        assertThat(columnas(jdbc, "reportes")).contains("colonia_id", "ubicacion", "prioridad");
        assertThat(columnas(jdbc, "avisos")).contains("colonia_id", "horario");
        assertThat(columnas(jdbc, "usuarios")).contains("colonia_id");
        assertThat(jdbc.queryForObject("SELECT is_nullable FROM information_schema.columns WHERE table_schema = "
                + "current_schema() AND table_name = 'avisos' AND column_name = 'fecha_restablecimiento'",
                String.class)).isEqualTo("YES");

        // Índices.
        assertThat(jdbc.queryForList("SELECT indexname FROM pg_indexes WHERE schemaname = current_schema()",
                String.class)).contains("idx_colonias_zona", "idx_usuarios_colonia", "idx_reportes_colonia",
                "idx_reportes_prioridad", "idx_avisos_colonia");

        // Restricciones: valores nuevos aceptados y valores fuera del catálogo rechazados.
        jdbc.update("INSERT INTO usuarios (nombre, correo, credencial_hash, rol) "
                + "VALUES ('Prueba', 'restricciones@prueba.local', 'KEYCLOAK', 'ciudadano')");
        Integer usuario = jdbc.queryForObject("SELECT id FROM usuarios WHERE correo = 'restricciones@prueba.local'",
                Integer.class);
        jdbc.update("INSERT INTO reportes (folio, usuario_id, zona_id, categoria, descripcion, estado, prioridad) "
                + "VALUES ('CA-V3-1', ?, 1, 'agua_turbia', 'Agua turbia', 'en_proceso', 'alta')", usuario);
        jdbc.update("INSERT INTO reportes (folio, usuario_id, zona_id, categoria, descripcion) "
                + "VALUES ('CA-V3-2', ?, 1, 'drenaje', 'Drenaje tapado')", usuario);
        assertThat(jdbc.queryForObject("SELECT prioridad FROM reportes WHERE folio = 'CA-V3-2'", String.class))
                .isEqualTo("media");
        assertThatThrownBy(() -> jdbc.update("UPDATE reportes SET prioridad = 'urgente' WHERE folio = 'CA-V3-1'"))
                .isInstanceOf(DataIntegrityViolationException.class);
        assertThatThrownBy(() -> jdbc.update("UPDATE reportes SET estado = 'cerrado' WHERE folio = 'CA-V3-1'"))
                .isInstanceOf(DataIntegrityViolationException.class);
        assertThatThrownBy(() -> jdbc.update("UPDATE reportes SET categoria = 'inundacion' WHERE folio = 'CA-V3-1'"))
                .isInstanceOf(DataIntegrityViolationException.class);
        assertThatThrownBy(() -> jdbc.update("UPDATE reportes SET colonia_id = 999 WHERE folio = 'CA-V3-1'"))
                .isInstanceOf(DataIntegrityViolationException.class);
        jdbc.update("DELETE FROM reportes WHERE folio LIKE 'CA-V3-%'");
        jdbc.update("DELETE FROM usuarios WHERE id = ?", usuario);
    }

    private static List<String> columnas(JdbcTemplate jdbc, String tabla) {
        return jdbc.queryForList("SELECT column_name FROM information_schema.columns "
                + "WHERE table_schema = current_schema() AND table_name = ?", String.class, tabla);
    }
}
