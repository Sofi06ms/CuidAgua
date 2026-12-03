package com.cuidagua.api.reporte.converter;

import com.cuidagua.api.common.catalogo.CatalogoJpaConverter;
import com.cuidagua.api.reporte.entity.PrioridadReporte;
import jakarta.persistence.Converter;

/** Guarda {@link PrioridadReporte} con su valor en minúsculas. */
@Converter
public class PrioridadReporteConverter extends CatalogoJpaConverter<PrioridadReporte> {

    public PrioridadReporteConverter() {
        super(PrioridadReporte.class);
    }
}
