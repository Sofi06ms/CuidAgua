package com.cuidagua.api.colonia.service;

import com.cuidagua.api.colonia.dto.ColoniaResponse;
import com.cuidagua.api.colonia.entity.Colonia;
import com.cuidagua.api.colonia.repository.ColoniaRepository;
import com.cuidagua.api.common.exception.ReglaNegocioException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ColoniaService {

    private final ColoniaRepository coloniaRepository;

    /** Colonias en orden alfabético; con zonaId solo las de esa zona. */
    @Transactional(readOnly = true)
    public List<ColoniaResponse> listar(Integer zonaId) {
        List<Colonia> colonias = zonaId == null
                ? coloniaRepository.findAllByOrderByNombreAsc()
                : coloniaRepository.findByZonaIdOrderByNombreAsc(zonaId);
        return colonias.stream().map(ColoniaResponse::desde).toList();
    }

    /**
     * Busca la colonia que viene en una solicitud, por id o por nombre (sin distinguir mayúsculas).
     * Si no viene ninguno, devuelve null.
     *
     * @param campo nombre del campo para el mensaje de error (ej. "colonia")
     * @throws ReglaNegocioException si la colonia no existe
     */
    @Transactional(readOnly = true)
    public Colonia buscarParaSolicitud(Integer id, String nombre, String campo) {
        if (id != null) {
            return coloniaRepository.findById(id)
                    .orElseThrow(() -> new ReglaNegocioException(campo, "No existe una colonia con id " + id));
        }
        if (nombre != null && !nombre.isBlank()) {
            return coloniaRepository.findByNombreIgnoreCase(nombre.trim())
                    .orElseThrow(() -> new ReglaNegocioException(campo, "No existe la colonia " + nombre.trim()
                            + ". Consulta las disponibles en GET /api/colonias"));
        }
        return null;
    }
}
