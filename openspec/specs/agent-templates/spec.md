# agent-templates Specification

## Purpose
Define la estructura de plantillas por agente en `templates/` (una carpeta por agente con sus reglas, su configuración cuando el agente la soporta y un README de instalación) y la matriz que indica qué soporta cada agente según su documentación oficial.

## Requirements

### Requirement: Una carpeta por agente en templates
`templates/` SHALL tener una carpeta por agente soportado (`antigravity/`, `copilot/`, `cursor/`, `grok/`) y una carpeta `comun/` para lo que lee más de un agente. Cada carpeta SHALL contener un `README.md` que diga para qué agente es, qué archivos trae y dónde se instala cada uno. NO SHALL quedar plantillas sueltas en la raíz de `templates/`, salvo `templates/README.md`, ni una carpeta `gemini/`.

#### Scenario: Estructura por agente
- **WHEN** se listan los archivos de `templates/`
- **THEN** existen `templates/antigravity/settings.json`, `templates/antigravity/GEMINI.md`, `templates/copilot/copilot-instructions.md`, `templates/cursor/sdd-workflow.mdc`, `templates/grok/agents/constructor.md` y `templates/comun/AGENTS.md`
- **AND** cada carpeta tiene su `README.md`
- **AND** en la raíz de `templates/` solo está `README.md`
- **AND** no existe `templates/gemini/`

#### Scenario: README de instalación por agente
- **WHEN** se lee el `README.md` de la carpeta de un agente
- **THEN** indica para qué agente es y el destino de instalación de cada archivo

### Requirement: Matriz de soporte por agente
`templates/README.md` SHALL tener una tabla con una fila por agente soportado (Antigravity, Copilot, Codex, Cursor, Grok) y columnas para reglas, permisos y barra de estado, indicando en cada celda la plantilla o el documento que lo cubre o, si no hay, el motivo ("no soportado" o "no verificado"). Una capacidad SHALL figurar como cubierta solo si la documentación oficial del agente la confirma. La matriz NO SHALL incluir Gemini CLI, retirado por Google.

#### Scenario: Agente con soporte parcial
- **WHEN** se lee la fila de Codex en la matriz
- **THEN** la columna de reglas apunta a `templates/comun/AGENTS.md`
- **AND** las columnas de permisos y barra de estado dicen "no verificado"

#### Scenario: Cursor cubierto por su carpeta
- **WHEN** se lee la fila de Cursor en la matriz
- **THEN** la columna de reglas apunta a `templates/cursor/sdd-workflow.mdc`
- **AND** la columna de permisos remite a `templates/cursor/README.md`
- **AND** la columna de barra de estado dice "no verificado"

#### Scenario: Antigravity con sus reglas
- **WHEN** se lee la fila de Antigravity en la matriz
- **THEN** la columna de reglas apunta a `templates/antigravity/GEMINI.md` con destino `~/.gemini/GEMINI.md`

#### Scenario: Sin Gemini CLI
- **WHEN** se lee `templates/README.md`
- **THEN** no hay fila ni carpeta de Gemini CLI
- **AND** una nota indica que Google lo retiró, con enlace al anuncio

#### Scenario: Grok con su agente
- **WHEN** se lee la fila de Grok en la matriz
- **THEN** la columna de reglas nombra `templates/grok/agents/constructor.md` con destino `~/.grok/agents/constructor.md` y `templates/comun/AGENTS.md`
- **AND** las columnas de permisos y barra de estado dicen "no soportado" o "no verificado"

#### Scenario: Aviso de privacidad de Grok
- **WHEN** se lee `templates/grok/README.md`
- **THEN** dice que hay que revisar `/privacy` y tener autorización antes de usarlo con repos de la empresa

### Requirement: Mismas reglas de ejecución en todas las plantillas de reglas
Los archivos de reglas de las plantillas (`templates/antigravity/GEMINI.md`, `templates/copilot/copilot-instructions.md`, `templates/cursor/sdd-workflow.mdc` y `templates/comun/AGENTS.md`) SHALL incluir las mismas 8 reglas de ejecución del Agente del `CLAUDE.md` global. La regla 7 SHALL pedir además guardar una copia completa del resumen final en `projects/<proyecto>/apply/AAAA-MM-DD-<change>.md` del vault. Los cuatro archivos SHALL generarse desde `templates/fuente/` con `scripts/generar-plantillas.ps1`, SHALL empezar (en `.mdc`, después del frontmatter) con un comentario que diga que el archivo se genera desde `templates/fuente/` y no se edita a mano, y SHALL terminar con el título `## Propio del proyecto` y un comentario que diga que lo que se agregue debajo se conserva al sincronizar.

#### Scenario: Reglas presentes en cada plantilla
- **WHEN** se buscan "Evidencia antes de `[x]`", "Test primero = falla primero" y "No debilitar tests" en las cuatro plantillas de reglas
- **THEN** aparecen en las cuatro

#### Scenario: Copia del resumen en el vault
- **WHEN** se lee la regla 7 de cada una de las cuatro plantillas y la del `CLAUDE.md` global
- **THEN** indica guardar la copia en `projects/<proyecto>/apply/AAAA-MM-DD-<change>.md`
- **AND** indica que lleva fecha, rama y commit, sin datos personales ni credenciales
- **AND** indica que el Agente no la commitea ni la pushea

#### Scenario: Regla 8 en cada plantilla
- **WHEN** se busca "Respetar la arquitectura" en las cuatro plantillas de reglas y en el `CLAUDE.md` global
- **THEN** aparece en las cinco
- **AND** el `CLAUDE.md` global dice que las plantillas llevan "estas mismas 8 reglas"

#### Scenario: Aviso de archivo generado y sección propia
- **WHEN** se generan las cuatro plantillas
- **THEN** cada una tiene el comentario de archivo generado como primera línea (en `sdd-workflow.mdc`, como primera línea después del frontmatter)
- **AND** cada una termina con `## Propio del proyecto` y el comentario de contenido que se conserva
- **AND** sin ese aviso y esa sección, el resto del texto es igual al de las plantillas anteriores al change

### Requirement: Handoff ODD en las plantillas de reglas
Las cuatro plantillas de reglas del Agente (`templates/comun/AGENTS.md`, `templates/copilot/copilot-instructions.md`, `templates/cursor/sdd-workflow.mdc` y `templates/antigravity/GEMINI.md`) SHALL tener una sección `## Handoff ODD`, con texto idéntico, que diga que el Agente: lee `docs/odd/<nombre>.md`; trabaja solo en el branch `odd/<nombre>` y en los archivos permitidos; aplica las mismas reglas de ejecución que en SDD; pega la evidencia en `## Evidencia` del documento en vez de escribir la nota `apply\` del vault; frena y avisa "escalar a SDD" si al implementar se cumple un criterio SDD; frena y avisa "falta en el alcance" si necesita tocar un archivo que no está en "Archivos permitidos" sin que se cumpla un criterio SDD; y commitea con `Spec-ID: odd-<nombre>`. La sección SHALL salir de un único fragmento de la fuente, `templates/fuente/fragmentos/handoff-odd.md`, incluido en los cuatro esqueletos después de las reglas de ejecución, y las plantillas SHALL regenerarse con `scripts/generar-plantillas.ps1`. La regla 7 de cada plantilla y la del `CLAUDE.md` global SHALL terminar con la excepción ODD: en un handoff ODD, la evidencia va en `## Evidencia` del documento y no se escribe la nota `apply\` del vault.

#### Scenario: Sección presente en las cuatro
- **WHEN** se busca `## Handoff ODD` en las cuatro plantillas de reglas
- **THEN** aparece una vez en cada una
- **AND** el texto de la sección es idéntico en las cuatro

#### Scenario: Excepción ODD en la regla 7
- **WHEN** se lee la regla 7 de las cuatro plantillas de reglas y la del `CLAUDE.md` global
- **THEN** cada una termina diciendo que en un handoff ODD la evidencia va en `## Evidencia` del documento ODD y no se escribe la nota `apply\` del vault
- **AND** la oración es idéntica en las cuatro plantillas

#### Scenario: Sección generada desde la fuente
- **WHEN** se corre `scripts/generar-plantillas.ps1 -Comprobar` después del change
- **THEN** termina con código 0

#### Scenario: El Agente encuentra un criterio SDD
- **WHEN** el Agente, siguiendo la plantilla, necesita agregar una dependencia nueva (K4) o modificar una spec vigente (K1)
- **THEN** frena, lo escribe en `## Progreso` del documento y avisa "escalar a SDD"

#### Scenario: Archivo fuera del alcance sin criterio SDD
- **WHEN** se lee la sección `## Handoff ODD` de las cuatro plantillas
- **THEN** dice que tocar un archivo fuera de "Archivos permitidos" (por ejemplo, un test) se avisa como "falta en el alcance", no como "escalar a SDD"
- **AND** dice que "escalar a SDD" queda solo para cuando se cumple un criterio de K1 a K10

### Requirement: Comando odd-apply para el Agente
`scripts/generar-plantillas.ps1` SHALL generar, desde una sola fuente en `templates/fuente/`, el comando `/odd-apply <nombre>` del Agente: `templates/antigravity/skills/odd-apply/SKILL.md`, `templates/cursor/commands/odd-apply.md` y `templates/copilot/prompts/odd-apply.prompt.md`, con el mismo cuerpo. `-Comprobar` SHALL fallar si alguno difiere de la fuente. La matriz de `templates/README.md` SHALL tener la columna "Comando ODD".

#### Scenario: Tres archivos con el mismo cuerpo
- **WHEN** se corre `pwsh scripts/generar-plantillas.ps1`
- **THEN** existen los tres archivos del comando
- **AND** su cuerpo, sin el encabezado propio de cada agente, es idéntico

#### Scenario: Control de arranque en el comando
- **WHEN** se lee el cuerpo del comando
- **THEN** pide frenar si no existe `docs/odd/<nombre>.md`, si la rama no es `odd/<nombre>` o si el documento no está en `estado: abierto`
- **AND** pide terminar el checklist completo, commitear con `Spec-ID: odd-<nombre>` y dejar `estado: listo-para-verify`

#### Scenario: Comando editado a mano
- **WHEN** se cambia una palabra de `templates/cursor/commands/odd-apply.md` y se corre `pwsh scripts/generar-plantillas.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y nombra ese archivo

#### Scenario: Matriz con el comando ODD
- **WHEN** se lee la matriz de soporte de `templates/README.md`
- **THEN** tiene la columna "Comando ODD", con la ruta del comando en Antigravity, Cursor y Copilot, y "no soportado" para Codex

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

### Requirement: Regla 1 con pruebas en entorno local
La regla 1 de ejecución del Agente, en `templates/fuente/fragmentos/reglas-ejecucion.md` y en todo lo que se genera desde ella, SHALL decir que el Agente corre las tareas con la marca `(verificación en entorno local)`, que las marca `[x]` con los pasos, el entorno y la salida o captura, y que nunca las corre contra producción ni una base compartida. SHALL conservar sin cambios lo que dice de `(lo corre el usuario)`.

#### Scenario: Regla en la fuente y en lo generado
- **WHEN** se lee la regla 1 en la fuente, en las cuatro plantillas y en `.claude/CLAUDE.md`
- **THEN** los seis archivos nombran las dos marcas y el límite de producción y base compartida
