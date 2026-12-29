# Tasks

## 1. Lo que no cambia

- [ ] 1.1 Correr sin modificarlos `tests/tareas-del-usuario-sin-marcar.Tests.ps1` (C01), `tests/clasificacion-odd.Tests.ps1` (C02) y `tests/generar-plantillas.Tests.ps1` (C03), y pegar la salida en verde antes de tocar `skills/` y `templates/fuente/`

## 2. Tests primero

- [ ] 2.1 Crear `tests/verificacion-por-el-agente.Tests.ps1`, sin BOM, con S01 a S09 y pegar la salida en rojo

## 3. Implementación

- [ ] 3.1 En `templates/fuente/fragmentos/reglas-ejecucion.md`, agregar al final de la regla 1 el texto de D2, sin cambiar lo que ya dice
- [ ] 3.2 En `skills/openspec-propose/SKILL.md`, aplicar D3 en las guías del Test Plan y de `tasks.md`
- [ ] 3.3 En `skills/openspec-verify-change/SKILL.md`, aplicar D4 en los dos métodos
- [ ] 3.4 En `skills/odd-change/SKILL.md`, aplicar D5
- [ ] 3.5 Regenerar con `pwsh -NoProfile -File scripts/generar-plantillas.ps1` y actualizar `.github/copilot-instructions.md` con `pwsh -NoProfile -File scripts/sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot`
- [ ] 3.6 En `docs/modo-de-uso.md`, agregar el párrafo de D6

## 4. Cierre

- [ ] 4.1 Correr C01, C02, C03 y el archivo nuevo en verde; después la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 Verificar que el cambio aplica en un proyecto de prueba: correr `scripts/sincronizar-proyecto.ps1 -Proyecto <carpeta temporal con git init> -Agentes comun,cursor` y pegar la salida y la línea de la regla 1 del `AGENTS.md` generado con la marca nueva; borrar la carpeta temporal al terminar
