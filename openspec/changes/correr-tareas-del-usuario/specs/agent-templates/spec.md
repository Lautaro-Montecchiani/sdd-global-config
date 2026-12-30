# Spec Delta

## MODIFIED Requirements

### Requirement: Regla 1 con tareas del usuario
La regla 1 de ejecución del Agente ("Evidencia antes de `[x]`"), en `templates/fuente/fragmentos/reglas-ejecucion.md` y en todo lo que se genera desde ella (las cuatro plantillas de reglas y el bloque de reglas de `.claude/CLAUDE.md`), SHALL nombrar la marca `(lo corre el usuario)` de `tasks.md`. SHALL decir que, sin un pedido del usuario, el Agente no las corre; que, si el usuario se lo pide, las corre y pega en el resumen del apply la "evidencia para que confirme el usuario"; y que en los dos casos quedan en `[ ]`.

#### Scenario: Regla en la fuente y en lo generado
- **WHEN** se busca `(lo corre el usuario)` en `templates/fuente/fragmentos/reglas-ejecucion.md`, en las cuatro plantillas de reglas y en `.claude/CLAUDE.md`
- **THEN** aparece en la regla 1 de los seis archivos

#### Scenario: Pedido del usuario
- **WHEN** se lee la regla 1 en `templates/fuente/fragmentos/reglas-ejecucion.md`
- **THEN** dice que el Agente la corre y que no alcanza con explicar los pasos
- **AND** pide los pasos, el entorno, la salida, la ruta de las capturas si hay algo visual, qué no se pudo probar, quién la corrió y a pedido de quién
- **AND** dice que la tarea queda `[ ]` hasta que el usuario confirma

#### Scenario: Plantillas regeneradas
- **WHEN** se corre `pwsh scripts/generar-plantillas.ps1 -Comprobar` después del cambio
- **THEN** termina con código 0

#### Scenario: Límites de una tarea pedida
- **WHEN** la tarea pedida toca producción, una base compartida, datos personales reales o envía algo fuera de la máquina
- **THEN** la regla 1 exige que el pedido del usuario nombre ese caso; si no, el Agente no corre esa parte y lo informa

#### Scenario: Parte que no se puede correr
- **WHEN** una parte necesita un equipo físico, credenciales del usuario u otra máquina
- **THEN** la regla 1 pide correr el resto y decir qué parte falta y por qué, sin inventar evidencia
