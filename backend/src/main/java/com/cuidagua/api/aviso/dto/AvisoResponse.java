package com.cuidagua.api.aviso.dto;

import com.cuidagua.api.aviso.entity.Aviso;
import com.cuidagua.api.aviso.entity.TipoAviso;
import com.cuidagua.api.zona.dto.ZonaResponse;

import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Datos de un aviso que devuelve la API. {@code zona} es null en los avisos generales.
 * {@code horario} es el horario escrito por el administrador o, si no lo escribió, un texto legible calculado
 * de fechaInicio y fechaRestablecimiento (ver {@link HorarioAviso}).
 * <p>
 * Campos agregados para las pantallas de la app (V3): {@code coloniaId}, {@code colonia} (nombre),
 * {@code detalle} (= mensaje) y {@code coloniaAfectada} (colonia, o la zona, o "General").
 */
public record AvisoResponse(
        Integer id,
        String titulo,
        String mensaje,
        ZonaResponse zona,
        TipoAviso tipo,
        LocalDateTime fechaInicio,
        LocalDateTime fechaRestablecimiento,
        String horario,
        boolean vigente,
        String creadoPor,
        LocalDateTime fechaPublicacion,
        LocalDateTime fechaActualizacion,
        Integer coloniaId,
        String colonia,
        String detalle,
        String coloniaAfectada
) {

    public static AvisoResponse desde(Aviso aviso) {
        return new AvisoResponse(
                aviso.getId(),
                aviso.getTitulo(),
                aviso.getMensaje(),
                ZonaResponse.desde(aviso.getZona()),
                aviso.getTipo(),
                aviso.getFechaInicio(),
                aviso.getFechaRestablecimiento(),
                aviso.getHorario() != null && !aviso.getHorario().isBlank()
                        ? aviso.getHorario()
                        : HorarioAviso.describir(aviso.getFechaInicio(), aviso.getFechaRestablecimiento(),
                        LocalDate.now().getYear()),
                aviso.estaVigente(LocalDateTime.now()),
                aviso.getCreadoPor().getNombre(),
                aviso.getFechaPublicacion(),
                aviso.getFechaActualizacion(),
                aviso.getColonia() == null ? null : aviso.getColonia().getId(),
                aviso.getColonia() == null ? null : aviso.getColonia().getNombre(),
                aviso.getMensaje(),
                aviso.getColonia() != null ? aviso.getColonia().getNombre()
                        : aviso.getZona() != null ? aviso.getZona().getNombreZona() : "General");
    }
}
