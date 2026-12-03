package com.cuidagua.api.common.exception;

/**
 * Un servicio externo (Keycloak) no respondió o no está bien configurado. Se responde con 503.
 * El mensaje es para el usuario; el detalle técnico se escribe en el log.
 */
public class ServicioNoDisponibleException extends RuntimeException {

    public ServicioNoDisponibleException(String mensaje) {
        super(mensaje);
    }

    public ServicioNoDisponibleException(String mensaje, Throwable causa) {
        super(mensaje, causa);
    }
}
