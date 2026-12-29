# autonomous-handoff Specification

## Purpose
Permite que Claude lance al Agente, espere, verifique y relance con un tope de reintentos cuando el usuario lo pide, sin escribir código ni mergear por su cuenta.

## Requirements

### Requirement: Modo autónomo opcional
Si el usuario pide el modo autónomo o corre `/opsx:apply <nombre> --auto`, Claude SHALL lanzar al Agente con `agy -p` en vez de frenar en el anuncio del handoff. Sin ese pedido, el handoff SHALL seguir igual. El modo vale para un change con sus artefactos completos y para un ODD aprobado. Claude NO SHALL escribir código en ningún caso.

#### Scenario: Apply con --auto
- **WHEN** el usuario corre `/opsx:apply saludo --auto`
- **THEN** Claude lanza `agy -p "/openspec-apply-change saludo" --mode accept-edits` desde la carpeta del repo, en segundo plano

#### Scenario: Apply sin --auto
- **WHEN** el usuario corre `/opsx:apply saludo` y no pidió el modo autónomo
- **THEN** Claude anuncia el handoff con los comandos de Antigravity y Cursor, y frena

#### Scenario: ODD en modo autónomo
- **WHEN** el usuario aprueba el ODD `typo-bienvenida` y pidió el modo autónomo
- **THEN** Claude lanza `agy -p "/odd-apply typo-bienvenida" --mode accept-edits`

### Requirement: Controles antes de lanzar al Agente
Antes de lanzar, Claude SHALL comprobar que `agy` está instalado, que la rama actual es la del change u ODD y que no hay cambios sin commitear. Si algo falla, SHALL anunciar el handoff manual con el motivo y NO SHALL lanzar al Agente. Mientras el Agente trabaja, Claude NO SHALL cambiar de rama ni editar archivos del repo.

#### Scenario: Sin agy en la máquina
- **WHEN** se pide el modo autónomo y `agy` no está instalado
- **THEN** Claude dice que falta `agy` y anuncia el handoff manual

#### Scenario: Cambios sin commitear
- **WHEN** se pide el modo autónomo y `git status --porcelain` muestra archivos
- **THEN** Claude los nombra y no lanza al Agente

### Requirement: Verify después del Agente
Al terminar `agy`, Claude SHALL decidir con el código de salida, `tasks.md`, los commits de la rama y la nota de `apply\` del vault, no con el mensaje del Agente. Si terminó con código 0, SHALL seguir con `/branch-pr` y `/opsx:verify <nombre>` (o `/odd:verify <nombre>`).

#### Scenario: El Agente termina bien
- **WHEN** `agy` termina con código 0 y hay commits nuevos y nota de `apply\`
- **THEN** Claude abre el PR y corre el verify

#### Scenario: El Agente dice que terminó sin dejar evidencia
- **WHEN** `agy` termina con código 0, su mensaje dice que terminó y no hay commits nuevos ni nota de `apply\`
- **THEN** Claude no lo da por implementado, frena y avisa al usuario

### Requirement: Reintentos con tope
Si el verify da observaciones que el Agente puede corregir, Claude SHALL sumar las tareas de corrección en `tasks.md` (o en el documento ODD), commitear solo esos artefactos y volver a lanzar al Agente. El máximo SHALL ser 2 reintentos por change u ODD.

#### Scenario: Desvío corregible
- **WHEN** el primer verify da un CRITICAL porque a un test le falta el marcador
- **THEN** Claude agrega la tarea de corrección, commitea solo `openspec/` y relanza al Agente

#### Scenario: Tope alcanzado
- **WHEN** después del segundo reintento el verify sigue con un CRITICAL
- **THEN** Claude no vuelve a lanzar al Agente y le informa al usuario qué queda sin resolver

### Requirement: Cuándo frena el modo autónomo
Claude SHALL frenar y avisar al usuario si `agy` termina con un código distinto de 0, si el Agente pregunta algo o informa un bloqueo, si queda una tarea `(lo corre el usuario)`, si corregir exige cambiar el alcance o una spec, o si se alcanza el tope de reintentos. NO SHALL mergear sin la aprobación explícita del usuario.

#### Scenario: Tarea del usuario pendiente
- **WHEN** el verify tiene como único CRITICAL una tarea `(lo corre el usuario)`
- **THEN** Claude no relanza al Agente y le pasa al usuario los pasos de esa tarea

#### Scenario: agy cortado por tiempo
- **WHEN** `agy` termina con código 3 por el límite de tiempo
- **THEN** Claude informa qué tareas quedaron hechas y no corre el verify como si hubiera terminado

#### Scenario: Verify aprobado
- **WHEN** el verify queda sin CRITICAL
- **THEN** Claude deja el PR abierto y verificado, y pide la aprobación del merge

### Requirement: Modo autónomo documentado
`.claude/CLAUDE.md` SHALL decir que el modo autónomo existe, que es opcional, que tiene un tope de 2 reintentos y que el merge lo aprueba el usuario, y SHALL remitir a la skill `openspec-apply-change` para los pasos. `README.md` y `docs/modo-de-uso.md` SHALL decir cómo pedirlo.

#### Scenario: Reglas y guías
- **WHEN** se leen `.claude/CLAUDE.md`, `README.md` y `docs/modo-de-uso.md`
- **THEN** los tres nombran el modo autónomo y `--auto`
