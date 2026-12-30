# Tasks

## 1. Lo que no cambia

- [x] 1.1 Correr sin modificarlos los archivos de C01, C02 y C03 y pegar la salida en verde antes de tocar `.claude/CLAUDE.md`, `skills/` y `templates/fuente/`

## 2. Tests primero

- [x] 2.1 Crear `tests/contexto-corto-y-apply-versionado.Tests.ps1`, sin BOM, con S01 a S10 y pegar la salida en rojo

## 3. Implementación

- [x] 3.1 En `.claude/CLAUDE.md`, aplicar D1 en "Al iniciar cada sesión" y en la tabla "Cuándo actuar"
- [x] 3.2 En `.claude/CLAUDE.md`, aplicar D2 y D3 en `### Formato de context.md`, y marcar `apply\` en la estructura del vault como "local hasta que el verify sube la nota"
- [x] 3.3 En `skills/openspec-propose/SKILL.md`, `skills/openspec-archive-change/SKILL.md` y `skills/odd-change/SKILL.md`, remitir al formato y al límite (D2 y D3)
- [x] 3.4 En `skills/openspec-verify-change/SKILL.md`, remitir al formato y al límite, y agregar la revisión y la subida de la nota (D4) después de contrastar la evidencia, en los dos métodos
- [x] 3.5 En `templates/fuente/fragmentos/reglas-ejecucion.md`, cambiar la regla 7 (D5); regenerar con `pwsh -NoProfile -File scripts/generar-plantillas.ps1` y actualizar `.github/copilot-instructions.md` con `pwsh -NoProfile -File scripts/sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot`
- [x] 3.6 En `README.md`, `docs/modo-de-uso.md` y `docs/workflow.md`, aplicar D6

## 4. Cierre

- [x] 4.1 Correr C01, C02, C03 y el archivo nuevo en verde; después la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [x] 4.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: verificar que el cambio aplica en un proyecto de prueba, acortando el `context.md` de `sdd-global-config` con las reglas nuevas; la copia queda en `archive\`, el archivo queda dentro del límite y la nota de `apply\` de este change queda subida
