## ADDED Requirements

### Requirement: Plantilla sin bloqueos
`templates/antigravity/settings.json` SHALL tener `permissions.deny` como una lista vacía: el Agente no tiene bloqueos técnicos. El push, los deploys, el merge, el cambio de cuenta de `gh` y la lectura de credenciales quedan regidos solo por las reglas de ejecución del Agente y por el verify. `permissions.ask` SHALL NOT contener `command(*)`. `permissions.allow` SHALL conservar sus reglas.

#### Scenario: Deny vacío
- **WHEN** se lee `permissions.deny` de `templates/antigravity/settings.json`
- **THEN** la clave existe y es una lista sin reglas

#### Scenario: Allowlist conservada
- **WHEN** se lee `permissions.allow` de `templates/antigravity/settings.json`
- **THEN** contiene `command(git status)` y `command(regex:openspec[^;&|<>$\x60\r\n]*)`

#### Scenario: Sin pregunta universal
- **WHEN** se lee `permissions.ask` de `templates/antigravity/settings.json`
- **THEN** no contiene `command(*)`

## MODIFIED Requirements

### Requirement: Baseline de permisos sin preguntas en una máquina nueva
Una máquina que use esta configuración SHALL tener en `~/.gemini/antigravity-cli/settings.json` los valores `toolPermission` en `always-proceed`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`. Con `always-proceed` y `deny` vacío, el CLI corre sin preguntar y sin bloqueos todo comando que no coincida con `ask`: la allowlist no decide y queda para la máquina que prefiera `request-review`. La plantilla SHALL dejar `permissions.ask` vacío, para que el Agente no se frene a pedir confirmación en medio de un apply.

#### Scenario: Permisos replicados desde la plantilla
- **WHEN** se instala `templates/antigravity/settings.json` en una máquina nueva
- **THEN** el `settings.json` resultante tiene `toolPermission` en `always-proceed`, `agentMode` en `accept-edits`, `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`

#### Scenario: Sin preguntas en la plantilla
- **WHEN** se leen `toolPermission` y `permissions.ask` de `templates/antigravity/settings.json`
- **THEN** `toolPermission` no es `request-review` ni `strict`
- **AND** `permissions.ask` no tiene ninguna regla

### Requirement: La instalación por máquina está documentada
El `README.md`, `templates/antigravity/README.md` y la guía de uso (`docs/modo-de-uso.md`) SHALL describir la instalación por máquina de la plantilla de permisos, indicando el destino y los valores que hay que completar, y SHALL decir que la barra de estado (scripts y `statusLine`) la instala `scripts/instalar.ps1`, sin pedirle al CLI que la genere. SHALL indicar qué hacer si la barra no aparece: correr `instalar.ps1`, que vuelve a poner `statusLine.enabled` en `true` cuando es la barra del repo, y reiniciar el CLI. `README.md` y `docs/modo-de-uso.md` SHALL decir que con la plantilla el Agente corre todo sin preguntar y con `deny` vacío. `templates/antigravity/README.md` SHALL explicar además:
- que `deny` va vacío y que el push, los deploys, el merge, el cambio de cuenta de `gh` y la lectura de credenciales dependen solo de las reglas del Agente y del verify;
- que con `always-proceed` la allowlist no decide;
- cómo volver a los bloqueos (los `deny` del ADR 0010) y cómo volver a `request-review` cambiando solo `toolPermission`;
- cómo actualizar un `settings.json` que ya existe: reemplazar `permissions`, `toolPermission` y `agentMode` por los de la plantilla y quitar `command(*)` de `ask`;
- cómo sumar el comando de tests de un proyecto en las dos formas.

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
- **AND** no pide completar `{RUTA-DE-TU-USUARIO}` en `deny`

#### Scenario: Riesgo y vuelta atrás documentados
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** nombra `always-proceed` y `request-review`
- **AND** dice que `deny` va vacío y que el Agente puede pushear, deployar, mergear y leer credenciales sin preguntar
- **AND** explica cómo volver a los bloqueos del ADR 0010

#### Scenario: Guías sin la descripción vieja
- **WHEN** se leen `README.md` y `docs/modo-de-uso.md`
- **THEN** nombran `always-proceed` y dicen que `deny` va vacío
- **AND** no dicen que el Agente "corre solo" la lectura, git, `openspec` y los tests
- **AND** no dicen que `deny` le bloquea `git push`

#### Scenario: Comando de tests de un proyecto
- **WHEN** se lee `templates/antigravity/README.md`
- **THEN** muestra cómo sumar a `allow` el comando de tests de un proyecto en forma de prefijo y en forma `regex:` con la clase `[^;&|<>$\x60\r\n]*`

## REMOVED Requirements

### Requirement: Comandos y archivos bloqueados para el Agente
**Reason**: el usuario decidió que el Agente trabaje sin bloqueos técnicos (issue #97, ADR 0011, que reemplaza al 0010). La regla de `ask` sin `command(*)` pasa al requirement "Plantilla sin bloqueos".
**Migration**: en cada máquina, vaciar `permissions.deny` de `~/.gemini/antigravity-cli/settings.json` (con respaldo) y reiniciar agy. Para volver a los bloqueos, copiar `permissions.deny` desde `templates/antigravity/settings.json` en el commit anterior al merge de este change y completar `{RUTA-DE-TU-USUARIO}`.
