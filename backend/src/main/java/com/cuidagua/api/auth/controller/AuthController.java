package com.cuidagua.api.auth.controller;

import com.cuidagua.api.auth.dto.LoginRequest;
import com.cuidagua.api.auth.dto.RefreshRequest;
import com.cuidagua.api.auth.dto.RegistroRequest;
import com.cuidagua.api.auth.dto.SesionResponse;
import com.cuidagua.api.auth.service.AuthService;
import com.cuidagua.api.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Inicio de sesión y registro. Rutas públicas (no llevan token). */
@Tag(name = "Autenticación", description = "Iniciar sesión, crear cuenta de ciudadano y renovar la sesión")
@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @Operation(summary = "Iniciar sesión",
            description = """
                    Recibe correo (o nombre de usuario) y contraseña. Devuelve accessToken, refreshToken y los datos \
                    del usuario con su rol (ciudadano, personal o administrador) para decidir qué pantallas mostrar.
                    El accessToken se manda en el header Authorization: Bearer <token>.
                    401 si el correo o la contraseña son incorrectos.""")
    @PostMapping("/login")
    public ResponseEntity<ApiResponse<SesionResponse>> login(@Valid @RequestBody LoginRequest request) {
        return ResponseEntity.ok(ApiResponse.ok("Sesión iniciada", authService.iniciarSesion(request)));
    }

    @Operation(summary = "Crear cuenta de ciudadano",
            description = """
                    Crea la cuenta en Keycloak con el rol CIUDADANO (el correo es también el nombre de usuario) \
                    y devuelve la sesión ya iniciada, igual que el login. apellidos es opcional: si no viene, se toma \
                    del nombre completo. colonia (nombre) o coloniaId son opcionales y se guardan en el usuario.
                    409 si ya existe una cuenta con ese correo.""")
    @PostMapping("/registro")
    public ResponseEntity<ApiResponse<SesionResponse>> registro(@Valid @RequestBody RegistroRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Cuenta creada", authService.registrar(request)));
    }

    @Operation(summary = "Renovar la sesión",
            description = """
                    Recibe el refreshToken del login y devuelve tokens nuevos, sin pedir la contraseña.
                    401 si el refreshToken venció: la app debe mostrar de nuevo la pantalla de inicio de sesión.""")
    @PostMapping("/refresh")
    public ResponseEntity<ApiResponse<SesionResponse>> refresh(@Valid @RequestBody RefreshRequest request) {
        return ResponseEntity.ok(ApiResponse.ok("Sesión renovada", authService.renovar(request)));
    }
}
