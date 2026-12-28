# Spec Delta

## ADDED Requirements

### Requirement: El verify explica el código
`/opsx:verify` y `/odd:verify` SHALL escribir en el reporte, para cada archivo del diff fuera de `openspec/` (sin lockfiles ni archivos generados), una "Explicación en simple" de qué hace y por qué cambió. La explicación es informativa: NO SHALL preguntar al usuario si la entiende, ni sumar desvíos, ni cambiar la puerta de integración.

#### Scenario: Explicación sin pregunta
- **WHEN** se verifica un change que modifica `src/leads.py`
- **THEN** el reporte explica `src/leads.py` en simple
- **AND** el verify no pregunta si se entiende

#### Scenario: Verify sin interfaz
- **WHEN** el verify corre con `claude -p`, sin desvíos y sin tareas del usuario por confirmar
- **THEN** el reporte puede decir que el change está listo para archive

### Requirement: Puerta de integración con dos preguntas
El reporte de `/opsx:verify` SHALL incluir una sección "Puerta de integración" con una fila por pregunta (dato inesperado y seguridad), su resultado (`sí`, `no` o `no evaluada`) y el motivo en una línea. Un `no` SHALL ser CRITICAL, y la evaluación final NO SHALL decir que el change está listo para archive.

#### Scenario: Las dos en sí
- **WHEN** las dos preguntas dan `sí`
- **THEN** la sección muestra las dos en `sí`
- **AND** la puerta no agrega desvíos al reporte

#### Scenario: Una pregunta en no
- **WHEN** la pregunta de seguridad da `no`
- **THEN** el reporte tiene un CRITICAL con el motivo
- **AND** la evaluación final dice que hay que corregirlo antes de archivar

## MODIFIED Requirements

### Requirement: Condición de merge
El `CLAUDE.md` global SHALL documentar la puerta de integración y que el merge solo se hace con el verify aprobado y las dos preguntas en `sí` (o la del dato inesperado en `no evaluada`). Para un ODD, SHALL documentar que el merge solo se hace con `/odd:verify` sin CRITICAL, seguridad en `sí` y el dato inesperado en `no aplica (ODD)`, y que `no aplica (ODD)` no bloquea el merge. El checklist del PR de la skill `branch-pr` SHALL incluir la línea "Puerta de integración en sí (dato inesperado, seguridad)" para un branch `change/`, y "Puerta de integración en sí (seguridad; dato inesperado no aplica en ODD)" para un branch `odd/`.

#### Scenario: Reglas documentadas
- **WHEN** se lee la sección "Pull Requests" del `CLAUDE.md` global
- **THEN** la condición de merge menciona la puerta de integración
- **AND** menciona la condición de merge de un ODD con `/odd:verify`

#### Scenario: Checklist del PR
- **WHEN** `branch-pr` arma el cuerpo del PR
- **THEN** el checklist incluye la línea de la puerta de integración

#### Scenario: Checklist del PR de un ODD
- **WHEN** `branch-pr` arma el cuerpo del PR de un branch `odd/typo-bienvenida`
- **THEN** el checklist incluye "Puerta de integración en sí (seguridad; dato inesperado no aplica en ODD)"

## REMOVED Requirements

### Requirement: El verify explica el código y pide confirmación
**Reason**: el usuario pidió sacar la pregunta (issue #101). La explicación sigue en "El verify explica el código".
**Migration**: ninguna. El reporte conserva la explicación.

### Requirement: Explicabilidad sin interfaz
**Reason**: sin pregunta no hay nada que pueda quedar `pendiente`.
**Migration**: ninguna.

### Requirement: Sección Puerta de integración en el verify
**Reason**: la reemplaza "Puerta de integración con dos preguntas", sin la explicabilidad ni el resultado `pendiente`.
**Migration**: ninguna.
