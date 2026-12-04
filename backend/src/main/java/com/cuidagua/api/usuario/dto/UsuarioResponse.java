package com.cuidagua.api.usuario.dto;

import com.cuidagua.api.usuario.entity.RolUsuario;
import com.cuidagua.api.usuario.entity.Usuario;

/**
 * Datos del usuario que devuelve la API (GET /api/usuarios/me, login y registro).
 *
 * @param id        id de la tabla usuarios
 * @param nombre    nombre tomado del token de Keycloak
 * @param correo    correo en minúsculas
 * @param rol       ciudadano, personal o administrador
 * @param coloniaId id de la colonia que eligió al crear su cuenta (null si no tiene)
 * @param colonia   nombre de esa colonia (null si no tiene)
 */
public record UsuarioResponse(Integer id, String nombre, String correo, RolUsuario rol,
                              Integer coloniaId, String colonia) {

    public static UsuarioResponse desde(Usuario usuario) {
        return new UsuarioResponse(usuario.getId(), usuario.getNombre(), usuario.getCorreo(), usuario.getRol(),
                usuario.getColonia() == null ? null : usuario.getColonia().getId(),
                usuario.getColonia() == null ? null : usuario.getColonia().getNombre());
    }
}
