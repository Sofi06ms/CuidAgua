package com.cuidagua.api.aviso.entity;

import com.cuidagua.api.common.catalogo.ValorCatalogo;
import com.fasterxml.jackson.annotation.JsonValue;

import java.util.List;

/** Tipos de aviso sobre el suministro de agua (columna avisos.tipo, agregada en V2). */
public enum TipoAviso implements ValorCatalogo {
    CORTE("corte"),
    RESTABLECIMIENTO("restablecimiento", "restablecido"),
    MANTENIMIENTO("mantenimiento"),
    BAJA_PRESION("baja_presion");

    private final String valor;
    private final List<String> alias;

    TipoAviso(String valor, String... alias) {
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
