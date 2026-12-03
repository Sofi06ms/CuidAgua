package com.cuidagua.api.reporte.dto;

import com.cuidagua.api.reporte.entity.CategoriaReporte;
import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import org.hibernate.validator.constraints.URL;

import java.math.BigDecimal;
import java.util.List;

/**
 * Datos que envía la app para registrar una incidencia.
 * <p>
 * La ubicación se puede indicar con {@code zonaId} o con la colonia ({@code coloniaId} o {@code colonia} por nombre);
 * si viene la colonia, la zona es la de la colonia. {@code tipo} se acepta como otro nombre de {@code categoria}.
 */
@ZonaOColoniaRequerida
public record ReporteRequest(

        @NotNull(message = "La categoría es obligatoria")
        @JsonAlias("tipo")
        CategoriaReporte categoria,

        @NotBlank(message = "La descripción es obligatoria")
        @Size(min = 3, max = 500, message = "La descripción debe tener entre 3 y 500 caracteres")
        String descripcion,

        /* Obligatoria si no se envía la colonia. */
        @Positive(message = "El id de la zona no es válido")
        Integer zonaId,

        @DecimalMin(value = "-90.0", message = "La latitud debe estar entre -90 y 90")
        @DecimalMax(value = "90.0", message = "La latitud debe estar entre -90 y 90")
        BigDecimal latitud,

        @DecimalMin(value = "-180.0", message = "La longitud debe estar entre -180 y 180")
        @DecimalMax(value = "180.0", message = "La longitud debe estar entre -180 y 180")
        BigDecimal longitud,

        /* Opcional: URLs de las fotos (tabla evidencias). */
        @Size(max = 5, message = "Se permiten como máximo 5 evidencias")
        List<@NotBlank(message = "La URL de la evidencia no puede estar vacía")
             @Size(max = 255, message = "La URL de la evidencia no puede superar los 255 caracteres")
             @URL(message = "La URL de la evidencia no es válida") String> evidencias,

        /* Opcional: id de la colonia (GET /api/colonias). */
        @Positive(message = "El id de la colonia no es válido")
        Integer coloniaId,

        /* Opcional: nombre de la colonia, ej. "Centro" (se usa si no viene coloniaId). */
        @Size(max = 100, message = "La colonia no puede superar los 100 caracteres")
        String colonia,

        /* Opcional: ubicación escrita, ej. "Calle 5 de Mayo #120". */
        @Size(max = 255, message = "La ubicación no puede superar los 255 caracteres")
        String ubicacion
) {

    /** true si la solicitud indica la colonia por id o por nombre. */
    public boolean traeColonia() {
        return coloniaId != null || (colonia != null && !colonia.isBlank());
    }
}
