package com.cuidagua.api.reporte.controller;

import com.cuidagua.api.common.dto.ApiResponse;
import com.cuidagua.api.config.OpenApiConfig;
import com.cuidagua.api.reporte.dto.ActualizarReporteRequest;
import com.cuidagua.api.reporte.dto.CambioEstadoRequest;
import com.cuidagua.api.reporte.dto.HistorialEstadoResponse;
import com.cuidagua.api.reporte.dto.ReporteFiltro;
import com.cuidagua.api.reporte.dto.ReporteRequest;
import com.cuidagua.api.reporte.dto.ReporteResponse;
import com.cuidagua.api.reporte.dto.ReportePublicoResponse;
import com.cuidagua.api.reporte.dto.ResumenReportesResponse;
import com.cuidagua.api.reporte.entity.CategoriaReporte;
import com.cuidagua.api.reporte.entity.EstadoReporte;
import com.cuidagua.api.reporte.service.ReporteService;
import com.cuidagua.api.usuario.dto.UsuarioToken;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Endpoints de reportes. Las reglas de acceso por rol están en SecurityConfig. */
@Tag(name = "Reportes", description = "Incidencias de agua reportadas por la ciudadanía")
@RestController
@RequestMapping("/api/reportes")
@RequiredArgsConstructor
public class ReporteController {

    private final ReporteService reporteService;

    @Operation(summary = "Registrar un reporte",
            description = """
                    Cualquier usuario autenticado. El reporte inicia en "pendiente", recibe un folio \
                    (ej. CA-2026-000001) y queda ligado al usuario del token. Categorías: fuga, tuberia_danada, \
                    falta_suministro, baja_presion, agua_turbia, drenaje, otro (también se aceptan en mayúsculas, \
                    ej. AGUATURBIA, y "tipo" como otro nombre de "categoria"). Indica zonaId (GET /api/zonas) \
                    o la colonia: coloniaId o colonia por nombre (GET /api/colonias). ubicacion es opcional.""")
    @SecurityRequirement(name = OpenApiConfig.BEARER)
    @PostMapping
    public ResponseEntity<ApiResponse<ReporteResponse>> crear(@Valid @RequestBody ReporteRequest request,
                                                              @AuthenticationPrincipal Jwt jwt) {
        ReporteResponse creado = reporteService.crear(request, UsuarioToken.desde(jwt));
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Reporte registrado con folio " + creado.folio(), creado));
    }

    @Operation(summary = "Consultar reportes",
            description = """
                    Público. Sin token (o con rol CIUDADANO) devuelve un resumen anonimizado: sin descripción, \
                    identidad, coordenadas, dirección ni evidencias. Con token de ADMIN o PERSONAL devuelve el \
                    reporte completo (lo necesita el panel). Filtros opcionales y combinables.""")
    @GetMapping
    public ResponseEntity<ApiResponse<List<?>>> listar(
            @Parameter(description = "pendiente, en_revision, en_proceso, resuelto o rechazado")
            @RequestParam(required = false) EstadoReporte estado,
            @Parameter(description = "fuga, tuberia_danada, falta_suministro, baja_presion, agua_turbia, drenaje u otro")
            @RequestParam(required = false) CategoriaReporte categoria,
            @Parameter(description = "Id de la zona (GET /api/zonas)")
            @RequestParam(required = false) Integer zonaId,
            Authentication autenticacion) {
        List<ReporteResponse> completos = reporteService.listar(new ReporteFiltro(estado, categoria, zonaId));
        List<?> reportes = esPersonalOAdmin(autenticacion)
                ? completos
                : completos.stream().map(ReportePublicoResponse::desde).toList();
        return ResponseEntity.ok(ApiResponse.ok("Se encontraron " + reportes.size() + " reportes", reportes));
    }

    @Operation(summary = "Mis reportes", description = "Reportes creados por el usuario del token.")
    @SecurityRequirement(name = OpenApiConfig.BEARER)
    @GetMapping("/mios")
    public ResponseEntity<ApiResponse<List<ReporteResponse>>> listarMios(@AuthenticationPrincipal Jwt jwt) {
        List<ReporteResponse> reportes = reporteService.listarDeUsuario(jwt.getSubject());
        return ResponseEntity.ok(ApiResponse.ok("Se encontraron " + reportes.size() + " reportes", reportes));
    }

    @Operation(summary = "Resumen para el panel",
            description = "Roles ADMIN o PERSONAL. Total de reportes y conteo por estado y por categoría (incluye los que valen 0).")
    @SecurityRequirement(name = OpenApiConfig.BEARER)
    @GetMapping("/resumen")
    public ResponseEntity<ApiResponse<ResumenReportesResponse>> resumen() {
        return ResponseEntity.ok(ApiResponse.ok("Resumen de reportes", reporteService.resumen()));
    }

    @Operation(summary = "Detalle de un reporte",
            description = "Público y anonimizado; completo con token de ADMIN o PERSONAL. 404 si no existe.")
    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<?>> obtener(@PathVariable Integer id, Authentication autenticacion) {
        ReporteResponse completo = reporteService.obtener(id);
        Object reporte = esPersonalOAdmin(autenticacion) ? completo : ReportePublicoResponse.desde(completo);
        return ResponseEntity.ok(ApiResponse.ok("Reporte encontrado", reporte));
    }

    @Operation(summary = "Historial de estados de un reporte",
            description = "Cualquier usuario autenticado. Del más antiguo al más reciente; el primero es el registro del reporte.")
    @SecurityRequirement(name = OpenApiConfig.BEARER)
    @GetMapping("/{id}/historial")
    public ResponseEntity<ApiResponse<List<HistorialEstadoResponse>>> historial(@PathVariable Integer id) {
        List<HistorialEstadoResponse> historial = reporteService.historial(id);
        return ResponseEntity.ok(ApiResponse.ok("Se encontraron " + historial.size() + " cambios de estado", historial));
    }

    @Operation(summary = "Cambiar el estado de un reporte",
            description = """
                    Roles ADMIN o PERSONAL. Flujo: pendiente → en_revision | en_proceso | resuelto | rechazado; \
                    en_revision → en_proceso | resuelto | rechazado; en_proceso → resuelto | rechazado. \
                    resuelto y rechazado son finales (409). \
                    Al rechazar, la observación es obligatoria. Cada cambio se guarda en historial_estados.""")
    @SecurityRequirement(name = OpenApiConfig.BEARER)
    @PatchMapping("/{id}/estado")
    public ResponseEntity<ApiResponse<ReporteResponse>> cambiarEstado(@PathVariable Integer id,
                                                                      @Valid @RequestBody CambioEstadoRequest request,
                                                                      @AuthenticationPrincipal Jwt jwt) {
        ReporteResponse actualizado = reporteService.cambiarEstado(id, request, UsuarioToken.desde(jwt));
        return ResponseEntity.ok(ApiResponse.ok("Estado del reporte actualizado a " + actualizado.estado(), actualizado));
    }

    @Operation(summary = "Actualizar estado y/o prioridad (panel del administrador)",
            description = """
                    Roles ADMIN o PERSONAL. Body: {"estado": "en_proceso", "prioridad": "alta"}; los dos son opcionales \
                    pero debe venir al menos uno. Si el estado es igual al actual solo se cambia la prioridad. \
                    El cambio de estado sigue el mismo flujo que PATCH /api/reportes/{id}/estado y se guarda en el \
                    historial. Prioridades: baja, media, alta.""")
    @SecurityRequirement(name = OpenApiConfig.BEARER)
    @PatchMapping("/{id}")
    public ResponseEntity<ApiResponse<ReporteResponse>> actualizar(@PathVariable Integer id,
                                                                   @Valid @RequestBody ActualizarReporteRequest request,
                                                                   @AuthenticationPrincipal Jwt jwt) {
        ReporteResponse actualizado = reporteService.actualizar(id, request, UsuarioToken.desde(jwt));
        return ResponseEntity.ok(ApiResponse.ok("Reporte actualizado", actualizado));
    }

    /** El panel (ADMIN o PERSONAL) ve los datos completos; la consulta pública, solo el resumen anonimizado. */
    private static boolean esPersonalOAdmin(Authentication autenticacion) {
        if (autenticacion == null || !autenticacion.isAuthenticated()) {
            return false;
        }
        return autenticacion.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .anyMatch(rol -> rol.equals("ROLE_ADMIN") || rol.equals("ROLE_PERSONAL"));
    }
}
