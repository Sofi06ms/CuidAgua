package com.cuidagua.api.auth.keycloak;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

/** Respuesta del endpoint de tokens de Keycloak (/protocol/openid-connect/token). */
@JsonIgnoreProperties(ignoreUnknown = true)
public record TokenKeycloak(
        @JsonProperty("access_token") String accessToken,
        @JsonProperty("expires_in") long expiresIn,
        @JsonProperty("refresh_token") String refreshToken,
        @JsonProperty("refresh_expires_in") long refreshExpiresIn,
        @JsonProperty("token_type") String tokenType
) {
}
