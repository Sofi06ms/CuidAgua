package com.cuidagua.api.common;

import com.cuidagua.api.common.catalogo.ValorCatalogo;
import com.cuidagua.api.reporte.entity.CategoriaReporte;
import com.cuidagua.api.reporte.entity.EstadoReporte;
import com.cuidagua.api.reporte.entity.PrioridadReporte;
import com.cuidagua.api.aviso.entity.TipoAviso;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** Flujo de estados y valores del catálogo. */
class EstadoReporteTest {

    @Test
    void flujoDeEstados() {
        assertThat(EstadoReporte.PENDIENTE.puedeCambiarA(EstadoReporte.EN_REVISION)).isTrue();
        assertThat(EstadoReporte.EN_REVISION.puedeCambiarA(EstadoReporte.RESUELTO)).isTrue();
        assertThat(EstadoReporte.EN_REVISION.puedeCambiarA(EstadoReporte.PENDIENTE)).isFalse();
        assertThat(EstadoReporte.PENDIENTE.puedeCambiarA(EstadoReporte.EN_PROCESO)).isTrue();
        assertThat(EstadoReporte.EN_REVISION.puedeCambiarA(EstadoReporte.EN_PROCESO)).isTrue();
        assertThat(EstadoReporte.EN_PROCESO.puedeCambiarA(EstadoReporte.RESUELTO)).isTrue();
        assertThat(EstadoReporte.EN_PROCESO.puedeCambiarA(EstadoReporte.EN_REVISION)).isFalse();
        assertThat(EstadoReporte.RESUELTO.esFinal()).isTrue();
        assertThat(EstadoReporte.RECHAZADO.esFinal()).isTrue();
    }

    @Test
    void valoresDelCatalogoCoincidenConLaBaseDeDatos() {
        assertThat(EstadoReporte.EN_REVISION.getValor()).isEqualTo("en_revision");
        assertThat(CategoriaReporte.TUBERIA_DANADA.getValor()).isEqualTo("tuberia_danada");
        assertThat(ValorCatalogo.desde(CategoriaReporte.class, "Falta_Suministro"))
                .isEqualTo(CategoriaReporte.FALTA_SUMINISTRO);
        assertThatThrownBy(() -> ValorCatalogo.desde(EstadoReporte.class, "cerrado"))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("pendiente, en_revision, en_proceso, resuelto, rechazado");
    }

    @Test
    void aceptaLosValoresComoLosMandaLaApp() {
        assertThat(ValorCatalogo.desde(EstadoReporte.class, "EN_PROCESO")).isEqualTo(EstadoReporte.EN_PROCESO);
        assertThat(ValorCatalogo.desde(EstadoReporte.class, "enProceso")).isEqualTo(EstadoReporte.EN_PROCESO);
        assertThat(ValorCatalogo.desde(CategoriaReporte.class, "AGUATURBIA")).isEqualTo(CategoriaReporte.AGUA_TURBIA);
        assertThat(ValorCatalogo.desde(CategoriaReporte.class, "SINSUMINISTRO"))
                .isEqualTo(CategoriaReporte.FALTA_SUMINISTRO);
        assertThat(ValorCatalogo.desde(CategoriaReporte.class, "bajaPresion")).isEqualTo(CategoriaReporte.BAJA_PRESION);
        assertThat(ValorCatalogo.desde(TipoAviso.class, "RESTABLECIDO")).isEqualTo(TipoAviso.RESTABLECIMIENTO);
        assertThat(ValorCatalogo.desde(PrioridadReporte.class, "ALTA")).isEqualTo(PrioridadReporte.ALTA);
    }
}
