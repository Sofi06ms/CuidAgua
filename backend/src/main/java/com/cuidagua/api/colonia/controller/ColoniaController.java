package com.cuidagua.api.colonia.controller;

import com.cuidagua.api.colonia.dto.ColoniaResponse;
import com.cuidagua.api.colonia.service.ColoniaService;
import com.cuidagua.api.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@Tag(name = "Colonias", description = "Catálogo de colonias para reportes, avisos y registro")
@RestController
@RequestMapping("/api/colonias")
@RequiredArgsConstructor
public class ColoniaController {

    private final ColoniaService coloniaService;

    @Operation(summary = "Listar colonias",
            description = "Público. Cada colonia trae su zona. Se usa al crear reportes, avisos y cuentas.")
    @GetMapping
    public ResponseEntity<ApiResponse<List<ColoniaResponse>>> listar(
            @Parameter(description = "Solo las colonias de esta zona (GET /api/zonas)")
            @RequestParam(required = false) Integer zonaId) {
        List<ColoniaResponse> colonias = coloniaService.listar(zonaId);
        return ResponseEntity.ok(ApiResponse.ok("Se encontraron " + colonias.size() + " colonias", colonias));
    }
}
