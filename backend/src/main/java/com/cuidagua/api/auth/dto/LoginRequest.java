package com.cuidagua.api.auth.dto;

import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * Datos para iniciar sesión.
 *
 * @param correo     correo del usuario; también se acepta el nombre de usuario de Keycloak (ej. ciudadano1).
 *                   En el JSON puede llamarse "correo", "usuario" o "username".
 * @param contrasena contraseña de la cuenta
 */
public record LoginRequest(

        @NotBlank(message = "El correo es obligatorio")
        @Size(max = 150, message = "El correo no puede superar los 150 caracteres")
        @JsonAlias({"usuario", "username"})
        String correo,

        @NotBlank(message = "La contraseña es obligatoria")
        @Size(max = 64, message = "La contraseña no puede superar los 64 caracteres")
        @JsonAlias({"password"})
        String contrasena
) {
}
