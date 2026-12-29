# Tasks

## 1. Lo que no cambia

- [ ] 1.1 Correr sin modificarlos `tests/pr-check-mejoras-de-proyectos.Tests.ps1` (C01), `tests/clasificacion-odd.Tests.ps1` (C02) y `tests/generar-plantillas.Tests.ps1` (C03), y pegar la salida en verde antes de tocar `.github/workflows/pr-check.yml` y `templates/fuente/`

## 2. Tests primero

- [ ] 2.1 Crear `tests/pr-check-controles-mecanicos.Tests.ps1` con S01 a S14 y pegar la salida en rojo. Si falta el paso "Check commits and content", cada test que lo usa tiene que fallar, no saltearse

## 3. Implementación

- [ ] 3.1 En `.github/workflows/pr-check.yml`, agregar los pasos `Checkout` y `Check commits and content` (D1 y D2) con los controles de BOM (D3), commits (D4) y credenciales (D5). S01 a S12 en verde
- [ ] 3.2 En `.github/workflows/pr-check.yml`, paso "Check branch name", agregar el mensaje para `dependabot/` (D6). S13 en verde
- [ ] 3.3 En `templates/fuente/fragmentos/reglas-ejecucion.md`, cambiar el final de la regla 5 (D7) y regenerar con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`
- [ ] 3.4 En `.claude/CLAUDE.md`, cambiar la primera oración de la regla 7 de `## Reglas globales` (D7). S14 en verde
- [ ] 3.5 Actualizar en este repo la copia `.github/copilot-instructions.md` con `pwsh -NoProfile -File scripts/sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot`

## 4. Cierre

- [ ] 4.1 Correr C01, C02 y C03 y el archivo nuevo en verde; después la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: comprobar en GitHub que el paso "Check commits and content" corrió en verde en el PR de este change y que `.github/workflows/pr-check.yml` es el que se ejecutó
