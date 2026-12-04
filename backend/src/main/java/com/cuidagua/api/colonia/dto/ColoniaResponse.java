package com.cuidagua.api.colonia.dto;

import com.cuidagua.api.colonia.entity.Colonia;
import com.cuidagua.api.zona.dto.ZonaResponse;

/** Colonia con la zona a la que pertenece. */
public record ColoniaResponse(Integer id, String nombre, ZonaResponse zona) {

    public static ColoniaResponse desde(Colonia colonia) {
        return colonia == null ? null
                : new ColoniaResponse(colonia.getId(), colonia.getNombre(), ZonaResponse.desde(colonia.getZona()));
    }
}
