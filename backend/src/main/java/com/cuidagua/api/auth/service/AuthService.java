package com.cuidagua.api.auth.service;

import com.cuidagua.api.auth.dto.LoginRequest;
import com.cuidagua.api.auth.dto.RefreshRequest;
import com.cuidagua.api.auth.dto.RegistroRequest;
import com.cuidagua.api.auth.dto.SesionResponse;
import com.cuidagua.api.auth.keycloak.KeycloakClient;
import com.cuidagua.api.auth.keycloak.NuevoUsuarioKeycloak;
import com.cuidagua.api.auth.keycloak.TokenKeycloak;
import com.cuidagua.api.common.exception.ServicioNoDisponibleException;
import com.cuidagua.api.usuario.dto.UsuarioResponse;
import com.cuidagua.api.usuario.dto.UsuarioToken;
import com.cuidagua.api.usuario.service.UsuarioService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.stereotype.Service;

/**
 * Inicio de sesión, registro de ciudadanos y renovación de sesión.
 * <p>
 * Keycloak sigue siendo quien guarda las contraseñas y emite los tokens; la API solo hace de intermediario
 * para que la app no tenga que hablar con Keycloak. Después de obtener el token, se valida con el mismo
 * {@link JwtDecoder} que usan las rutas protegidas y se sincroniza el usuario en la tabla usuarios.
 */
@Service
public class AuthService {

    private static final Logger log = LoggerFactory.getLogger(AuthService.class);

    /** Rol de Keycloak que reciben las cuentas creadas desde la app. */
    static final String ROL_REGISTRO = "CIUDADANO";

    private final KeycloakClient keycloak;
    private final JwtDecoder jwtDecoder;
    private final UsuarioService usuarioService;

    public AuthService(KeycloakClient keycloak, JwtDecoder jwtDecoder, UsuarioService usuarioService) {
        this.keycloak = keycloak;
        this.jwtDecoder = jwtDecoder;
        this.usuarioService = usuarioService;
    }

    public SesionResponse iniciarSesion(LoginRequest request) {
        TokenKeycloak token = keycloak.iniciarSesion(request.correo().trim(), request.contrasena());
        return sesion(token);
    }

    /**
     * Crea la cuenta y devuelve la sesión iniciada. Si algo falla después de crear la cuenta en Keycloak
     * (iniciar la sesión o registrar al usuario en la base), la cuenta se elimina y se propaga el error:
     * el registro termina completo o no deja nada a medias.
     */
    public SesionResponse registrar(RegistroRequest request) {
        String idCuenta = keycloak.crearUsuario(new NuevoUsuarioKeycloak(request.nombre(), request.apellidos(),
                request.correo(), request.contrasena()), ROL_REGISTRO);
        try {
            TokenKeycloak token = keycloak.iniciarSesion(request.correo().trim(), request.contrasena());
            return sesion(token);
        } catch (RuntimeException ex) {
            log.warn("El registro de {} no terminó ({}); se elimina la cuenta {}", request.correo(), ex.getMessage(),
                    idCuenta);
            keycloak.eliminarCuentaIncompleta(idCuenta);
            throw ex;
        }
    }

    public SesionResponse renovar(RefreshRequest request) {
        return sesion(keycloak.renovar(request.refreshToken().trim()));
    }

    private SesionResponse sesion(TokenKeycloak token) {
        Jwt jwt;
        try {
            jwt = jwtDecoder.decode(token.accessToken());
        } catch (JwtException ex) {
            // Normalmente: el issuer con el que la API llama a Keycloak (KEYCLOAK_URL) no está en KEYCLOAK_ISSUERS.
            log.error("La API no acepta el token que acaba de emitir Keycloak. Revisa que KEYCLOAK_ISSUERS incluya "
                    + "KEYCLOAK_URL + /realms/<realm>. Detalle: {}", ex.getMessage());
            throw new ServicioNoDisponibleException("El servicio de inicio de sesión no está disponible", ex);
        }
        UsuarioResponse usuario = UsuarioResponse.desde(usuarioService.sincronizar(UsuarioToken.desde(jwt)));
        return new SesionResponse(token.accessToken(), "Bearer", token.expiresIn(),
                token.refreshToken(), token.refreshExpiresIn(), usuario);
    }
}
