# Tasks

Los agentes y los comandos se generan con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`; no se editan a mano. Los IDs están en el `## Test Plan` del `design.md`. No corras el `grok` real: los tests usan uno de mentira y M01 la corre Claude.

## 1. Lo que no cambia

- [ ] 1.1 Correr en paralelo, sin modificarlos, los archivos de C01 a C04 (`tests/elegir-constructor.Tests.ps1`, `tests/handoff-autonomo.Tests.ps1`, `tests/correr-tareas-del-usuario.Tests.ps1`, `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1`, `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1` y `tests/statusline-instalable.Tests.ps1`) y pegar la salida en verde

## 2. Lanzamiento con el rol comprobado

- [ ] 2.1 Crear `tests/lanzar-grok.Tests.ps1` con S04 a S10 y pegar la salida en rojo
- [ ] 2.2 Crear `templates/fuente/comandos-agente/constructor/grok.md`, sumar la entrada en `scripts/generar-plantillas.ps1` y generar `templates/grok/agents/constructor.md` (D1)
- [ ] 2.3 Crear `scripts/lanzar-grok.ps1` (D3). S04 a S10 en verde

## 3. Agente, instalación y documentación de Grok

- [ ] 3.1 Crear `tests/grok-constructor.Tests.ps1` con S01 a S03 y S11 a S15 y pegar la salida en rojo. S01 y S02 pueden salir en verde por la tarea 2.2: en ese caso, pegar el rojo quitando por un momento la entrada del generador
- [ ] 3.2 En `scripts/instalar.ps1` y `scripts/comun.ps1`, sumar el agente de Grok (D2). S01 a S03 y S15 en verde
- [ ] 3.3 Crear `templates/grok/README.md` y actualizar `templates/README.md` (D5). S13 en verde
- [ ] 3.4 En `skills/openspec-apply-change/SKILL.md`, `skills/odd-change/SKILL.md` y la Regla absoluta de `.claude/CLAUDE.md`, sumar `grok` (D4) y regenerar. S11 y S12 en verde
- [ ] 3.5 En `README.md` y `docs/modo-de-uso.md`, sumar la opción (D5). S14 en verde

## 4. Documentos de arquitectura

- [ ] 4.1 Crear `docs/adr/0014-grok-build-como-constructor-opcional.md` con el contenido del bloque de código de `## ADR` del design. Verificar que el texto es idéntico
- [ ] 4.2 En `docs/arquitectura/vision.md`: sumar el ADR 0014 a `## Decisiones vigentes`, Grok Build CLI y `~/.grok/` a `## Contexto e integraciones`, y `lanzar-grok.ps1` a `scripts/` en `## Componentes`. No cambiar "Antigravity CLI (agy -p, modo autónomo)". Verificar con `tests/handoff-autonomo.Tests.ps1`

## 5. Cierre

- [ ] 5.1 Correr en paralelo los archivos de C01 a C04 y los dos nuevos en verde; después, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 5.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: Verificar que el cambio aplica en un proyecto de prueba, con el change y el ODD del Test Plan
