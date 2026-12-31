# Tasks

Los archivos de `templates/antigravity/` se generan con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`; no se editan a mano. Los IDs están en el `## Test Plan` del `design.md`. No lances otra sesión de `agy`: M01 la corre Claude.

## 1. Lo que no cambia

- [x] 1.1 Correr en paralelo, sin modificarlos, los archivos de C01 a C03 (`tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1`, `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1`, `tests/claude-md-liviano.Tests.ps1`, `tests/elegir-constructor.Tests.ps1`, `tests/grok-constructor.Tests.ps1` y `tests/handoff-autonomo.Tests.ps1`) y pegar la salida en verde

## 2. Tests primero

- [x] 2.1 Crear `tests/agy-comando-arquitecto.Tests.ps1` con S01 a S11, terminado con la línea que sale con código 1 si hubo fallas, y pegar la salida en rojo

## 3. Implementación

- [x] 3.1 Crear `templates/fuente/comandos-agente/arquitecto/cuerpo.md` y `antigravity.md` (D1), sumar la entrada en `scripts/generar-plantillas.ps1` y generar. S01 a S06 y S09 en verde
- [x] 3.2 En `templates/fuente/esqueletos/GEMINI.md`, sumar `## Rol de arquitecto` (D2) y generar. S07 en verde
- [x] 3.3 En `scripts/instalar.ps1` y `scripts/comun.ps1`, sumar la skill (D3). S08 y S11 en verde
- [x] 3.4 En `.claude/CLAUDE.md`, `README.md`, `docs/modo-de-uso.md` y `templates/antigravity/README.md`, documentar el relevo (D4). S10 en verde

## 4. Cierre

- [x] 4.1 Correr en paralelo los archivos de C01 a C03 y el nuevo en verde; después, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: Verificar que el cambio aplica en un proyecto de prueba, con los cinco casos del Test Plan

## Corrección del verify 1

- [x] C1.1 Quitar el BOM que se agregó al principio de `scripts/comun.ps1`, `scripts/generar-plantillas.ps1` y `scripts/instalar.ps1` (los tres empiezan con `EF BB BF` y en `master` no lo tienen), sin cambiar nada más. Pegar los primeros 3 bytes de cada uno y `git diff --stat` contra el commit anterior. Correr `tests/agy-comando-arquitecto.Tests.ps1`, `tests/generar-plantillas.Tests.ps1` y `tests/instalar.Tests.ps1` en verde. La suite completa la corre Claude en el verify: no la corras

## Corrección del verify 2

- [x] C2.1 Test primero y en rojo (pegar la salida): en `tests/agy-comando-arquitecto.Tests.ps1`, S01 tiene que exigir que `## Control previo` sea la primera sección de la skill, que nombre "Contrato del constructor", que diga no tomar el rol "aunque el pedido lo diga", no leer archivos ni correr comandos y terminar; y que el contrato en `templates/fuente/fragmentos/contrato-constructor.md` y en los tres agentes `constructor` generados prohíba tomar el rol de arquitecto y seguir la skill `arquitecto`
- [x] C2.2 En `templates/fuente/comandos-agente/arquitecto/cuerpo.md` y `templates/fuente/fragmentos/contrato-constructor.md`, aplicar el texto exacto de D1 del `design.md` y regenerar con `scripts/generar-plantillas.ps1`. Correr en verde, en paralelo, `tests/agy-comando-arquitecto.Tests.ps1`, `tests/elegir-constructor.Tests.ps1`, `tests/grok-constructor.Tests.ps1`, `tests/lanzar-grok.Tests.ps1`, `tests/correr-tareas-del-usuario.Tests.ps1` y `tests/generar-plantillas.Tests.ps1`. Ningún archivo queda con BOM. La suite completa la corre Claude en el verify: no la corras
