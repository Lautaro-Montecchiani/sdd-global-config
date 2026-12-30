# Design

## Context

Medido el 30/12/2026 en el vault: `context.md` pesa 46 KB en `sdd-global-config` (150 líneas), 58 KB en `toyota-yacopini-web` (317) y 220 KB en `selenium_scraper` (1178). Las líneas son muy largas: un tope solo de líneas no alcanza.

Al iniciar sesión, `.claude/CLAUDE.md` pide `_index.md`, `arquitectura.md` y las últimas 3 notas de `archive\`; la tabla "Cuándo actuar" suma `context.md`. Las skills hacen `git -C $vault add -A` después de escribir. `projects/*/apply/` está en el `.gitignore` del vault "porque puede traer datos sensibles", y hay notas viejas que nadie revisó.

## Goals / Non-Goals

**Goals:** leer en un solo lugar, que sea corto, y tener la evidencia del apply en cualquier máquina.

**Non-Goals:** los de `proposal.md`.

## Decisions

### D1. `context.md` es la entrada y las notas son el detalle
No se unen. `context.md` responde "dónde estamos" y se reescribe; las notas responden "qué se decidió y por qué" y no cambian. Unirlos obligaría a leer todo el historial en cada sesión. El vínculo entre los dos es el enlace.

En "Al iniciar cada sesión", punto 3, y en la fila "Inicio de sesión" de la tabla: leer `context.md` y `arquitectura.md` si existe; "Las notas de `decisions\` y `archive\` se abren solo si `context.md` las enlaza y la tarea las necesita". Se quitan las lecturas de `_index.md` y de las últimas 3 notas.

### D2. Formato y límite en un solo lugar
`### Formato de context.md` de `.claude/CLAUDE.md` suma: máximo 80 líneas y 8 KB; `## Estado actual` sin cadenas de "Antes:"; `## Decisiones recientes` con los últimos 3 cierres, uno por línea con su enlace; `## Contexto activo` con pendientes y avisos vigentes. Las cuatro skills remiten a esa sección y dejan de decir "Keep the last 2-3 relevant decisions" o equivalentes.

### D3. Acortar sin perder
Cuando el archivo que se va a escribir supera 80 líneas u 8 KB: copiarlo entero a `archive\AAAA-MM-DD-contexto-anterior.md` (si ya existe, agregar al final), enlazarlo en `_index.md`, y escribir el nuevo con lo vigente. También va en la sección de formato.

### D4. `git add -f` de una nota, sin tocar el `.gitignore`
El verify, después de contrastar la evidencia, revisa la nota (credenciales con los patrones de la puerta de integración, y datos personales) y corre `git -C $vault add -f "projects/<proyecto>/apply/<nota>"`.

Descartado: quitar `apply/` del `.gitignore`, como proponía el issue. Las skills usan `git add -A` y subirían todas las notas viejas sin revisar. El criterio del issue se cumple igual: la nota queda versionada.

### D5. Regla 7 del Agente
"NO hagas commit ni push de él (la carpeta está en el `.gitignore` del vault)" pasa a "NO hagas commit ni push de él: Claude lo revisa y lo sube en el verify". El resto no cambia.

### D6. Guías
- `README.md`: `context.md` vive en el vault, no en el repo del proyecto; otra máquina lo lee con el vault clonado y `git pull`. No confundirlo con el campo `context:` de `openspec/config.yaml`, que sí está en el repo.
- `docs/modo-de-uso.md` y `docs/workflow.md`: lectura al inicio, `apply\` y la nota subida por el verify.

## Risks / Trade-offs

- [Un aviso importante queda solo en la copia] → D3 pide conservar los pendientes vigentes, y la copia está enlazada.
- [El verify se corre en otra máquina antes de que la nota se suba] → sigue dando CRITICAL "sin resumen del apply": el primer verify va en la máquina del apply.
- [Una nota ya subida se modifica después] → `git add -A` la incluye; el verify la vuelve a revisar en cada corrida.
- [Dos personas escriben `context.md` a la vez] → sin cambios respecto de hoy; un archivo corto da conflictos más chicos.

## Impacto en proyectos existentes

- El primer propose, verify o cierre en cada proyecto acorta su `context.md` y deja la copia.
- Las notas de `apply\` viejas quedan como están, solo en cada máquina.
- Hace falta `git pull` e `instalar.ps1` en cada máquina, y sincronizar los proyectos por la regla 7.

## Impacto en el sistema

- **Componentes afectados:** el vault de todos los proyectos y las skills de propose, verify, archive y ODD.
- **Atributos de calidad:** mantenibilidad (alta): el formato queda en un solo lugar — Verificación: S04.
- **Decisiones de arquitectura:** ninguna.
- **Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/contexto-corto-y-apply-versionado.Tests.ps1` | `tests/` |

## Security Layer

Tipo de proyecto: `tooling`.

- La nota se revisa antes de subirla y nunca se muestra el valor sensible — Verificación: S07 y S08
- No se suben otras notas de `apply\` — Verificación: S07
- Sin rutas personales en reglas y skills — Verificación: revisión del diff: sin `C:\Users\` ni `C:\TPA`

## Test Plan

- Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`
- Durante el apply se corren solo los archivos afectados; la suite completa, una vez al final, porque cambian reglas y skills que leen muchos tests.
- Los tests leen el texto en su sección. S07 además prueba en un repo temporal que `git add -f` de una nota ignorada agrega solo esa.
- Cada test lleva el marcador `test-plan: contexto-corto-y-apply-versionado/<ID>`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Una sola entrada al contexto / Inicio de sesión | auto | `tests/contexto-corto-y-apply-versionado.Tests.ps1` |
| S02 | Una sola entrada al contexto / Otra máquina | auto | ídem |
| S03 | Tamaño de context.md / Cierre número cuatro | auto | ídem |
| S04 | Tamaño de context.md / Skills que escriben el contexto | auto | ídem |
| S05 | Acortar sin perder información / Contexto de 220 KB | auto | ídem |
| S06 | Acortar sin perder información / Copia del mismo día | auto | ídem |
| S07 | Notas de apply versionadas / Nota limpia | auto | ídem |
| S08 | Notas de apply versionadas / Nota con un dato sensible | auto | ídem |
| S09 | El vault documenta la carpeta de resúmenes del apply / Carpeta documentada y Estructura del vault en el CLAUDE.md | auto | ídem |
| S10 | Cierre en el vault de Obsidian / El inicio de sesión lee la nota | auto | ídem |
| S11 | Cierre en el vault de Obsidian / los demás escenarios, que no cambian | auto: los cubre C02 | `tests/clasificacion-odd.Tests.ps1` |
| M01 | Acortar un contexto real y subir la nota | manual: la corre Claude en el verify, porque escribe en el vault; pasos en la tarea 4.2 | — |

Caracterización:

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/claude-md-liviano.Tests.ps1` y `tests/srs-en-rama-del-change.Tests.ps1` (sin modificar) | Secciones del vault y fila del archive en la tabla | Ninguno |
| C02 | `tests/clasificacion-odd.Tests.ps1` (sin modificar) | Skill de ODD | Ninguno; S04 y S10 cubren el agregado |
| C03 | `tests/generar-plantillas.Tests.ps1` (sin modificar) | Generación de la regla 7 | Ninguno; S09 cubre el texto nuevo |

Si un test existente fija un texto que este diseño cambia, frenar y avisar: no aflojarlo.

## Open Questions

Ninguna.
