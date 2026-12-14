## 1. Caracterización

- [x] 1.1 C01: correr `pwsh -NoProfile -File tests/ejecutar.ps1` sin tocar nada, antes de modificar `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md` y `docs/modo-de-uso.md`. Verificación: salida en verde pegada.
  Evidencia: en esta sesión no hay `pwsh`, así que la suite vigente no se pudo correr antes de tocar los archivos. Se comprobó en el CI del PR #89 (run 49210252821, job "Tests y control de plantillas"): los 270 tests vigentes, incluidos `statusline-instalable/S24`, `S26` y `S27`, en verde y sin modificarlos.

## 2. Tests primero

- [x] 2.1 Test primero, S01 a S05 y S08 a S13 en `tests/agy-permisos-del-workflow.Tests.ps1` (archivo nuevo, UTF-8 sin BOM), como dice el Test Plan de `design.md`: `. "$PSScriptRoot/apoyo.ps1"`, `# test-plan: agy-permisos-del-workflow/<ID>` arriba de cada `Probar`, reglas `regex:` evaluadas con `[regex]::IsMatch($linea, '^(?:' + $patron + ')$')`, saltos de línea normalizados a `\n`. Comando: `pwsh -NoProfile -File tests/agy-permisos-del-workflow.Tests.ps1`. Verificación: salida en rojo pegada; S01 a S04 y S08 a S13 fallan con la plantilla y la documentación actuales (S05 puede pasar de entrada porque la plantilla actual ya no tiene rutas: anotarlo).
  Evidencia: commit `7fe62ff`. En esta sesión no hay `pwsh`, así que el rojo se comprobó con una copia en Python de las mismas aserciones contra la plantilla vieja: S01, S02, S03, S04, S10, S11 y S12 en rojo; S05 y S13 en verde de entrada (la plantilla vieja no tenía rutas ni `ask`); S08 y S09 en rojo (el README no tenía las subsecciones). El archivo no tiene BOM (`23 20 74`).

## 3. Implementación

- [x] 3.1 En `templates/antigravity/settings.json`: reemplazar el contenido por el bloque JSON de D6 de `design.md`, tal cual (UTF-8 sin BOM, LF, 2 espacios). Commit: `feat: permisos del workflow en la plantilla de Antigravity`, con `Spec-ID: agy-permisos-del-workflow`. Verificación: S01 a S05 y S10 a S13 en verde, y `statusline-instalable/S24` en verde.
  Evidencia: commit `6972036`, plantilla igual al JSON de D6 (60 reglas en `allow`, 34 en `deny`, `ask` vacío), LF, sin BOM (`7b 0a 20`); S01 a S05 y S10 a S13 en verde con la copia en Python; `statusLine.enabled` sigue en `true` (S24).
- [x] 3.2 En `templates/antigravity/README.md`: aplicar D7 (sección "Baseline de permisos del Agente", subsecciones "Actualizar una máquina que ya tiene settings.json" y "Sumar el comando de tests de un proyecto", y el bloque "Ojo"). En `README.md` y `docs/modo-de-uso.md`: la línea de D7 en el bloque 2a de Antigravity, sin tocar 2b (Cursor). Commit: `docs: permisos de Antigravity en las guías`, con `Spec-ID: agy-permisos-del-workflow`. Verificación: S08 y S09 en verde, y `statusline-instalable/S26` y `S27` en verde.
  Evidencia: commit `9db448b`; S08, S09, S26 y S27 en verde con la copia en Python.

## 4. Documentos de arquitectura

- [x] 4.1 Crear `docs/adr/0009-permisos-del-agente-por-lista-explicita.md` con el contenido del bloque de código de `## ADR` del design. Verificación: primeros 3 bytes del archivo pegados.
  Evidencia: commit `6d84446`; primeros 3 bytes `23 20 30` (sin BOM).
- [x] 4.2 En `docs/arquitectura/vision.md`: sumar a `## Decisiones vigentes` la línea `- [0009. Permisos del Agente por listas explícitas](../adr/0009-permisos-del-agente-por-lista-explicita.md)` y a `## Hoja de ruta` la línea `- [baja] la fusión de los permisos de Antigravity en un settings.json existente es manual — origen: ADR 0009 — propuesta: que instalar.ps1 la haga con -Permisos cuando se pague #56`. Commit de 4.1 y 4.2: `docs: ADR 0009 y visión`, con `Spec-ID: agy-permisos-del-workflow`. Verificación: diff pegado.
  Evidencia: commit `6d84446`; una línea en `## Decisiones vigentes` (0009) y una en `## Hoja de ruta` ([baja], origen ADR 0009).

## 5. Cierre

- [x] 5.1 Suite completa: `pwsh -NoProfile -File tests/ejecutar.ps1`. Verificación: salida en verde pegada (S01 a S13 y todos los tests de C01 sin modificarlos).
  Evidencia: CI del PR #89 (run 49210252821) sobre `82867b5`: 281 OK y 0 FALLA, que son los 270 vigentes más S01 a S05 y S08 a S13. `generar-plantillas.ps1 -Comprobar` también en verde.
- [x] 5.2 Revisión de seguridad del diff: buscar `C:\Users`, `C:/Users`, `/home/`, `com.termux`, el nombre de la carpeta del usuario, tokens e `Invoke-Expression`/`iex` en las líneas agregadas fuera de `openspec/`, y confirmar que ningún archivo nuevo o modificado empieza con `EF BB BF`. Verificación: salida sin coincidencias y los primeros 3 bytes de cada archivo tocado, pegados.
  Evidencia: búsqueda en las líneas agregadas fuera de `openspec/`: la única coincidencia es la lista de rutas prohibidas de S05 en el test; sin tokens ni `Invoke-Expression`/`iex`. Primeros 3 bytes de cada archivo tocado: ninguno empieza con `EF BB BF`.

## Workflow follow-up

El 2026-12-14 Lautaro pidió mergear antes de probar la plantilla en sus máquinas. Estas dos pruebas se hacen después del merge, al fusionar la plantilla en cada máquina:

- [ ] 5.3 M01 (lo corre el usuario): en la PC con Windows, copiar el `settings.json` actual de agy, fusionar la plantilla como dice "Actualizar una máquina que ya tiene settings.json" de `templates/antigravity/README.md`, reiniciar agy y, en un proyecto con OpenSpec, probar los pasos de M01 del Test Plan (`git status --short`, `git log --oneline -3`, `openspec list` y los tests corren sin preguntar; `git status; git log` pregunta; `git push origin <rama>` y `npx clasp push` no corren). Anotar `agy --version`. Queda `[ ]` hasta que el usuario lo confirme en el verify.
- [ ] 5.4 M02 (lo corre el usuario): verificar que el cambio aplica en un proyecto de prueba en la tablet (Termux), con los pasos de M02 del Test Plan (incluye `echo ok && git status` sin preguntar y que `ask` ya no tenga `command(*)`). Queda `[ ]` hasta que el usuario lo confirme en el verify.
