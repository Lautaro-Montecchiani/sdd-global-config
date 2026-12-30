# Spec Delta

## ADDED Requirements

### Requirement: Tareas del usuario pedidas al lanzar
Si al pedir el modo autónomo el usuario pide correr también sus tareas, Claude SHALL nombrar esos IDs en el encargo del constructor. Lo que el constructor no pueda correr SHALL correrlo Claude en el verify. Sin ese pedido, nadie SHALL correrlas. Las tareas SHALL quedar en `[ ]` y la confirmación SHALL pedirse junto con la del merge.

#### Scenario: Pedido al lanzar
- **WHEN** el usuario corre `/opsx:apply saludo --auto` y pide que corran también sus tareas
- **THEN** el encargo nombra los IDs de las tareas `(lo corre el usuario)` y dice que el usuario pidió correrlas

#### Scenario: Prueba que necesita otra sesión de IA
- **WHEN** una de esas tareas necesita abrir una sesión de Claude, algo que el contrato del constructor no permite
- **THEN** la corre Claude en el verify

## MODIFIED Requirements

### Requirement: Cuándo frena el modo autónomo
Claude SHALL frenar y avisar al usuario si `agy` termina con un código distinto de 0, si el subagente falla o se corta, si la revisión del constructor no da código 0, si el Agente pregunta algo o informa un bloqueo, si queda una tarea `(lo corre el usuario)` que el usuario no pidió correr, si corregir exige cambiar el alcance o una spec, o si se alcanza el tope de reintentos. NO SHALL mergear sin la aprobación explícita del usuario.

#### Scenario: Tarea del usuario pendiente
- **WHEN** el verify tiene como único CRITICAL una tarea `(lo corre el usuario)`
- **THEN** Claude no relanza al Agente y le pasa al usuario los pasos de esa tarea

#### Scenario: agy cortado por tiempo
- **WHEN** `agy` termina con código 3 por el límite de tiempo
- **THEN** Claude informa qué tareas quedaron hechas y no corre el verify como si hubiera terminado

#### Scenario: Verify aprobado
- **WHEN** el verify queda sin CRITICAL
- **THEN** Claude deja el PR abierto y verificado, y pide la aprobación del merge

#### Scenario: Evidencia lista y sin confirmar
- **WHEN** lo único pendiente son tareas `(lo corre el usuario)` pedidas al lanzar y ya tienen evidencia
- **THEN** Claude termina el resto del verify, no relanza al Agente y le pide al usuario confirmarlas y aprobar el merge
