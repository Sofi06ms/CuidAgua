package com.cuidagua.api.common.catalogo;

import com.fasterxml.jackson.core.JsonParser;
import com.fasterxml.jackson.core.JsonToken;
import com.fasterxml.jackson.databind.BeanDescription;
import com.fasterxml.jackson.databind.DeserializationConfig;
import com.fasterxml.jackson.databind.DeserializationContext;
import com.fasterxml.jackson.databind.JavaType;
import com.fasterxml.jackson.databind.JsonDeserializer;
import com.fasterxml.jackson.databind.deser.BeanDeserializerModifier;
import com.fasterxml.jackson.databind.deser.std.StdScalarDeserializer;
import com.fasterxml.jackson.databind.module.SimpleModule;
import org.springframework.stereotype.Component;

import java.io.IOException;

/**
 * Lee del JSON los enums {@link ValorCatalogo} con {@link ValorCatalogo#desde}, para aceptar
 * mayúsculas, guiones bajos y alias (ej. "AGUATURBIA", "EN_PROCESO", "sinSuministro").
 * <p>
 * Si el valor no existe, lanza el mismo error de formato que Jackson, así la respuesta 400
 * sigue indicando el campo y los valores permitidos.
 */
@Component
public class CatalogoJacksonModule extends SimpleModule {

    public CatalogoJacksonModule() {
        super("catalogo-cuidagua");
        setDeserializerModifier(new BeanDeserializerModifier() {
            @Override
            public JsonDeserializer<?> modifyEnumDeserializer(DeserializationConfig config, JavaType type,
                                                              BeanDescription beanDesc,
                                                              JsonDeserializer<?> deserializer) {
                return ValorCatalogo.class.isAssignableFrom(type.getRawClass())
                        ? new CatalogoDeserializer(type.getRawClass())
                        : deserializer;
            }
        });
    }

    private static final class CatalogoDeserializer extends StdScalarDeserializer<Object> {

        private CatalogoDeserializer(Class<?> tipo) {
            super(tipo);
        }

        @Override
        @SuppressWarnings({"unchecked", "rawtypes"})
        public Object deserialize(JsonParser parser, DeserializationContext ctxt) throws IOException {
            if (!parser.hasToken(JsonToken.VALUE_STRING)) {
                return ctxt.handleUnexpectedToken(handledType(), parser);
            }
            String texto = parser.getText();
            if (texto.isBlank()) {
                return null;
            }
            try {
                return ValorCatalogo.desde((Class) handledType(), texto);
            } catch (IllegalArgumentException ex) {
                return ctxt.handleWeirdStringValue(handledType(), texto, ex.getMessage());
            }
        }
    }
}
