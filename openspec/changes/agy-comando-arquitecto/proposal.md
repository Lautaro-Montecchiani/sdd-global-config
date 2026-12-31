Issue: #128

# Proposal

## Why

Cuando Claude se queda sin tokens, `agy` puede seguir como arquitecto, pero hay que pegarle un mensaje largo en cada sesión. Si el usuario se olvida, `agy` usa sus skills genéricas, que se llaman igual que las nuestras y no tienen la puerta de integración, el Test Plan, los ADR ni las notas del vault.

## What Changes

- Skill `/arquitecto` para `agy`: toma el rol en esa sesión, lee las skills instaladas de Claude y dice en qué estado está el proyecto.
- Recordatorio en `GEMINI.md`: si se le pide diseñar, verificar o archivar sin el comando, `agy` lo sugiere y no usa su skill genérica.
- Se genera desde `templates/fuente/`, lo instala `scripts/instalar.ps1` y entra en `-Comprobar` y en la huella.
- `.claude/CLAUDE.md` nombra el relevo de arquitecto.

## Capabilities

### New Capabilities
- `architect-relay`: relevo del rol de arquitecto en `agy` cuando Claude no está disponible, con las mismas skills y controles.

### Modified Capabilities
- `rules-sync`: la huella incluye la skill `arquitecto`.

## Impact

- **Archivos globales que se modifican:** `.claude/CLAUDE.md` (un párrafo sobre el relevo) y `templates/antigravity/GEMINI.md`, generado (recordatorio).
- **Archivo global nuevo:** `~/.gemini/skills/arquitecto/SKILL.md`.
- **Scripts:** `generar-plantillas.ps1`, `instalar.ps1` y `comun.ps1`.
- **Documentación:** `README.md`, `docs/modo-de-uso.md` y `templates/antigravity/README.md`.
- **Dependencias:** ninguna.

## Non-goals

- Copiar o adaptar nuestras skills para `agy`.
- Que `agy` lance constructores en modo autónomo: como arquitecto, anuncia el handoff.
- Cambiar el modelo de la sesión: se elige al abrir `agy`.
- El mismo comando para Grok, Cursor o Copilot.
