package com.cuidagua.api.reporte.entity;

import com.cuidagua.api.common.catalogo.ValorCatalogo;
import com.fasterxml.jackson.annotation.JsonValue;

import java.util.List;

/** Categorías de incidencia que un ciudadano puede reportar (columna reportes.categoria). */
public enum CategoriaReporte implements ValorCatalogo {
    FUGA("fuga"),
    TUBERIA_DANADA("tuberia_danada"),
    FALTA_SUMINISTRO("falta_suministro", "sin_suministro"),
    BAJA_PRESION("baja_presion"),
    AGUA_TURBIA("agua_turbia"),
    DRENAJE("drenaje"),
    OTRO("otro");

    private final String valor;
    private final List<String> alias;

    CategoriaReporte(String valor, String... alias) {
        this.valor = valor;
        this.alias = List.of(alias);
    }

    @Override
    public List<String> alias() {
        return alias;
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
