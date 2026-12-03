package com.cuidagua.api.reporte.dto;

import com.cuidagua.api.reporte.entity.EstadoReporte;
import com.cuidagua.api.reporte.entity.PrioridadReporte;
import jakarta.validation.constraints.Size;

/**
 * Cambios que hace el panel del administrador sobre un reporte (PATCH /api/reportes/{id}).
 * Los campos que no vengan no se modifican. Si el estado es igual al actual, solo se cambia la prioridad.
 */
public record ActualizarReporteRequest(
        EstadoReporte estado,
        PrioridadReporte prioridad,

        @Size(max = 500, message = "La observación no puede superar los 500 caracteres")
        String observacion
) {
}
