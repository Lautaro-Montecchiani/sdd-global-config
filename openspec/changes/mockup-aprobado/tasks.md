# Tasks

Archivos en UTF-8 sin BOM, con sus finales de línea. Commits con `Spec-ID: mockup-aprobado`.

## 1. Test primero

- [ ] 1.1 Crear `tests/mockup-aprobado.Tests.ps1` con S01 a S07, con el patrón de `tests/claude-md-liviano.Tests.ps1`. Comando: `pwsh -NoProfile -File tests/mockup-aprobado.Tests.ps1`. Verificación: salida en rojo en los siete. Commit: `test: mockup aprobado antes del handoff`.

## 2. Implementación

- [ ] 2.1 Aplicar D2 en `skills/openspec-propose/SKILL.md` y D3 en `skills/openspec-verify-change/SKILL.md`, y regenerar `.claude/commands/` con `pwsh scripts/generar-plantillas.ps1`. Verificación: S01 a S04, S06 y S07 en verde, y `generar-plantillas.ps1 -Comprobar` en 0.
- [ ] 2.2 Aplicar D4 en `.claude/CLAUDE.md`. Verificación: S05 en verde. Commit de 2.1 y 2.2: `feat: mockup aprobado en changes con pantallas`.

## 3. Cierre

- [ ] 3.1 Suite completa: `pwsh -NoProfile -File tests/ejecutar.ps1`. Verificación: salida en verde.
- [ ] 3.2 Verificar que el cambio aplica en un proyecto de prueba: `pwsh scripts/instalar.ps1 -Destino <carpeta temporal> -SinVault` y comprobar que la skill de propose instalada contiene `mockup.html`. Verificación: salida de consola, y los primeros 3 bytes de cada archivo tocado, sin `EF BB BF`.
