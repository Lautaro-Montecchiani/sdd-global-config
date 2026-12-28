# Tasks

Archivos en UTF-8 sin BOM, con sus finales de línea. Commits con `Spec-ID: verify-sin-pregunta`.

## 1. Test primero

- [ ] 1.1 Crear `tests/verify-sin-pregunta.Tests.ps1` con S01 a S09, con el patrón de `tests/claude-md-liviano.Tests.ps1`. Comando: `pwsh -NoProfile -File tests/verify-sin-pregunta.Tests.ps1`. Verificación: salida en rojo en S01 a S03 y S05 a S08. S04 y S09 pueden pasar desde el principio. Commit: `test: verify sin pregunta de explicabilidad`.

## 2. Implementación

- [ ] 2.1 Aplicar D2 en `skills/openspec-verify-change/SKILL.md`, `skills/odd-change/SKILL.md` y `skills/branch-pr/SKILL.md`, y regenerar `.claude/commands/` con `pwsh scripts/generar-plantillas.ps1`. Verificación: S01 a S04 y S06 a S09 en verde, y `generar-plantillas.ps1 -Comprobar` en 0.
- [ ] 2.2 Aplicar D2 en `.claude/CLAUDE.md` y `docs/workflow.md`. Verificación: S05 en verde. Commit de 2.1 y 2.2: `feat: el verify explica el código sin preguntar`.

## 3. Cierre

- [ ] 3.1 Suite completa: `pwsh -NoProfile -File tests/ejecutar.ps1`. Verificación: salida en verde.
- [ ] 3.2 Verificar que el cambio aplica en un proyecto de prueba: `pwsh scripts/instalar.ps1 -Destino <carpeta temporal> -SinVault` y comprobar que la skill instalada no contiene "¿Entendés qué hace cada archivo". Verificación: salida de consola, y los primeros 3 bytes de cada archivo tocado, sin `EF BB BF`.
