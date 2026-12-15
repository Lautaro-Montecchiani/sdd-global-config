Issue: #95

# Proposal: claude-sin-auto-compact

## Why

`scripts/instalar.ps1` prende la compactación automática de Claude Code al 40% en cada máquina. En los chats largos se encadena: en un día de uso hubo 26 compactaciones, 15 en un mismo chat, y reescribir la caché se llevó el 56% del gasto. Se decidió apagarla y cortar los chats a mano con `/clear` o `/compact`.

## What Changes

- `instalar.ps1` deja `autoCompactEnabled` en `false` en `~/.claude/settings.json`.
- Deja de escribir `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` y la quita si quedó de una instalación anterior.
- `-Simular` y `-Comprobar` controlan el estado nuevo: con la compactación prendida, `-Comprobar` falla.
- `README.md` y `docs/modo-de-uso.md` explican que en Claude Code está apagada y cuándo usar `/clear` o `/compact`.

### Non-goals

- No cambia la compactación de agy (`AGY_CLI_AUTO_COMPACT_OVERRIDE` sigue en `40%`).
- No toca `modelSettings` ni `autoCompactWindow`: son de cada usuario.
- No suma avisos ni hooks. El change `una-compactacion-por-chat` (issue #94) queda descartado y su rama no se mergea.

## Capabilities

### New Capabilities

(Ninguna)

### Modified Capabilities

- `context-compaction`: la compactación automática de Claude Code pasa de prendida al 40% a apagada; el umbral queda solo para agy.

## Impact

- **Archivo global modificado**: `~/.claude/settings.json`, porque ahí lee Claude Code `autoCompactEnabled`.
- **Archivos del repositorio**: `scripts/compactacion.ps1`, `tests/auto-compact-40.Tests.ps1`, `README.md`, `docs/modo-de-uso.md` y `docs/arquitectura/vision.md`.
