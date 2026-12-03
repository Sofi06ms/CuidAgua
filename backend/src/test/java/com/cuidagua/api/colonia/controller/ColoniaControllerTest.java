package com.cuidagua.api.colonia.controller;

import com.cuidagua.api.colonia.dto.ColoniaResponse;
import com.cuidagua.api.colonia.service.ColoniaService;
import com.cuidagua.api.config.JsonSecurityHandlers;
import com.cuidagua.api.config.SecurityConfig;
import com.cuidagua.api.zona.dto.ZonaResponse;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(ColoniaController.class)
@Import({SecurityConfig.class, JsonSecurityHandlers.class})
class ColoniaControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ColoniaService coloniaService;

    @MockitoBean
    private JwtDecoder jwtDecoder;

    @Test
    void listarColoniasEsPublicoYTraeLaZona() throws Exception {
        when(coloniaService.listar(null)).thenReturn(List.of(
                new ColoniaResponse(1, "Centro", new ZonaResponse(2, "Zona Centro")),
                new ColoniaResponse(2, "Las Flores", new ZonaResponse(1, "Zona Norte"))));

        mockMvc.perform(get("/api/colonias"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.datos[0].nombre").value("Centro"))
                .andExpect(jsonPath("$.datos[1].zona.nombre").value("Zona Norte"));
    }

    @Test
    void filtrarColoniasPorZona() throws Exception {
        when(coloniaService.listar(1)).thenReturn(List.of(
                new ColoniaResponse(2, "Las Flores", new ZonaResponse(1, "Zona Norte"))));

        mockMvc.perform(get("/api/colonias").param("zonaId", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.datos.length()").value(1));
    }
}
