# autonomous-handoff Specification

## Purpose
Permite que Claude lance al Agente, espere, verifique y relance con un tope de reintentos cuando el usuario lo pide, sin escribir código ni mergear por su cuenta.

## Requirements

### Requirement: Modo autónomo opcional
Si el usuario pide el modo autónomo o corre `/opsx:apply <nombre> --auto`, Claude SHALL lanzar al constructor en vez de frenar en el anuncio del handoff. Sin ese pedido, el handoff SHALL seguir igual. El modo vale para un change con sus artefactos completos y para un ODD aprobado. La sesión arquitecta NO SHALL escribir código en ningún caso.

#### Scenario: Apply con --auto
- **WHEN** el usuario corre `/opsx:apply saludo --auto`
- **THEN** Claude lanza `agy -p "/openspec-apply-change saludo" --mode accept-edits` con `--agent constructor`, desde la carpeta del repo y en segundo plano
- **AND** no pasa `--model`: `agy` usa el que tiene configurado

#### Scenario: Apply sin --auto
- **WHEN** el usuario corre `/opsx:apply saludo` y no pidió el modo autónomo
- **THEN** Claude anuncia el handoff con los comandos de Antigravity y Cursor, y frena

#### Scenario: ODD en modo autónomo
- **WHEN** el usuario aprueba el ODD `typo-bienvenida` y pidió el modo autónomo
- **THEN** Claude lanza `agy -p "/odd-apply typo-bienvenida" --mode accept-edits` con `--agent constructor`

### Requirement: Controles antes de lanzar al Agente
Antes de lanzar, Claude SHALL comprobar que el constructor elegido está disponible (`agy` instalado, el agente `constructor` en la sesión de Claude, o `grok` instalado y con sesión iniciada), que la rama actual es la del change u ODD y que no hay cambios sin commitear. Si algo falla, SHALL anunciar el handoff manual con el motivo y NO SHALL lanzar al Agente. Mientras el Agente trabaja, Claude NO SHALL cambiar de rama ni editar archivos del repo.

#### Scenario: Sin agy en la máquina
- **WHEN** se pide el modo autónomo y `agy` no está instalado
- **THEN** Claude dice que falta `agy` y anuncia el handoff manual

#### Scenario: Cambios sin commitear
- **WHEN** se pide el modo autónomo y `git status --porcelain` muestra archivos
- **THEN** Claude los nombra y no lanza al Agente

#### Scenario: Sin sesión en grok
- **WHEN** se pide `--con grok` y `grok` no está instalado o no tiene una sesión iniciada
- **THEN** Claude dice cuál de las dos cosas falta y anuncia el handoff manual, sin iniciar sesión por su cuenta

### Requirement: Verify después del Agente
Al terminar el constructor, Claude SHALL correr `scripts/revisar-constructor.ps1` y decidir con su resultado, el código de salida de `agy` o el estado del subagente, `tasks.md`, los commits de la rama y la nota de `apply\` del vault, no con el mensaje del Agente. Si terminó bien y la revisión dio código 0, SHALL seguir con `/branch-pr` y `/opsx:verify <nombre>` (o `/odd:verify <nombre>`).

#### Scenario: El Agente termina bien
- **WHEN** `agy` termina con código 0, la revisión da código 0 y hay commits nuevos y nota de `apply\`
- **THEN** Claude abre el PR y corre el verify

#### Scenario: El Agente dice que terminó sin dejar evidencia
- **WHEN** `agy` termina con código 0, su mensaje dice que terminó y no hay commits nuevos ni nota de `apply\`
- **THEN** Claude no lo da por implementado, frena y avisa al usuario

#### Scenario: El constructor se salió de su rol
- **WHEN** la revisión informa que cambió una spec, el diseño o el texto de una tarea
- **THEN** Claude frena, nombra los archivos y avisa al usuario, sin revertir nada, abrir el PR ni correr el verify

### Requirement: Reintentos con tope
Si el verify da observaciones que el Agente puede corregir, Claude SHALL sumar las tareas de corrección en `tasks.md` (o en el documento ODD), commitear solo esos artefactos y volver a lanzar al Agente. El máximo SHALL ser 2 reintentos por change u ODD.

#### Scenario: Desvío corregible
- **WHEN** el primer verify da un CRITICAL porque a un test le falta el marcador
- **THEN** Claude agrega la tarea de corrección, commitea solo `openspec/` y relanza al Agente

#### Scenario: Tope alcanzado
- **WHEN** después del segundo reintento el verify sigue con un CRITICAL
- **THEN** Claude no vuelve a lanzar al Agente y le informa al usuario qué queda sin resolver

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

### Requirement: Modo autónomo documentado
`.claude/CLAUDE.md` SHALL decir que el modo autónomo existe, que es opcional, que tiene un tope de 2 reintentos y que el merge lo aprueba el usuario, y SHALL remitir a la skill `openspec-apply-change` para los pasos. `README.md` y `docs/modo-de-uso.md` SHALL decir cómo pedirlo y cómo elegir el constructor y el modelo.

#### Scenario: Reglas y guías
- **WHEN** se leen `.claude/CLAUDE.md`, `README.md` y `docs/modo-de-uso.md`
- **THEN** los tres nombran el modo autónomo y `--auto`
- **AND** los tres nombran `--con` y `--modelo`

### Requirement: Elección del constructor y del modelo
El modo autónomo SHALL aceptar `--con agy|claude|grok` y `--modelo <modelo>`, o el mismo pedido en la conversación, para un change y para un ODD. Sin `--con` SHALL usar `agy`. Sin `--modelo` SHALL usar el modelo configurado en `agy` o en `grok`, o Sonnet en Claude. Los reintentos SHALL usar el mismo constructor y modelo. Al lanzar, Claude SHALL decir cuáles usa.

#### Scenario: agy con otro modelo
- **WHEN** el usuario corre `/opsx:apply saludo --auto --con agy --modelo gemini-4-hydrogen-low`
- **THEN** Claude lanza `agy -p` con `--agent constructor` y `--model gemini-4-hydrogen-low`

#### Scenario: Claude como constructor
- **WHEN** el usuario corre `/opsx:apply saludo --auto --con claude`
- **THEN** Claude lanza al subagente `constructor`, con Sonnet, en segundo plano
- **AND** el encargo nombra el change y no le pide usar la skill `openspec-apply-change`, que en Claude solo anuncia el handoff

#### Scenario: Claude con otro modelo
- **WHEN** el usuario suma `--modelo haiku` a `--con claude`
- **THEN** el subagente se lanza con ese modelo

#### Scenario: Grok como constructor
- **WHEN** el usuario corre `/opsx:apply saludo --auto --con grok`
- **THEN** Claude lanza a `grok` con `scripts/lanzar-grok.ps1`, en segundo plano, y nunca llama a `grok -p` directamente

### Requirement: Sin reemplazo automático del constructor
Si el constructor o el modelo pedido no está disponible, Claude SHALL avisar con el motivo y anunciar el handoff manual. NO SHALL lanzar otro constructor ni otro modelo en su lugar sin que el usuario lo pida.

#### Scenario: Agente constructor sin instalar
- **WHEN** `agy` responde que no conoce el agente `constructor`, la sesión de Claude no lo tiene o `lanzar-grok.ps1` informa que falta o está modificado
- **THEN** Claude pide correr `scripts/instalar.ps1` y reiniciar la sesión, y no lanza sin el agente

#### Scenario: Dato inválido: constructor o modelo desconocido
- **WHEN** se pide `--con otro`, o un modelo que `agy`, Claude o `grok` no reconocen
- **THEN** Claude nombra los valores válidos y no lanza nada en su lugar

### Requirement: Tareas del usuario pedidas al lanzar
Si al pedir el modo autónomo el usuario pide correr también sus tareas, Claude SHALL nombrar esos IDs en el encargo del constructor. Lo que el constructor no pueda correr SHALL correrlo Claude en el verify. Sin ese pedido, nadie SHALL correrlas. Las tareas SHALL quedar en `[ ]` y la confirmación SHALL pedirse junto con la del merge.

#### Scenario: Pedido al lanzar
- **WHEN** el usuario corre `/opsx:apply saludo --auto` y pide que corran también sus tareas
- **THEN** el encargo nombra los IDs de las tareas `(lo corre el usuario)` y dice que el usuario pidió correrlas

#### Scenario: Prueba que necesita otra sesión de IA
- **WHEN** una de esas tareas necesita abrir una sesión de Claude, algo que el contrato del constructor no permite
- **THEN** la corre Claude en el verify
