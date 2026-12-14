## 1. Caracterización

- [x] 1.1 C01: correr `pwsh -NoProfile -File tests/ejecutar.ps1` sin tocar nada, antes de modificar `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md`, `docs/modo-de-uso.md` y `tests/agy-permisos-del-workflow.Tests.ps1`. Verificación: salida en verde pegada.

## 2. Tests primero

- [x] 2.1 Test primero, S01 a S05 en `tests/agy-always-proceed.Tests.ps1` (archivo nuevo, UTF-8 sin BOM), como dice el Test Plan de `design.md`: `. "$PSScriptRoot/apoyo.ps1"`, `# test-plan: agy-always-proceed/<ID>` arriba de cada `Probar`, reglas `regex:` evaluadas con `[regex]::IsMatch($linea, '^(?:' + $patron + ')$')`, saltos de línea normalizados a `\n`, `if ($script:HayFallas) { exit 1 }` al final. Comando: `pwsh -NoProfile -File tests/agy-always-proceed.Tests.ps1`. Verificación: salida en rojo pegada; S01 a S05 fallan con la plantilla y la documentación actuales (S02 falla por `request-review`, S03 por `git -C` y las shells).
- [x] 2.2 En `tests/agy-permisos-del-workflow.Tests.ps1`: borrar los bloques `Probar` de S01 y S02 con su comentario `# test-plan:` (cambio intencional de C01). S03 a S13 no se tocan. Va en el mismo commit que 2.1: `test: baseline always-proceed y rodeos de git push`, con `Spec-ID: agy-always-proceed`. Verificación: diff pegado del archivo, solo con las líneas de S01 y S02 borradas.

## 3. Implementación

- [x] 3.1 En `templates/antigravity/settings.json`: `"toolPermission": "always-proceed"` (D1) y las dos reglas de D3 en `deny`, tal cual, después de `"command(regex:gh auth switch.*)"` y antes de `"command(regex:\\S+ .*clasprc.*)"`. El resto del archivo no cambia (UTF-8 sin BOM, LF, 2 espacios). Commit: `feat: plantilla de Antigravity en always-proceed con bloqueos`, con `Spec-ID: agy-always-proceed`. Verificación: S01 a S03 en verde, y `agy-permisos-del-workflow/S03` a `S13` y `statusline-instalable/S24` en verde.
- [x] 3.2 En `templates/antigravity/README.md`: aplicar D4 (viñetas de la sección "Baseline de permisos del Agente" y bloque "Ojo"). En `README.md` (línea 61) y `docs/modo-de-uso.md` (línea 133): la primera oración de D4. Commit: `docs: Antigravity en always-proceed en las guías`, con `Spec-ID: agy-always-proceed`. Verificación: S04 y S05 en verde, y `agy-permisos-del-workflow/S08` y `S09` y `statusline-instalable/S26` y `S27` en verde.

## 4. Documentos de arquitectura

- [x] 4.1 Crear `docs/adr/0010-agente-sin-preguntas-con-bloqueos.md` con el contenido del bloque de código de `## ADR` del design. Verificación: primeros 3 bytes del archivo pegados.
- [x] 4.2 En `docs/adr/0009-permisos-del-agente-por-lista-explicita.md`: cambiar `Estado: aceptada` por `Estado: reemplazada por 0010`. Verificación: diff pegado.
- [x] 4.3 En `docs/arquitectura/vision.md`: en `## Decisiones vigentes`, reemplazar la línea del 0009 por `- [0010. Agente sin preguntas, con bloqueos](../adr/0010-agente-sin-preguntas-con-bloqueos.md)`. En `## Hoja de ruta`, cambiar `origen: ADR 0009` por `origen: ADR 0010` en la línea de la fusión manual de permisos, y sumar `- [media] con always-proceed, deny se esquiva escribiendo el comando de otra forma y los comandos destructivos corren sin preguntar — origen: ADR 0010 — propuesta: volver a request-review si el Agente corre un comando bloqueado o destructivo`. Commit de 4.1 a 4.3: `docs: ADR 0010 y visión`, con `Spec-ID: agy-always-proceed`. Verificación: diff pegado.

## 5. Cierre

- [x] 5.1 Suite completa: `pwsh -NoProfile -File tests/ejecutar.ps1`. Verificación: salida en verde pegada (S01 a S05 y los tests vigentes de S06, S07 y C01).
- [x] 5.2 Revisión de seguridad del diff: buscar `C:\Users`, `C:/Users`, `/home/`, `com.termux`, el nombre de la carpeta del usuario, tokens e `Invoke-Expression`/`iex` en las líneas agregadas fuera de `openspec/`, y confirmar que ningún archivo nuevo o modificado empieza con `EF BB BF`. Verificación: salida sin coincidencias (salvo los textos de ejemplo de los tests) y los primeros 3 bytes de cada archivo tocado, pegados.

## 6. Arreglos del verify

- [ ] 6.1 Test primero, S04 en `tests/agy-always-proceed.Tests.ps1`: sumar una aserción que exija que `templates/antigravity/README.md` contenga el texto literal ``cambiá solo `toolPermission` a `request-review` `` (sin el espacio final), como dice la fila S04 del Test Plan. Comprobar el rojo contra el README anterior: en un worktree temporal de `master` fuera del repo, copiar el test nuevo y correr `pwsh -NoProfile -File tests/agy-always-proceed.Tests.ps1`; S04 tiene que fallar por esa aserción. Borrar el worktree. Después, en la rama, S04 en verde. Commit: `test: S04 exige la vuelta atrás de always-proceed`, con `Spec-ID: agy-always-proceed`. Verificación: salida en rojo (worktree de `master`) y en verde (rama) pegadas.
- [ ] 6.2 En `templates/antigravity/README.md`, en la oración que presenta la baseline ("Lo que sí se replica en cada máquina es esta baseline (spec `agent-cli-permissions`, ADR 0009)"): cambiar `ADR 0009` por `ADR 0010`. Commit: `docs: la plantilla de Antigravity cita el ADR 0010`, con `Spec-ID: agy-always-proceed`. Verificación: diff pegado y suite completa `pwsh -NoProfile -File tests/ejecutar.ps1` en verde, con la salida (resumen de OK y FALLA) pegada.

## Workflow follow-up

El 2026-12-14, en el verify, el usuario pidió pasar M01 y M02 a después del merge: se prueban al aplicar la plantilla en cada máquina.

- [ ] 5.3 M01 (lo corre el usuario): en la PC con Windows, sumar las dos reglas de D3 al `~/.gemini/antigravity-cli/settings.json` (ya tiene `always-proceed`), reiniciar agy y probar los pasos de M01 del Test Plan en un proyecto con OpenSpec. Anotar `agy --version`. Queda `[ ]` hasta que el usuario lo confirme en el verify.
- [ ] 5.4 M02 (lo corre el usuario): verificar que el cambio aplica en un proyecto de prueba en la tablet (Termux), con los pasos de M02 del Test Plan. Queda `[ ]` hasta que el usuario lo confirme en el verify.
