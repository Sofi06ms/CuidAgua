package com.cuidagua.api.reporte.entity;

import com.cuidagua.api.common.catalogo.ValorCatalogo;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Prioridad de atención de un reporte (columna reportes.prioridad, agregada en V3).
 * Todo reporte nuevo inicia en "media"; el personal o el administrador la cambian.
 */
public enum PrioridadReporte implements ValorCatalogo {
    BAJA("baja"),
    MEDIA("media"),
    ALTA("alta");

    private final String valor;

    PrioridadReporte(String valor) {
        this.valor = valor;
    }

    @Override
    @JsonValue
    public String getValor() {
        return valor;
    }

    @Override
    public String toString() {
        return valor;
    }
}
