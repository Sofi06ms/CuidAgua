package com.cuidagua.api.auth.keycloak;

import com.cuidagua.api.common.exception.AutenticacionException;
import com.cuidagua.api.common.exception.ConflictoException;
import com.cuidagua.api.common.exception.ServicioNoDisponibleException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.net.URI;
import java.time.Duration;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Habla con Keycloak por HTTP:
 * <ul>
 *   <li>Pide tokens con usuario y contraseña (cliente público {@code cuidagua-app}).</li>
 *   <li>Renueva tokens con el refresh token.</li>
 *   <li>Crea cuentas de ciudadanos con la API de administración (cliente confidencial {@code cuidagua-api},
 *       que tiene una cuenta de servicio con permiso para administrar usuarios del realm).</li>
 * </ul>
 * Los datos de conexión se configuran en application.yml ({@code cuidagua.keycloak.*}).
 */
@Component
public class KeycloakClient {

    private static final Logger log = LoggerFactory.getLogger(KeycloakClient.class);

    static final String MSG_NO_DISPONIBLE = "El servicio de inicio de sesión no está disponible";

    private final RestClient http;
    private final String realm;
    private final String appClientId;
    private final String adminClientId;
    private final String adminClientSecret;

    public KeycloakClient(@Value("${cuidagua.keycloak.url}") String url,
                          @Value("${cuidagua.keycloak.realm}") String realm,
                          @Value("${cuidagua.keycloak.app-client-id}") String appClientId,
                          @Value("${cuidagua.keycloak.admin-client-id}") String adminClientId,
                          @Value("${cuidagua.keycloak.admin-client-secret}") String adminClientSecret) {
        SimpleClientHttpRequestFactory tiempos = new SimpleClientHttpRequestFactory();
        tiempos.setConnectTimeout(Duration.ofSeconds(5));
        tiempos.setReadTimeout(Duration.ofSeconds(10));
        this.http = RestClient.builder()
                .baseUrl(url.endsWith("/") ? url.substring(0, url.length() - 1) : url)
                .requestFactory(tiempos)
                .build();
        this.realm = realm;
        this.appClientId = appClientId;
        this.adminClientId = adminClientId;
        this.adminClientSecret = adminClientSecret;
    }

    /**
     * Inicia sesión con usuario (o correo) y contraseña.
     *
     * @throws AutenticacionException        si las credenciales son incorrectas o la cuenta está deshabilitada
     * @throws ServicioNoDisponibleException si Keycloak no responde
     */
    public TokenKeycloak iniciarSesion(String usuario, String contrasena) {
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
        form.add("grant_type", "password");
        form.add("client_id", appClientId);
        form.add("username", usuario);
        form.add("password", contrasena);
        form.add("scope", "openid");
        try {
            return pedirToken(form);
        } catch (HttpClientErrorException ex) {
            if (ex.getStatusCode() == HttpStatus.UNAUTHORIZED || ex.getStatusCode() == HttpStatus.BAD_REQUEST) {
                log.debug("Keycloak rechazó el inicio de sesión de {}: {}", usuario, ex.getResponseBodyAsString());
                throw new AutenticacionException("credenciales", "Correo o contraseña incorrectos");
            }
            throw noDisponible("iniciar sesión", ex);
        } catch (RestClientException ex) {
            throw noDisponible("iniciar sesión", ex);
        }
    }

    /**
     * Pide un token nuevo con el refresh token.
     *
     * @throws AutenticacionException si el refresh token venció o no es válido
     */
    public TokenKeycloak renovar(String refreshToken) {
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
        form.add("grant_type", "refresh_token");
        form.add("client_id", appClientId);
        form.add("refresh_token", refreshToken);
        try {
            return pedirToken(form);
        } catch (HttpClientErrorException ex) {
            if (ex.getStatusCode() == HttpStatus.UNAUTHORIZED || ex.getStatusCode() == HttpStatus.BAD_REQUEST) {
                throw new AutenticacionException("refreshToken", "La sesión expiró, inicia sesión de nuevo");
            }
            throw noDisponible("renovar la sesión", ex);
        } catch (RestClientException ex) {
            throw noDisponible("renovar la sesión", ex);
        }
    }

    /**
     * Crea la cuenta en Keycloak (correo como nombre de usuario, correo marcado como verificado)
     * y le asigna el rol de realm indicado.
     *
     * @return id de Keycloak del usuario creado (claim "sub" de sus tokens)
     * @throws ConflictoException si ya existe una cuenta con ese correo
     */
    public String crearUsuario(NuevoUsuarioKeycloak nuevo, String rolRealm) {
        String tokenAdmin = tokenAdmin();
        String correo = nuevo.correo().trim().toLowerCase(Locale.ROOT);

        Map<String, Object> cuerpo = Map.of(
                "username", correo,
                "email", correo,
                "emailVerified", true,
                "enabled", true,
                "firstName", nuevo.nombre().trim(),
                "lastName", nuevo.apellidos().trim(),
                "credentials", List.of(Map.of(
                        "type", "password",
                        "value", nuevo.contrasena(),
                        "temporary", false)));

        String id;
        try {
            ResponseEntity<Void> respuesta = http.post()
                    .uri("/admin/realms/{realm}/users", realm)
                    .headers(h -> h.setBearerAuth(tokenAdmin))
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(cuerpo)
                    .retrieve()
                    .toBodilessEntity();
            id = idDesdeLocation(respuesta.getHeaders().getLocation());
        } catch (HttpClientErrorException ex) {
            if (ex.getStatusCode() == HttpStatus.CONFLICT) {
                throw new ConflictoException("correo", "Ya existe una cuenta con el correo " + correo);
            }
            if (ex.getStatusCode() == HttpStatus.BAD_REQUEST) {
                log.warn("Keycloak rechazó los datos del registro de {}: {}", correo, ex.getResponseBodyAsString());
                throw new ConflictoException("registro", "Keycloak rechazó los datos de la cuenta: "
                        + ex.getResponseBodyAsString());
            }
            throw noDisponible("crear la cuenta", ex);
        } catch (RestClientException ex) {
            throw noDisponible("crear la cuenta", ex);
        }

        asignarRol(tokenAdmin, id, rolRealm);
        return id;
    }

    private void asignarRol(String tokenAdmin, String idUsuario, String rolRealm) {
        try {
            Map<?, ?> rol = http.get()
                    .uri("/admin/realms/{realm}/roles/{rol}", realm, rolRealm)
                    .headers(h -> h.setBearerAuth(tokenAdmin))
                    .retrieve()
                    .body(Map.class);
            http.post()
                    .uri("/admin/realms/{realm}/users/{id}/role-mappings/realm", realm, idUsuario)
                    .headers(h -> h.setBearerAuth(tokenAdmin))
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(List.of(rol))
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientException ex) {
            // La cuenta ya existe; sin rol, la API la trata como ciudadano (ver UsuarioToken).
            log.error("Se creó el usuario {} en Keycloak pero no se le pudo asignar el rol {}. "
                    + "Revisa que la cuenta de servicio de {} tenga view-realm y manage-users.",
                    idUsuario, rolRealm, adminClientId, ex);
        }
    }

    /** Token de la cuenta de servicio del cliente confidencial (client_credentials). */
    private String tokenAdmin() {
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
        form.add("grant_type", "client_credentials");
        form.add("client_id", adminClientId);
        form.add("client_secret", adminClientSecret);
        try {
            return pedirToken(form).accessToken();
        } catch (RestClientException ex) {
            log.error("No se pudo obtener el token de administración del cliente {}. ¿Existe en el realm {} "
                    + "con cuenta de servicio y el mismo secret que KEYCLOAK_ADMIN_CLIENT_SECRET? "
                    + "Si el realm se importó antes de agregar ese cliente, recrea el contenedor de Keycloak.",
                    adminClientId, realm, ex);
            throw new ServicioNoDisponibleException("El registro de cuentas no está disponible", ex);
        }
    }

    private TokenKeycloak pedirToken(MultiValueMap<String, String> form) {
        TokenKeycloak token = http.post()
                .uri("/realms/{realm}/protocol/openid-connect/token", realm)
                .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                .body(form)
                .retrieve()
                .body(TokenKeycloak.class);
        if (token == null || token.accessToken() == null) {
            throw new ServicioNoDisponibleException(MSG_NO_DISPONIBLE);
        }
        return token;
    }

    private static String idDesdeLocation(URI location) {
        if (location == null) {
            throw new ServicioNoDisponibleException("Keycloak no devolvió el id de la cuenta creada");
        }
        String ruta = location.getPath();
        return ruta.substring(ruta.lastIndexOf('/') + 1);
    }

    private ServicioNoDisponibleException noDisponible(String accion, Exception ex) {
        log.error("Error al {} con Keycloak: {}", accion, ex.getMessage());
        return new ServicioNoDisponibleException(MSG_NO_DISPONIBLE, ex);
    }
}
