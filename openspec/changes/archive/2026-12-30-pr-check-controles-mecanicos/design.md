# Design

## Context

`pr-check.yml` tiene cuatro pasos con `actions/github-script` y no baja el código: ve nombres de archivos, no contenido. Se distribuye con `sincronizar-proyecto.ps1`. `plantillas.yml`, propio de este repo, ya usa `actions/checkout@v4` y PowerShell en `ubuntu-latest`.

Revisado el 29/12/2026: ninguno de los últimos 60 commits mezcla `openspec/` con código. La primera generación del SRS commitea `openspec/config.yaml` junto con `docs/`, y `tests/apoyo.ps1` ya tiene BOM: los controles tienen que admitir los dos casos.

## Goals / Non-Goals

**Goals:** que los controles mecánicos los haga el CI y no el Agente ni el verify, sin frenar PR correctos.

**Non-Goals:** los de `proposal.md`.

## Decisions

### D1. Un paso nuevo en PowerShell, al final del job
Después de los cuatro pasos actuales:
1. `Checkout` con `actions/checkout@v4`, `ref` en el SHA de la cabeza del PR, `fetch-depth: 0` y `persist-credentials: false`.
2. `Check commits and content`, con `shell: pwsh` y `env:` `BASE_SHA` y `HEAD_SHA`, tomados de `github.event.pull_request`.

PowerShell permite que los tests extraigan el bloque `run:` y lo corran en Windows y en el CI. Descartado: bash (en Windows puede resolver a WSL) y la API de GitHub (una consulta por commit y por archivo).

El script junta todos los problemas, los muestra al final y termina con 1 si hay alguno que falla. Cada línea de la salida empieza con texto fijo (`- `), para que un nombre de archivo no se interprete como comando del workflow.

### D2. Rango
- Base de comparación: `git merge-base $BASE_SHA $HEAD_SHA`.
- Commits: `git rev-list --no-merges <merge-base>..$HEAD_SHA`.
- Archivos: `git diff --name-status --no-renames --diff-filter=AM <merge-base> $HEAD_SHA`, con `core.quotepath=false` y salida en UTF-8.

### D3. BOM
Se leen los 3 primeros bytes del blob en `HEAD_SHA` y, si el archivo fue modificado, también en la base. Falla solo si aparece en el PR. Los bytes se leen del flujo de `git cat-file blob`, no de texto decodificado. Se excluye `.csv`.

### D4. Commits
- `Spec-ID`: línea `^Spec-ID: \S+` en cualquier parte del mensaje. No se usa `git interpret-trailers`: hay commits válidos con una línea en blanco entre el `Spec-ID` y el coautor.
- No se compara el valor con la rama: una rama puede traer commits de otro change del que depende.
- Mezcla: algún archivo con `(^|/)openspec/` y alguno fuera de esas carpetas y de `docs/` (`(^|/)docs/`). Sirve también si el proyecto está en una subcarpeta del repo.

### D5. Credenciales
Sobre las líneas agregadas de `git diff -U0 --no-color <merge-base> $HEAD_SHA`:

| Tipo | Patrón | Efecto |
|---|---|---|
| Clave privada | `-----BEGIN [A-Z ]*PRIVATE KEY-----` | falla |
| AWS | `\bAKIA[0-9A-Z]{16}\b` | falla |
| GitHub | `\bgh[pousr]_[A-Za-z0-9]{36,}` o `\bgithub_pat_[A-Za-z0-9_]{50,}` | falla |
| Slack | `\bxox[baprs]-[A-Za-z0-9-]{10,}` | falla |
| Google | `\bAIza[0-9A-Za-z_-]{35}` | falla |
| `sk-` | `(?<![A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}` | falla |
| Asignación | `password`, `passwd`, `secret`, `token`, `api_key` o `apikey`, seguido de `=` o `:` y un literal entre comillas de 8 o más caracteres | avisa |

El aviso por asignación no falla porque los tests y los ejemplos usan claves inventadas. Se descartan los marcadores `<…>`, `${…}`, `changeme`, `xxx` y `example`. El verify sigue revisando esos casos con criterio.

Descartado: gitleaks. Cubre más formatos, pero suma una acción de terceros con acceso al código de todos los proyectos y pide licencia en organizaciones. Cada proyecto puede agregarlo en su propio workflow.

### D6. Dependabot
En "Check branch name", antes del control actual: si la rama empieza con `dependabot/`, falla con "Rama de Dependabot: aplicá la actualización en una rama `odd/{nombre}` o `change/{nombre}` y cerrá este PR." El control y el mensaje actuales no cambian.

### D7. Textos de las reglas
- Regla 5, en `templates/fuente/fragmentos/reglas-ejecucion.md`: el final queda "Todo archivo nuevo o modificado va en UTF-8 sin BOM y conserva sus finales de línea: `pr-check.yml` controla el BOM en cada PR."
- Regla 7 de `## Reglas globales`, en `.claude/CLAUDE.md`: la primera oración queda "El CI de cada PR (`pr-check.yml`) controla el nombre de la rama, el formato del título, el `Spec-ID` en el body y en cada commit, que los commits no mezclen `openspec/` con código, que no se agregue BOM y que no haya archivos sensibles por nombre (`.env`, `*.key`, etc.) ni credenciales de formato conocido en el contenido." El resto no cambia.

## Risks / Trade-offs

- [Un token inventado en un test hace fallar el PR] → armarlo por partes en el test, como hacen los de este change.
- [Un formato de credencial que no está en la lista pasa] → el control por nombre y el verify siguen; la lista se amplía con un issue.
- [Un PR abierto con commits viejos sin `Spec-ID` falla al sincronizar el proyecto] → se ve al actualizar; se corrige en ese PR o se mergea antes de sincronizar.
- [El checkout completo tarda en repos grandes] → son segundos en los proyectos actuales.

## Impacto en proyectos existentes

- Nada cambia hasta que cada proyecto se sincroniza. `-Aviso` va a mostrar `pr-check.yml` y las reglas del Agente como atrasados.
- En `newcon-exodo-automation` el archivo está fuera de la raíz y no corre (issue #57 de ese repo).

## Impacto en el sistema

- **Componentes afectados:** el CI de todos los proyectos sincronizados y las reglas del Agente en cada máquina y proyecto.
- **Atributos de calidad:** mantenibilidad (alta): los controles pasan a un solo lugar que se prueba — Verificación: S01 a S11.
- **Decisiones de arquitectura:** ninguna.
- **Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/pr-check-controles-mecanicos.Tests.ps1` | `tests/` |

## Security Layer

Tipo de proyecto: `tooling`.

- No mostrar el valor de una credencial — Verificación: S08 y S09
- No ejecutar código del PR ni armar comandos con sus datos — Verificación: S12
- Permisos de solo lectura y checkout sin credenciales — Verificación: S12
- Los tests no contienen credenciales con formato real en el texto del archivo — Verificación: revisión del diff: los tokens de prueba se arman por partes

## Test Plan

- Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`
- Durante el apply se corren solo los archivos afectados; la suite completa, una vez al final, porque cambian reglas y plantillas que leen muchos tests.
- S01 a S11 extraen el bloque `run:` del paso "Check commits and content" y lo corren con `pwsh` sobre un repo temporal creado con `git init`, con `BASE_SHA` y `HEAD_SHA` en el entorno. Los repos temporales definen `user.name`, `user.email` y `commit.gpgsign=false` con `git -c`, sin tocar la configuración global.
- Cada test lleva el marcador `test-plan: pr-check-controles-mecanicos/<ID>`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | pr-check controla el BOM / Archivo nuevo con BOM | auto | `tests/pr-check-controles-mecanicos.Tests.ps1` |
| S02 | pr-check controla el BOM / BOM que ya estaba | auto | ídem |
| S03 | pr-check controla el BOM / BOM agregado a un archivo existente | auto | ídem |
| S04 | pr-check controla los commits / Commit que mezcla spec y código | auto | ídem |
| S05 | pr-check controla los commits / Commit de spec con documentación | auto | ídem |
| S06 | pr-check controla los commits / Commit sin Spec-ID | auto | ídem |
| S07 | pr-check controla los commits / Merge de la rama principal | auto | ídem |
| S08 | pr-check busca credenciales en el contenido / Token en el código (un caso por cada tipo que falla) | auto | ídem |
| S09 | pr-check busca credenciales en el contenido / Asignación sospechosa | auto | ídem |
| S10 | pr-check busca credenciales en el contenido / Credencial quitada | auto | ídem |
| S11 | pr-check busca credenciales en el contenido / PR sin problemas (con un nombre de archivo con acentos y espacios) | auto | ídem |
| S12 | pr-check no ejecuta código del PR / Paso seguro | auto | ídem |
| S13 | Mensaje para ramas de Dependabot / PR de Dependabot | auto | ídem |
| S14 | El Agente no pega los bytes a mano / Reglas actualizadas | auto | ídem |
| M01 | El control corre en GitHub | manual: la corre Claude en el verify, porque necesita el PR abierto; el check "Validate PR conventions" del PR de este change tiene el paso nuevo en verde | — |

Caracterización:

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/pr-check-mejoras-de-proyectos.Tests.ps1` (sin modificar) | Permisos, patrones por nombre y comentario de origen | Ninguno |
| C02 | `tests/clasificacion-odd.Tests.ps1` (sin modificar) | "Check branch name" acepta `change/` y `odd/` | Ninguno; S13 cubre el agregado |
| C03 | `tests/generar-plantillas.Tests.ps1` (sin modificar) | Las plantillas y el bloque de reglas se generan de la fuente | Ninguno; S14 cubre el texto nuevo |

## Open Questions

Ninguna.
