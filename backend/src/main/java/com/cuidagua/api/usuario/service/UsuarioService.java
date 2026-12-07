package com.cuidagua.api.usuario.service;

import com.cuidagua.api.auth.keycloak.KeycloakClient;
import com.cuidagua.api.colonia.entity.Colonia;
import com.cuidagua.api.common.exception.ConflictoException;
import com.cuidagua.api.usuario.dto.UsuarioToken;
import com.cuidagua.api.usuario.entity.Usuario;
import com.cuidagua.api.usuario.repository.UsuarioRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

/**
 * Relaciona el usuario del token de Keycloak con la tabla usuarios.
 * Keycloak es la fuente de verdad: nombre, correo y rol se actualizan en cada sincronización.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class UsuarioService {

    private final UsuarioRepository usuarioRepository;
    private final KeycloakClient keycloakClient;

    /**
     * Devuelve el usuario del token y lo crea si es su primera petición.
     * <ol>
     *   <li>Busca por keycloak_id (claim "sub").</li>
     *   <li>Si no existe y hay un usuario con el mismo correo, lo vincula a la cuenta del token solo si
     *       Keycloak marca el correo como verificado y además esa fila no tiene keycloak_id (dada de alta
     *       desde un script) o su cuenta anterior ya no existe en Keycloak (por ejemplo, porque el contenedor
     *       de Keycloak se recreó). Así no hace falta borrar la base de datos al recrear Keycloak.</li>
     *   <li>Si no, crea el usuario con credencial_hash = 'KEYCLOAK'.</li>
     * </ol>
     *
     * @throws ConflictoException si el correo ya pertenece a otro usuario
     */
    @Transactional
    public Usuario sincronizar(UsuarioToken token) {
        Usuario usuario = usuarioRepository.findByKeycloakId(token.keycloakId()).orElse(null);

        Optional<Usuario> conMismoCorreo = usuarioRepository.findByCorreo(token.correo());
        if (conMismoCorreo.isPresent() && conMismoCorreo.get() != usuario) {
            Usuario otro = conMismoCorreo.get();
            boolean vinculable = usuario == null && token.correoVerificado()
                    && (otro.getKeycloakId() == null || !keycloakClient.existeUsuario(otro.getKeycloakId()));
            if (!vinculable) {
                throw new ConflictoException("correo",
                        "El correo " + token.correo() + " ya está registrado con otra cuenta");
            }
            if (otro.getKeycloakId() != null) {
                log.info("La cuenta {} ya no existe en Keycloak; el usuario {} se vincula a la cuenta {}",
                        otro.getKeycloakId(), otro.getId(), token.keycloakId());
            }
            usuario = otro;
        }

        if (usuario == null) {
            usuario = new Usuario();
            usuario.setCredencialHash(Usuario.CREDENCIAL_EXTERNA);
        }
        usuario.setKeycloakId(token.keycloakId());
        usuario.setNombre(token.nombre());
        usuario.setCorreo(token.correo());
        usuario.setRol(token.rol());
        return usuarioRepository.save(usuario);
    }

    /** Guarda la colonia del usuario (la elige al crear su cuenta). */
    @Transactional
    public Usuario asignarColonia(Usuario usuario, Colonia colonia) {
        usuario.setColonia(colonia);
        return usuarioRepository.save(usuario);
    }
}
