Issue: #108

# Proposal

## Why

`/opsx:apply` y `/odd` anuncian el handoff y frenan. El usuario copia el comando en Antigravity, espera, vuelve a Claude y corre el verify; con cada observación menor repite el ciclo a mano. `agy -p` permite lanzar al Agente sin interfaz, y Claude ya lo hace cuando el usuario lo pide, pero las reglas no dicen cómo ni cuándo frenar.

## What Changes

- Modo autónomo opcional: si el usuario lo pide, o con `/opsx:apply <nombre> --auto`, Claude lanza a Antigravity con `agy -p`, espera, lee la evidencia y corre el verify.
- Ante un desvío corregible, Claude ajusta los artefactos y relanza, con un máximo de 2 reintentos.
- Lista cerrada de motivos para frenar y avisar al usuario.
- Vale también para un ODD aprobado, con `/odd-apply`.
- Sin pedirlo, el handoff sigue como hoy.

Archivos globales que se modifican: `.claude/CLAUDE.md` (regla absoluta y regla 8), `skills/openspec-apply-change/SKILL.md` (los pasos) y `skills/odd-change/SKILL.md` (referencia), porque son los que hoy ordenan frenar en el handoff.

## Non-goals

- Que Claude escriba código.
- Mergear sin la aprobación del usuario.
- Lanzar Cursor o Copilot: solo Antigravity.
- Cambiar los permisos de Antigravity (issue #109).
- Un script propio para el bucle: lo lleva Claude con los pasos de la skill.

## Capabilities

### New Capabilities

- `autonomous-handoff`: Claude lanza al Agente, espera, verifica y relanza con un tope de reintentos, sin escribir código ni mergear.

### Modified Capabilities

- `security-layer-matrix`: "Rol de Claude en apply" admite el modo autónomo.

## Impact

- `skills/openspec-apply-change/SKILL.md`, `skills/odd-change/SKILL.md` y los comandos generados en `.claude/commands/`.
- `.claude/CLAUDE.md`, `README.md`, `docs/modo-de-uso.md`.
- `docs/adr/0012-handoff-autonomo-con-agy.md` y `docs/arquitectura/vision.md`.
- Sin dependencias nuevas: `agy` ya es el Agente de este workflow.
