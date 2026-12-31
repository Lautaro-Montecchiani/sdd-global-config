# constructor-role Specification

## Purpose
Define el rol constructor con un contrato que puede cumplir cualquier IA, lo fija al lanzarla mediante un agente con nombre y controla con git que lo haya respetado.

## Requirements

### Requirement: Contrato del constructor
El contrato del rol constructor SHALL vivir en un solo archivo de `templates/fuente/fragmentos/` y SHALL decir qué recibe, qué puede tocar, qué tiene prohibido y qué entrega. NO SHALL asignar el rol a una IA en particular. SHALL decir que ese rol prevalece sobre las reglas que asignan a Claude el rol de arquitecto.

#### Scenario: Partes del contrato
- **WHEN** se lee el contrato
- **THEN** tiene las cuatro partes: recibe, puede tocar, prohibido y entrega
- **AND** no nombra a `agy`, Antigravity, Gemini, Sonnet ni Opus

#### Scenario: Prohibiciones del rol
- **WHEN** se lee la parte de lo prohibido
- **THEN** incluye cambiar specs, `proposal.md`, `design.md` o el texto de las tareas, verificar, archivar, mergear y lanzar a otro agente

#### Scenario: Entrega commiteada
- **WHEN** el constructor termina
- **THEN** el contrato le exige haber commiteado todo en la rama actual, con `openspec/` en un commit aparte, y entregar el resumen con evidencia

#### Scenario: Tarea fuera del rol
- **WHEN** una tarea pide cambiar una spec
- **THEN** el constructor no la hace, la deja en `[ ]` y lo dice en el resumen

### Requirement: Agente constructor generado
`scripts/generar-plantillas.ps1` SHALL generar desde una sola fuente el agente `constructor` para Claude (`.claude/agents/constructor.md`), para Antigravity (`templates/antigravity/agents/constructor.md`) y para Grok (`templates/grok/agents/constructor.md`), con el mismo cuerpo: el contrato, las 8 reglas de ejecución y el handoff ODD. `-Comprobar` SHALL fallar si alguno difiere de la fuente.

#### Scenario: Mismo cuerpo en los dos agentes
- **WHEN** se generan las plantillas
- **THEN** los tres archivos difieren solo en el frontmatter
- **AND** los tres contienen el contrato, el texto de las 8 reglas y el del handoff ODD

#### Scenario: Edición a mano detectada
- **WHEN** se agrega una línea a mano a uno de los tres archivos y se corre `-Comprobar`
- **THEN** termina con código distinto de 0 y nombra ese archivo

#### Scenario: Herramientas de cada agente
- **WHEN** se lee el frontmatter
- **THEN** el de Claude usa el modelo `sonnet` y no puede lanzar otros agentes
- **AND** el de Antigravity declara solo `read_file`, `edit_file`, `write_file` y `run_command`
- **AND** el de Grok tiene solo `name` y `description`

### Requirement: Instalación del agente constructor
`scripts/instalar.ps1` SHALL instalar el agente en `<Destino>/.claude/agents/constructor.md` y, solo si existe `<Destino>/.gemini`, en `<Destino>/.gemini/config/agents/constructor.md` y, solo si existe `<Destino>/.grok`, en `<Destino>/.grok/agents/constructor.md`, con el manifiesto, la tabla, la protección de cambios locales y `-Comprobar` que ya usan los demás archivos.

#### Scenario: Máquina con Antigravity
- **WHEN** se instala en un destino que tiene `.gemini`
- **THEN** existen los archivos de Claude y de Antigravity, iguales a los del repo, y figuran en el manifiesto

#### Scenario: Máquina sin Antigravity
- **WHEN** se instala en un destino sin `.gemini` ni `.grok`
- **THEN** existe solo el agente de Claude y no se crea `.gemini` ni `.grok`

#### Scenario: Agente propio con el mismo nombre
- **WHEN** el destino ya tiene un `constructor.md` que no viene del repo
- **THEN** el instalador lo lista como `con cambios locales` y no copia ningún archivo sin `-Forzar`

#### Scenario: Máquina con Grok
- **WHEN** se instala en un destino que tiene `.grok`
- **THEN** existe `.grok/agents/constructor.md`, igual al del repo, y figura en el manifiesto
- **AND** ningún otro archivo de `.grok` cambia

### Requirement: Revisión de lo que tocó el constructor
`scripts/revisar-constructor.ps1` SHALL comparar con git el commit previo al lanzamiento con el estado actual. SHALL terminar con código 0 solo si el constructor commiteó en la misma rama y no se salió de su rol; si no, SHALL terminar con código 1 y nombrar cada motivo. NO SHALL modificar el repo.

#### Scenario: Trabajo dentro del rol
- **WHEN** hay commits nuevos con código y, dentro de `openspec/`, solo cambian marcas `[ ]` a `[x]` del `tasks.md` del change
- **THEN** termina con código 0

#### Scenario: Cambió una spec o el diseño
- **WHEN** un commit cambia, agrega, borra o renombra un archivo de `openspec/` que no es el `tasks.md` del change
- **THEN** termina con código 1 y nombra el archivo

#### Scenario: Cambió el texto de una tarea
- **WHEN** en `tasks.md` cambia, se agrega o se borra texto además de las marcas
- **THEN** termina con código 1 y nombra `tasks.md`

#### Scenario: Config pedida por una tarea
- **WHEN** cambia `openspec/config.yaml` y el `tasks.md` previo nombra ese archivo
- **THEN** ese cambio no cuenta como salida del rol

#### Scenario: Sin commits o con cambios sueltos
- **WHEN** no hay commits nuevos o quedan cambios sin commitear
- **THEN** termina con código 1 y dice cuál de los dos casos es

#### Scenario: Historia reescrita u otra rama
- **WHEN** el commit previo no es ancestro del actual o la rama no es la del change u ODD
- **THEN** termina con código 1 y lo informa

#### Scenario: Documento ODD
- **WHEN** se revisa un ODD y en `docs/odd/<nombre>.md` cambian solo las marcas, `estado:`, `## Evidencia` y `## Progreso`
- **THEN** termina con código 0
- **AND** si cambia otra parte del documento, otro documento de `docs/odd/` o algo de `openspec/`, termina con código 1

#### Scenario: Dato inválido: commit o nombre inexistente
- **WHEN** el commit indicado no existe, o el nombre no es kebab-case o no tiene su `tasks.md` o documento ODD en ese commit
- **THEN** termina con código 2 y un mensaje de uso, sin dar el trabajo por bueno

### Requirement: Lanzamiento de Grok con el rol comprobado
`scripts/lanzar-grok.ps1` SHALL lanzar a `grok` sin interfaz y con el rol `constructor` solo si el agente instalado existe y es igual al del repo. Si no, SHALL terminar con código 2 sin lanzarlo. SHALL impedir que lance a otros agentes y que cargue la configuración personal de Claude y de Cursor. Las variables que use SHALL valer solo para ese proceso.

#### Scenario: Rol instalado
- **WHEN** el agente instalado es igual al del repo y se lanza el change `saludo`
- **THEN** `grok` recibe el rol `constructor`, un encargo que nombra el change y la opción que impide lanzar subagentes
- **AND** el script devuelve el código de salida de `grok`

#### Scenario: Falta el agente o está modificado
- **WHEN** no existe `~/.grok/agents/constructor.md` o difiere del repo
- **THEN** termina con código 2, pide correr `scripts/instalar.ps1` y no lanza a `grok`

#### Scenario: Agente del proyecto que tapa al instalado
- **WHEN** el proyecto tiene su propio `.grok/agents/constructor.md`
- **THEN** termina con código 2, nombra el archivo y no lanza a `grok`

#### Scenario: Modelo, ODD y tareas del usuario
- **WHEN** se pide un modelo, un ODD o que corran también las tareas del usuario
- **THEN** `grok` recibe ese modelo, el documento ODD en el encargo o los IDs de esas tareas
- **AND** sin modelo pedido no recibe la opción de modelo

#### Scenario: Corte por tiempo
- **WHEN** `grok` supera el límite de minutos
- **THEN** el script lo termina junto con los procesos que inició y sale con código 3

#### Scenario: Error informado con código 0
- **WHEN** `grok` termina con código 0 y su resultado dice que hubo un error
- **THEN** el script termina con código 1

#### Scenario: Dato inválido: nombre o IDs mal escritos
- **WHEN** el nombre no es kebab-case, no existe su `tasks.md` o documento ODD, o los IDs de tareas tienen otros caracteres que letras, números, puntos, comas y espacios
- **THEN** termina con código 2 sin lanzar a `grok`
