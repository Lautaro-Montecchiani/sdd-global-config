# Tasks

Las plantillas, los agentes `constructor` y los comandos se generan con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`; no se editan a mano. Los IDs están en el `## Test Plan` del `design.md`.

## 1. Lo que no cambia

- [x] 1.1 Correr en paralelo, sin modificarlos, los archivos de C01 a C04 (`tests/tareas-del-usuario-sin-marcar.Tests.ps1`, `tests/verificacion-por-el-agente.Tests.ps1`, `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/elegir-constructor.Tests.ps1`, `tests/handoff-autonomo.Tests.ps1` y `tests/contexto-corto-y-apply-versionado.Tests.ps1`) y pegar la salida en verde

## 2. Tests primero

- [x] 2.1 Crear `tests/correr-tareas-del-usuario.Tests.ps1` con S01 a S12, terminado con la línea que sale con código 1 si hubo fallas, y pegar la salida en rojo
- [x] 2.2 En `tests/tareas-del-usuario-sin-marcar.Tests.ps1`, cambiar solo S02 y S08 como dice C01 y pegar la salida en rojo de esos dos

## 3. Regla del Agente

- [x] 3.1 En `templates/fuente/fragmentos/reglas-ejecucion.md`, reemplazar el tramo de la regla 1 (D1), y en `templates/fuente/fragmentos/contrato-constructor.md` sumar las capturas (D2). Regenerar. S01 a S04 en verde
- [x] 3.2 Actualizar la copia `.github/copilot-instructions.md` de este repo con `pwsh -NoProfile -File scripts/sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot`. Verificar con el mismo comando y `-Comprobar`

## 4. Verify y modo autónomo

- [x] 4.1 En `skills/openspec-verify-change/SKILL.md`, cambiar las dos viñetas **Tareas del usuario** y las dos de "Review and stage the apply note" (D3) y regenerar. S05 a S08 y S11 en verde
- [x] 4.2 En `skills/openspec-apply-change/SKILL.md`, `## Modo autónomo`, sumar el pedido al lanzar, el freno y el cierre (D4) y regenerar. S09 y S10 en verde

## 5. Documentación

- [x] 5.1 En `.claude/CLAUDE.md`, "Estructura del vault", sumar `capturas\` debajo de `apply\` (D5), y en `README.md` y `docs/modo-de-uso.md` explicar cómo pedirlo. S12 en verde

## 6. Cierre

- [x] 6.1 Correr en paralelo los archivos de C01 a C04 y el nuevo en verde; después, una vez, la suite completa `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [x] 6.2 M01 (verificación en entorno local): Verificar que el cambio aplica en un proyecto de prueba, con las dos corridas del Test Plan en un repo temporal sin remoto y con la nota en una carpeta de ese repo, no en el vault. Pegar el `tasks.md` final, la evidencia de cada corrida y `git status --short` del vault antes y después, que tienen que coincidir, y borrar el repo temporal
