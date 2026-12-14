## REMOVED Requirements

### Requirement: Baseline de permisos del Agente en una máquina nueva
**Reason**: La baseline pasa de `request-review` a `always-proceed` (ADR 0010, que reemplaza a 0009) y el escenario "Sin always-proceed en la plantilla" deja de valer.
**Migration**: La reemplaza el requirement "Baseline de permisos sin preguntas en una máquina nueva".

## ADDED Requirements

### Requirement: Baseline de permisos sin preguntas en una máquina nueva
Una máquina que use esta configuración SHALL tener en `~/.gemini/antigravity-cli/settings.json` los valores `toolPermission` en `always-proceed`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`. Con `always-proceed`, el CLI corre sin preguntar todo comando que no coincida con `ask` o `deny`: la allowlist no decide y queda para la máquina que prefiera `request-review`. La plantilla SHALL dejar `permissions.ask` vacío, para que el Agente no se frene a pedir confirmación en medio de un apply.

#### Scenario: Permisos replicados desde la plantilla
- **WHEN** se instala `templates/antigravity/settings.json` en una máquina nueva
- **THEN** el `settings.json` resultante tiene `toolPermission` en `always-proceed`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`

#### Scenario: Sin preguntas en la plantilla
- **WHEN** se leen `toolPermission` y `permissions.ask` de `templates/antigravity/settings.json`
- **THEN** `toolPermission` no es `request-review` ni `strict`
- **AND** `permissions.ask` no tiene ninguna regla

## MODIFIED Requirements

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
