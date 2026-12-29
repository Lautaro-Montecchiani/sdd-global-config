Issue: #111

# Proposal

## Why

Hoy una prueba es automática o manual, y en la práctica casi toda prueba manual termina marcada `(lo corre el usuario)`. Las que necesitan un navegador, un servidor local o abrir un archivo generado las podría hacer el Agente, pero la regla 1 se lo impide y el ciclo se frena esperando al usuario.

## What Changes

- El Test Plan distingue tres niveles: `auto`, `manual (agente)` y `manual (usuario)`.
- Las tareas del nivel nuevo llevan la marca `(verificación en entorno local)` en `tasks.md`: el Agente las corre, pega la evidencia y las marca.
- Límites claros: solo en un entorno local, nunca contra producción ni una base compartida.
- `(lo corre el usuario)` queda para lo que el Agente no puede hacer.
- En ODD, un criterio de aceptación puede llevar la misma marca.

Archivos globales que se modifican: `templates/fuente/fragmentos/reglas-ejecucion.md` (regla 1), `skills/openspec-propose/SKILL.md`, `skills/openspec-verify-change/SKILL.md` y `skills/odd-change/SKILL.md`, porque son los que definen quién corre cada prueba.

## Non-goals

- Cambiar qué pasa con las tareas `(lo corre el usuario)`.
- Que el flujo ODD controle los criterios que corre el usuario: es el #59.
- Instalar o configurar herramientas de navegador.
- Reclasificar las tareas de changes ya escritos.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `test-driven-verification`: niveles de verificación manual, límites de las pruebas del Agente y su control en el verify.
- `agent-templates`: la regla 1 nombra la marca nueva.

## Impact

- Skills, comandos generados, plantillas de reglas generadas y `.claude/CLAUDE.md` (bloque generado).
- `docs/modo-de-uso.md`: un párrafo.
- `tests/verificacion-por-el-agente.Tests.ps1`.
- Sin dependencias nuevas.
