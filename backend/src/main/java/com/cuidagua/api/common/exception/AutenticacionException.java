package com.cuidagua.api.common.exception;

/**
 * Credenciales incorrectas o sesión vencida al iniciar sesión o renovarla. Se responde con 401.
 */
public class AutenticacionException extends RuntimeException {

    private final String campo;

    public AutenticacionException(String campo, String mensaje) {
        super(mensaje);
        this.campo = campo;
    }

    public String getCampo() {
        return campo;
    }
}
