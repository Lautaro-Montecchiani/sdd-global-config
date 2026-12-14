## MODIFIED Requirements

### Requirement: Baseline de permisos del Agente en una máquina nueva
Una máquina que use esta configuración SHALL tener en `~/.gemini/antigravity-cli/settings.json` los valores `toolPermission` en `request-review`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`. La plantilla SHALL NOT usar `toolPermission` en `always-proceed`, porque con ese valor el CLI corre sin preguntar todo comando que no esté en `ask` o `deny` y la allowlist deja de decidir.

#### Scenario: Permisos replicados desde la plantilla
- **WHEN** se instala `templates/antigravity/settings.json` en una máquina nueva
- **THEN** el `settings.json` resultante tiene `toolPermission` en `request-review`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`

#### Scenario: Sin always-proceed en la plantilla
- **WHEN** se lee `toolPermission` de `templates/antigravity/settings.json`
- **THEN** no es `always-proceed`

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

### Requirement: La instalación por máquina está documentada
El `README.md`, `templates/antigravity/README.md` y la guía de uso (`docs/modo-de-uso.md`) SHALL describir la instalación por máquina de la plantilla de permisos, indicando el destino y los valores que hay que completar, y SHALL decir que la barra de estado (scripts y `statusLine`) la instala `scripts/instalar.ps1`, sin pedirle al CLI que la genere. SHALL indicar qué hacer si la barra no aparece: correr `instalar.ps1`, que vuelve a poner `statusLine.enabled` en `true` cuando es la barra del repo, y reiniciar el CLI. `templates/antigravity/README.md` SHALL explicar además qué permite y qué bloquea la plantilla, cómo actualizar un `settings.json` que ya existe (reemplazar `permissions`, `toolPermission` y `agentMode` por los de la plantilla y quitar `command(*)` de `ask`), cómo completar los placeholders `{RUTA-DE-TU-USUARIO}` de `deny` (con barras `/` y sin letra de unidad en Windows) y cómo sumar el comando de tests de un proyecto en las dos formas.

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

#### Scenario: Comando de tests de un proyecto
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** muestra cómo sumar a `allow` el comando de tests de un proyecto en forma de prefijo y en forma `regex:` con la clase `[^;&|<>$\x60\r\n]*`

## ADDED Requirements

### Requirement: Comandos y archivos bloqueados para el Agente
La plantilla SHALL incluir en `permissions.deny`, en forma de prefijo y en forma `regex:` de línea completa:
- `git push` con cualquier argumento;
- commits masivos: `git add -A`, `git add --all`, `git add .`, `git commit -a`, `git commit -am` y `git commit --all`;
- deploys y sesiones de despliegue: `clasp push`, `clasp deploy`, `clasp create-deployment`, `clasp login`, `clasp logout`, `npx clasp`, `npx @google/clasp` y `npm publish`;
- acciones que son del usuario: `gh pr merge` y `gh auth switch`;
- comandos cuyo argumento es `.clasprc.json` o `.env`.

SHALL incluir también `read_file(.clasprc.json)`, `read_file({RUTA-DE-TU-USUARIO}/.clasprc.json)`, `read_file(.env)`, `write_file(.claude/settings.json)` y `write_file({RUTA-DE-TU-USUARIO}/.gemini/antigravity-cli/settings.json)`. `permissions.ask` SHALL NOT contener `command(*)`. Como agy evalúa deny antes que ask y allow, un comando bloqueado no corre aunque empiece con un comando permitido.

#### Scenario: Push bloqueado
- **WHEN** se evalúan las reglas `regex:` de `deny` contra la línea completa `git push origin change/x`
- **THEN** alguna la cubre
- **AND** `deny` contiene `command(git push)`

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
