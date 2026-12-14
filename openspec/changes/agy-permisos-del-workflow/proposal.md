Issue: pendiente

## Why

El Agente (Antigravity CLI, `agy`) se frena a pedir permiso en medio de un apply, o corre sin ningún freno, según cómo esté armado `~/.gemini/antigravity-cli/settings.json` en cada máquina:

- La plantilla `templates/antigravity/settings.json` solo trae una allowlist de siete comandos (`cmd.exe`, `git status`, `git diff`, `git branch`, `git restore`, `openspec`, `powershell`), sin `deny` ni `ask`. Con `toolPermission: always-proceed`, la documentación de agy dice que el CLI corre todos los comandos sin preguntar salvo los que coinciden con una regla `ask` o `deny`: hoy nada frena un `git push`, un `clasp push` ni la lectura de un archivo de credenciales.
- En Windows (agy 1.5.8 o posterior), una regla `command(...)` exige que la línea entera sea igual: `command(git status)` no cubre `git status --short`. Hay que usar `command(regex:...)` para cubrir los argumentos.
- En la tablet (Termux, agy 1.5.30) se armó a mano un bloque `permissions` con `ask: ["command(*)"]`. Como el orden es deny > ask > allow, ese `command(*)` hace que agy pregunte por cada comando aunque esté en `allow`, y el apply se frenó en el primer paso.

Hace falta que la plantilla traiga, sin configurar nada a mano, las reglas para que el Agente corra solo los comandos que el workflow le pide (lectura, git de solo lectura, `openspec`, tests, `git add` y `git commit` con archivos explícitos) y que siga sin poder pushear, deployar, leer credenciales ni hacer commits masivos.

## What Changes

- `templates/antigravity/settings.json` pasa de "todo permitido" a "lista explícita":
  - `toolPermission` pasa de `always-proceed` a `request-review` y se agrega `agentMode: accept-edits`, para que la allowlist sea la que decide qué corre sin preguntar (D1).
  - `permissions.allow` lista los comandos del workflow en dos formas: prefijo para shells POSIX (Linux, Termux, macOS) y `regex:` de línea completa para Windows, con una clase de caracteres que no acepta `;`, `&`, `|`, redirecciones, `$` ni backtick, para que un comando permitido no arrastre otro encadenado (D2, D3).
  - `permissions.deny` bloquea `git push`, `git add -A`/`--all`/`.`, `git commit -a`/`-am`/`--all`, deploys (`clasp push`, `clasp deploy`, `clasp create-deployment`, `npm publish`), `clasp login`/`logout`, `npx clasp`, `gh pr merge`, `gh auth switch`, la lectura de `.clasprc.json` y `.env`, y la escritura de `.claude/settings.json` y del propio `settings.json` de agy (D4).
  - `permissions.ask` no lleva `command(*)` (D5).
  - Sin shells en la allowlist: salen `powershell` y `cmd.exe`.
- `templates/antigravity/README.md`, `README.md` y `docs/modo-de-uso.md` explican qué permite y qué bloquea la plantilla, cómo actualizar un `settings.json` que ya existe (fusionar `permissions`, `toolPermission` y `agentMode`, y sacar `command(*)` de `ask`) y cómo sumar el comando de tests propio de un proyecto.
- `openspec/specs/agent-cli-permissions/spec.md` cambia tres requirements (baseline, allowlist e instalación documentada) y suma uno (comandos bloqueados).
- ADR 0009 registra el cambio de "permisivo por decisión" a "allowlist y denylist explícitas".

Archivos globales que se modifican: `templates/antigravity/settings.json`, porque es la configuración que cada máquina copia a `~/.gemini/antigravity-cli/settings.json` y define qué corre el Agente en todos los proyectos. No se tocan `.claude/CLAUDE.md`, las skills ni las plantillas de reglas.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `agent-cli-permissions`: cambia la baseline de permisos (`request-review` y `accept-edits` en vez de `always-proceed`), reemplaza la allowlist de siete comandos por la lista del workflow en forma POSIX y Windows, suma los comandos y archivos bloqueados, y pide documentar cómo actualizar un `settings.json` existente.

## Non-goals

- No se automatiza la fusión de permisos en `scripts/instalar.ps1`: la plantilla se sigue copiando una vez y fusionando a mano (`instalar.ps1` ya está en el umbral de tamaño, deuda #56). Queda como deuda.
- No se cambian los permisos de Cursor ni de Copilot.
- No se cambia `artifactReviewPolicy`, `allowNonWorkspaceAccess`, `trustedWorkspaces` ni `statusLine`.
- No se versiona el `settings.json` real de ninguna máquina.
- No se agregan comandos de tests de un proyecto puntual más allá de los genéricos (`npm test`, `npm run test`, `npx jest`, `pytest`, `python -m pytest`, `python3 -m pytest`) y el de este repo. Cada proyecto suma el suyo en su máquina.

## Impact

- `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md`, `docs/modo-de-uso.md`, `docs/adr/0009-permisos-del-agente-por-lista-explicita.md`, `docs/arquitectura/vision.md` y un test nuevo `tests/agy-permisos-del-workflow.Tests.ps1`.
- En cada máquina (PC con Windows y tablet con Termux), Lautaro tiene que fusionar la plantilla nueva en su `~/.gemini/antigravity-cli/settings.json`. Hasta que lo haga, nada cambia en esa máquina.
- Comportamiento visible: los comandos del workflow corren sin preguntar; cualquier otro comando (por ejemplo `npm install` o un comando encadenado en Windows) pide confirmación; los bloqueados no corren.
