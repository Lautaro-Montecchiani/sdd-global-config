Issue: #124

# Proposal

## Why

Las tareas `(lo corre el usuario)` hoy solo las puede correr el usuario: la regla del Agente dice que quedan en `[ ]` aunque se le pida correrlas, y el verify pregunta si las corrió él. El usuario quiere poder delegarlas, recibir la evidencia y decidir si la acepta.

## What Changes

- Si el usuario lo pide, el Agente o Claude corren la tarea y adjuntan la evidencia. Sin pedido, todo sigue igual.
- La tarea queda en `[ ]` hasta que el usuario confirma. Quien la corrió no la aprueba.
- El verify muestra la evidencia, acepta "la corrí yo" o "acepto la evidencia", y no repite la pregunta si el usuario ya confirmó en la conversación.
- El modo autónomo corre estas tareas solo si el usuario lo pidió al lanzarlo, y deja la confirmación para el final.
- Las capturas van a `apply\capturas\` del vault y se suben después de revisarlas.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities
- `agent-templates`: la regla 1 del Agente dice qué hacer cuando el usuario pide correr una de sus tareas.
- `test-driven-verification`: el verify acepta la evidencia de quien la corrió a pedido, con la confirmación del usuario.
- `autonomous-handoff`: tareas del usuario pedidas al lanzar.
- `vault-context`: capturas junto a las notas de `apply\`.

## Impact

- **Archivos globales que se modifican:** `.claude/CLAUDE.md` (regla 1, generada, y estructura del vault), `skills/openspec-verify-change/SKILL.md` (control de las tareas del usuario) y `skills/openspec-apply-change/SKILL.md` (modo autónomo).
- **Fuentes:** `templates/fuente/fragmentos/reglas-ejecucion.md` y `contrato-constructor.md`; de ahí se regeneran las plantillas, los agentes y los comandos.
- **Documentación:** `README.md` y `docs/modo-de-uso.md`.
- **Tests:** cambian a propósito dos textos que fija `tests/tareas-del-usuario-sin-marcar.Tests.ps1`.
- **Dependencias:** ninguna.

## Non-goals

- Que la IA confirme una tarea del usuario por su cuenta.
- La marca `(lo corre el usuario)` y su control en el verify de ODD: issue #59.
- Cambiar qué tareas llevan la marca en el propose.
- Una herramienta nueva para sacar capturas.
