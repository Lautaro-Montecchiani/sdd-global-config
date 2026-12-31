# Tasks

Los archivos de `templates/antigravity/` se generan con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`; no se editan a mano. Los IDs están en el `## Test Plan` del `design.md`. No lances otra sesión de `agy`: M01 la corre Claude.

## 1. Lo que no cambia

- [ ] 1.1 Correr en paralelo, sin modificarlos, los archivos de C01 a C03 (`tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1`, `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1`, `tests/claude-md-liviano.Tests.ps1`, `tests/elegir-constructor.Tests.ps1`, `tests/grok-constructor.Tests.ps1` y `tests/handoff-autonomo.Tests.ps1`) y pegar la salida en verde

## 2. Tests primero

- [ ] 2.1 Crear `tests/agy-comando-arquitecto.Tests.ps1` con S01 a S11, terminado con la línea que sale con código 1 si hubo fallas, y pegar la salida en rojo

## 3. Implementación

- [ ] 3.1 Crear `templates/fuente/comandos-agente/arquitecto/cuerpo.md` y `antigravity.md` (D1), sumar la entrada en `scripts/generar-plantillas.ps1` y generar. S01 a S06 y S09 en verde
- [ ] 3.2 En `templates/fuente/esqueletos/GEMINI.md`, sumar `## Rol de arquitecto` (D2) y generar. S07 en verde
- [ ] 3.3 En `scripts/instalar.ps1` y `scripts/comun.ps1`, sumar la skill (D3). S08 y S11 en verde
- [ ] 3.4 En `.claude/CLAUDE.md`, `README.md`, `docs/modo-de-uso.md` y `templates/antigravity/README.md`, documentar el relevo (D4). S10 en verde

## 4. Cierre

- [ ] 4.1 Correr en paralelo los archivos de C01 a C03 y el nuevo en verde; después, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: Verificar que el cambio aplica en un proyecto de prueba, con los cinco casos del Test Plan
