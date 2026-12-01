package com.cuidagua.api.common.catalogo;

import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.stream.Collectors;

/**
 * Enum cuyo valor en la base de datos y en el JSON es un texto en minúsculas
 * definido en el diseño oficial de la BD (ej. "pendiente", "tuberia_danada").
 * <p>
 * Cada enum devuelve ese valor en {@code toString()} para que los mensajes de error
 * muestren los valores que realmente acepta la API.
 * <p>
 * Al leer un valor (JSON, parámetros de URL o BD) no se distinguen mayúsculas ni guiones bajos:
 * "en_proceso", "EN_PROCESO" y "enProceso" son lo mismo. Así la app puede mandar los valores
 * como los tiene en sus enums (ej. "AGUATURBIA"). Cada enum puede declarar además nombres alternativos
 * en {@link #alias()}.
 */
public interface ValorCatalogo {

    /** Valor guardado en la BD y usado en el JSON. */
    String getValor();

    /** Otros nombres que también se aceptan al leer (ej. "sinSuministro" para falta_suministro). */
    default List<String> alias() {
        return List.of();
    }

    /**
     * Busca la constante del enum cuyo valor (o alias) coincide, sin distinguir mayúsculas,
     * espacios, guiones ni guiones bajos.
     *
     * @throws IllegalArgumentException si el valor no existe
     */
    static <E extends Enum<E> & ValorCatalogo> E desde(Class<E> tipo, String valor) {
        String buscado = normalizar(valor);
        for (E constante : tipo.getEnumConstants()) {
            if (normalizar(constante.getValor()).equals(buscado)
                    || constante.alias().stream().map(ValorCatalogo::normalizar).anyMatch(buscado::equals)) {
                return constante;
            }
        }
        throw new IllegalArgumentException("Valor '" + valor + "' no válido. Valores permitidos: " + valores(tipo));
    }

    static String valores(Class<?> tipo) {
        return Arrays.stream(tipo.getEnumConstants()).map(Object::toString).collect(Collectors.joining(", "));
    }

    private static String normalizar(String valor) {
        return valor == null ? "" : valor.trim().toLowerCase(Locale.ROOT).replaceAll("[\\s_\\-]", "");
    }
}
