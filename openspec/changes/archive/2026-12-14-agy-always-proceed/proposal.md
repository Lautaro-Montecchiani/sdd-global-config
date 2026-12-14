Issue: #90

## Why

Desde el change `agy-permisos-del-workflow` (PR #89, ADR 0009), la plantilla `templates/antigravity/settings.json` usa `toolPermission: request-review`. Con ese valor, agy pregunta antes de correr cualquier comando que no esté en `allow`: `npm install`, `node script.js`, un script de la sesión o cualquier comando encadenado en Windows. En la práctica, el apply se frena a cada rato esperando una confirmación, y el ciclo completo sin intervención (`agy -p`) deja de funcionar.

El 14/12/2026 Lautaro volvió a poner `always-proceed` a mano en su PC. Pidió que la plantilla quede igual para que las otras máquinas no tengan que corregirlo a mano. El design de `agy-permisos-del-workflow` ya dejaba esta opción a su elección: "Mantener `always-proceed` y sumar solo `deny`: nunca se frena, pero el bloqueo de `git push` y deploys depende de que el Agente escriba el comando en su forma literal".

## What Changes

- `templates/antigravity/settings.json`: `toolPermission` pasa de `request-review` a `always-proceed`. Se mantienen `agentMode: accept-edits`, `allow`, `ask` vacío y `deny` (D1, D2).
- `permissions.deny` suma dos reglas `regex:` que cubren las formas más comunes de esquivar el bloqueo de `git push`: `git -C <ruta> push` y `git push` dentro de una shell (`bash -c`, `sh -c`, `pwsh -Command`, `powershell -Command`, `cmd /c`) (D3).
- `templates/antigravity/README.md`, `README.md` y `docs/modo-de-uso.md` explican que el Agente corre todo sin preguntar salvo lo que bloquea `deny`, el riesgo de ese modo y cómo volver a `request-review` cambiando un solo valor (D4).
- `openspec/specs/agent-cli-permissions/spec.md`: se reemplaza el requirement de baseline de permisos por uno nuevo (sin preguntas) y se modifican los de comandos bloqueados e instalación documentada.
- ADR 0010 reemplaza a 0009: prioriza la fluidez del apply sobre el freno de la allowlist.

Archivo global que se modifica: `templates/antigravity/settings.json`, porque es la configuración que cada máquina copia a `~/.gemini/antigravity-cli/settings.json` y define qué corre el Agente en todos los proyectos. No se tocan `.claude/CLAUDE.md`, las skills ni las plantillas de reglas.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `agent-cli-permissions`: la baseline vuelve a `always-proceed`; `deny` suma el bloqueo de `git push` con `git -C` o dentro de una shell, y la documentación explica el modo nuevo, su riesgo y cómo volver atrás.

## Non-goals

- No se quita ni se cambia la allowlist: con `always-proceed` no decide, pero queda lista para la máquina que prefiera `request-review`.
- No se automatiza la fusión de permisos en `scripts/instalar.ps1` (sigue siendo la deuda de la hoja de ruta, ligada a #56).
- No se cambian los permisos de Cursor ni de Copilot.
- No se cambian `artifactReviewPolicy`, `allowNonWorkspaceAccess`, `trustedWorkspaces` ni `statusLine`.
- No se intenta cubrir en `deny` todas las formas posibles de escribir un comando bloqueado (sustitución de comandos, alias, scripts): se acepta ese riesgo en el ADR 0010.

## Impact

- `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md`, `docs/modo-de-uso.md`, `docs/adr/0009-permisos-del-agente-por-lista-explicita.md` (estado), `docs/adr/0010-agente-sin-preguntas-con-bloqueos.md` (nuevo), `docs/arquitectura/vision.md`, `tests/agy-permisos-del-workflow.Tests.ps1` (salen S01 y S02, que exigían `request-review`) y un test nuevo, `tests/agy-always-proceed.Tests.ps1`.
- En cada máquina, el usuario pone `toolPermission` en `always-proceed` y suma las dos reglas nuevas de `deny`. En la PC del trabajo, `toolPermission` ya está así desde el 14/12/2026: falta sumar las dos reglas.
- Comportamiento visible: el Agente ya no pregunta por ningún comando. Los comandos bloqueados siguen sin correr cuando se escriben en su forma literal, con `git -C` o dentro de una shell.
