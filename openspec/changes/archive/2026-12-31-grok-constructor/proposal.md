Issue: #126

# Proposal

## Why

Un dev del equipo trabaja con Cursor y Grok. El modo autónomo solo lanza a `agy` o a Claude, así que tiene que construir a mano. La prueba previa del #126 mostró que `grok` respeta el contrato del constructor, con una condición: si falta el archivo del agente, trabaja sin el rol y termina con código 0.

## What Changes

- `--con grok` en el modo autónomo, con `--modelo`, para un change y para un ODD. `agy` sigue siendo el valor por defecto.
- Agente `constructor` para Grok, generado desde la misma fuente que los otros dos.
- Script nuevo `scripts/lanzar-grok.ps1`: comprueba que el rol esté instalado y sin modificar, y recién entonces lanza a `grok`.
- `scripts/instalar.ps1` instala el agente solo en las máquinas que tienen Grok; `-Comprobar` y la huella lo incluyen.
- Documentación de uso, costo y privacidad.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities
- `constructor-role`: agente generado e instalado para Grok, y lanzamiento con el rol comprobado.
- `autonomous-handoff`: `grok` como tercer constructor.
- `agent-templates`: carpeta y fila de Grok en la matriz.
- `rules-sync`: la huella incluye el agente de Grok.

## Impact

- **Archivos globales que se modifican:** `.claude/CLAUDE.md` (opciones de la regla absoluta), `skills/openspec-apply-change/SKILL.md` y `skills/odd-change/SKILL.md` (opción `grok`).
- **Archivo global nuevo:** `~/.grok/agents/constructor.md`, generado.
- **Scripts:** `generar-plantillas.ps1`, `instalar.ps1`, `comun.ps1` y el nuevo `lanzar-grok.ps1`.
- **Documentación:** `README.md`, `docs/modo-de-uso.md`, `templates/README.md`, `templates/grok/README.md`, ADR 0014 y la visión.
- **Integración externa nueva:** Grok Build CLI, opcional y por máquina.

## Non-goals

- Instalar `grok`, iniciar sesión o elegir un plan.
- Cambiar la privacidad de la cuenta desde un script.
- Cambiar el constructor por defecto.
- Revisar los enlaces viejos de Cursor en la documentación (#63 y #114).
- Reglas propias en `~/.grok/` fuera del agente `constructor`.
