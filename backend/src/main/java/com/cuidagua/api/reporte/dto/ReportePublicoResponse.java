package com.cuidagua.api.reporte.dto;

import com.cuidagua.api.reporte.entity.CategoriaReporte;
import com.cuidagua.api.reporte.entity.EstadoReporte;
import com.cuidagua.api.reporte.entity.PrioridadReporte;
import com.cuidagua.api.zona.dto.ZonaResponse;

import java.time.LocalDateTime;

/**
 * Resumen público de una incidencia. Omite datos personales y de localización precisa:
 * identidad del ciudadano, coordenadas, dirección y enlaces de evidencias.
 */
public record ReportePublicoResponse(
        Integer id,
        String folio,
        CategoriaReporte categoria,
        ZonaResponse zona,
        EstadoReporte estado,
        LocalDateTime fechaCreacion,
        LocalDateTime fechaActualizacion,
        Integer coloniaId,
        String colonia,
        PrioridadReporte prioridad,
        String fecha
) {
    public static ReportePublicoResponse desde(ReporteResponse reporte) {
        return new ReportePublicoResponse(
                reporte.id(),
                reporte.folio(),
                reporte.categoria(),
                reporte.zona(),
                reporte.estado(),
                reporte.fechaCreacion(),
                reporte.fechaActualizacion(),
                reporte.coloniaId(),
                reporte.colonia(),
                reporte.prioridad(),
                reporte.fecha());
    }
}
