package com.cuidagua.api.auth.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

/**
 * Datos para que un ciudadano cree su cuenta. La cuenta se crea en Keycloak con el rol CIUDADANO.
 * El correo se usa también como nombre de usuario.
 * <p>
 * Los apellidos son opcionales: si no vienen, se toman del nombre completo (todo lo que va después
 * de la primera palabra), así la app puede tener un solo campo "Nombre completo".
 * La colonia es opcional y se indica con {@code coloniaId} o con {@code colonia} (nombre).
 */
public record RegistroRequest(

        @NotBlank(message = "El nombre es obligatorio")
        @Size(min = 2, max = 100, message = "El nombre debe tener entre 2 y 100 caracteres")
        String nombre,

        @Size(max = 50, message = "Los apellidos no pueden superar los 50 caracteres")
        String apellidos,

        @NotBlank(message = "El correo es obligatorio")
        @Email(message = "El correo no es válido")
        @Size(max = 150, message = "El correo no puede superar los 150 caracteres")
        String correo,

        @NotBlank(message = "La contraseña es obligatoria")
        @Size(min = 6, max = 64, message = "La contraseña debe tener entre 6 y 64 caracteres")
        String contrasena,

        @Positive(message = "El id de la colonia no es válido")
        Integer coloniaId,

        @Size(max = 100, message = "La colonia no puede superar los 100 caracteres")
        String colonia
) {
}
