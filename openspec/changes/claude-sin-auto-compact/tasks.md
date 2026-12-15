# Tasks: claude-sin-auto-compact

## 1. Caracterización previa

- [x] 1.1 Correr `pwsh -NoProfile -File tests/ejecutar.ps1` antes de modificar `scripts/compactacion.ps1` y verificar que pasa en verde (`C01` en `tests/auto-compact-40.Tests.ps1` y `C02` en `tests/statusline-instalable.Tests.ps1`).
- [x] 1.2 En `tests/auto-compact-40.Tests.ps1`, cambiar el nombre y el marcador de los tests que no cambian de comportamiento a `claude-sin-auto-compact/S05` (antes `S05`), `S06` (antes `S06`), `S07` (antes `S10`) y `S09` (antes `S13`), sin tocar sus asserts, y verificar que pasan en verde antes del cambio.

## 2. Compactación de Claude Code apagada

- [x] 2.1 (test primero) En `tests/auto-compact-40.Tests.ps1`, reemplazar los tests `auto-compact-40/S01`, `S02`, `S03`, `S04` y `S12` por `claude-sin-auto-compact/S01`, `S02`, `S03`, `S04` y `S08`, según los escenarios de la spec, y verificar que fallan con `pwsh -NoProfile -File tests/ejecutar.ps1`.
- [x] 2.2 En `scripts/compactacion.ps1`, aplicar D1 y D2 en `Obtener-CompactacionesEsperadas`, `Clasificar-Compactacion` y `Escribir-Compactacion`, sin tocar la parte de agy, y verificar que `S01` a `S09`, `C01` y `C02` pasan en verde.

## 3. Documentación

- [x] 3.1 (test primero) En `tests/auto-compact-40.Tests.ps1`, reemplazar `auto-compact-40/S14` por `claude-sin-auto-compact/S10` y verificar que falla.
- [x] 3.2 Actualizar el párrafo "Compactación automática" de `README.md` y la sección `## Compactación automática` de `docs/modo-de-uso.md` según la spec, y verificar que `S10` pasa en verde.
- [x] 3.3 En `docs/arquitectura/vision.md`, en la línea de `scripts/` de `## Componentes`, cambiar "la compactación automática de Claude Code y agy, con el umbral en `compactacion.ps1`" por "la compactación automática, apagada en Claude Code y con umbral en agy, definida en `compactacion.ps1`".

## 4. Verificación

- [x] 4.1 Correr la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1` y verificar que pasa en verde.
- [x] 4.2 Correr `pwsh -NoProfile -File scripts/instalar.ps1` en esta máquina y después `-Comprobar` (salida `0`); verificar que `~/.claude/settings.json` tiene `autoCompactEnabled` en `false` sin `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`, y que la variable de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE` sigue en `40%`.
- [ ] 4.3 (lo corre el usuario) `M01`: verificar que el cambio aplica en un proyecto de prueba: reiniciar Claude Code, abrir otro proyecto y comprobar en `/config` que el auto-compact figura apagado. Queda `[ ]` hasta que el usuario lo confirme en el verify.
