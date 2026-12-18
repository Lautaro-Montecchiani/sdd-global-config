Issue: #97

# Proposal

## Why

La plantilla de Antigravity (`templates/antigravity/settings.json`, ADR 0010) corre en `always-proceed` con 36 reglas en `deny`. Esas reglas bloquean `git push` y sus rodeos, los commits masivos, `clasp push/deploy/login`, `npm publish`, `gh pr merge`, `gh auth switch`, la lectura de `.env` y `.clasprc.json`, y la escritura de la configuración de Claude y de agy. El usuario decidió que el Agente trabaje sin ningún bloqueo técnico, y el 18/12/2026 vació `deny` en el `settings.json` de la PC del trabajo (respaldo `settings.json.respaldo-antes-sin-deny-20261218`). Hoy esa máquina y la plantilla dicen cosas distintas: este change lleva la decisión a la plantilla, la spec, los tests y las guías.

## What Changes

- **BREAKING** `templates/antigravity/settings.json`: `permissions.deny` pasa a ser una lista vacía. `allow` (60 reglas), `ask` vacío, `toolPermission: always-proceed`, `agentMode: accept-edits` y el resto no cambian.
- Spec `agent-cli-permissions`:
  - se quita el requirement "Comandos y archivos bloqueados para el Agente";
  - se agrega "Plantilla sin bloqueos", que exige `deny` vacío y conserva la regla de que `ask` no tiene `command(*)`;
  - cambian "Baseline de permisos sin preguntas en una máquina nueva" y "La instalación por máquina está documentada", para describir que el Agente corre todo sin preguntar y sin bloqueos.
- Tests:
  - se borran los que exigen bloqueos (`agy-permisos-del-workflow` S10 a S12, y `agy-always-proceed` S03 y S04);
  - se suma `tests/agy-sin-deny.Tests.ps1`.
- Guías: `templates/antigravity/README.md`, `README.md` y `docs/modo-de-uso.md` dicen que `deny` va vacío, explican el riesgo y cómo volver a los bloqueos. Desaparece el paso de completar `{RUTA-DE-TU-USUARIO}` en `deny`.
- ADR 0011 reemplaza al 0010, y se actualiza `docs/arquitectura/vision.md`.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `agent-cli-permissions`: se quitan los bloqueos obligatorios de la plantilla de Antigravity; la baseline y la documentación pasan a describir un Agente sin `deny`.

## Non-goals

- No cambian las reglas de ejecución del Agente (`templates/fuente/fragmentos/reglas-ejecucion.md`): no cambiar la cuenta de `gh`, commits separados, no inventar. Siguen vigentes como instrucción.
- No cambian las reglas de Git del `CLAUDE.md` global (merge solo con verify aprobado).
- No se tocan los permisos de Cursor ni de Copilot.
- No se automatiza la fusión de permisos en `scripts/instalar.ps1` (deuda #56).
- No se cambia `toolPermission`, `allow` ni `ask`.

## Impact

- Archivo global modificado: `templates/antigravity/settings.json`. Es la plantilla que se copia a `~/.gemini/antigravity-cli/settings.json` de cada máquina. Se modifica porque el usuario decidió que el Agente corra sin bloqueos técnicos.
- Riesgo aceptado por el usuario (issue #97): en toda máquina que aplique la plantilla, el Agente puede, sin preguntar:
  - leer credenciales (`.env`, `.clasprc.json`);
  - publicar (`git push`, y `clasp deploy` sobre implementaciones de producción);
  - mergear PRs y cambiar la cuenta de `gh`;
  - editar su propia configuración.
- Afecta a todos los proyectos donde corre el Agente en una máquina con la plantilla nueva. Ningún archivo de los proyectos cambia.
- Tests: `tests/agy-permisos-del-workflow.Tests.ps1` y `tests/agy-always-proceed.Tests.ps1` (borrado de escenarios), y el archivo nuevo `tests/agy-sin-deny.Tests.ps1`.
