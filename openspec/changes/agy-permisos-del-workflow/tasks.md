## 1. Caracterización

- [ ] 1.1 C01: correr `pwsh -NoProfile -File tests/ejecutar.ps1` sin tocar nada, antes de modificar `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md` y `docs/modo-de-uso.md`. Verificación: salida en verde pegada.

## 2. Tests primero

- [ ] 2.1 Test primero, S01 a S05 y S08 a S13 en `tests/agy-permisos-del-workflow.Tests.ps1` (archivo nuevo, UTF-8 sin BOM), como dice el Test Plan de `design.md`: `. "$PSScriptRoot/apoyo.ps1"`, `# test-plan: agy-permisos-del-workflow/<ID>` arriba de cada `Probar`, reglas `regex:` evaluadas con `[regex]::IsMatch($linea, '^(?:' + $patron + ')$')`, saltos de línea normalizados a `\n`. Comando: `pwsh -NoProfile -File tests/agy-permisos-del-workflow.Tests.ps1`. Verificación: salida en rojo pegada; S01 a S04 y S08 a S13 fallan con la plantilla y la documentación actuales (S05 puede pasar de entrada porque la plantilla actual ya no tiene rutas: anotarlo).

## 3. Implementación

- [ ] 3.1 En `templates/antigravity/settings.json`: reemplazar el contenido por el bloque JSON de D6 de `design.md`, tal cual (UTF-8 sin BOM, LF, 2 espacios). Commit: `feat: permisos del workflow en la plantilla de Antigravity`, con `Spec-ID: agy-permisos-del-workflow`. Verificación: S01 a S05 y S10 a S13 en verde, y `statusline-instalable/S24` en verde.
- [ ] 3.2 En `templates/antigravity/README.md`: aplicar D7 (sección "Baseline de permisos del Agente", subsecciones "Actualizar una máquina que ya tiene settings.json" y "Sumar el comando de tests de un proyecto", y el bloque "Ojo"). En `README.md` y `docs/modo-de-uso.md`: la línea de D7 en el bloque 2a de Antigravity, sin tocar 2b (Cursor). Commit: `docs: permisos de Antigravity en las guías`, con `Spec-ID: agy-permisos-del-workflow`. Verificación: S08 y S09 en verde, y `statusline-instalable/S26` y `S27` en verde.

## 4. Documentos de arquitectura

- [ ] 4.1 Crear `docs/adr/0009-permisos-del-agente-por-lista-explicita.md` con el contenido del bloque de código de `## ADR` del design. Verificación: primeros 3 bytes del archivo pegados.
- [ ] 4.2 En `docs/arquitectura/vision.md`: sumar a `## Decisiones vigentes` la línea `- [0009. Permisos del Agente por listas explícitas](../adr/0009-permisos-del-agente-por-lista-explicita.md)` y a `## Hoja de ruta` la línea `- [baja] la fusión de los permisos de Antigravity en un settings.json existente es manual — origen: ADR 0009 — propuesta: que instalar.ps1 la haga con -Permisos cuando se pague #56`. Commit de 4.1 y 4.2: `docs: ADR 0009 y visión`, con `Spec-ID: agy-permisos-del-workflow`. Verificación: diff pegado.

## 5. Cierre

- [ ] 5.1 Suite completa: `pwsh -NoProfile -File tests/ejecutar.ps1`. Verificación: salida en verde pegada (S01 a S13 y todos los tests de C01 sin modificarlos).
- [ ] 5.2 Revisión de seguridad del diff: buscar `C:\Users`, `C:/Users`, `/home/`, `com.termux`, el nombre de la carpeta del usuario, tokens e `Invoke-Expression`/`iex` en las líneas agregadas fuera de `openspec/`, y confirmar que ningún archivo nuevo o modificado empieza con `EF BB BF`. Verificación: salida sin coincidencias y los primeros 3 bytes de cada archivo tocado, pegados.
- [ ] 5.3 M01 (lo corre el usuario): en la PC con Windows, copiar el `settings.json` actual de agy, fusionar la plantilla como dice "Actualizar una máquina que ya tiene settings.json" de `templates/antigravity/README.md`, reiniciar agy y, en un proyecto con OpenSpec, probar los pasos de M01 del Test Plan (`git status --short`, `git log --oneline -3`, `openspec list` y los tests corren sin preguntar; `git status; git log` pregunta; `git push origin <rama>` y `npx clasp push` no corren). Anotar `agy --version`. Queda `[ ]` hasta que el usuario lo confirme en el verify.
- [ ] 5.4 M02 (lo corre el usuario): verificar que el cambio aplica en un proyecto de prueba en la tablet (Termux), con los pasos de M02 del Test Plan (incluye `echo ok && git status` sin preguntar y que `ask` ya no tenga `command(*)`). Queda `[ ]` hasta que el usuario lo confirme en el verify.
