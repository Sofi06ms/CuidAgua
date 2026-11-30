package com.cuidagua.api.auth.keycloak;

/** Datos para crear una cuenta en Keycloak. El correo se usa también como nombre de usuario. */
public record NuevoUsuarioKeycloak(String nombre, String apellidos, String correo, String contrasena) {
}
