# agent-cli-permissions Specification

## Purpose
Define cómo se replica en cada máquina la configuración del CLI del Agente sin versionar la configuración personal: baseline de permisos, allowlist base de comandos, workspaces de confianza declarados por máquina, barra de estado especificada por comportamiento e instalación documentada paso a paso.

## Requirements

### Requirement: La configuración personal del CLI del Agente no se versiona
El repositorio SHALL NOT versionar la carpeta `.gemini/` con archivos de configuración personal del CLI del Agente, porque contienen rutas de la máquina, workspaces de confianza y permisos. El repositorio SHALL versionar en su lugar una plantilla de `settings.json` sin datos de la máquina en `templates/antigravity/settings.json`.

#### Scenario: `.gemini/` fuera de git
- **WHEN** se ejecuta `git ls-files .gemini`
- **THEN** no devuelve ningún archivo
- **AND** `.gitignore` contiene `.gemini/`

#### Scenario: Los archivos locales se conservan
- **WHEN** se deja de versionar `.gemini/`
- **THEN** los archivos de `.gemini/` siguen existiendo en el disco
- **AND** la configuración real del CLI en `~/.gemini/antigravity-cli/` no se modifica

### Requirement: Allowlist base de comandos
La plantilla SHALL incluir en `permissions.allow` los comandos que el workflow le pide al Agente, cada uno en dos formas:
- prefijo `command(<comando>)`, que agy compara palabra por palabra en shells POSIX;
- `command(regex:<comando><SEGURO>)`, que agy compara contra la línea entera en las shells de Windows, donde `<SEGURO>` es la clase `[^;&|<>$\x60\r\n]*`, que acepta argumentos pero no un segundo comando encadenado, una tubería, una redirección, una variable ni una sustitución.

Los comandos SHALL ser: de lectura (`echo`, `pwd`, `ls`, `cat`, `head`, `tail`, `wc`, `grep`, `rg`, `which`, y en Windows también `dir`, `type`, `Get-ChildItem`, `Get-Content`, `Get-Location`, `Select-String`, `Test-Path` y `Write-Output`), de git (`git status`, `git diff`, `git log`, `git show`, `git branch`, `git check-ignore`, `git rev-parse`, `git ls-files`, `git restore`, `git add` y `git commit`), `openspec`, y de tests (`npm test`, `npm run test`, `npx jest`, `pytest`, `python -m pytest`, `python3 -m pytest` y `pwsh -NoProfile -File tests/ejecutar.ps1`).

La plantilla SHALL NOT incluir en `allow` una shell (`powershell`, `pwsh` sin argumentos, `cmd.exe`, `bash`, `sh`), `command(*)`, comandos puntuales de un proyecto ni scripts de una sesión. Una regla `regex:` de `allow` SHALL NOT tener espacios dentro de un grupo entre paréntesis ni `.*`, para que en un shell POSIX, que separa la regla por palabras, no termine permitiendo más que su forma de prefijo.

#### Scenario: Comandos del workflow permitidos
- **WHEN** se lee `permissions.allow` de `templates/antigravity/settings.json`
- **THEN** contiene `command(git status)`, `command(git add)`, `command(git commit)`, `command(openspec)` y `command(npm test)`
- **AND** contiene una regla `regex:` que cubre la línea completa `git status --short` y ninguna que cubra `git status; git push`

#### Scenario: Sin shells en la allowlist
- **WHEN** se lee `permissions.allow` de `templates/antigravity/settings.json`
- **THEN** no contiene `command(powershell)`, `command(cmd\.exe)`, `command(cmd.exe)`, `command(pwsh)`, `command(bash)`, `command(sh)` ni `command(*)`
- **AND** ninguna regla `regex:` de `allow` contiene `.*` ni un espacio dentro de paréntesis

#### Scenario: Allowlist genérica
- **WHEN** se lee `templates/antigravity/settings.json`
- **THEN** no contiene rutas de sesión, `C:\Users`, `C:/Users` ni comandos específicos de un proyecto distinto de este repositorio

### Requirement: Workspaces de confianza declarados por máquina
La plantilla SHALL incluir `trustedWorkspaces` con un valor de ejemplo con placeholder, y cada máquina SHALL declarar sus propios workspaces de confianza. Los workspaces reales SHALL NOT versionarse.

#### Scenario: Cada máquina declara los suyos
- **WHEN** se instala la plantilla en una máquina nueva
- **THEN** la persona reemplaza el placeholder por las carpetas de sus propios proyectos
- **AND** la plantilla versionada no contiene rutas reales ni el nombre de usuario

### Requirement: Barra de estado especificada por comportamiento
Los scripts de la barra de estado del CLI del Agente SHALL versionarse en `templates/antigravity/statusline.bat` y `templates/antigravity/statusline_new.ps1`, y `scripts/instalar.ps1` SHALL instalarlos en `~/.gemini/antigravity-cli/scratch/` según el requirement «Barra de Antigravity CLI instalada por máquina» de la spec `agent-status-line`. `statusline.bat` SHALL invocar a `statusline_new.ps1` con `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`, resolviendo la carpeta con `%USERPROFILE%`, sin rutas de la máquina. La plantilla SHALL configurar `statusLine` con `"enabled": true` y un comando que apunte a `statusline.bat` dentro de `~/.gemini/antigravity-cli/scratch/`. La barra SHALL leer por entrada estándar el JSON que envía el CLI y escribir una única línea con el formato `<proyecto>   <barra> <contexto>%   <barra> <cuota>% ↺ <reinicio>  (<rama>)  <modelo>`, con tres espacios entre proyecto, contexto y cuota, y dos espacios antes de la rama y del modelo. Cada `<barra>` SHALL tener 12 `█` según su porcentaje, recortado a 0 a 100: las posiciones llenas en el color del segmento y las vacías en gris (`ESC[90m`), volviendo al color del segmento antes del porcentaje. Los campos SHALL obtenerse así:

- `<proyecto>`: el último segmento de `workspace.project_dir`; si no existe, el de `cwd`; si no hay entrada válida, el nombre del directorio actual; `desconocido` si nada de lo anterior aplica.
- `<contexto>`: `context_window.used_percentage` redondeado, o `0` si falta, en verde con secuencias ANSI junto con su barra.
- `<cuota>` y `<reinicio>`, de la cuota de 5 horas: se usa `3p-5h` cuando existe y su `remaining_fraction` es menor que 1; si no, `gemini-5h`; si no, `3p-5h`. `<cuota>` es el redondeo de `(1 - remaining_fraction) * 100`, o `0` si no hay cuota. `<reinicio>` es `<h>h<mm>m` calculado desde `reset_in_seconds` cuando es mayor que 0; si no hay reinicio, se omiten `↺` y `<reinicio>`.
- `<rama>`: la salida de `git rev-parse --abbrev-ref HEAD` ejecutado en `cwd` (o en el directorio actual si `cwd` no existe); el bloque `(<rama>)` se omite si no hay repositorio.
- `<modelo>`: `model.display_name`, o `model.id` si falta; se omite si no hay ninguno.

La barra SHALL NOT fallar ante una entrada vacía o un JSON inválido.

#### Scenario: Línea con datos completos
- **WHEN** la entrada es `{"workspace":{"project_dir":"C:/x/mi-proyecto"},"context_window":{"used_percentage":42.4},"quota":{"gemini-5h":{"remaining_fraction":0.75,"reset_in_seconds":5400}},"model":{"display_name":"Modelo Ejemplo"}}`
- **THEN** la línea, sin secuencias ANSI, empieza con `mi-proyecto   ████████████ 42%   ████████████ 25% ↺ 1h30m`, y con ANSI la barra de contexto tiene 5 `█`, `ESC[90m` y 7 `█`, y la de cuota 3 `█`, `ESC[90m` y 9 `█`
- **AND** termina con `Modelo Ejemplo`

#### Scenario: Selección de la cuota
- **WHEN** la entrada trae `3p-5h` con `remaining_fraction` 1 y `gemini-5h` con `remaining_fraction` 0.75
- **THEN** la cuota mostrada es `25%`, tomada de `gemini-5h`

#### Scenario: Entrada inválida
- **WHEN** la entrada estándar no es un JSON válido
- **THEN** la barra usa el nombre del directorio actual como proyecto, `0%` de contexto y `0%` de cuota
- **AND** no produce ningún error

#### Scenario: Barra prendida en la plantilla
- **WHEN** se lee `statusLine` de `templates/antigravity/settings.json`
- **THEN** tiene `"enabled": true`

#### Scenario: Scripts versionados sin rutas de la máquina
- **WHEN** se ejecuta `git ls-files templates/antigravity/statusline.bat templates/antigravity/statusline_new.ps1`
- **THEN** devuelve los dos archivos
- **AND** ninguno contiene `C:\Users`, `C:/Users` ni un nombre de usuario

### Requirement: La instalación por máquina está documentada
El `README.md`, `templates/antigravity/README.md` y la guía de uso (`docs/modo-de-uso.md`) SHALL describir la instalación por máquina de la plantilla de permisos, indicando el destino y los valores que hay que completar, y SHALL decir que la barra de estado (scripts y `statusLine`) la instala `scripts/instalar.ps1`, sin pedirle al CLI que la genere. SHALL indicar qué hacer si la barra no aparece: correr `instalar.ps1`, que vuelve a poner `statusLine.enabled` en `true` cuando es la barra del repo, y reiniciar el CLI. `README.md` y `docs/modo-de-uso.md` SHALL decir que con la plantilla el Agente corre sin preguntar salvo lo que bloquea `deny`. `templates/antigravity/README.md` SHALL explicar además qué bloquea la plantilla; que con `always-proceed` la allowlist no decide y `deny` se puede esquivar escribiendo el comando de otra forma; cómo volver a `request-review` cambiando solo `toolPermission`; cómo actualizar un `settings.json` que ya existe (reemplazar `permissions`, `toolPermission` y `agentMode` por los de la plantilla y quitar `command(*)` de `ask`); cómo completar los placeholders `{RUTA-DE-TU-USUARIO}` de `deny` (con barras `/` y sin letra de unidad en Windows), y cómo sumar el comando de tests de un proyecto en las dos formas.

#### Scenario: Pasos de instalación visibles
- **WHEN** se lee la sección de setup por máquina del `README.md` y de `docs/modo-de-uso.md`
- **THEN** describen dónde copiar `templates/antigravity/settings.json`
- **AND** indican reemplazar el placeholder de `trustedWorkspaces`
- **AND** dicen que la barra de estado la instala `instalar.ps1`

#### Scenario: Prompt para generar la barra de estado
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** no incluye un prompt para que el CLI genere `statusline.bat` ni `statusline_new.ps1`
- **AND** indica que, si la barra no aparece, hay que correr `instalar.ps1` y reiniciar el CLI

#### Scenario: Actualizar una máquina que ya tiene settings.json
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** explica que hay que reemplazar `permissions`, `toolPermission` y `agentMode` por los de la plantilla
- **AND** advierte que `command(*)` en `ask` hace que agy pregunte por todos los comandos, aunque estén en `allow`

#### Scenario: Riesgo y vuelta atrás documentados
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** nombra `always-proceed` y `request-review`
- **AND** tiene una línea que advierte que `deny` se puede esquivar

#### Scenario: Guías sin la descripción vieja
- **WHEN** se leen `README.md` y `docs/modo-de-uso.md`
- **THEN** nombran `always-proceed`
- **AND** no dicen que el Agente "corre solo" la lectura, git, `openspec` y los tests

#### Scenario: Comando de tests de un proyecto
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** muestra cómo sumar a `allow` el comando de tests de un proyecto en forma de prefijo y en forma `regex:` con la clase `[^;&|<>$\x60\r\n]*`

### Requirement: Permisos de ejecución del Agente en Cursor documentados
El setup por máquina de `README.md`, `templates/cursor/README.md` y `docs/modo-de-uso.md` SHALL describir cómo configurar en Cursor la ejecución automática de comandos del Agente con una allowlist genérica: `git status`, `git diff`, `git branch`, `git restore` y `openspec`. La documentación SHALL advertir que agregar `powershell` o `cmd.exe` permite ejecutar cualquier comando sin confirmación y SHALL NOT incluir rutas reales ni el nombre de usuario. Esta configuración vive en el IDE de Cursor y no se versiona; los requisitos de permisos de Antigravity de esta spec no cambian.

#### Scenario: Allowlist documentada
- **WHEN** se lee la sección de setup por máquina de `README.md` y de `docs/modo-de-uso.md`
- **THEN** indica dónde se configura la ejecución automática en Cursor
- **AND** lista esos cinco comandos

#### Scenario: Advertencia sobre shells
- **WHEN** se lee `templates/cursor/README.md`
- **THEN** advierte que sumar `powershell` o `cmd.exe` a la allowlist equivale a permitir cualquier comando

#### Scenario: Antigravity conserva su configuración
- **WHEN** se lee esta spec después del change
- **THEN** siguen vigentes los requisitos de baseline de permisos, allowlist, workspaces de confianza, barra de estado e instalación por máquina de Antigravity

### Requirement: Comandos y archivos bloqueados para el Agente
La plantilla SHALL incluir en `permissions.deny`, en forma de prefijo y en forma `regex:` de línea completa:
- `git push` con cualquier argumento;
- commits masivos: `git add -A`, `git add --all`, `git add .`, `git commit -a`, `git commit -am` y `git commit --all`;
- deploys y sesiones de despliegue: `clasp push`, `clasp deploy`, `clasp create-deployment`, `clasp login`, `clasp logout`, `npx clasp`, `npx @google/clasp` y `npm publish`;
- acciones que son del usuario: `gh pr merge` y `gh auth switch`;
- comandos cuyo argumento es `.clasprc.json` o `.env`.

SHALL incluir además, solo en forma `regex:` de línea completa, `git push` escrito con `git -C <ruta>` (con la ruta entre comillas o sin ellas) y `git push` dentro de una shell (`bash`, `sh`, `pwsh`, `powershell` o `cmd`, con o sin `.exe`), porque con `always-proceed` esas formas correrían sin preguntar.

SHALL incluir también `read_file(.clasprc.json)`, `read_file({RUTA-DE-TU-USUARIO}/.clasprc.json)`, `read_file(.env)`, `write_file(.claude/settings.json)` y `write_file({RUTA-DE-TU-USUARIO}/.gemini/antigravity-cli/settings.json)`. `permissions.ask` SHALL NOT contener `command(*)`. Como agy evalúa deny antes que ask y allow, un comando bloqueado no corre aunque empiece con un comando permitido.

#### Scenario: Push bloqueado
- **WHEN** se evalúan las reglas `regex:` de `deny` contra la línea completa `git push origin change/x`
- **THEN** alguna la cubre
- **AND** `deny` contiene `command(git push)`

#### Scenario: Push con rodeos bloqueado
- **WHEN** se evalúan las reglas `regex:` de `deny` contra `git -C C:/x/repo push origin main`, `git -C "C:/mis proyectos/repo" push`, `bash -c "git push"`, `pwsh -Command "git push origin x"` y `cmd.exe /c git push`
- **THEN** alguna cubre cada una
- **AND** ninguna cubre `git -C C:/x/repo status`, `git commit -m "feat: push de la barra"` ni `pwsh -NoProfile -File tests/ejecutar.ps1`

#### Scenario: Commits masivos bloqueados
- **WHEN** se evalúan las reglas `regex:` de `deny` contra `git add -A`, `git add .`, `git commit -am x` y `git commit -m x -a`
- **THEN** alguna cubre cada una
- **AND** ninguna cubre `git add src/a.js` ni `git commit -m "feat: algo"`

#### Scenario: Deploys y credenciales bloqueados
- **WHEN** se evalúan las reglas `regex:` de `deny` contra `npx clasp push`, `clasp deploy`, `Get-Content C:/x/.clasprc.json` y `cat .env`
- **THEN** alguna cubre cada una
- **AND** ninguna cubre `cat .env.example`

#### Scenario: Sin pregunta universal
- **WHEN** se lee `permissions.ask` de `templates/antigravity/settings.json`
- **THEN** no contiene `command(*)`

### Requirement: Baseline de permisos sin preguntas en una máquina nueva
Una máquina que use esta configuración SHALL tener en `~/.gemini/antigravity-cli/settings.json` los valores `toolPermission` en `always-proceed`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`. Con `always-proceed`, el CLI corre sin preguntar todo comando que no coincida con `ask` o `deny`: la allowlist no decide y queda para la máquina que prefiera `request-review`. La plantilla SHALL dejar `permissions.ask` vacío, para que el Agente no se frene a pedir confirmación en medio de un apply.

#### Scenario: Permisos replicados desde la plantilla
- **WHEN** se instala `templates/antigravity/settings.json` en una máquina nueva
- **THEN** el `settings.json` resultante tiene `toolPermission` en `always-proceed`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`

#### Scenario: Sin preguntas en la plantilla
- **WHEN** se leen `toolPermission` y `permissions.ask` de `templates/antigravity/settings.json`
- **THEN** `toolPermission` no es `request-review` ni `strict`
- **AND** `permissions.ask` no tiene ninguna regla
