# Tasks

## 1. Lo que no cambia

- [x] 1.1 Correr sin modificarlos `tests/pr-check-mejoras-de-proyectos.Tests.ps1` (C01), `tests/clasificacion-odd.Tests.ps1` (C02) y `tests/generar-plantillas.Tests.ps1` (C03), y pegar la salida en verde antes de tocar `.github/workflows/pr-check.yml` y `templates/fuente/`

## 2. Tests primero

- [x] 2.1 Crear `tests/pr-check-controles-mecanicos.Tests.ps1` con S01 a S14 y pegar la salida en rojo. Si falta el paso "Check commits and content", cada test que lo usa tiene que fallar, no saltearse

## 3. Implementación

- [x] 3.1 En `.github/workflows/pr-check.yml`, agregar los pasos `Checkout` y `Check commits and content` (D1 y D2) con los controles de BOM (D3), commits (D4) y credenciales (D5). S01 a S12 en verde
- [x] 3.2 En `.github/workflows/pr-check.yml`, paso "Check branch name", agregar el mensaje para `dependabot/` (D6). S13 en verde
- [x] 3.3 En `templates/fuente/fragmentos/reglas-ejecucion.md`, cambiar el final de la regla 5 (D7) y regenerar con `pwsh -NoProfile -File scripts/generar-plantillas.ps1`
- [x] 3.4 En `.claude/CLAUDE.md`, cambiar la primera oración de la regla 7 de `## Reglas globales` (D7). S14 en verde
- [x] 3.5 Actualizar en este repo la copia `.github/copilot-instructions.md` con `pwsh -NoProfile -File scripts/sincronizar-proyecto.ps1 -Proyecto . -Agentes copilot`

## 4. Cierre

- [x] 4.1 Correr C01, C02 y C03 y el archivo nuevo en verde; después la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 M01, la corre Claude en el verify y el Agente la deja `[ ]`: comprobar en GitHub que el paso "Check commits and content" corrió en verde en el PR de este change y que `.github/workflows/pr-check.yml` es el que se ejecutó

## Corrección del verify 1

- [x] C1.1 En `tests/pr-check-controles-mecanicos.Tests.ps1`, quitar el BOM (el archivo empieza con `EF BB BF`) y comprobar que los demás archivos tocados no lo tienen
- [x] C1.2 En `tests/pr-check-controles-mecanicos.Tests.ps1`, test primero y en rojo: sumar a S08 dos casos con un token de GitHub en una línea agregada que empieza con `++` (`++ <token>` y `++ b/otro.py <token>`); tiene que fallar, nombrar `src/cliente.py` y el número de línea correcto. Sumar a S08 un caso con el token en la línea siguiente a una que empieza con `++`, para fijar que la numeración no se corre
- [x] C1.3 En `tests/pr-check-controles-mecanicos.Tests.ps1`, test primero y en rojo: sumar a S11 un caso en el que un comando de `git` falla después del `merge-base` (por ejemplo, borrando del repo temporal el objeto de un archivo agregado); el control tiene que terminar con código distinto de 0
- [x] C1.4 En `.github/workflows/pr-check.yml`, paso "Check commits and content": leer los encabezados `+++` solo fuera de un bloque `@@`, usando la cantidad de líneas que declara el `@@`, de modo que dentro del bloque toda línea que empieza con `+` se revise y se cuente. Agregar `--no-ext-diff --no-textconv` al `git diff` del contenido
- [x] C1.5 En `.github/workflows/pr-check.yml`, mismo paso: comprobar el código de salida de cada comando de `git`, incluido `git cat-file`, y terminar con error si alguno falla. Un archivo de menos de 3 bytes no es un error. Las entradas que no son archivos (submódulos) se saltean
- [x] C1.6 En `tests/pr-check-controles-mecanicos.Tests.ps1`, acotar S13 al paso "Check branch name" y S14 a la línea de la regla 7 de `## Reglas globales`, en lugar de buscar en todo el archivo
- [x] C1.7 Correr `tests/pr-check-controles-mecanicos.Tests.ps1`, C01 y C02 en verde y después la suite completa una vez, y agregar la evidencia al final de la nota de `apply\`
