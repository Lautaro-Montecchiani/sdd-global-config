Issue: #121

# Proposal

## Why

El modo autónomo solo lanza a Antigravity con el modelo que tenga configurado. El usuario trabaja con Claude y `agy` y quiere elegir quién construye y con qué modelo, para cuidar los tokens del arquitecto. Al poder construir las dos IA, el rol ya no se deduce de la IA: tiene que quedar fijo al lanzarla.

## What Changes

- `/opsx:apply <nombre> --auto` acepta `--con agy|claude` y `--modelo <modelo>`, también para un ODD aprobado. Sin `--con` sigue siendo `agy` con su modelo configurado.
- Contrato del rol constructor, sin nombrar a una IA: qué recibe, qué puede tocar, qué tiene prohibido y qué entrega.
- Agente con nombre `constructor` para Claude y para `agy`, generado desde una sola fuente con el contrato, las 8 reglas y el handoff ODD.
- `scripts/instalar.ps1` instala el agente en cada máquina, `-Comprobar` lo controla y entra en la huella del espejo.
- Script nuevo `scripts/revisar-constructor.ps1`: al terminar el constructor, revisa con git que haya commiteado y que no haya cambiado specs ni diseño.
- La regla absoluta de `.claude/CLAUDE.md` aclara que quien no escribe código es la sesión arquitecta.

## Capabilities

### New Capabilities
- `constructor-role`: contrato del rol constructor, agente con nombre que lo lleva y control de lo que tocó.

### Modified Capabilities
- `autonomous-handoff`: elección de constructor y modelo, controles según el constructor y freno si se salió del rol.
- `rules-sync`: la huella de instalación incluye los archivos del agente `constructor`.

## Impact

- **Archivos globales que se modifican:** `.claude/CLAUDE.md` (alcance de la regla absoluta y modo autónomo), `skills/openspec-apply-change/SKILL.md` (opciones y pasos del modo autónomo) y `skills/odd-change/SKILL.md` (mismas opciones en ODD).
- **Archivos globales nuevos:** `~/.claude/agents/constructor.md` y `~/.gemini/config/agents/constructor.md`, generados.
- **Scripts:** `generar-plantillas.ps1`, `instalar.ps1`, `comun.ps1` y el nuevo `revisar-constructor.ps1`.
- **Documentación:** `README.md`, `docs/modo-de-uso.md`, `templates/README.md`, `templates/antigravity/README.md`, ADR 0013 y `docs/arquitectura/vision.md`.
- **Dependencias:** ninguna nueva. Usa `agy` (ya integrado) y los subagentes de Claude Code.

## Non-goals

- `agy` como arquitecto, el contrato del arquitecto y el relevo entre IA: issue #122.
- Separar en dos nombres la skill `openspec-apply-change`: issue #122.
- Varios constructores en paralelo.
- Bloqueos técnicos al constructor (ADR 0011).
- Un bloque "Contexto para el constructor" en el `design.md`.
- Cursor o Copilot en el modo autónomo.
