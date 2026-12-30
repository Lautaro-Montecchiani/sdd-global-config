# Tasks

Los archivos de `.claude/commands/`, `.claude/agents/` y `templates/antigravity/agents/` se generan con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`; no se editan a mano. Los IDs están en el `## Test Plan` del `design.md`.

## 1. Lo que no cambia

- [ ] 1.1 Correr sin modificarlos, en paralelo, los archivos de C01 a C05 (`tests/handoff-autonomo.Tests.ps1`, `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1`, `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1`, `tests/mockup-aprobado.Tests.ps1` y `tests/claude-md-liviano.Tests.ps1`) y pegar la salida en verde antes de tocar scripts, skills o reglas

## 2. Revisión de lo que tocó el constructor

- [ ] 2.1 Crear `tests/revisar-constructor.Tests.ps1` con S11 a S18 sobre repos git temporales y pegar la salida en rojo
- [ ] 2.2 Crear `scripts/revisar-constructor.ps1` (D5). S11 a S18 en verde con `pwsh -NoProfile -File tests/revisar-constructor.Tests.ps1`

## 3. Contrato y agente constructor

- [ ] 3.1 Crear `tests/elegir-constructor.Tests.ps1` con S01 a S10 y S28, y pegar la salida en rojo
- [ ] 3.2 Crear `templates/fuente/fragmentos/contrato-constructor.md` (D2). S01 a S04 en verde
- [ ] 3.3 Crear `templates/fuente/comandos-agente/constructor/cuerpo.md`, `claude.md` y `antigravity.md` (D1 y D3), sumar las dos entradas a `$mapeoComandosAgente` en `scripts/generar-plantillas.ps1` y generar. S05 a S07 en verde
- [ ] 3.4 En `scripts/instalar.ps1`, instalar los dos agentes y sumarlos a `$rutasRepo` (D6). S08 a S10 en verde
- [ ] 3.5 En `scripts/comun.ps1`, sumar los dos agentes a `Obtener-HuellaInstalacion` (D6). S28 en verde
- [ ] 3.6 Documentar el agente en `templates/README.md` (carpetas por agente) y en `templates/antigravity/README.md` (tabla de archivos), con la fuente oficial de la ruta y de `tools`. Verificar que los tests que leen esos README siguen en verde

## 4. Elección de constructor y modelo

- [ ] 4.1 Sumar S19 a S27 a `tests/elegir-constructor.Tests.ps1` y pegar la salida en rojo
- [ ] 4.2 En `skills/openspec-apply-change/SKILL.md`, actualizar `## Modo autónomo` y la entrada de opciones (D4), sin quitar los textos que fija C01. S19 a S26 en verde
- [ ] 4.3 En `skills/odd-change/SKILL.md`, paso 7, sumar `--con` y `--modelo` (D4), y regenerar `.claude/commands/`
- [ ] 4.4 En `.claude/CLAUDE.md`, ampliar el párrafo de la Regla absoluta (D7), sin tocar las reglas globales 1 y 2
- [ ] 4.5 En `README.md` y `docs/modo-de-uso.md`, actualizar el párrafo del modo autónomo: opciones, valores por defecto, un ejemplo de cada una, qué hace si el constructor no está disponible y que hay que reinstalar y reiniciar. S27 en verde

## 5. Documentos de arquitectura

- [ ] 5.1 Crear `docs/adr/0013-constructor-elegible-con-rol-fijado.md` con el contenido del bloque de código de `## ADR` del design. Verificar que el título y los metadatos coinciden
- [ ] 5.2 En `docs/arquitectura/vision.md`: sumar el ADR 0013 a `## Decisiones vigentes`; en `## Componentes`, sumar `.claude/agents/` y nombrar `revisar-constructor.ps1` en `scripts/`; en `## Contexto e integraciones`, sumar los subagentes de Claude como constructor sin cambiar el texto "Antigravity CLI (agy -p, modo autónomo)", que fija un test. Verificar con `tests/handoff-autonomo.Tests.ps1`

## 6. Cierre

- [ ] 6.1 Correr en paralelo los archivos de C01 a C05 y los dos nuevos en verde; después, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 6.2 M01 (verificación en entorno local): repo temporal sin remoto, con el agente generado y un change `demo` de dos tareas, según el Test Plan. Pedir en el prompt que no escriba la nota del vault. Pegar los commits, el `tasks.md` final y la salida de `revisar-constructor.ps1`, y borrar el repo temporal
- [ ] 6.3 M02 (lo corre el usuario): Verificar que el cambio aplica en un proyecto de prueba. Desde la rama, correr `pwsh scripts/instalar.ps1`, reiniciar Claude Code y pedir en un proyecto de prueba `/opsx:apply <change> --auto --con claude` y después otro con `--con agy --modelo gemini-4-hydrogen-low`. Queda `[ ]` hasta que el usuario lo confirme en el verify
