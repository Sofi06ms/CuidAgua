package com.cuidagua.api.auth.service;

import com.cuidagua.api.auth.dto.LoginRequest;
import com.cuidagua.api.auth.dto.RegistroRequest;
import com.cuidagua.api.auth.dto.SesionResponse;
import com.cuidagua.api.auth.keycloak.KeycloakClient;
import com.cuidagua.api.auth.keycloak.NuevoUsuarioKeycloak;
import com.cuidagua.api.auth.keycloak.TokenKeycloak;
import com.cuidagua.api.colonia.entity.Colonia;
import com.cuidagua.api.colonia.service.ColoniaService;
import com.cuidagua.api.common.exception.ConflictoException;
import com.cuidagua.api.common.exception.ReglaNegocioException;
import com.cuidagua.api.common.exception.ServicioNoDisponibleException;
import com.cuidagua.api.usuario.dto.UsuarioToken;
import com.cuidagua.api.usuario.entity.RolUsuario;
import com.cuidagua.api.usuario.entity.Usuario;
import com.cuidagua.api.usuario.service.UsuarioService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;

import java.time.Instant;
import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class AuthServiceTest {

    private KeycloakClient keycloak;
    private JwtDecoder jwtDecoder;
    private UsuarioService usuarioService;
    private ColoniaService coloniaService;
    private AuthService authService;

    private static final TokenKeycloak TOKEN = new TokenKeycloak("acceso", 1800, "refresh", 3600, "Bearer");

    @BeforeEach
    void preparar() {
        keycloak = mock(KeycloakClient.class);
        jwtDecoder = mock(JwtDecoder.class);
        usuarioService = mock(UsuarioService.class);
        coloniaService = mock(ColoniaService.class);
        authService = new AuthService(keycloak, jwtDecoder, usuarioService, coloniaService);
    }

    private static Jwt jwt() {
        return Jwt.withTokenValue("acceso")
                .header("alg", "RS256")
                .subject("id-ciudadano1")
                .claim("name", "Carla Ciudadana")
                .claim("email", "ciudadano1@cuidagua.local")
                .claim("email_verified", true)
                .claim("realm_access", Map.of("roles", List.of("CIUDADANO")))
                .issuedAt(Instant.now())
                .expiresAt(Instant.now().plusSeconds(1800))
                .build();
    }

    private static Usuario usuario() {
        Usuario usuario = new Usuario();
        usuario.setId(5);
        usuario.setNombre("Carla Ciudadana");
        usuario.setCorreo("ciudadano1@cuidagua.local");
        usuario.setRol(RolUsuario.CIUDADANO);
        return usuario;
    }

    @Test
    void iniciarSesionValidaElTokenYSincronizaElUsuario() {
        when(keycloak.iniciarSesion("ciudadano1", "ciudadano123")).thenReturn(TOKEN);
        when(jwtDecoder.decode("acceso")).thenReturn(jwt());
        when(usuarioService.sincronizar(any(UsuarioToken.class))).thenReturn(usuario());

        SesionResponse sesion = authService.iniciarSesion(new LoginRequest(" ciudadano1 ", "ciudadano123"));

        assertThat(sesion.accessToken()).isEqualTo("acceso");
        assertThat(sesion.tipoToken()).isEqualTo("Bearer");
        assertThat(sesion.expiraEn()).isEqualTo(1800);
        assertThat(sesion.refreshToken()).isEqualTo("refresh");
        assertThat(sesion.usuario().id()).isEqualTo(5);
        assertThat(sesion.usuario().rol()).isEqualTo(RolUsuario.CIUDADANO);

        ArgumentCaptor<UsuarioToken> captor = ArgumentCaptor.forClass(UsuarioToken.class);
        verify(usuarioService).sincronizar(captor.capture());
        assertThat(captor.getValue().keycloakId()).isEqualTo("id-ciudadano1");
    }

    @Test
    void registrarCreaLaCuentaComoCiudadanoEIniciaSesion() {
        when(keycloak.iniciarSesion("maria@correo.com", "secreta123")).thenReturn(TOKEN);
        when(jwtDecoder.decode("acceso")).thenReturn(jwt());
        when(usuarioService.sincronizar(any(UsuarioToken.class))).thenReturn(usuario());

        SesionResponse sesion = authService.registrar(
                new RegistroRequest("María", "González", "maria@correo.com", "secreta123", null, null));

        verify(keycloak).crearUsuario(
                eq(new NuevoUsuarioKeycloak("María", "González", "maria@correo.com", "secreta123")),
                eq("CIUDADANO"));
        assertThat(sesion.accessToken()).isEqualTo("acceso");
    }

    @Test
    void registrarConNombreCompletoYColoniaSeparaApellidosYGuardaLaColonia() {
        Colonia centro = new Colonia();
        centro.setId(1);
        centro.setNombre("Centro");
        Usuario conColonia = usuario();
        conColonia.setColonia(centro);
        when(coloniaService.buscarParaSolicitud(null, "Centro", "colonia")).thenReturn(centro);
        when(keycloak.iniciarSesion("maria@correo.com", "secreta123")).thenReturn(TOKEN);
        when(jwtDecoder.decode("acceso")).thenReturn(jwt());
        when(usuarioService.sincronizar(any(UsuarioToken.class))).thenReturn(usuario());
        when(usuarioService.asignarColonia(any(Usuario.class), eq(centro))).thenReturn(conColonia);

        SesionResponse sesion = authService.registrar(
                new RegistroRequest("María González López", null, "maria@correo.com", "secreta123", null, "Centro"));

        verify(keycloak).crearUsuario(
                eq(new NuevoUsuarioKeycloak("María", "González López", "maria@correo.com", "secreta123")),
                eq("CIUDADANO"));
        assertThat(sesion.usuario().colonia()).isEqualTo("Centro");
    }

    @Test
    void registrarConUnaSolaPalabraSinApellidosNoCreaLaCuenta() {
        assertThatThrownBy(() -> authService.registrar(
                new RegistroRequest("María", null, "maria@correo.com", "secreta123", null, null)))
                .isInstanceOf(ReglaNegocioException.class);
        verifyNoInteractions(keycloak);
    }

    @Test
    void siLaApiNoAceptaElTokenRespondeServicioNoDisponible() {
        when(keycloak.iniciarSesion("ciudadano1", "ciudadano123")).thenReturn(TOKEN);
        when(jwtDecoder.decode("acceso")).thenThrow(new BadJwtException("issuer no permitido"));

        assertThatThrownBy(() -> authService.iniciarSesion(new LoginRequest("ciudadano1", "ciudadano123")))
                .isInstanceOf(ServicioNoDisponibleException.class);
        verifyNoInteractions(usuarioService);
    }

    @Test
    void siElRegistroNoTerminaSeEliminaLaCuentaCreada() {
        when(keycloak.crearUsuario(any(NuevoUsuarioKeycloak.class), eq("CIUDADANO"))).thenReturn("cuenta-nueva");
        when(keycloak.iniciarSesion("maria@correo.com", "secreta123")).thenReturn(TOKEN);
        when(jwtDecoder.decode("acceso")).thenReturn(jwt());
        when(usuarioService.sincronizar(any(UsuarioToken.class)))
                .thenThrow(new ConflictoException("correo", "El correo ya está registrado con otra cuenta"));

        assertThatThrownBy(() -> authService.registrar(
                new RegistroRequest("María", "González", "maria@correo.com", "secreta123", null, null)))
                .isInstanceOf(ConflictoException.class);
        verify(keycloak).eliminarCuentaIncompleta("cuenta-nueva");
    }
}
