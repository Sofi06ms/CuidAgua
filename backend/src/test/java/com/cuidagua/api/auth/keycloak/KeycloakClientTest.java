package com.cuidagua.api.auth.keycloak;

import com.cuidagua.api.common.exception.AutenticacionException;
import com.cuidagua.api.common.exception.ConflictoException;
import com.cuidagua.api.common.exception.ServicioNoDisponibleException;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** Prueba KeycloakClient contra un servidor HTTP falso que imita las respuestas de Keycloak. */
class KeycloakClientTest {

    private static final String TOKEN_JSON = """
            {"access_token":"acceso","expires_in":1800,"refresh_token":"refresh",\
            "refresh_expires_in":3600,"token_type":"Bearer","scope":"openid"}""";

    private HttpServer servidor;
    private KeycloakClient cliente;

    /** Respuesta (código y cuerpo) por "MÉTODO ruta". */
    private final Map<String, Respuesta> respuestas = new ConcurrentHashMap<>();
    /** Peticiones recibidas: "MÉTODO ruta cuerpo". */
    private final List<String> recibidas = new CopyOnWriteArrayList<>();

    private record Respuesta(int codigo, String cuerpo, String location) {
    }

    @BeforeEach
    void iniciar() throws IOException {
        servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        servidor.createContext("/", this::responder);
        servidor.start();
        cliente = clienteConSecret("secreto", false);
    }

    private KeycloakClient clienteConSecret(String secret, boolean secretDesarrolloPermitido) {
        return new KeycloakClient("http://127.0.0.1:" + servidor.getAddress().getPort() + "/",
                "cuidagua", "cuidagua-app", "cuidagua-api", secret, secretDesarrolloPermitido);
    }

    @AfterEach
    void detener() {
        servidor.stop(0);
    }

    private void responder(HttpExchange ex) throws IOException {
        String clave = ex.getRequestMethod() + " " + ex.getRequestURI().getPath();
        String cuerpo = new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
        recibidas.add(clave + " " + cuerpo);
        Respuesta r = respuestas.getOrDefault(clave, new Respuesta(404, "{}", null));
        if (r.location() != null) {
            ex.getResponseHeaders().add("Location", r.location());
        }
        ex.getResponseHeaders().add("Content-Type", "application/json");
        byte[] bytes = r.cuerpo().getBytes(StandardCharsets.UTF_8);
        ex.sendResponseHeaders(r.codigo(), bytes.length == 0 ? -1 : bytes.length);
        if (bytes.length > 0) {
            ex.getResponseBody().write(bytes);
        }
        ex.close();
    }

    private static final String TOKEN = "POST /realms/cuidagua/protocol/openid-connect/token";

    @Test
    void iniciarSesionDevuelveLosTokens() {
        respuestas.put(TOKEN, new Respuesta(200, TOKEN_JSON, null));

        TokenKeycloak token = cliente.iniciarSesion("ciudadano1", "ciudadano123");

        assertThat(token.accessToken()).isEqualTo("acceso");
        assertThat(token.expiresIn()).isEqualTo(1800);
        assertThat(token.refreshToken()).isEqualTo("refresh");
        assertThat(recibidas.get(0))
                .contains("grant_type=password", "client_id=cuidagua-app", "username=ciudadano1",
                        "password=ciudadano123");
    }

    @Test
    void credencialesIncorrectasLanzanAutenticacionException() {
        respuestas.put(TOKEN, new Respuesta(401,
                "{\"error\":\"invalid_grant\",\"error_description\":\"Invalid user credentials\"}", null));

        assertThatThrownBy(() -> cliente.iniciarSesion("ciudadano1", "mala"))
                .isInstanceOf(AutenticacionException.class)
                .hasMessage("Correo o contraseña incorrectos");
    }

    @Test
    void keycloakConErrorInternoLanzaServicioNoDisponible() {
        respuestas.put(TOKEN, new Respuesta(500, "{}", null));

        assertThatThrownBy(() -> cliente.iniciarSesion("ciudadano1", "ciudadano123"))
                .isInstanceOf(ServicioNoDisponibleException.class);
    }

    @Test
    void keycloakApagadoLanzaServicioNoDisponible() {
        servidor.stop(0);

        assertThatThrownBy(() -> cliente.iniciarSesion("ciudadano1", "ciudadano123"))
                .isInstanceOf(ServicioNoDisponibleException.class);
    }

    @Test
    void refreshVencidoLanzaAutenticacionException() {
        respuestas.put(TOKEN, new Respuesta(400, "{\"error\":\"invalid_grant\"}", null));

        assertThatThrownBy(() -> cliente.renovar("vencido"))
                .isInstanceOf(AutenticacionException.class)
                .hasMessage("La sesión expiró, inicia sesión de nuevo");
    }

    @Test
    void crearUsuarioLoCreaYLeAsignaElRol() {
        respuestas.put(TOKEN, new Respuesta(200, TOKEN_JSON, null));
        respuestas.put("POST /admin/realms/cuidagua/users", new Respuesta(201, "",
                "http://keycloak/admin/realms/cuidagua/users/abc-123"));
        respuestas.put("GET /admin/realms/cuidagua/roles/CIUDADANO",
                new Respuesta(200, "{\"id\":\"rol-1\",\"name\":\"CIUDADANO\"}", null));
        respuestas.put("POST /admin/realms/cuidagua/users/abc-123/role-mappings/realm", new Respuesta(204, "", null));

        String id = cliente.crearUsuario(
                new NuevoUsuarioKeycloak("María", "González", " Maria@Correo.com ", "secreta123"), "CIUDADANO");

        assertThat(id).isEqualTo("abc-123");
        assertThat(recibidas.get(0)).contains("grant_type=client_credentials", "client_id=cuidagua-api",
                "client_secret=secreto");
        assertThat(recibidas.get(1)).startsWith("POST /admin/realms/cuidagua/users ")
                .contains("\"username\":\"maria@correo.com\"", "\"email\":\"maria@correo.com\"",
                        "\"emailVerified\":false",
                        "\"firstName\":\"María\"", "\"lastName\":\"González\"", "\"value\":\"secreta123\"");
        assertThat(recibidas.get(3)).startsWith("POST /admin/realms/cuidagua/users/abc-123/role-mappings/realm")
                .contains("\"name\":\"CIUDADANO\"");
    }

    @Test
    void crearUsuarioConCorreoRepetidoLanzaConflicto() {
        respuestas.put(TOKEN, new Respuesta(200, TOKEN_JSON, null));
        respuestas.put("POST /admin/realms/cuidagua/users",
                new Respuesta(409, "{\"errorMessage\":\"User exists with same username\"}", null));

        assertThatThrownBy(() -> cliente.crearUsuario(
                new NuevoUsuarioKeycloak("María", "González", "maria@correo.com", "secreta123"), "CIUDADANO"))
                .isInstanceOf(ConflictoException.class)
                .hasMessage("Ya existe una cuenta con el correo maria@correo.com");
    }

    @Test
    void crearUsuarioSinClienteDeAdministracionLanzaServicioNoDisponible() {
        respuestas.put(TOKEN, new Respuesta(401, "{\"error\":\"unauthorized_client\"}", null));

        assertThatThrownBy(() -> cliente.crearUsuario(
                new NuevoUsuarioKeycloak("María", "González", "maria@correo.com", "secreta123"), "CIUDADANO"))
                .isInstanceOf(ServicioNoDisponibleException.class)
                .hasMessage("El registro de cuentas no está disponible");
    }

    @Test
    void siNoSePuedeAsignarElRolSeEliminaLaCuentaYElRegistroFalla() {
        respuestas.put(TOKEN, new Respuesta(200, TOKEN_JSON, null));
        respuestas.put("POST /admin/realms/cuidagua/users", new Respuesta(201, "",
                "http://keycloak/admin/realms/cuidagua/users/abc-123"));
        respuestas.put("GET /admin/realms/cuidagua/roles/CIUDADANO", new Respuesta(403, "{}", null));
        respuestas.put("DELETE /admin/realms/cuidagua/users/abc-123", new Respuesta(204, "", null));

        assertThatThrownBy(() -> cliente.crearUsuario(
                new NuevoUsuarioKeycloak("María", "González", "maria@correo.com", "secreta123"), "CIUDADANO"))
                .isInstanceOf(ServicioNoDisponibleException.class)
                .hasMessage(KeycloakClient.MSG_REGISTRO_INCOMPLETO);
        assertThat(recibidas).anyMatch(r -> r.startsWith("DELETE /admin/realms/cuidagua/users/abc-123"));
    }

    @Test
    void siFallaElRolYTampocoSePuedeEliminarLaCuentaElRegistroFallaIgual() {
        respuestas.put(TOKEN, new Respuesta(200, TOKEN_JSON, null));
        respuestas.put("POST /admin/realms/cuidagua/users", new Respuesta(201, "",
                "http://keycloak/admin/realms/cuidagua/users/abc-123"));
        respuestas.put("GET /admin/realms/cuidagua/roles/CIUDADANO", new Respuesta(200,
                "{\"id\":\"rol-1\",\"name\":\"CIUDADANO\"}", null));
        respuestas.put("POST /admin/realms/cuidagua/users/abc-123/role-mappings/realm", new Respuesta(500, "{}", null));
        respuestas.put("DELETE /admin/realms/cuidagua/users/abc-123", new Respuesta(500, "{}", null));

        assertThatThrownBy(() -> cliente.crearUsuario(
                new NuevoUsuarioKeycloak("María", "González", "maria@correo.com", "secreta123"), "CIUDADANO"))
                .isInstanceOf(ServicioNoDisponibleException.class)
                .hasMessage(KeycloakClient.MSG_REGISTRO_INCOMPLETO);
    }

    @Test
    void existeUsuarioDistingueCuentaBorradaDeCuentaActiva() {
        respuestas.put(TOKEN, new Respuesta(200, TOKEN_JSON, null));
        respuestas.put("GET /admin/realms/cuidagua/users/activa", new Respuesta(200, "{\"id\":\"activa\"}", null));
        respuestas.put("GET /admin/realms/cuidagua/users/borrada", new Respuesta(404, "{}", null));

        assertThat(cliente.existeUsuario("activa")).isTrue();
        assertThat(cliente.existeUsuario("borrada")).isFalse();
    }

    @Test
    void siNoSePuedeComprobarLaCuentaSeAsumeQueExiste() {
        respuestas.put(TOKEN, new Respuesta(500, "{}", null));

        assertThat(cliente.existeUsuario("cualquiera")).isTrue();
    }

    @Test
    void sinSecretElRegistroNoEstaDisponibleYNoSeLlamaAKeycloak() {
        KeycloakClient sinSecret = clienteConSecret("", false);

        assertThatThrownBy(() -> sinSecret.crearUsuario(
                new NuevoUsuarioKeycloak("María", "González", "maria@correo.com", "secreta123"), "CIUDADANO"))
                .isInstanceOf(ServicioNoDisponibleException.class)
                .hasMessage(KeycloakClient.MSG_REGISTRO_NO_DISPONIBLE);
        assertThat(recibidas).isEmpty();
    }

    @Test
    void elSecretDeDesarrolloSoloSeAceptaSiSePermiteExplicitamente() {
        assertThatThrownBy(() -> clienteConSecret(KeycloakClient.SECRET_DESARROLLO, false))
                .isInstanceOf(IllegalStateException.class);

        assertThat(clienteConSecret(KeycloakClient.SECRET_DESARROLLO, true)).isNotNull();
    }
}
