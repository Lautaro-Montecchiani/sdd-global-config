# rules-sync Specification

## Purpose
Fuente única de las plantillas de reglas del Agente, con generación y control de desincronización en el CI, instalación por máquina y sincronización por proyecto mediante scripts que frenan ante cambios locales.

## Requirements

### Requirement: Plantillas generadas desde una fuente única
Las partes compartidas de las plantillas de reglas del Agente SHALL vivir en `templates/fuente/fragmentos/`, y cada plantilla SHALL tener un esqueleto en `templates/fuente/esqueletos/` con líneas `<!-- incluir: <fragmento> -->`. `scripts/generar-plantillas.ps1` SHALL generar `templates/comun/AGENTS.md`, `templates/copilot/copilot-instructions.md`, `templates/cursor/sdd-workflow.mdc` y `templates/antigravity/GEMINI.md` reemplazando cada marca por su fragmento, en UTF-8 sin BOM y con fin de línea LF. Si un esqueleto nombra un fragmento que no existe, el script SHALL terminar con código distinto de 0 sin escribir ninguna plantilla.

#### Scenario: Generar las cuatro plantillas
- **WHEN** se corre `generar-plantillas.ps1` con un fragmento `reglas-ejecucion` incluido en los cuatro esqueletos
- **THEN** las cuatro plantillas contienen el texto del fragmento en el lugar de la marca
- **AND** ninguna contiene la línea `<!-- incluir: reglas-ejecucion -->`

#### Scenario: Fragmento inexistente
- **WHEN** un esqueleto tiene `<!-- incluir: no-existe -->` y se corre `generar-plantillas.ps1`
- **THEN** el script termina con código distinto de 0 y nombra el esqueleto y el fragmento
- **AND** ninguna plantilla cambia

### Requirement: Control de desincronización
`generar-plantillas.ps1 -Comprobar` NO SHALL escribir archivos. SHALL terminar con código distinto de 0 y listar los archivos si alguna plantilla commiteada o algún comando de `.claude/commands/` difiere del generado (comparando sin diferencias de fin de línea ni BOM), o si el texto entre las marcas `<!-- inicio: reglas-ejecucion -->` y `<!-- fin: reglas-ejecucion -->` de `.claude/CLAUDE.md` no es igual al de `templates/fuente/fragmentos/reglas-ejecucion.md`, o si faltan las marcas. El repositorio SHALL correr este control, los tests de los scripts y `sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot -Comprobar` en un workflow de GitHub Actions en cada PR.

#### Scenario: Plantilla editada a mano
- **WHEN** se agrega una línea a `templates/cursor/sdd-workflow.mdc` sin tocar la fuente y se corre `generar-plantillas.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y nombra `templates/cursor/sdd-workflow.mdc`
- **AND** el archivo no cambia

#### Scenario: Comando editado a mano
- **WHEN** se agrega una línea a `.claude/commands/opsx/verify.md` sin tocar `skills/openspec-verify-change/SKILL.md` y se corre `generar-plantillas.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y nombra `.claude/commands/opsx/verify.md`
- **AND** el archivo no cambia

#### Scenario: Skill editada sin regenerar
- **WHEN** se cambia una línea de `skills/odd-change/SKILL.md` dentro de la sección `Escalado` sin regenerar y se corre `generar-plantillas.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y nombra `.claude/commands/odd/start.md`, `.claude/commands/odd/verify.md` y `.claude/commands/odd.md`

#### Scenario: Reglas del CLAUDE.md con otro título
- **WHEN** el bloque del `CLAUDE.md` tiene una regla "No inventar nada" y la fuente "No inventar"
- **THEN** `-Comprobar` termina con código distinto de 0 y nombra `.claude/CLAUDE.md`

#### Scenario: Bloque de reglas del CLAUDE.md editado a mano
- **WHEN** se cambia una palabra del cuerpo de la regla 4 dentro del bloque de `.claude/CLAUDE.md`, sin tocar su título ni la fuente, y se corre `generar-plantillas.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y nombra `.claude/CLAUDE.md`
- **AND** el archivo no cambia

#### Scenario: Todo sincronizado
- **WHEN** las plantillas y los comandos son los generados y el bloque de reglas del `CLAUDE.md` es igual al fragmento
- **THEN** `-Comprobar` termina con código 0

#### Scenario: Workflow de PR
- **WHEN** se lee `.github/workflows/plantillas.yml`
- **THEN** corre en `pull_request`, hace checkout con `fetch-depth: 0`
- **AND** corre con `pwsh` los tests, `generar-plantillas.ps1 -Comprobar` y `sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot -Comprobar`

### Requirement: Instalación por máquina
`scripts/instalar.ps1` SHALL instalar en el `.claude` de `-Destino` (por defecto `$HOME`) el `CLAUDE.md` (la copia completa de `.claude/CLAUDE.md` o, cuando hay vault, el archivo de carga del requirement "Carga de las reglas de Claude desde el vault"), todos los archivos de `skills/` y los comandos de `.claude/commands/`, y `templates/antigravity/GEMINI.md` en `<Destino>/.gemini/GEMINI.md` solo si existe `<Destino>/.gemini`. SHALL guardar un manifiesto con el commit y el hash de cada archivo instalado y mostrar una tabla con el hash esperado y el instalado. Antes de copiar, SHALL clasificar cada destino existente como `igual`, `atrasado` (coincide con el manifiesto o con una versión de su fuente en la historia de git) o `con cambios locales`; si hay alguno `con cambios locales`, SHALL listarlo y terminar con código distinto de 0 sin copiar ningún archivo, salvo con `-Forzar`, que primero los respalda en la carpeta temporal del sistema. Con `-Simular` NO SHALL escribir nada.

#### Scenario: Destino vacío
- **WHEN** se corre `instalar.ps1 -Destino <carpeta vacía> -SinVault`
- **THEN** existen `<carpeta>/.claude/CLAUDE.md`, las skills y los comandos con el mismo contenido que el repo
- **AND** existe el manifiesto con un hash por archivo
- **AND** la salida tiene la tabla con todos los archivos iguales

#### Scenario: Cambio local
- **WHEN** el `CLAUDE.md` instalado tiene una línea agregada a mano y se corre `instalar.ps1`
- **THEN** termina con código distinto de 0 y lista ese archivo como `con cambios locales`
- **AND** ningún archivo del destino cambia

#### Scenario: Forzar con respaldo
- **WHEN** se repite el caso anterior con `-Forzar`
- **THEN** la salida muestra la carpeta de respaldo, que contiene el `CLAUDE.md` con la línea agregada
- **AND** el `CLAUDE.md` instalado queda igual al esperado

#### Scenario: Simular
- **WHEN** se corre `instalar.ps1 -Simular` sobre un destino con archivos atrasados
- **THEN** la salida muestra la tabla
- **AND** ningún archivo del destino, del manifiesto ni del vault cambia

#### Scenario: GEMINI.md con contenido propio
- **WHEN** el destino tiene `.gemini/GEMINI.md` generado con una línea propia debajo de `## Propio del proyecto`, y la plantilla del repo cambió
- **THEN** después de `instalar.ps1` el `GEMINI.md` instalado tiene la parte generada nueva y conserva la línea propia

### Requirement: Espejo del vault al instalar
Salvo `-SinVault`, `instalar.ps1` SHALL escribir `_global/reglas-globales.md` en el vault de `-Vault` (por defecto `OBSIDIAN_VAULT`) con un encabezado que nombra como fuente a `.claude/CLAUDE.md` del repo `sdd-global-config`, el `commit` corto del repo, la huella `instalacion:` del requirement "Huella de lo instalado en el espejo", la fecha y el aviso de solo lectura, seguido del contenido de `.claude/CLAUDE.md` del repo. SHALL escribirlo antes que los archivos del destino, agregar solo ese archivo al índice, commitear con `chore: sdd-global-config — sync reglas` si hubo cambios y pushear. Si el push falla, SHALL avisar y terminar con código 0. Si el vault no está definido o no existe, SHALL avisar y seguir sin él.

#### Scenario: Espejo sincronizado
- **WHEN** se corre `instalar.ps1` con un vault de prueba que tiene un remote bare
- **THEN** `_global/reglas-globales.md` contiene el `CLAUDE.md` del repo, el aviso de solo lectura que nombra al repo como fuente, una línea `commit:` con el commit corto del repo y una línea `instalacion:`
- **AND** el último commit del remote bare es `chore: sdd-global-config — sync reglas`
- **AND** ningún otro archivo del vault quedó en ese commit

#### Scenario: Sin vault
- **WHEN** se corre `instalar.ps1` con `-Vault` apuntando a una carpeta que no existe
- **THEN** la salida avisa que no hay vault
- **AND** la instalación en `~/.claude` se completa con la copia completa del `CLAUDE.md` y el código de salida es 0

### Requirement: Sincronización por proyecto
`scripts/sincronizar-proyecto.ps1 -Proyecto <ruta>` SHALL actualizar `AGENTS.md`, `.github/copilot-instructions.md` y `.cursor/rules/sdd-workflow.mdc` (según `-Agentes`, o según los que el proyecto ya usa) y `.github/workflows/pr-check.yml` (con `-PrCheck` o si ya existe). Si el archivo tiene `## Propio del proyecto`, SHALL reemplazar lo anterior al título por lo generado y conservar lo de abajo. Si no lo tiene y es igual a una versión de su plantilla en la historia de git del repo, SHALL reemplazarlo. En cualquier otro caso SHALL marcarlo `bloqueado: contenido propio`, no escribirlo y terminar con código distinto de 0, salvo con `-Forzar`, que lo respalda y lo reemplaza. Con `-Comprobar` NO SHALL escribir y SHALL terminar con código distinto de 0 si algún archivo quedaría distinto o bloqueado. NO SHALL commitear, pushear ni crear ramas en el proyecto.

#### Scenario: Proyecto nuevo
- **WHEN** se corre `sincronizar-proyecto.ps1 -Proyecto <repo vacío> -Agentes comun,cursor`
- **THEN** existen `AGENTS.md` y `.cursor/rules/sdd-workflow.mdc` iguales a sus plantillas
- **AND** no existe `.github/copilot-instructions.md`

#### Scenario: Conserva lo propio
- **WHEN** el `AGENTS.md` del proyecto tiene la línea "Usar pnpm" debajo de `## Propio del proyecto` y la plantilla cambió
- **THEN** después de sincronizar, el `AGENTS.md` tiene la parte generada nueva y sigue teniendo "Usar pnpm" debajo del título

#### Scenario: Copia vieja reconocida
- **WHEN** el `.github/copilot-instructions.md` del proyecto es igual a una versión anterior de la plantilla en la historia de git
- **THEN** queda `actualizado` con la plantilla actual

#### Scenario: Contenido propio sin marcar
- **WHEN** el `AGENTS.md` del proyecto no tiene `## Propio del proyecto` y no coincide con ninguna versión de la plantilla
- **THEN** la salida lo marca `bloqueado: contenido propio` y el código de salida es distinto de 0
- **AND** el archivo no cambia

#### Scenario: Comprobar
- **WHEN** se corre con `-Comprobar` sobre un proyecto con una plantilla atrasada
- **THEN** termina con código distinto de 0 y ningún archivo cambia
- **AND** después de sincronizar, `-Comprobar` termina con código 0

#### Scenario: Sin commits en el proyecto
- **WHEN** se sincroniza un repo de prueba con un commit inicial
- **THEN** el repo sigue con un solo commit y en la misma rama
- **AND** `git status` muestra los archivos sincronizados como cambios sin commitear

### Requirement: Scripts sin rutas personales ni ejecución de texto leído
Los scripts y sus tests SHALL resolver las rutas desde `$HOME`, los parámetros, `OBSIDIAN_VAULT` y la ubicación del propio script, sin rutas absolutas escritas en el código ni nombres de usuario. NO SHALL ejecutar texto leído de archivos (`Invoke-Expression`). Los tests NO SHALL escribir en el `$HOME` real ni en el vault real.

#### Scenario: Revisión de los scripts
- **WHEN** se buscan `C:\Users`, el nombre de la carpeta del usuario, `Invoke-Expression` e `iex` en `scripts/`, `tests/`, `templates/` y `.claude/CLAUDE.md`
- **THEN** no hay resultados

### Requirement: Comandos de Claude generados desde las skills
Las skills de `skills/` SHALL ser la única fuente del texto de los comandos de `.claude/commands/`. Cada comando SHALL tener en `templates/fuente/comandos/` un encabezado con su frontmatter y una o más líneas `<!-- incluir-skill: <skill> -->` (el cuerpo completo de `skills/<skill>/SKILL.md`, sin su frontmatter) o `<!-- incluir-skill: <skill>#<título> -->` (solo la sección `## <título>` de esa skill, hasta el siguiente título `## ` que no esté dentro de un bloque de código). `scripts/generar-plantillas.ps1` SHALL generar `.claude/commands/opsx/apply.md`, `opsx/archive.md`, `opsx/explore.md`, `opsx/propose.md`, `opsx/verify.md`, `odd/start.md`, `odd/verify.md`, `odd/close.md` y `odd.md` reemplazando cada marca por el texto que nombra, con un aviso de archivo generado después del frontmatter, en UTF-8 sin BOM y con fin de línea LF. `odd.md` SHALL ser idéntico a `odd/start.md`. Si una marca nombra una skill o una sección que no existe, el script SHALL terminar con código distinto de 0, nombrar el encabezado y la marca, y no escribir ningún archivo (ni plantillas ni comandos).

#### Scenario: Comando con la skill completa
- **WHEN** se corre `generar-plantillas.ps1` con el encabezado `opsx/apply.md` que incluye `openspec-apply-change`
- **THEN** `.claude/commands/opsx/apply.md` tiene el frontmatter del encabezado, el aviso de archivo generado y el cuerpo de `skills/openspec-apply-change/SKILL.md` sin su frontmatter
- **AND** no contiene la línea `<!-- incluir-skill: openspec-apply-change -->`

#### Scenario: Comando con secciones de una skill
- **WHEN** se corre `generar-plantillas.ps1` con el encabezado `odd/verify.md` que incluye las secciones `Verify (`/odd:verify`)` y `Escalado` de `odd-change`
- **THEN** `.claude/commands/odd/verify.md` contiene esas dos secciones completas
- **AND** no contiene la sección `Inicio (`/odd`)`

#### Scenario: Título dentro de un bloque de código
- **WHEN** la sección incluida tiene un bloque de código con líneas `## Objetivo` o `## Evidencia`
- **THEN** esas líneas quedan dentro de la sección generada y la sección termina en el siguiente título `## ` fuera del bloque

#### Scenario: Mismo texto para /odd y /odd:start
- **WHEN** se corre `generar-plantillas.ps1`
- **THEN** `.claude/commands/odd.md` y `.claude/commands/odd/start.md` son idénticos

#### Scenario: Dato inválido: skill inexistente
- **WHEN** un encabezado tiene `<!-- incluir-skill: no-existe -->` y se corre `generar-plantillas.ps1`
- **THEN** el script termina con código distinto de 0 y nombra el encabezado y la marca
- **AND** ninguna plantilla ni ningún comando cambia

#### Scenario: Dato inválido: sección inexistente
- **WHEN** un encabezado tiene `<!-- incluir-skill: odd-change#No existe -->` y se corre `generar-plantillas.ps1`
- **THEN** el script termina con código distinto de 0 y nombra el encabezado y la marca
- **AND** ninguna plantilla ni ningún comando cambia

### Requirement: Bloque de reglas generado en el CLAUDE.md
`.claude/CLAUDE.md` SHALL tener las reglas de ejecución del Agente entre las líneas `<!-- inicio: reglas-ejecucion -->` y `<!-- fin: reglas-ejecucion -->`. `scripts/generar-plantillas.ps1` SHALL reemplazar lo que hay entre esas marcas por el texto de `templates/fuente/fragmentos/reglas-ejecucion.md`, sin cambiar el resto del archivo. Si falta una marca, están repetidas o en orden inverso, SHALL terminar con código distinto de 0 sin escribir ningún archivo.

#### Scenario: Bloque generado desde el fragmento
- **WHEN** se cambia una palabra de la regla 3 en `templates/fuente/fragmentos/reglas-ejecucion.md` y se corre `generar-plantillas.ps1`
- **THEN** el texto entre las marcas de `.claude/CLAUDE.md` es igual al fragmento
- **AND** las dos marcas siguen en el archivo, una vez cada una

#### Scenario: El resto del CLAUDE.md no cambia
- **WHEN** se corre `generar-plantillas.ps1` sobre un `.claude/CLAUDE.md` con el bloque atrasado
- **THEN** el texto anterior a la marca de inicio y el posterior a la marca de fin quedan iguales

#### Scenario: Marcas faltantes
- **WHEN** `.claude/CLAUDE.md` no tiene la línea `<!-- fin: reglas-ejecucion -->` y se corre `generar-plantillas.ps1`
- **THEN** el script termina con código distinto de 0 y nombra `.claude/CLAUDE.md` y la marca
- **AND** ninguna plantilla, ningún comando ni el `CLAUDE.md` cambian

### Requirement: Carga de las reglas de Claude desde el vault
Cuando hay vault, `instalar.ps1` SHALL instalar en `<Destino>/.claude/CLAUDE.md` un archivo de carga con un aviso de archivo generado, una instrucción para avisar al usuario si las reglas no cargaron y una línea `@<ruta absoluta del espejo>` con barras `/`. Sin vault (`-SinVault`, vault no definido o inexistente) o si la ruta del vault tiene espacios, SHALL instalar la copia completa de `.claude/CLAUDE.md` y, en el caso de los espacios, avisar el motivo.

#### Scenario: Archivo de carga con vault
- **WHEN** se corre `instalar.ps1 -Destino <carpeta vacía> -Vault <vault de prueba>`
- **THEN** `<carpeta>/.claude/CLAUDE.md` tiene una sola línea que empieza con `@` y termina con `/_global/reglas-globales.md`, con la ruta absoluta del vault de prueba
- **AND** no contiene el texto de las reglas
- **AND** tiene el aviso de archivo generado y la instrucción de avisar si las reglas no cargaron

#### Scenario: Copia completa sin vault
- **WHEN** se corre `instalar.ps1 -Destino <carpeta vacía> -SinVault`
- **THEN** `<carpeta>/.claude/CLAUDE.md` tiene el mismo contenido que `.claude/CLAUDE.md` del repo

#### Scenario: Ruta del vault con espacios
- **WHEN** se corre `instalar.ps1` con `-Vault` apuntando a una carpeta existente cuyo nombre tiene un espacio
- **THEN** `<Destino>/.claude/CLAUDE.md` tiene la copia completa
- **AND** la salida avisa que no se usó el archivo de carga por los espacios de la ruta
- **AND** el espejo se escribe igual en ese vault

#### Scenario: Copia completa anterior pasa a archivo de carga
- **WHEN** el destino tiene instalada una versión anterior de `.claude/CLAUDE.md` presente en la historia de git y se corre `instalar.ps1` con un vault de prueba
- **THEN** ese archivo figura como `atrasado`, no como `con cambios locales`
- **AND** queda reemplazado por el archivo de carga sin usar `-Forzar`

### Requirement: Protección del espejo ante ediciones a mano
Antes de escribir cualquier archivo, `instalar.ps1` SHALL clasificar el espejo como `igual`, `atrasado`, `con cambios locales` o `repo atrasado`, y mostrarlo en la tabla. Para `igual` SHALL ignorar solo las líneas `commit:` y `updated:`; una línea `instalacion:` distinta o ausente no es `igual`. Si el espejo no es `igual` y su `commit:` no existe en el repo local, SHALL clasificarlo `repo atrasado` antes de comparar el cuerpo. Con `con cambios locales` SHALL terminar con código distinto de 0 sin escribir nada, salvo con `-Forzar`, que primero lo respalda. Con `repo atrasado` SHALL terminar con código distinto de 0 también con `-Forzar` y pedir actualizar el repo.

#### Scenario: Espejo ya igual
- **WHEN** se corre `instalar.ps1` dos veces seguidas con el mismo vault de prueba
- **THEN** la segunda corrida muestra el espejo como `igual`
- **AND** no agrega ningún commit al vault

#### Scenario: Espejo editado a mano
- **WHEN** se agrega una línea a `_global/reglas-globales.md` del vault de prueba y se corre `instalar.ps1`
- **THEN** termina con código distinto de 0 y lista el espejo como `con cambios locales`
- **AND** no cambian el espejo ni ningún archivo del destino

#### Scenario: Forzar con respaldo del espejo
- **WHEN** se repite el caso anterior con `-Forzar`
- **THEN** la salida muestra la carpeta de respaldo, que contiene el espejo con la línea agregada
- **AND** el espejo queda con el contenido de `.claude/CLAUDE.md` del repo, sin la línea agregada

#### Scenario: Espejo atrasado
- **WHEN** el espejo tiene el contenido de una versión anterior de `.claude/CLAUDE.md` presente en la historia de git y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado` y queda actualizado sin usar `-Forzar`

#### Scenario: Repo atrasado
- **WHEN** el encabezado del espejo tiene un `commit` que no existe en el repo local, su contenido difiere del repo y se corre `instalar.ps1 -Forzar`
- **THEN** termina con código distinto de 0, muestra `repo atrasado` y pide correr `git pull` en el repo
- **AND** no cambian el espejo ni ningún archivo del destino

#### Scenario: Repo atrasado con las mismas reglas
- **WHEN** el espejo tiene el cuerpo de `.claude/CLAUDE.md` del repo, un `commit` que no existe en el repo local y una línea `instalacion:` distinta de la huella actual, y se corre `instalar.ps1`
- **THEN** termina con código distinto de 0 y muestra `repo atrasado`, no `atrasado`
- **AND** el espejo conserva su `commit` y su línea `instalacion:` y el vault no tiene commits nuevos

### Requirement: Comprobación de la instalación
`instalar.ps1 -Comprobar` NO SHALL escribir en el destino, en el manifiesto ni en el vault. SHALL mostrar la tabla de estados y terminar con código 0 solo si todos los archivos del destino y el espejo (cuando hay vault) están `igual`; en cualquier otro caso SHALL terminar con código distinto de 0 y listar los que difieren. Si el espejo es `repo atrasado`, SHALL agregar una línea que diga que otra máquina instaló reglas, skills o comandos nuevos y pida `git pull` en el repo y `instalar.ps1`. Si `-Vault` no se pasa y `OBSIDIAN_VAULT` no está en el proceso, SHALL usar el valor de la variable de usuario del sistema.

#### Scenario: Instalación al día
- **WHEN** se corre `instalar.ps1` con un destino y un vault de prueba, y después `instalar.ps1 -Comprobar` con los mismos parámetros
- **THEN** la comprobación termina con código 0

#### Scenario: Espejo distinto
- **WHEN** después de instalar se agrega una línea al espejo del vault de prueba y se corre `instalar.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y nombra `_global/reglas-globales.md`
- **AND** el espejo conserva la línea agregada y el vault no tiene commits nuevos

#### Scenario: Destino atrasado
- **WHEN** se corre `instalar.ps1 -Comprobar` sobre un destino vacío
- **THEN** termina con código distinto de 0
- **AND** el destino sigue vacío

#### Scenario: Comprobar con skills nuevas en otra máquina
- **WHEN** después de instalar se cambia el `commit:` del espejo del vault de prueba por uno que no existe en el repo y su línea `instalacion:` por otra huella, y se corre `instalar.ps1 -Comprobar`
- **THEN** termina con código distinto de 0 y muestra `repo atrasado`
- **AND** la salida tiene una línea que menciona skills o comandos nuevos, `git pull` e `instalar.ps1`
- **AND** el espejo no cambia y el vault no tiene commits nuevos

### Requirement: El repo como fuente única de las reglas
`.claude/CLAUDE.md` SHALL declarar que las reglas se editan solo en el repo `sdd-global-config`, que `~/.claude/CLAUDE.md` y el espejo del vault los escribe solo `scripts/instalar.ps1`, y que al iniciar sesión Claude corre `instalar.ps1 -Comprobar` y avisa al usuario si falla, sin corregir las copias a mano. NO SHALL nombrar a `~/.claude/CLAUDE.md` como fuente canónica ni dar un comando para armar el espejo a mano. Las guías SHALL decir lo mismo.

#### Scenario: Texto de las reglas globales
- **WHEN** se lee `.claude/CLAUDE.md`
- **THEN** nombra al repo `sdd-global-config` como fuente de las reglas y a `instalar.ps1 -Comprobar` en el inicio de sesión
- **AND** no contiene "Fuente canónica:** `~/.claude/CLAUDE.md`" ni el comando que arma el espejo con `Out-File`

#### Scenario: Texto de las guías
- **WHEN** se leen `README.md`, `docs/workflow.md` y `docs/modo-de-uso.md`
- **THEN** ninguna dice que la fuente canónica de las reglas es `~/.claude/CLAUDE.md`
- **AND** `README.md` dice que `-Comprobar` controla el texto del bloque de reglas del `CLAUDE.md`

### Requirement: Aviso de proyecto atrasado
`scripts/sincronizar-proyecto.ps1 -Proyecto <ruta> -Aviso` NO SHALL escribir en el proyecto. SHALL controlar solo los archivos del Agente que ya existen en el proyecto, con el mismo criterio que la sincronización para distinguir al día, atrasado y bloqueado. SHALL terminar con código 0 si todo está al día o no hay archivos del Agente, y con código distinto de 0 si algún archivo está atrasado o bloqueado. NO SHALL combinarse con otros modos ni con `-Agentes` o `-PrCheck`.

#### Scenario: Proyecto al día
- **WHEN** se corre `-Aviso` sobre un proyecto cuyo `AGENTS.md` y `.github/copilot-instructions.md` son iguales a sus plantillas
- **THEN** el código de salida es 0

#### Scenario: Archivo atrasado
- **WHEN** se corre `-Aviso` sobre un proyecto cuyo `.github/copilot-instructions.md` es igual a una versión anterior de la plantilla en la historia de git
- **THEN** el código de salida es distinto de 0
- **AND** ningún archivo del proyecto cambia

#### Scenario: Contenido propio sin marcar
- **WHEN** se corre `-Aviso` sobre un proyecto cuyo `AGENTS.md` no tiene `## Propio del proyecto` y no coincide con ninguna versión de la plantilla
- **THEN** el código de salida es distinto de 0

#### Scenario: Solo archivos existentes
- **WHEN** se corre `-Aviso` sobre un proyecto que tiene solo `.github/copilot-instructions.md`, igual a su plantilla, y no tiene `AGENTS.md` ni `.cursor/`
- **THEN** el código de salida es 0
- **AND** la salida no menciona `AGENTS.md`

#### Scenario: Proyecto sin archivos del Agente
- **WHEN** se corre `-Aviso` sobre una carpeta sin `AGENTS.md`, `.github/copilot-instructions.md`, `.github/prompts/odd-apply.prompt.md`, `.cursor/rules/sdd-workflow.mdc`, `.cursor/commands/odd-apply.md` ni `.github/workflows/pr-check.yml`
- **THEN** el código de salida es 0

#### Scenario: Parámetros incompatibles
- **WHEN** se corre `sincronizar-proyecto.ps1 -Proyecto <ruta> -Aviso -Comprobar`
- **THEN** termina con código distinto de 0 y un mensaje que dice que `-Aviso` no se combina con otros modos
- **AND** no escribe ningún archivo

#### Scenario: Dato inválido: archivo del Agente vacío
- **WHEN** se corre `-Aviso` sobre un proyecto cuyo `AGENTS.md` existe pero está vacío
- **THEN** lo trata como bloqueado, sin error de ejecución
- **AND** el código de salida es distinto de 0

### Requirement: Salida del aviso de proyecto
La salida de `-Aviso` SHALL ser una sola línea, con rutas relativas al proyecto y sin rutas absolutas. SHALL decir si las reglas del Agente están al día o si el proyecto no tiene archivos del Agente; si hay atrasados, SHALL listarlos con el comando para actualizarlos; si hay bloqueados, SHALL listarlos con la indicación de pasar el contenido propio debajo de `## Propio del proyecto`.

#### Scenario: Línea al día
- **WHEN** se corre `-Aviso` sobre un proyecto al día
- **THEN** la salida es una línea que dice que las reglas del Agente están al día

#### Scenario: Línea con atrasados
- **WHEN** se corre `-Aviso` sobre un proyecto con `.github/copilot-instructions.md` atrasado
- **THEN** la línea nombra `.github/copilot-instructions.md` e incluye `sincronizar-proyecto.ps1 -Proyecto .`

#### Scenario: Línea con bloqueados
- **WHEN** se corre `-Aviso` sobre un proyecto con `AGENTS.md` bloqueado
- **THEN** la línea nombra `AGENTS.md` y menciona `## Propio del proyecto`

#### Scenario: Línea sin archivos del Agente
- **WHEN** se corre `-Aviso` sobre una carpeta sin archivos del Agente
- **THEN** la salida es una línea que dice que el proyecto no tiene archivos del Agente

#### Scenario: Sin rutas absolutas en la salida
- **WHEN** se corre `-Aviso` sobre un proyecto con un archivo atrasado y otro bloqueado
- **THEN** la salida no contiene la ruta absoluta del proyecto ni la del repo

### Requirement: Aviso al iniciar sesión en un proyecto
`.claude/CLAUDE.md`, en "Al iniciar cada sesión", SHALL indicar que Claude corre `sincronizar-proyecto.ps1 -Proyecto . -Aviso` desde `$env:SDD_CONFIG_REPO` en todo proyecto con archivos del Agente, salvo en `sdd-global-config`, y que muestra la línea si el código de salida es distinto de 0. Claude NO SHALL sincronizar ni editar esos archivos por su cuenta.

#### Scenario: Paso en el inicio de sesión
- **WHEN** se lee "Al iniciar cada sesión" en `.claude/CLAUDE.md`
- **THEN** incluye el comando con `-Aviso` y las condiciones: no correrlo en `sdd-global-config` ni en carpetas sin archivos del Agente
- **AND** dice que Claude no sincroniza ni edita los archivos por su cuenta

#### Scenario: Sin variable del repo
- **WHEN** se lee "Al iniciar cada sesión" en `.claude/CLAUDE.md`
- **THEN** dice que, sin `$env:SDD_CONFIG_REPO`, Claude avisa que no se pudo controlar el proyecto y continúa

#### Scenario: Documentación del modo aviso
- **WHEN** se busca `-Aviso` en `README.md` y en `docs/modo-de-uso.md`
- **THEN** los dos explican qué controla, que no escribe y que Claude lo corre al iniciar sesión

### Requirement: Plantilla de pr-check con permisos mínimos
La plantilla `.github/workflows/pr-check.yml` SHALL declarar `permissions:` de solo lectura (`contents: read` y `pull-requests: read`), SHALL tratar como sensibles `.env`, `.key`, `.pem`, `.p12`, `secrets/`, `credentials.json` y `token.json`, y NO SHALL marcar como sensibles los archivos que terminan en `.example`, `.sample` o `.template`. SHALL empezar con un comentario que diga que no se edita en los proyectos y adónde van las mejoras.

#### Scenario: Permisos de solo lectura
- **WHEN** se lee `.github/workflows/pr-check.yml`
- **THEN** declara `permissions:` con `contents: read` y `pull-requests: read`

#### Scenario: Patrones sensibles y plantillas de ejemplo
- **WHEN** se lee el paso "Check no secrets in diff" de `.github/workflows/pr-check.yml`
- **THEN** los patrones sensibles incluyen `credentials.json` y `token.json`
- **AND** los archivos que terminan en `.example`, `.sample` o `.template` se excluyen antes de buscar patrones

#### Scenario: Comentario de origen
- **WHEN** se leen las primeras líneas de `.github/workflows/pr-check.yml`
- **THEN** dicen que el archivo se genera desde `sdd-global-config`, que las mejoras para todos van como issue en `sdd-global-config` y que lo propio del proyecto va en otro workflow

### Requirement: Mensaje de bloqueo de pr-check
Cuando `scripts/sincronizar-proyecto.ps1` deja bloqueado `.github/workflows/pr-check.yml`, en `-Aviso` y en la sincronización normal, SHALL explicar que, si la mejora sirve para todos, se abre un issue en `sdd-global-config` y que, si es propia, se pasa a otro workflow y se sincroniza con `-Forzar`. NO SHALL pedir pasar el contenido debajo de `## Propio del proyecto` para ese archivo. Los mensajes de los demás archivos bloqueados no cambian.

#### Scenario: Aviso con pr-check bloqueado
- **WHEN** se corre `-Aviso` sobre un proyecto cuyo `pr-check.yml` no coincide con ninguna versión de la plantilla
- **THEN** la línea nombra `.github/workflows/pr-check.yml` con la indicación del issue en `sdd-global-config` y del otro workflow con `-Forzar`
- **AND** no le pide pasar ese archivo debajo de `## Propio del proyecto`

#### Scenario: Aviso con pr-check y AGENTS.md bloqueados
- **WHEN** se corre `-Aviso` sobre un proyecto con `pr-check.yml` y `AGENTS.md` bloqueados
- **THEN** la línea tiene la indicación de `## Propio del proyecto` para `AGENTS.md` y la del issue u otro workflow para `pr-check.yml`

#### Scenario: Sincronización con pr-check bloqueado
- **WHEN** se corre la sincronización sin `-Forzar` sobre un proyecto con `pr-check.yml` bloqueado
- **THEN** termina con error y el mensaje explica las dos salidas para `pr-check.yml`
- **AND** no modifica el archivo

### Requirement: Mejoras de archivos generados vuelven al origen
`.claude/CLAUDE.md` y `README.md` SHALL decir que un archivo generado (`AGENTS.md`, las instrucciones de Copilot o Cursor, los comandos `/odd-apply` y `pr-check.yml`) no se mejora en el proyecto: si la mejora sirve para todos, se abre un issue en `sdd-global-config`; si es propia, va debajo de `## Propio del proyecto` en los `.md` o en otro workflow en el caso de `pr-check.yml`.

#### Scenario: Regla documentada
- **WHEN** se busca la regla en `.claude/CLAUDE.md` y en `README.md`
- **THEN** los dos dicen las dos salidas (issue en `sdd-global-config` o lugar propio del proyecto) y nombran `pr-check.yml` con su otro workflow

### Requirement: Sincronizar varios proyectos
`README.md` SHALL documentar cómo poner al día varios proyectos: detectar los atrasados con `-Aviso`, simular primero con `-Simular`, pasar en `-Agentes` solo los agentes que el proyecto ya usa, no sincronizar si los archivos a reemplazar tienen cambios sin commitear y no commitear desde el script.

#### Scenario: Procedimiento documentado
- **WHEN** se lee la sección "Sumar un proyecto al workflow" de `README.md`
- **THEN** tiene el procedimiento con `-Aviso`, `-Simular`, `-Agentes` con los agentes que el proyecto ya usa, el control de cambios sin commitear y que el script no commitea

### Requirement: Huella de lo instalado en el espejo
`instalar.ps1` SHALL calcular una huella de las skills, los comandos, los agentes de Claude y los archivos de Antigravity y de Grok que distribuye a cada máquina, a partir solo de la ruta y el contenido normalizado de sus fuentes en el repo (no del destino ni del vault), y SHALL escribirla como `instalacion: <12 caracteres hexadecimales>` en el encabezado del espejo.

#### Scenario: Fuentes de la huella
- **WHEN** cambia el contenido de un archivo de `skills/`, de un `.md` de `.claude/commands/` o de `.claude/agents/`, o de `templates/antigravity/GEMINI.md`, `templates/antigravity/skills/odd-apply/SKILL.md`, `templates/antigravity/skills/arquitecto/SKILL.md`, `templates/antigravity/agents/constructor.md`, `templates/grok/agents/constructor.md`, `templates/antigravity/statusline.bat` o `templates/antigravity/statusline_new.ps1`
- **THEN** la huella cambia
- **AND** un cambio en `.claude/statusline.sh` o en `.claude/CLAUDE.md` no cambia la huella

#### Scenario: Huella en el encabezado
- **WHEN** se corre `instalar.ps1` con un destino y un vault de prueba
- **THEN** el encabezado de `_global/reglas-globales.md` tiene una línea `instalacion:` con 12 caracteres hexadecimales

#### Scenario: Misma huella con otro destino
- **WHEN** se corre `instalar.ps1` con un destino que tiene `.gemini/antigravity-cli` y, con otro vault de prueba, con un destino vacío, desde el mismo commit del repo
- **THEN** la línea `instalacion:` de los dos espejos es la misma

#### Scenario: Skill nueva cambia la huella
- **WHEN** el espejo del vault de prueba tiene el cuerpo de `.claude/CLAUDE.md` del repo, un `commit:` que existe en el repo y una línea `instalacion:` distinta de la huella actual, y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado` y queda reescrito sin `-Forzar`, con la huella actual y el commit corto del repo
- **AND** el vault tiene un commit nuevo `chore: sdd-global-config — sync reglas`

#### Scenario: Espejo anterior sin huella
- **WHEN** el espejo del vault de prueba tiene el cuerpo de `.claude/CLAUDE.md` del repo y un encabezado sin línea `instalacion:`, y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado`, no como `con cambios locales`
- **AND** queda reescrito con la línea `instalacion:`

#### Scenario: Dato inválido: línea de huella mal formada
- **WHEN** el espejo del vault de prueba tiene `instalacion: no-es-un-hash`, el cuerpo de `.claude/CLAUDE.md` del repo y un `commit:` que existe en el repo, y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado`, sin error de ejecución
- **AND** queda reescrito con la huella actual

### Requirement: Aviso de skills y comandos nuevos en las reglas
`.claude/CLAUDE.md`, en "Al iniciar cada sesión", SHALL decir que un `repo atrasado` en `instalar.ps1 -Comprobar` significa que otra máquina instaló reglas, skills o comandos nuevos, y que Claude le pide al usuario `git pull` en el repo y `instalar.ps1`, sin correrlos por su cuenta. `README.md` y `docs/modo-de-uso.md` SHALL explicar que el espejo lleva la huella de skills y comandos y qué hacer ante `repo atrasado`.

#### Scenario: Texto del inicio de sesión
- **WHEN** se lee "Al iniciar cada sesión" en `.claude/CLAUDE.md`
- **THEN** nombra `repo atrasado`, dice que hay reglas, skills o comandos nuevos de otra máquina y pide `git pull` e `instalar.ps1` al usuario

#### Scenario: Texto de las guías
- **WHEN** se buscan `instalacion:` y `repo atrasado` en `README.md` y en `docs/modo-de-uso.md`
- **THEN** los dos explican que la huella cubre skills y comandos y que `repo atrasado` se resuelve con `git pull` en el repo e `instalar.ps1`

### Requirement: Carga única de las reglas en este repo
El repo SHALL versionar `.claude/settings.json` con la clave `claudeMdExcludes` y el único patrón `**/sdd-global-config/.claude/CLAUDE.md`, para que Claude Code no cargue la copia del repo y use solo las reglas instaladas. El archivo NO SHALL declarar permisos ni otras claves, ni contener rutas absolutas.

#### Scenario: Patrón de exclusión versionado
- **WHEN** se lee `.claude/settings.json`
- **THEN** es un JSON válido cuya única clave es `claudeMdExcludes`
- **AND** `claudeMdExcludes` es una lista con un solo elemento, `**/sdd-global-config/.claude/CLAUDE.md`

#### Scenario: Excluye solo la copia del repo
- **WHEN** se compara el patrón con `C:/Users/ana/sdd-global-config/.claude/CLAUDE.md`, `/home/ana/sdd-global-config/.claude/CLAUDE.md`, `C:/Users/ana/.claude/CLAUDE.md` y `/home/ana/.claude/CLAUDE.md`
- **THEN** coincide con las dos rutas de la copia del repo
- **AND** no coincide con las dos rutas del `CLAUDE.md` global

#### Scenario: Sin rutas personales
- **WHEN** se buscan letras de unidad (`C:`), `/Users/`, `/home/` y el nombre de la carpeta del usuario en `.claude/settings.json`
- **THEN** no hay resultados

### Requirement: Documentación de la carga única de las reglas
`README.md` SHALL explicar en la sección de setup que en este repo Claude carga solo las reglas instaladas, que el clon tiene que estar en una carpeta `sdd-global-config` y que para probar reglas editadas en una rama se corre `instalar.ps1` desde esa rama.

#### Scenario: Documentación de la carga
- **WHEN** se lee la sección de setup de `README.md`
- **THEN** dice que en este repo Claude carga solo las reglas instaladas, que el clon va en una carpeta `sdd-global-config` y que para probar reglas de una rama se corre `instalar.ps1` desde esa rama

### Requirement: Detalle operativo fuera del CLAUDE.md global
`.claude/CLAUDE.md` SHALL conservar las reglas y las tablas del workflow y SHALL remitir, con una o dos líneas, al lugar donde está el detalle operativo:
- los pasos del flujo ODD y del escalado a SDD, a la skill `odd-change`;
- qué resuelve cada nivel de arquitectura y cuándo subir, a `skills/arquitectura/references/recetas.md`;
- los ejemplos de las subsecciones de la ficha, a la skill `ficha`;
- los comandos PowerShell del vault, a la sección "Comandos del vault" de `README.md`;
- cómo protege `instalar.ps1` el espejo (ediciones a mano, `-Forzar`, `commit:` y huella `instalacion:`), a la sección "Espejo del vault" de `README.md`.

El flujo OpenSpec SHALL describirse en una sola sección "Modo OpenSpec". Cada texto que sale del `CLAUDE.md` SHALL existir en su destino.

#### Scenario: Una sola sección de OpenSpec
- **WHEN** se lee `.claude/CLAUDE.md`
- **THEN** tiene una sola sección `## Modo OpenSpec (cuando `openspec` CLI está disponible)` y ninguna `## Flujo OpenSpec`
- **AND** esa sección pide correr `openspec status --change "{nombre}" --json` antes de crear archivos, crear los artefactos en `openspec/changes/{nombre}/`, implementar con `/opsx:apply` y no usar el `specs/` legacy para changes nuevos

#### Scenario: Comandos del vault en el README
- **WHEN** se leen `.claude/CLAUDE.md` y `README.md`
- **THEN** `.claude/CLAUDE.md` no tiene bloques de código `powershell` y nombra la sección "Comandos del vault" del README
- **AND** `README.md` tiene la sección `## Comandos del vault` con los comandos para leer el contexto, escribir las notas de decisions, archive y ODD, actualizar `context.md`, cambiar el estado de una nota, eliminar una nota y sincronizar las reglas

#### Scenario: Ejemplos de la ficha en la skill
- **WHEN** se lee `## Ficha del proyecto` en `.claude/CLAUDE.md`
- **THEN** no tiene bloques de código `yaml`, nombra las subsecciones `## Alcance`, `## Datos`, `## Stack` y `## Calidad` y remite a la skill `/ficha`
- **AND** `skills/ficha/SKILL.md` tiene un ejemplo de cada una de esas cuatro subsecciones

#### Scenario: Escalera en las recetas
- **WHEN** se lee `### Escalera de niveles` en `.claude/CLAUDE.md`
- **THEN** nombra los niveles `0`, `1-nucleo-funcional`, `2-tuberias`, `2-capas`, `3-hexagonal` y `3-modular`, remite a `recetas.md` y no tiene una tabla
- **AND** `skills/arquitectura/references/recetas.md` tiene una fila para cada uno de los seis niveles y una sección `## <nivel>` con sus **Señales** para cada nivel desde `1-nucleo-funcional`

#### Scenario: Flujo ODD en la skill
- **WHEN** se lee `## Clasificación ODD / SDD` en `.claude/CLAUDE.md`
- **THEN** no tiene las subsecciones `### Flujo ODD resumido` ni `### Escalado a SDD` y remite a la skill `odd-change`
- **AND** conserva que el ODD vive en la rama `odd/<nombre>`, que `/odd:close` se corre después del merge y que, si aparece un criterio SDD, el documento pasa a `estado: escalado`, la rama no se mergea y Claude ofrece `/opsx:propose <nombre>`
- **AND** `skills/odd-change/SKILL.md` tiene `estado: escalado`, "no se mergea", "ODD `<nombre>` escalado a SDD" y `/opsx:propose <nombre>`

#### Scenario: Espejo del vault en el README
- **WHEN** se leen `.claude/CLAUDE.md` y `README.md`
- **THEN** `.claude/CLAUDE.md` dice que solo `scripts/instalar.ps1` escribe el espejo y `~/.claude/CLAUDE.md` y remite a la sección "Espejo del vault" del README
- **AND** `README.md` tiene la sección `## Espejo del vault`, que explica `-Forzar`, la línea `commit:` y la huella `instalacion:`

### Requirement: El detalle operativo nuevo va en la skill o en el README
`.claude/CLAUDE.md`, en "Fuente de las reglas", SHALL decir que el detalle operativo de un flujo (pasos, comandos y ejemplos) va en la skill que lo usa o en `README.md`, y que el `CLAUDE.md` lleva las reglas y las tablas.

#### Scenario: Regla de dónde va el detalle
- **WHEN** se lee `### Fuente de las reglas: repo `sdd-global-config`` en `.claude/CLAUDE.md`
- **THEN** dice que el detalle operativo (pasos, comandos y ejemplos) va en la skill que lo usa o en el README, y que el `CLAUDE.md` lleva las reglas y las tablas

### Requirement: pr-check solo en la raíz del repo
Si la carpeta de `-Proyecto` es una subcarpeta de un repo git, `scripts/sincronizar-proyecto.ps1` NO SHALL crear, actualizar, respaldar, mover ni borrar `.github/workflows/pr-check.yml` en esa carpeta, tampoco con `-PrCheck` o `-Forzar`. SHALL sincronizar igual los demás archivos. Para ese archivo, este requirement prevalece sobre "Sincronización por proyecto" y "Aviso de proyecto atrasado".

#### Scenario: Sincronización sobre una subcarpeta
- **WHEN** se sincroniza con `-Forzar` una subcarpeta de un repo git con un `pr-check.yml` editado a mano y sin `AGENTS.md`
- **THEN** se crea `AGENTS.md` igual a su plantilla y `pr-check.yml` no cambia
- **AND** la salida nombra `../.github/workflows/pr-check.yml` y el código de salida es distinto de 0

#### Scenario: PrCheck pedido en una subcarpeta
- **WHEN** se corre con `-PrCheck` sobre una subcarpeta de un repo git sin `pr-check.yml`
- **THEN** no se crea `.github/workflows/pr-check.yml` en la subcarpeta ni en la raíz
- **AND** la salida nombra la ruta correcta y el código de salida es distinto de 0

#### Scenario: Raíz del repo
- **WHEN** se corre con `-PrCheck` y después con `-Aviso` sobre la raíz de un repo git
- **THEN** se crea `.github/workflows/pr-check.yml` igual a su plantilla y los dos códigos de salida son 0

#### Scenario: Carpeta sin git
- **WHEN** se corre con `-PrCheck` y después con `-Aviso` sobre una carpeta que no está en un repo git
- **THEN** se crea `.github/workflows/pr-check.yml` igual a su plantilla y los dos códigos de salida son 0

### Requirement: Aviso de pr-check fuera de la raíz
Si `pr-check.yml` existe en una subcarpeta de un repo git o se pidió ahí con `-PrCheck`, el script SHALL avisar que GitHub no lo ejecuta fuera de la raíz y nombrar la ruta correcta, relativa al proyecto. `-Aviso`, `-Comprobar` y la sincronización SHALL terminar con código distinto de 0. Este aviso SHALL reemplazar, para ese archivo, a los de atrasado y bloqueado.

#### Scenario: Aviso con pr-check en una subcarpeta
- **WHEN** se corre `-Aviso` sobre una subcarpeta de un repo git cuyo `AGENTS.md` y `.github/workflows/pr-check.yml` son iguales a sus plantillas
- **THEN** la salida es una sola línea que dice que GitHub no ejecuta `pr-check.yml` ahí y nombra `../.github/workflows/pr-check.yml`
- **AND** no dice que las reglas del Agente están desactualizadas ni contiene rutas absolutas
- **AND** el código de salida es distinto de 0 y ningún archivo cambia

#### Scenario: Aviso con pr-check editado en una subcarpeta y otro archivo atrasado
- **WHEN** se corre `-Aviso` sobre una subcarpeta de un repo git, a dos niveles de la raíz, con un `pr-check.yml` editado a mano y `.github/copilot-instructions.md` atrasado
- **THEN** la salida es una sola línea que lista `.github/copilot-instructions.md` como atrasado y nombra `../../.github/workflows/pr-check.yml`
- **AND** no dice que `pr-check.yml` está editado a mano

#### Scenario: Comprobar sobre una subcarpeta
- **WHEN** se corre `-Comprobar` sobre una subcarpeta de un repo git con `AGENTS.md` y `pr-check.yml` iguales a sus plantillas
- **THEN** el código de salida es distinto de 0, la salida nombra la ruta correcta y ningún archivo cambia

#### Scenario: Subcarpeta sin pr-check
- **WHEN** se corre `-Aviso` sobre una subcarpeta de un repo git que tiene solo `AGENTS.md`, igual a su plantilla
- **THEN** el código de salida es 0 y la salida no menciona `pr-check.yml`

### Requirement: Documentación de la ubicación de pr-check
`README.md` y `docs/modo-de-uso.md` SHALL decir que `pr-check.yml` va en la raíz del repo git, porque GitHub no lo ejecuta desde una subcarpeta.

#### Scenario: Documentación de la ubicación
- **WHEN** se leen `README.md` y `docs/modo-de-uso.md`
- **THEN** los dos dicen que `pr-check.yml` va en la raíz del repo git porque GitHub no lo ejecuta desde una subcarpeta

### Requirement: pr-check controla el BOM
`.github/workflows/pr-check.yml` SHALL fallar si un archivo agregado en el PR empieza con BOM UTF-8 (`EF BB BF`) o si un archivo modificado lo tiene y no lo tenía en la base. NO SHALL fallar por un archivo que ya tenía BOM ni por un `.csv`, que Excel necesita con BOM.

#### Scenario: Archivo nuevo con BOM
- **WHEN** el PR agrega `src/nuevo.ps1` con BOM
- **THEN** el control falla y nombra `src/nuevo.ps1`

#### Scenario: BOM que ya estaba
- **WHEN** el PR modifica un archivo que ya tenía BOM en la base
- **THEN** el control no falla por ese archivo

#### Scenario: BOM agregado a un archivo existente
- **WHEN** el PR modifica un archivo sin BOM en la base y queda con BOM
- **THEN** el control falla y nombra el archivo

### Requirement: pr-check controla los commits
`pr-check.yml` SHALL fallar si un commit del PR, sin contar los merges, no tiene una línea `Spec-ID: <valor>` en su mensaje, o si toca una carpeta `openspec/` y también archivos fuera de `openspec/` y `docs/`. SHALL nombrar cada commit con su hash corto y su título.

#### Scenario: Commit que mezcla spec y código
- **WHEN** un commit toca `openspec/changes/x/tasks.md` y `src/app.ts`
- **THEN** el control falla y nombra el commit

#### Scenario: Commit de spec con documentación
- **WHEN** un commit toca `openspec/config.yaml` y `docs/srs.md`
- **THEN** el control no falla por mezcla

#### Scenario: Commit sin Spec-ID
- **WHEN** un commit no tiene la línea `Spec-ID:`
- **THEN** el control falla y nombra el commit

#### Scenario: Merge de la rama principal
- **WHEN** el PR tiene un commit de merge sin `Spec-ID`
- **THEN** el control no falla por ese commit

### Requirement: pr-check busca credenciales en el contenido
`pr-check.yml` SHALL fallar si una línea agregada en el PR tiene una clave privada o un token de formato conocido (AWS, GitHub, Slack, Google o `sk-`). Si asigna un texto literal a un nombre como `password`, `secret`, `token` o `api_key`, SHALL avisar sin fallar. SHALL informar el archivo, la línea y el tipo, y NO SHALL mostrar el valor.

#### Scenario: Token en el código
- **WHEN** el PR agrega un token de GitHub en la línea 3 de `src/cliente.py`
- **THEN** el control falla y nombra `src/cliente.py`, la línea 3 y el tipo
- **AND** la salida no contiene el token

#### Scenario: Asignación sospechosa
- **WHEN** el PR agrega `password = "clave-inventada-1"` en un archivo
- **THEN** el control avisa con el archivo y la línea, sin el valor, y no falla

#### Scenario: Credencial quitada
- **WHEN** el PR borra una línea que tenía un token
- **THEN** el control no falla

#### Scenario: PR sin problemas
- **WHEN** el PR cumple todos los controles
- **THEN** el paso termina con código 0

### Requirement: pr-check no ejecuta código del PR
El paso que lee el contenido SHALL usar solo comandos de `git` y lectura de archivos, SHALL recibir los datos del PR por variables de entorno y NO SHALL guardar credenciales en el checkout. Los permisos del workflow SHALL seguir en solo lectura.

#### Scenario: Paso seguro
- **WHEN** se lee `pr-check.yml`
- **THEN** el checkout tiene `persist-credentials: false`, el script del paso no contiene `${{` y `permissions:` tiene solo permisos `read`

### Requirement: Mensaje para ramas de Dependabot
Si la rama del PR empieza con `dependabot/`, el error de nombre de rama SHALL decir que la actualización se integra desde una rama `odd/<nombre>` o `change/<nombre>`.

#### Scenario: PR de Dependabot
- **WHEN** se lee el paso "Check branch name" de `pr-check.yml`
- **THEN** tiene un mensaje propio para `dependabot/` con las dos ramas posibles

### Requirement: El Agente no pega los bytes a mano
La regla 5 de ejecución del Agente SHALL pedir UTF-8 sin BOM y conservar los finales de línea, y NO SHALL pedir pegar los primeros 3 bytes en el resumen. La regla 7 de `.claude/CLAUDE.md` SHALL listar los controles nuevos de `pr-check.yml`.

#### Scenario: Reglas actualizadas
- **WHEN** se leen `reglas-ejecucion.md`, las cuatro plantillas y `.claude/CLAUDE.md`
- **THEN** la regla 5 dice `UTF-8 sin BOM` y no dice `primeros 3 bytes`
- **AND** la regla 7 de `.claude/CLAUDE.md` nombra el BOM, el `Spec-ID` de cada commit, los commits separados y las credenciales en el contenido
