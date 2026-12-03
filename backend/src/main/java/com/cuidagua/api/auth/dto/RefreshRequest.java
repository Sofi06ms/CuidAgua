package com.cuidagua.api.auth.dto;

import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.NotBlank;

/** Renovar la sesión con el refreshToken que devolvió el login. */
public record RefreshRequest(

        @NotBlank(message = "El refreshToken es obligatorio")
        @JsonAlias({"refresh_token"})
        String refreshToken
) {
}
