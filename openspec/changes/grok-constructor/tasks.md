# Tasks

Los agentes y los comandos se generan con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`; no se editan a mano. Los IDs están en el `## Test Plan` del `design.md`. No corras el `grok` real: los tests usan uno de mentira y M01 la corre Claude.

## 1. Lo que no cambia

- [x] 1.1 Correr en paralelo, sin modificarlos, los archivos de C01 a C04 (`tests/elegir-constructor.Tests.ps1`, `tests/handoff-autonomo.Tests.ps1`, `tests/correr-tareas-del-usuario.Tests.ps1`, `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1`, `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1` y `tests/statusline-instalable.Tests.ps1`) y pegar la salida en verde

## 2. Lanzamiento con el rol comprobado

- [x] 2.1 Crear `tests/lanzar-grok.Tests.ps1` con S04 a S10 y pegar la salida en rojo
- [x] 2.2 Crear `templates/fuente/comandos-agente/constructor/grok.md`, sumar la entrada en `scripts/generar-plantillas.ps1` y generar `templates/grok/agents/constructor.md` (D1)
- [x] 2.3 Crear `scripts/lanzar-grok.ps1` (D3). S04 a S10 en verde

## 3. Agente, instalación y documentación de Grok

- [x] 3.1 Crear `tests/grok-constructor.Tests.ps1` con S01 a S03 y S11 a S15 y pegar la salida en rojo. S01 y S02 pueden salir en verde por la tarea 2.2: en ese caso, pegar el rojo quitando por un momento la entrada del generador
- [x] 3.2 En `scripts/instalar.ps1` y `scripts/comun.ps1`, sumar el agente de Grok (D2). S01 a S03 y S15 en verde
- [x] 3.3 Crear `templates/grok/README.md` y actualizar `templates/README.md` (D5). S13 en verde
- [x] 3.4 En `skills/openspec-apply-change/SKILL.md`, `skills/odd-change/SKILL.md` y la Regla absoluta de `.claude/CLAUDE.md`, sumar `grok` (D4) y regenerar. S11 y S12 en verde
- [x] 3.5 En `README.md` y `docs/modo-de-uso.md`, sumar la opción (D5). S14 en verde

## 4. Documentos de arquitectura

- [x] 4.1 Crear `docs/adr/0014-grok-build-como-constructor-opcional.md` con el contenido del bloque de código de `## ADR` del design. Verificar que el texto es idéntico
- [x] 4.2 En `docs/arquitectura/vision.md`: sumar el ADR 0014 a `## Decisiones vigentes`, Grok Build CLI y `~/.grok/` a `## Contexto e integraciones`, y `lanzar-grok.ps1` a `scripts/` en `## Componentes`. No cambiar "Antigravity CLI (agy -p, modo autónomo)". Verificar con `tests/handoff-autonomo.Tests.ps1`

## 5. Cierre

- [x] 5.1 Correr en paralelo los archivos de C01 a C04 y los dos nuevos en verde; después, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [x] 5.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: Verificar que el cambio aplica en un proyecto de prueba, con el change y el ODD del Test Plan

## Corrección del verify 1

- [ ] C1.1 Test primero y en rojo (pegar la salida): en `tests/lanzar-grok.Tests.ps1`, sumar a S10 el caso `-Nombre Saludo` cuando existe el change `saludo`, y otro igual con `-Odd`; los dos tienen que dar código 2 sin lanzar. En `tests/revisar-constructor.Tests.ps1`, sumar a S18 el caso `-Nombre Demo` cuando existe `demo`, que tiene que dar código 2
- [ ] C1.2 En `scripts/lanzar-grok.ps1` y `scripts/revisar-constructor.ps1`, distinguir mayúsculas al validar `-Nombre` (`-cnotmatch`). Los dos archivos de tests en verde
- [ ] C1.3 En `tests/lanzar-grok.Tests.ps1`, S08 falla en el CI de Linux ("You cannot call a method on a null-valued expression"): el `grok` de mentira inicia a su hijo con `Start-Process -WindowStyle`, que solo existe en Windows. Iniciarlo de una forma que funcione en los dos sistemas (por ejemplo, `System.Diagnostics.ProcessStartInfo` con `UseShellExecute` en falso). S08 tiene que fallar, no saltearse, si el archivo con el PID del hijo no existe o está vacío; si hace falta, subir un poco el límite de tiempo del test. Comprobarlo cambiando por un momento `Kill($true)` por `Kill()` en `scripts/lanzar-grok.ps1`: S08 tiene que fallar; pegar esa salida y la verde con el archivo restaurado
- [ ] C1.4 Correr, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1` y pegar el resumen
