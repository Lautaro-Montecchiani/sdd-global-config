Issue: #113

# Proposal

## Why

`context.md` acumula historial en cada operación: hay proyectos con 58 KB y 220 KB, y se lee entero en cada sesión. Además, al iniciar se leen también `_index.md` y las últimas 3 notas de `archive\`, que repiten lo mismo. Y las notas de `apply\` no salen de la máquina donde corrió el Agente, así que en otra no se puede ver la evidencia.

## What Changes

- **Una sola entrada:** al iniciar sesión se lee `context.md` (y `arquitectura.md`, si existe). Las notas se abren solo si `context.md` las enlaza y hacen falta.
- **Límite:** `context.md` tiene como máximo 80 líneas y 8 KB, con los últimos 3 cierres en una línea cada uno y su enlace.
- **Sin pérdidas:** si el archivo supera el límite, se copia entero a una nota de `archive\` antes de acortarlo.
- **Notas de `apply\` en git:** el verify revisa la nota del change y sube solo esa. La carpeta sigue en el `.gitignore` del vault.

Archivos globales que se modifican: `.claude/CLAUDE.md` (inicio de sesión, formato y tabla del vault), la regla 7 del Agente y las skills que escriben `context.md`, porque son los que hoy lo hacen crecer.

## Non-goals

- Unir `context.md` con las notas: cumplen funciones distintas.
- Acortar ahora los `context.md` existentes: se acortan la próxima vez que una skill los escriba.
- Subir las notas de `apply\` viejas.
- Que el Agente haga commits en el vault.
- El bloque "Contexto para el constructor" del `design.md`: va con la skill del orquestador.

## Capabilities

### New Capabilities

- `vault-context`: qué se lee del vault al empezar, qué tamaño tiene `context.md`, cómo se acorta y cómo se versionan las notas de `apply\`.

### Modified Capabilities

- `project-onboarding`: la carpeta `apply\` deja de ser solo local.
- `odd-workflow`: el inicio de sesión ya no lee las últimas 3 notas.

## Impact

- `.claude/CLAUDE.md`, `templates/fuente/fragmentos/reglas-ejecucion.md` y lo que se genera desde ahí.
- Skills `openspec-propose`, `openspec-verify-change`, `openspec-archive-change` y `odd-change`.
- `README.md`, `docs/modo-de-uso.md`, `docs/workflow.md`.
- `tests/contexto-corto-y-apply-versionado.Tests.ps1`.
