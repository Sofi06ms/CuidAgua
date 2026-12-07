package com.cuidagua.api.reporte.dto;

import com.cuidagua.api.reporte.entity.CategoriaReporte;
import com.cuidagua.api.reporte.entity.EstadoReporte;
import com.cuidagua.api.reporte.entity.PrioridadReporte;
import com.cuidagua.api.reporte.entity.Reporte;
import com.cuidagua.api.zona.dto.ZonaResponse;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Datos de un reporte que devuelve la API. {@code usuario} es el nombre de quien lo registró.
 * <p>
 * Campos agregados para las pantallas de la app (V3): {@code coloniaId}, {@code colonia} (nombre),
 * {@code ubicacion}, {@code prioridad}, y los alias {@code ciudadano} (= usuario), {@code tipo} (= categoria)
 * y {@code fecha} (día de creación, yyyy-MM-dd).
 */
public record ReporteResponse(
        Integer id,
        String folio,
        CategoriaReporte categoria,
        String descripcion,
        ZonaResponse zona,
        BigDecimal latitud,
        BigDecimal longitud,
        EstadoReporte estado,
        String usuario,
        List<EvidenciaResponse> evidencias,
        LocalDateTime fechaCreacion,
        LocalDateTime fechaActualizacion,
        Integer coloniaId,
        String colonia,
        String ubicacion,
        PrioridadReporte prioridad,
        String ciudadano,
        CategoriaReporte tipo,
        String fecha
) {

    public static ReporteResponse desde(Reporte reporte) {
        return new ReporteResponse(
                reporte.getId(),
                reporte.getFolio(),
                reporte.getCategoria(),
                reporte.getDescripcion(),
                ZonaResponse.desde(reporte.getZona()),
                reporte.getLatitud(),
                reporte.getLongitud(),
                reporte.getEstado(),
                reporte.getUsuario().getNombre(),
                reporte.getEvidencias().stream().map(EvidenciaResponse::desde).toList(),
                reporte.getFechaCreacion(),
                reporte.getFechaActualizacion(),
                reporte.getColonia() == null ? null : reporte.getColonia().getId(),
                reporte.getColonia() == null ? null : reporte.getColonia().getNombre(),
                reporte.getUbicacion(),
                reporte.getPrioridad(),
                reporte.getUsuario().getNombre(),
                reporte.getCategoria(),
                reporte.getFechaCreacion() == null ? null : reporte.getFechaCreacion().toLocalDate().toString());
    }
}
