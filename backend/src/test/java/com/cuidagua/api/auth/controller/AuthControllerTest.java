package com.cuidagua.api.auth.controller;

import com.cuidagua.api.auth.dto.LoginRequest;
import com.cuidagua.api.auth.dto.RefreshRequest;
import com.cuidagua.api.auth.dto.RegistroRequest;
import com.cuidagua.api.auth.dto.SesionResponse;
import com.cuidagua.api.auth.service.AuthService;
import com.cuidagua.api.common.exception.AutenticacionException;
import com.cuidagua.api.common.exception.ConflictoException;
import com.cuidagua.api.common.exception.ServicioNoDisponibleException;
import com.cuidagua.api.config.JsonSecurityHandlers;
import com.cuidagua.api.config.SecurityConfig;
import com.cuidagua.api.usuario.dto.UsuarioResponse;
import com.cuidagua.api.usuario.entity.RolUsuario;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AuthController.class)
@Import({SecurityConfig.class, JsonSecurityHandlers.class})
class AuthControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AuthService authService;

    @MockitoBean
    private JwtDecoder jwtDecoder;

    private static SesionResponse sesion(RolUsuario rol) {
        return new SesionResponse("token-acceso", "Bearer", 1800, "token-refresh", 1800,
                new UsuarioResponse(5, "Carla Ciudadana", "ciudadano1@cuidagua.local", rol, 1, "Centro"));
    }

    @Test
    void loginSinTokenDevuelveLaSesionYElRol() throws Exception {
        when(authService.iniciarSesion(any(LoginRequest.class))).thenReturn(sesion(RolUsuario.CIUDADANO));

        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"correo\":\"ciudadano1@cuidagua.local\",\"contrasena\":\"ciudadano123\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.exito").value(true))
                .andExpect(jsonPath("$.datos.accessToken").value("token-acceso"))
                .andExpect(jsonPath("$.datos.tipoToken").value("Bearer"))
                .andExpect(jsonPath("$.datos.expiraEn").value(1800))
                .andExpect(jsonPath("$.datos.refreshToken").value("token-refresh"))
                .andExpect(jsonPath("$.datos.usuario.id").value(5))
                .andExpect(jsonPath("$.datos.usuario.rol").value("ciudadano"));
    }

    @Test
    void loginAceptaUsuarioYPasswordComoNombresAlternativos() throws Exception {
        when(authService.iniciarSesion(any(LoginRequest.class))).thenReturn(sesion(RolUsuario.ADMINISTRADOR));

        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"usuario\":\"admin1\",\"password\":\"admin123\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.datos.usuario.rol").value("administrador"));

        verify(authService).iniciarSesion(new LoginRequest("admin1", "admin123"));
    }

    @Test
    void loginConTokenVencidoEnElHeaderFuncionaIgual() throws Exception {
        when(authService.iniciarSesion(any(LoginRequest.class))).thenReturn(sesion(RolUsuario.CIUDADANO));

        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .header("Authorization", "Bearer token-vencido")
                        .content("{\"correo\":\"ciudadano1\",\"contrasena\":\"ciudadano123\"}"))
                .andExpect(status().isOk());

        verifyNoInteractions(jwtDecoder);
    }

    @Test
    void loginSinDatosDevuelve400ConLosCampos() throws Exception {
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.exito").value(false))
                .andExpect(jsonPath("$.errores.correo").exists())
                .andExpect(jsonPath("$.errores.contrasena").exists());

        verifyNoInteractions(authService);
    }

    @Test
    void loginConCredencialesIncorrectasDevuelve401() throws Exception {
        when(authService.iniciarSesion(any(LoginRequest.class)))
                .thenThrow(new AutenticacionException("credenciales", "Correo o contraseña incorrectos"));

        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"correo\":\"ciudadano1\",\"contrasena\":\"mala\"}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.exito").value(false))
                .andExpect(jsonPath("$.mensaje").value("Correo o contraseña incorrectos"))
                .andExpect(jsonPath("$.errores.credenciales").exists());
    }

    @Test
    void loginConKeycloakCaidoDevuelve503() throws Exception {
        when(authService.iniciarSesion(any(LoginRequest.class)))
                .thenThrow(new ServicioNoDisponibleException("El servicio de inicio de sesión no está disponible"));

        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"correo\":\"ciudadano1\",\"contrasena\":\"ciudadano123\"}"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.exito").value(false));
    }

    @Test
    void registroDevuelve201ConLaSesion() throws Exception {
        when(authService.registrar(any(RegistroRequest.class))).thenReturn(sesion(RolUsuario.CIUDADANO));

        mockMvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"nombre":"María","apellidos":"González","correo":"maria@correo.com",
                                 "contrasena":"secreta123"}"""))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.exito").value(true))
                .andExpect(jsonPath("$.mensaje").value("Cuenta creada"))
                .andExpect(jsonPath("$.datos.accessToken").value("token-acceso"));
    }

    @Test
    void registroValidaCorreoYContrasena() throws Exception {
        mockMvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"nombre":"María","apellidos":"González","correo":"no-es-correo",
                                 "contrasena":"123"}"""))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errores.correo").value("El correo no es válido"))
                .andExpect(jsonPath("$.errores.contrasena")
                        .value("La contraseña debe tener entre 6 y 64 caracteres"));

        verifyNoInteractions(authService);
    }

    @Test
    void registroConCorreoRepetidoDevuelve409() throws Exception {
        when(authService.registrar(any(RegistroRequest.class)))
                .thenThrow(new ConflictoException("correo", "Ya existe una cuenta con el correo maria@correo.com"));

        mockMvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"nombre":"María","apellidos":"González","correo":"maria@correo.com",
                                 "contrasena":"secreta123"}"""))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errores.correo").value("Ya existe una cuenta con el correo maria@correo.com"));
    }

    @Test
    void refreshDevuelveLaSesionRenovada() throws Exception {
        when(authService.renovar(any(RefreshRequest.class))).thenReturn(sesion(RolUsuario.PERSONAL));

        mockMvc.perform(post("/api/auth/refresh").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"token-refresh\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mensaje").value("Sesión renovada"))
                .andExpect(jsonPath("$.datos.usuario.rol").value("personal"));
    }

    @Test
    void refreshVencidoDevuelve401() throws Exception {
        when(authService.renovar(any(RefreshRequest.class)))
                .thenThrow(new AutenticacionException("refreshToken", "La sesión expiró, inicia sesión de nuevo"));

        mockMvc.perform(post("/api/auth/refresh").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"vencido\"}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.mensaje").value("La sesión expiró, inicia sesión de nuevo"));
    }
}
