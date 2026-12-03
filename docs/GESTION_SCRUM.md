# Guía de gestión Scrum – CuidAgua

## 1. Propósito

Este documento establece una guía operativa para facilitar la planificación, el seguimiento y la mejora continua del equipo CuidAgua. Es una plantilla de trabajo: no constituye evidencia de reuniones que todavía no se hayan realizado ni sustituye los acuerdos del equipo.

El README del proyecto establece una cadencia de Sprints de dos semanas. Las fechas, objetivos y participantes de cada Sprint deben registrarse cuando el equipo los acuerde.

## 2. Responsabilidades y límites

- **Scrum Master:** facilita la comprensión y aplicación de Scrum, ayuda a que los eventos sean útiles, identifica impedimentos y promueve la colaboración y la mejora continua. No asigna unilateralmente todo el trabajo ni sustituye a los Developers.
- **Product Owner:** es responsable de maximizar el valor del producto y de la gestión efectiva del Product Backlog. **Situación actual (30 de noviembre de 2026): el equipo confirmó que todavía no ha designado a ninguna persona para este rol.** La designación debe acordarse explícitamente entre los integrantes; no se asigna automáticamente al Scrum Master. Mientras no exista Product Owner, la responsabilidad de ordenar y gestionar el Product Backlog permanece sin asignar y debe tratarse como un impedimento organizativo.
- **Developers:** planifican cómo realizar el trabajo, crean el Increment y mantienen la calidad acordada. Cada integrante responde por la ejecución y comunicación de sus tareas.
- **Scrum Master / DevOps:** además de facilitar Scrum, mantiene y mejora los procedimientos técnicos de repositorio e infraestructura que están dentro de su responsabilidad. La coordinación Scrum no reemplaza la revisión técnica de quienes conocen cada módulo.

## 3. Artefactos y seguimiento

### Product Backlog

Lista ordenada y evolutiva de lo que se necesita mejorar o construir en el producto. Su gestión efectiva corresponde al Product Owner. El Scrum Master puede facilitar sesiones de refinamiento y ayudar a que los elementos sean claros, pero no debe asumir la propiedad del backlog si el equipo no le ha asignado también ese rol.

### Sprint Backlog

Incluye el Objetivo del Sprint, los elementos seleccionados para el Sprint y el plan de trabajo de los Developers. Se construye durante la planificación y puede adaptarse durante el Sprint conforme el equipo aprende más.

### Increment

Resultado integrado y utilizable que cumple la Definición de Terminado acordada. Una tarea no debe marcarse como terminada solo porque exista una rama o una Pull Request; deben cumplirse los criterios de aceptación y calidad acordados.

### Estados sugeridos para el tablero

- **Pendiente:** todavía no se ha comenzado.
- **En progreso:** alguien está trabajando activamente.
- **En revisión:** el trabajo está listo y espera revisión o validación.
- **Bloqueada:** no puede avanzar por un impedimento identificado.
- **Hecha:** cumple los criterios de aceptación y la Definición de Terminado.

El equipo debe acordar dónde llevará el tablero y mantener un único estado vigente por elemento. No se deben registrar como terminadas tareas sin evidencia.

## 4. Eventos Scrum

### Sprint Planning

Al inicio del Sprint, el equipo conversa sobre:
1. Por qué el Sprint es valioso (Objetivo del Sprint).
2. Qué trabajo puede realizarse en el Sprint.
3. Cómo se realizará el trabajo seleccionado.

**Registro de planificación**
- Sprint y fechas:
- Participantes:
- Objetivo del Sprint:
- Elementos seleccionados:
- Plan inicial / dependencias:
- Riesgos o impedimentos conocidos:
- Acuerdos:

### Daily Scrum

Evento de 15 minutos para que los Developers inspeccionen el progreso hacia el Objetivo del Sprint y adapten el plan. No es un informe al Scrum Master.

**Notas opcionales para seguimiento**
- Fecha:
- Progreso hacia el Objetivo del Sprint:
- Plan hasta el siguiente Daily Scrum:
- Impedimentos que requieren atención:

### Sprint Review

Al final del Sprint, el equipo y los interesados inspeccionan el resultado y conversan sobre cambios y próximos pasos.

**Registro de revisión**
- Sprint y fecha:
- Participantes / interesados:
- Incremento demostrado:
- Resultado frente al Objetivo del Sprint:
- Comentarios recibidos:
- Cambios o decisiones para el futuro:

### Sprint Retrospective

El equipo inspecciona cómo trabajó y acuerda mejoras concretas para aumentar la calidad y efectividad.

**Registro de retrospectiva**
- Sprint y fecha:
- Qué funcionó:
- Qué dificultó el trabajo:
- Qué aprendimos:
- Acciones de mejora acordadas:
- Responsable voluntario / fecha de seguimiento:

Los registros anteriores deben completarse después de que los eventos ocurran. No se deben rellenar retrospectivamente con reuniones o acuerdos que no sucedieron.

## 5. Gestión de impedimentos

Cuando aparezca un impedimento, registrar:
- Fecha de identificación:
- Tarea o área afectada:
- Descripción verificable del bloqueo:
- Persona o rol que puede aportar información:
- Acción de seguimiento acordada:
- Fecha de próxima revisión:
- Estado: abierto / en seguimiento / resuelto.

El Scrum Master facilita la eliminación de impedimentos y hace visible el bloqueo; no asume automáticamente la tarea técnica que corresponde a otro integrante.

## 6. Definición de Terminado (propuesta para acordar)

Antes de adoptar estos criterios, el equipo debe revisarlos y acordarlos. Como punto de partida, un elemento podría considerarse terminado cuando:
- Cumple sus criterios de aceptación.
- Los cambios relevantes fueron probados de acuerdo con su naturaleza.
- La documentación necesaria fue actualizada.
- El cambio fue revisado e integrado en la rama acordada.
- No deja errores conocidos que impidan su uso previsto.

El equipo puede adaptar esta definición, pero debe mantenerla transparente y consistente.

## 7. Coordinación con Pull Requests

- La persona autora describe el propósito, alcance, pruebas y limitaciones de su Pull Request.
- La revisión técnica debe involucrar a personas capaces de evaluar el componente modificado.
- El responsable del flujo Git/DevOps facilita el procedimiento y verifica que se respeten las reglas del repositorio.
- La integración de una Pull Request es evidencia de incorporación de cambios, pero no demuestra por sí sola que el producto completo funcione.
- Las tareas dependientes de una PR deben reflejar su estado real en el tablero.

## 8. Decisiones pendientes identificadas

La descripción de la Pull Request #8 deja decisiones funcionales que requieren acuerdo del equipo: prioridad del reporte, ubicación expresada como texto, uso del estado `en_proceso`, categorías `agua_turbia` y `drenaje`, y relación entre colonias y zonas. El Scrum Master debe facilitar la conversación y registrar el resultado; no decidir unilateralmente.

## 9. Evidencias de seguimiento

Conservar, según corresponda:
- Objetivo y acuerdos de Sprint Planning.
- Estado del tablero durante el Sprint.
- Notas de impedimentos y acciones de seguimiento.
- Resultado demostrado en Sprint Review.
- Acciones de mejora de la Retrospective.
- Enlaces a Issues, Pull Requests y entregables relacionados.

Las evidencias deben reflejar hechos reales, fechas reales y responsables que hayan aceptado los acuerdos.
