## 1. Caracterización

- [x] 1.1 C01: correr `pwsh -NoProfile -File tests/ejecutar.ps1` sin tocar nada, antes de modificar `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md`, `docs/modo-de-uso.md`, `tests/agy-permisos-del-workflow.Tests.ps1` y `tests/agy-always-proceed.Tests.ps1`. Verificación: pegar la salida en verde. Comprobar también que el resultado de `git show 63dbaaa:templates/antigravity/settings.json` tiene `deny` con reglas (D3); si no, frenar y avisar.

## 2. Tests primero

- [x] 2.1 Test primero, S01, S02, S04 y S05, en `tests/agy-sin-deny.Tests.ps1`. Es un archivo nuevo, en UTF-8 sin BOM, y sigue el patrón de D2:
  - `. "$PSScriptRoot/apoyo.ps1"` al principio;
  - las funciones `Leer-Normalizado` y `Leer-Plantilla` copiadas;
  - `# test-plan: agy-sin-deny/<ID>` arriba de cada `Probar`;
  - los textos exactos de la fila de cada ID en el Test Plan de `design.md`;
  - `if ($script:HayFallas) { exit 1 }` al final.

  Comando: `pwsh -NoProfile -File tests/agy-sin-deny.Tests.ps1`. Verificación: pegar la salida en rojo. S01, S04 y S05 tienen que fallar con la plantilla y las guías actuales; S02 pasa desde el principio, porque fija la allowlist que no cambia.
- [x] 2.2 Cambio intencional de C01, en el mismo commit que 2.1:
  - en `tests/agy-permisos-del-workflow.Tests.ps1`, borrar los bloques `Probar` de S10, S11 y S12, con su comentario `# test-plan:`;
  - en `tests/agy-always-proceed.Tests.ps1`, borrar los bloques de S03 y S04;
  - en los dos archivos, borrar las funciones de ayuda que quedan sin uso, solo si ningún `Probar` restante las llama (D2).

  No se toca ningún otro `Probar`. Commit: `test: plantilla de Antigravity sin deny`, con `Spec-ID: agy-sin-deny`. Verificación: pegar el diff de los dos archivos, que solo tiene que tener esas líneas borradas.

## 3. Implementación

- [x] 3.1 En `templates/antigravity/settings.json`, reemplazar la lista `deny` por `"deny": []` (D1). El resto del archivo no cambia: UTF-8 sin BOM, LF y 2 espacios. Commit: `feat: plantilla de Antigravity sin bloqueos`, con `Spec-ID: agy-sin-deny`. Verificación:
  - S01 y S02 en verde;
  - `agy-permisos-del-workflow` S03 a S05, S08, S09 y S13 en verde;
  - `agy-always-proceed` S01, S02 y S05 en verde.
- [x] 3.2 Aplicar D3, con los textos tal cual:
  - `templates/antigravity/README.md`: la primera viñeta, la viñeta de `deny`, la línea del placeholder, el paso 5 de "Actualizar una máquina que ya tiene settings.json" (con la renumeración) y el bloque "Ojo";
  - `README.md` (línea 63) y `docs/modo-de-uso.md` (línea 133): la primera oración.

  Commit: `docs: guías de Antigravity sin deny`, con `Spec-ID: agy-sin-deny`. Verificación:
  - S04 y S05 en verde;
  - `agy-permisos-del-workflow` S08 y S09, y `statusline-instalable` S26 y S27, en verde.

## 4. Documentos de arquitectura

- [x] 4.1 Crear `docs/adr/0011-agente-sin-bloqueos-tecnicos.md` con el contenido del bloque de código de `## ADR` del design. Verificación: pegar los primeros 3 bytes del archivo.
- [x] 4.2 En `docs/adr/0010-agente-sin-preguntas-con-bloqueos.md`, cambiar `Estado: aceptada` por `Estado: reemplazada por 0011`. Verificación: pegar el diff.
- [x] 4.3 En `docs/arquitectura/vision.md`:
  - en `## Decisiones vigentes`, reemplazar la línea del 0010 por `- [0011. Agente sin bloqueos técnicos](../adr/0011-agente-sin-bloqueos-tecnicos.md)`;
  - en `## Hoja de ruta`, reemplazar la línea `- [media] con always-proceed, deny se esquiva…` por `- [media] el Agente no tiene bloqueos técnicos: push, deploys, merge, cambio de cuenta de gh y lectura de credenciales dependen solo de las reglas del Agente y del verify — origen: ADR 0011 — propuesta: volver a la plantilla del ADR 0010 si el Agente hace alguna de esas cosas sin pedido`;
  - en la línea de la fusión manual de permisos, cambiar `origen: ADR 0010` por `origen: ADR 0011`.

  Commit de 4.1 a 4.3: `docs: ADR 0011 y visión`, con `Spec-ID: agy-sin-deny`. Verificación: pegar el diff.

## 5. Cierre

- [x] 5.1 Suite completa: `pwsh -NoProfile -File tests/ejecutar.ps1`. Verificación: pegar la salida en verde, con S01, S02, S04 y S05 y los tests vigentes de S03, S06 y S07.
- [x] 5.2 Revisión de seguridad del diff. En las líneas agregadas fuera de `openspec/`, buscar:
  - `C:\Users`, `C:/Users`, `/home/` y `com.termux`;
  - el nombre de la carpeta del usuario;
  - tokens;
  - `Invoke-Expression` e `iex`.

  Confirmar también que `templates/fuente/fragmentos/reglas-ejecucion.md` no cambió y que ningún archivo nuevo o modificado empieza con `EF BB BF`. Verificación: pegar la salida sin coincidencias y los primeros 3 bytes de cada archivo tocado.
- [x] 5.3 M01 (lo corre el usuario): verificar que el cambio aplica en un proyecto de prueba. En la PC con Windows, `~/.gemini/antigravity-cli/settings.json` ya tiene `deny` vacío desde el 18/12/2026. Reiniciar agy y, en un proyecto de prueba, pedirle `git push --dry-run` y `cat .env.example`: tienen que correr sin preguntar y sin bloqueo. Anotar `agy --version`. No usar un push real ni un `.env` con credenciales. Queda `[ ]` hasta que el usuario lo confirme en el verify.

  Evidencia aportada por el usuario en el verify #2 (18/12/2026): a su pedido y con su monitoreo, agy 1.6.0 corrió en una sesión nueva (`agy --no-server -p`) `git push --dry-run origin master` ("Everything up-to-date") y `cat backend/.env.example` (salida completa, código 0), sin preguntar ni bloquear.
