# Tasks

## 1. Lo que no cambia

- [x] 1.1 Correr sin modificarlos `tests/generar-comandos.Tests.ps1` (C01), `tests/clasificacion-odd.Tests.ps1` (C02) y `tests/claude-md-liviano.Tests.ps1` (C03), y pegar la salida en verde antes de tocar `skills/` y `.claude/CLAUDE.md`

## 2. Tests primero

- [x] 2.1 Crear `tests/handoff-autonomo.Tests.ps1` con S01 a S16 y pegar la salida: en rojo todos menos S02 y S15, que fijan el handoff manual y pasan desde antes

## 3. Implementación

- [x] 3.1 En `skills/openspec-apply-change/SKILL.md`, agregar la sección `## Modo autónomo` con el contenido de D2 y remitir a ella desde el paso 6, sin cambiar el anuncio manual
- [x] 3.2 En `skills/odd-change/SKILL.md`, paso 7 de `## Inicio`, agregar la referencia de D3
- [x] 3.3 En `.claude/CLAUDE.md`, ajustar la regla absoluta y la regla 8 con los textos de D4
- [x] 3.4 Regenerar `.claude/commands/` con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`, sin editar los comandos a mano
- [x] 3.5 En `README.md` y `docs/modo-de-uso.md`, agregar un párrafo que diga cómo pedir el modo autónomo, cuándo frena y que el merge lo aprueba el usuario
- [x] 3.6 Crear `docs/adr/0012-handoff-autonomo-con-agy.md` con el contenido del bloque de código de `## ADR` del design
- [x] 3.7 En `docs/arquitectura/vision.md`, agregar el ADR 0012 a `## Decisiones vigentes` y `Antigravity CLI (agy -p, modo autónomo)` a los sistemas externos de `## Contexto e integraciones`

## 4. Cierre

- [x] 4.1 Correr `tests/handoff-autonomo.Tests.ps1` en verde y después la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: comprobar que el ciclo real de este mismo change siguió los pasos de `skills/openspec-apply-change/SKILL.md` (comando, código de salida, nota de `apply\` y verify)
