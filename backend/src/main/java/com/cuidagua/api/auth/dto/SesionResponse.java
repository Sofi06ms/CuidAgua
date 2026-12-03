package com.cuidagua.api.auth.dto;

import com.cuidagua.api.usuario.dto.UsuarioResponse;

/**
 * Sesión iniciada: tokens de Keycloak y datos del usuario.
 * <p>
 * La app manda {@code accessToken} en el header {@code Authorization: Bearer ...} de cada petición protegida.
 * Cuando vence ({@code expiraEn} segundos), llama a {@code POST /api/auth/refresh} con el {@code refreshToken}.
 *
 * @param accessToken      token para el header Authorization
 * @param tipoToken        siempre "Bearer"
 * @param expiraEn         segundos de vida del accessToken
 * @param refreshToken     token para renovar la sesión sin pedir la contraseña
 * @param refreshExpiraEn  segundos de vida del refreshToken
 * @param usuario          id, nombre, correo y rol (ciudadano, personal o administrador)
 */
public record SesionResponse(
        String accessToken,
        String tipoToken,
        long expiraEn,
        String refreshToken,
        long refreshExpiraEn,
        UsuarioResponse usuario
) {
}
