Issue: #101

# Proposal

## Why

El verify pregunta si el usuario podría explicar el código y, sin respuesta, bloquea el merge. En la práctica es una interrupción en cada cambio, y el usuario pidió sacarla.

## What Changes

- El verify (SDD y ODD) deja de preguntar por la explicabilidad.
- La "Explicación en simple" sigue en el reporte, solo como información.
- La puerta de integración queda con dos preguntas: dato inesperado y seguridad. Desaparece el resultado `pendiente`.
- El checklist del PR y las reglas dejan de pedir la explicabilidad.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `integration-gate`: dos preguntas en lugar de tres, y explicación sin confirmación.
- `odd-workflow`: `/odd:verify` no exige la explicabilidad.

## Non-goals

- Cambiar las preguntas de dato inesperado y seguridad.
- Sacar la pregunta por las tareas `(lo corre el usuario)`.
- Cambiar otras preguntas del archive.

## Impact

- Archivo global modificado: `.claude/CLAUDE.md`, porque describe la puerta y la condición de merge.
- Skills: `openspec-verify-change`, `odd-change` y `branch-pr`, con sus comandos generados.
- `docs/workflow.md` y `openspec/config.yaml` (glosario).
- Riesgo aceptado por el usuario: ya no hay un paso que obligue a una persona a revisar el código antes del merge.
