Issue: #92

## Why

El auto compact de Claude Code y de Antigravity CLI (agy) se configura a mano en cada máquina, y cada una queda distinta. En la PC del trabajo, `~/.claude/settings.json` tenía `autoCompactEnabled: false`, así que Claude Code no compactaba nunca. Nada lo detectaba. Compactar al 40% de la ventana mantiene las sesiones largas del workflow (propose, verify, archive) con un contexto acotado y más barato. `scripts/instalar.ps1` ya es el único camino para dejar una máquina igual a otra (reglas, skills, comandos y barras de estado), así que también tiene que dejar igual la compactación (OBJ-04).

## What Changes

- `scripts/instalar.ps1` deja en `~/.claude/settings.json` de Claude Code `autoCompactEnabled: true` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE: "40"`. Solo toca esas dos claves y conserva el resto de `settings.json` y de `env`.
- Si agy está en la máquina (existe `~/.gemini/antigravity-cli/`), `scripts/instalar.ps1` deja la variable de entorno de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE=40%`.
- El umbral (40) se define una sola vez, en un script nuevo `scripts/compactacion.ps1`, que también clasifica y escribe las dos configuraciones (siguiendo el patrón de `scripts/barra-estado.ps1`).
- La tabla de estado de `instalar.ps1` suma dos filas: `settings: compactación Claude` y `entorno: compactación agy`. `-Comprobar` falla y las nombra si alguna falta o tiene otro valor. `-Simular` no escribe nada.
- Un `settings.json` que no es JSON válido no se toca y se avisa, igual que con la barra. En un sistema que no es Windows, la variable de agy no se escribe y se avisa.
- `tests/ejecutar.ps1` aísla las variables de entorno de usuario en un archivo temporal, para que los tests no escriban en el registro de Windows de la máquina.
- `README.md` y `docs/modo-de-uso.md` documentan la compactación y que hay que reiniciar Claude Code y agy para que la tomen.

Archivos globales que se modifican, y por qué: `~/.claude/settings.json` (lo escribe `instalar.ps1` en cada máquina, para que Claude Code compacte al 40%) y la variable de entorno de usuario de Windows `AGY_CLI_AUTO_COMPACT_OVERRIDE` (para que agy compacte al 40%). El CLAUDE.md global no cambia.

## Non-goals

- No se cambia `modelSettings.<modelo>.autoCompactWindow` ni ninguna otra clave de `settings.json` fuera de `autoCompactEnabled` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`.
- No hay opción para que una máquina conserve un umbral propio: `instalar.ps1` siempre deja 40. Cambiar el umbral es un cambio del repo.
- No se configura la compactación de Copilot CLI ni de Cursor.
- No se escribe en `~/.gemini/antigravity-cli/settings.json`: agy no documenta una clave de compactación en ese archivo, solo la variable de entorno.
- No se configura la compactación por proyecto (`.claude/settings.json` de cada repo).

## Capabilities

### New Capabilities
- `context-compaction`: compactación automática del contexto de Claude Code y de agy instalada por máquina con `scripts/instalar.ps1`, con el umbral definido en un solo lugar y controlado por `-Comprobar`.

### Modified Capabilities
<!-- ninguna -->

## Impact

- Código: `scripts/compactacion.ps1` (nuevo), `scripts/instalar.ps1` (dos filas más en la tabla, en `-Comprobar` y en la escritura) y `tests/ejecutar.ps1` (aislamiento de las variables de entorno de usuario).
- Tests: `tests/auto-compact-40.Tests.ps1` (nuevo).
- Documentación: `README.md`, `docs/modo-de-uso.md` y `docs/arquitectura/vision.md` (componente `scripts/`).
- Máquinas: el inicio de sesión corre `instalar.ps1 -Comprobar`. Después del merge, toda máquina que no tenga la compactación al 40% va a ver el aviso hasta correr `instalar.ps1`. Hay que reiniciar Claude Code y agy para que tomen la configuración.
- Proyectos: ninguno. La configuración es de la persona, no de cada proyecto.
