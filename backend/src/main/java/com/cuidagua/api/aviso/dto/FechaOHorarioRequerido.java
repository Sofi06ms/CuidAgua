package com.cuidagua.api.aviso.dto;

import jakarta.validation.Constraint;
import jakarta.validation.ConstraintValidator;
import jakarta.validation.ConstraintValidatorContext;
import jakarta.validation.Payload;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/** Un aviso debe traer la fecha de restablecimiento o el horario en texto. El error se marca en fechaRestablecimiento. */
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = FechaOHorarioRequerido.Validador.class)
public @interface FechaOHorarioRequerido {

    String message() default "La fecha de restablecimiento es obligatoria (o indica el horario)";

    Class<?>[] groups() default {};

    Class<? extends Payload>[] payload() default {};

    class Validador implements ConstraintValidator<FechaOHorarioRequerido, AvisoRequest> {

        @Override
        public boolean isValid(AvisoRequest request, ConstraintValidatorContext context) {
            if (request == null || request.fechaRestablecimiento() != null
                    || (request.horario() != null && !request.horario().isBlank())) {
                return true;
            }
            context.disableDefaultConstraintViolation();
            context.buildConstraintViolationWithTemplate(context.getDefaultConstraintMessageTemplate())
                    .addPropertyNode("fechaRestablecimiento")
                    .addConstraintViolation();
            return false;
        }
    }
}
