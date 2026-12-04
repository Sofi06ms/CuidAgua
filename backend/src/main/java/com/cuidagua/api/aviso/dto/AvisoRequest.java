package com.cuidagua.api.aviso.dto;

import com.cuidagua.api.aviso.entity.TipoAviso;
import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.Future;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

import java.time.LocalDateTime;

/**
 * Datos que envía un administrador para publicar o editar un aviso de suministro.
 * <p>
 * Campos agregados para el panel (V3): {@code detalle} se acepta como otro nombre de {@code mensaje};
 * la colonia se indica con {@code coloniaId} o con {@code colonia} / {@code coloniaAfectada} (nombre);
 * {@code horario} es un texto libre (ej. "Jue 20 nov · 08:00 – 14:00"). Debe venir la fecha de
 * restablecimiento o el horario.
 */
@FechaOHorarioRequerido
public record AvisoRequest(

        @NotBlank(message = "El título es obligatorio")
        @Size(min = 3, max = 150, message = "El título debe tener entre 3 y 150 caracteres")
        String titulo,

        @NotBlank(message = "El mensaje es obligatorio")
        @Size(min = 5, max = 1000, message = "El mensaje debe tener entre 5 y 1000 caracteres")
        @JsonAlias("detalle")
        String mensaje,

        /* Opcional: si no se envía (ni la colonia), el aviso es general para toda la ciudad. */
        @Positive(message = "El id de la zona no es válido")
        Integer zonaId,

        @NotNull(message = "El tipo de aviso es obligatorio")
        TipoAviso tipo,

        /* Opcional: si no se envía, el aviso aplica desde que se publica. */
        LocalDateTime fechaInicio,

        /* Obligatoria si no se envía el horario en texto. */
        @Future(message = "La fecha de restablecimiento debe ser una fecha futura")
        LocalDateTime fechaRestablecimiento,

        /* Opcional: id de la colonia afectada (GET /api/colonias). */
        @Positive(message = "El id de la colonia no es válido")
        Integer coloniaId,

        /* Opcional: nombre de la colonia afectada, ej. "Centro" (se usa si no viene coloniaId). */
        @Size(max = 100, message = "La colonia no puede superar los 100 caracteres")
        @JsonAlias("coloniaAfectada")
        String colonia,

        /* Opcional: horario en texto libre. */
        @Size(max = 100, message = "El horario no puede superar los 100 caracteres")
        String horario
) {
}
