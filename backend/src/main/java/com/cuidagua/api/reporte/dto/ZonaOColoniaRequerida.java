package com.cuidagua.api.reporte.dto;

import jakarta.validation.Constraint;
import jakarta.validation.ConstraintValidator;
import jakarta.validation.ConstraintValidatorContext;
import jakarta.validation.Payload;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/** Un reporte debe indicar la zona o la colonia. El error se marca en el campo zonaId. */
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = ZonaOColoniaRequerida.Validador.class)
public @interface ZonaOColoniaRequerida {

    String message() default "La zona es obligatoria (o indica la colonia)";

    Class<?>[] groups() default {};

    Class<? extends Payload>[] payload() default {};

    class Validador implements ConstraintValidator<ZonaOColoniaRequerida, ReporteRequest> {

        @Override
        public boolean isValid(ReporteRequest request, ConstraintValidatorContext context) {
            if (request == null || request.zonaId() != null || request.traeColonia()) {
                return true;
            }
            context.disableDefaultConstraintViolation();
            context.buildConstraintViolationWithTemplate(context.getDefaultConstraintMessageTemplate())
                    .addPropertyNode("zonaId")
                    .addConstraintViolation();
            return false;
        }
    }
}
