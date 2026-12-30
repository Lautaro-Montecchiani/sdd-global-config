# vault-context Specification

## Purpose
Define qué se lee del vault al empezar a trabajar, cómo se mantiene corto `context.md` sin perder información y cómo se versionan las notas del apply.

## Requirements

### Requirement: Una sola entrada al contexto
Al iniciar sesión, Claude SHALL leer del vault `context.md` y, si existe, `arquitectura.md`. NO SHALL leer `_index.md` ni notas de `archive\` o `decisions\` por defecto: las abre solo si `context.md` las enlaza y la tarea las necesita.

#### Scenario: Inicio de sesión
- **WHEN** se lee "Al iniciar cada sesión" y la tabla "Cuándo actuar" de `.claude/CLAUDE.md`
- **THEN** piden `context.md` y `arquitectura.md`, y dicen que las notas se abren solo por su enlace y si hacen falta
- **AND** no piden leer las últimas 3 notas

#### Scenario: Otra máquina
- **WHEN** se lee la sección del vault en `README.md`
- **THEN** dice que `context.md` vive en el vault y no en el repo del proyecto, y que otra máquina lo lee con el vault clonado y `git pull`

### Requirement: Tamaño de context.md
`context.md` SHALL tener como máximo 80 líneas y 8 KB. `## Estado actual` SHALL describir solo lo vigente, sin encadenar estados anteriores, y `## Decisiones recientes` SHALL tener los últimos 3 cierres, uno por línea y con el enlace a su nota. Las skills que lo escriben SHALL reemplazar el contenido anterior en lugar de anteponer texto.

#### Scenario: Cierre número cuatro
- **WHEN** se cierra un change y `## Decisiones recientes` ya tiene 3 cierres
- **THEN** se agrega el nuevo y se quita el más viejo, que sigue en `archive\` y en `_index.md`

#### Scenario: Skills que escriben el contexto
- **WHEN** se leen `openspec-propose`, `openspec-verify-change`, `openspec-archive-change` y `odd-change`
- **THEN** las cuatro remiten al formato y al límite de `.claude/CLAUDE.md`

### Requirement: Acortar sin perder información
Si `context.md` supera el límite, la skill que lo va a escribir SHALL copiarlo entero a `archive\AAAA-MM-DD-contexto-anterior.md`, SHALL agregar el enlace en `_index.md` y recién después SHALL acortarlo. Los pendientes y avisos vigentes SHALL quedar en `context.md`.

#### Scenario: Contexto de 220 KB
- **WHEN** una skill va a escribir un `context.md` de 220 KB
- **THEN** la copia completa queda en `archive\` con su enlace y `context.md` queda dentro del límite con los pendientes vigentes

#### Scenario: Copia del mismo día
- **WHEN** ya existe la nota de contexto anterior con la fecha del día
- **THEN** se agrega al final, sin sobrescribirla

### Requirement: Notas de apply versionadas
Al terminar de contrastar la evidencia, `/opsx:verify` SHALL revisar que la nota de `apply\` del change no tenga credenciales ni datos personales, y SHALL subirla al vault agregando solo ese archivo y sus capturas con `git add -f`. Las capturas SHALL guardarse en `apply\capturas\` con el nombre `AAAA-MM-DD-<change>-<ID>`. `projects/*/apply/` SHALL seguir en el `.gitignore` del vault. El Agente NO SHALL hacer commits en el vault.

#### Scenario: Nota limpia
- **WHEN** el verify termina y la nota no tiene datos sensibles
- **THEN** la nota de ese change queda en el repo del vault y ninguna otra de `apply\` se agrega

#### Scenario: Nota con un dato sensible
- **WHEN** la nota tiene una credencial o un dato personal
- **THEN** Claude no la sube, reemplaza el dato por `<DATO OMITIDO>` y lo avisa en el reporte sin mostrar el valor

#### Scenario: Captura limpia
- **WHEN** la nota nombra una captura y Claude la miró y no tiene datos sensibles
- **THEN** la sube junto con la nota

#### Scenario: Captura con un dato sensible
- **WHEN** una captura muestra una credencial o un dato personal
- **THEN** Claude no la sube y lo avisa en el reporte, sin describir el valor
