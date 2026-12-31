# SDD Global Config

Repositorio de configuración global del workflow SDD Híbrido — Claude (arquitecto) + Agente (constructor).

## Qué contiene

| Archivo / Carpeta | Propósito |
|---|---|
| `.claude/CLAUDE.md` | Reglas globales de Claude — copia versionada, se instala en `~/.claude/CLAUDE.md` |
| `scripts/` | Scripts de PowerShell 7 para generar plantillas (`generar-plantillas.ps1`), instalar en la máquina (`instalar.ps1`) y sincronizar proyectos (`sincronizar-proyecto.ps1`) |
| `templates/` | Plantillas de instrucciones y configuración por agente (`templates/comun/AGENTS.md`, `templates/copilot/copilot-instructions.md` y `templates/cursor/sdd-workflow.mdc` por proyecto; `templates/antigravity/GEMINI.md` y `templates/antigravity/settings.json` por máquina) y el comando `/odd-apply` del Agente (`templates/antigravity/skills/odd-apply/` por máquina; `templates/cursor/commands/odd-apply.md` y `templates/copilot/prompts/odd-apply.prompt.md` por proyecto) |
| `templates/fuente/` | Fuente única de las reglas del Agente (fragmentos compartidos y esqueletos por plantilla), de los comandos de Claude (`comandos/`) y de los comandos del Agente (`comandos-agente/`) |
| `tests/` | Tests automáticos de los scripts (ejecutados con PowerShell 7) |
| `skills/openspec-apply-change/` | Apply: Claude anuncia handoff al Agente, no escribe código |
| `skills/openspec-propose/` | Propose: lee context.md, escribe decisions/, crea branch |
| `skills/openspec-archive-change/` | Archive: escribe en archive/, actualiza context.md |
| `skills/openspec-verify-change/` | Verify: valida implementación vs specs |
| `skills/openspec-explore/` | Explore: modo de pensamiento; lee context.md del vault (solo lectura) |
| `skills/odd-change/` | Flujo ODD: inicio (`/odd`), verify (`/odd:verify`) y cierre en el vault (`/odd:close`) |
| `skills/srs-generate/` | Genera/actualiza `docs/srs.md` con estructura ISO/IEC/IEEE |
| `skills/arquitectura/` | `/arquitectura`: diagnostica la arquitectura de un proyecto existente y recomienda un nivel |
| `skills/ficha/` | `/ficha`: completa la ficha del proyecto en `openspec/config.yaml` sin reescribir lo existente |
| `.claude/commands/opsx/` | Comandos `/opsx:*` (explore, propose, apply, verify, archive): se ejecutan en Claude Code y se instalan en `~/.claude/commands/opsx/`; se generan desde las skills con `pwsh scripts/generar-plantillas.ps1` y no se editan a mano |
| `.claude/commands/odd/` | Comandos `/odd:*` (`start`, `verify`, `close` y `odd.md` para `/odd` directo); se instalan en `~/.claude/commands/`; se generan desde las skills con `pwsh scripts/generar-plantillas.ps1` y no se editan a mano |
| `skills/issue-creation/` | Issue-first: crea issue antes del propose |
| `skills/branch-pr/` | Valida commits y abre PR con formato correcto |
| `.github/workflows/pr-check.yml` | GitHub Action: valida branch, título, Spec-ID y secrets |
| `CONTRIBUTING.md` | Guía de contribución completa |
| `docs/workflow.md` | Referencia del flujo completo |
| `docs/modo-de-uso.md` | Guía paso a paso para usuarios |

## Setup (una sola vez por máquina)

### 1. Pasos comunes (Claude y herramientas)

```powershell
# 1. Clonar el repo
git clone <url> sdd-global-config
cd sdd-global-config

# 2. Desactivar la telemetría de OpenSpec (máquinas de la empresa no envían datos a terceros)
openspec config set telemetry.enabled false
openspec config get telemetry.enabled   # debe devolver false

# 3. Instalar reglas globales de Claude, skills, comandos, barra de estado, GEMINI.md y espejo del vault
#    (usar -Simular primero para ver lo que haría sin escribir nada)
pwsh scripts\instalar.ps1 -Simular
pwsh scripts\instalar.ps1
```

**Reglas en este repo.** `.claude/settings.json` excluye `.claude/CLAUDE.md` con `claudeMdExcludes`, así Claude Code carga las reglas una sola vez: las instaladas por `instalar.ps1` (el espejo del vault). Por eso el clon tiene que estar en una carpeta `sdd-global-config`; con otro nombre el patrón no coincide y las reglas se cargan dos veces. Para probar con Claude reglas editadas en una rama, corré `pwsh scripts\instalar.ps1` desde esa rama.

**Compactación automática.** `scripts/instalar.ps1` deja la compactación automática apagada en Claude Code (`autoCompactEnabled: false` en `~/.claude/settings.json`, quitando el umbral anterior si existía) y al 40% en Antigravity CLI (variable de entorno de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE=40%` si existe `~/.gemini/antigravity-cli/`). En Claude Code conviene usar `/clear` al cambiar de tema o `/compact` para seguir en el mismo chat. El umbral de agy se cambia en un solo lugar: `scripts/compactacion.ps1`. Después de correr `instalar.ps1`, hay que reiniciar Claude Code y agy para que tomen la configuración. La variable de proceso `SDD_ENTORNO_USUARIO_ARCHIVO` es solo para aislar los tests y no se usa fuera de `tests/ejecutar.ps1`.

Java 11+ es opcional y solo hace falta para que `srs-generate` renderice los diagramas de caso de uso a SVG. Sin Java, el SRS sale en "borrador" con links a los `.puml`.

Seguí a continuación **solo el bloque del agente que uses** (Antigravity, Cursor o Copilot):

### 2a. Si usás Antigravity como Agente

`templates\antigravity\GEMINI.md` se instala automáticamente en `~/.gemini/GEMINI.md` con `scripts\instalar.ps1` si la carpeta `~/.gemini` existe en la máquina.

La plantilla trae los permisos del workflow: con `toolPermission` en `always-proceed` y `deny` vacío, el Agente corre todo sin preguntar y sin bloqueos. En una máquina que ya tiene `settings.json`, seguí "Actualizar una máquina que ya tiene settings.json" de `templates/antigravity/README.md`.

```powershell
# Instalar la baseline de permisos del CLI del Agente
# Si ya existe un settings.json NO se sobrescribe: fusionar a mano con la plantilla.
# Luego completar en settings.json el placeholder de trustedWorkspaces (ver templates\antigravity\README.md).
# La barra de estado la instala scripts\instalar.ps1 (Claude Code, Antigravity CLI y Copilot CLI si están instalados; respeta una barra propia).
$ag = "$env:USERPROFILE\.gemini\antigravity-cli"
New-Item -ItemType Directory -Force $ag | Out-Null
if (-not (Test-Path "$ag\settings.json")) { cp templates\antigravity\settings.json "$ag\settings.json" }
```

### 2b. Si usás Cursor como Agente

Cursor administra los permisos de ejecución de comandos desde la configuración del propio IDE (Settings > Features > Terminal / Auto-run commands).

Configurar una allowlist de ejecución automática con los comandos del workflow:
- `git status`
- `git diff`
- `git branch`
- `git restore`
- `openspec`

> [!WARNING]
> **Advertencia sobre shells:** Agregar `powershell` o `cmd.exe` a la allowlist equivale a permitir que el Agente ejecute cualquier comando sin confirmación. Por seguridad, no incluyas shells en la lista de comandos automáticos.

### 2c. Si usás Copilot como Agente

Copilot no necesita nada por máquina: sus reglas (`.github/copilot-instructions.md`) y el prompt `/odd-apply` (`.github/prompts/odd-apply.prompt.md`) se copian en cada proyecto con `scripts\sincronizar-proyecto.ps1 -Agentes copilot` (ver "Sumar un proyecto al workflow").

### 3. Pasos comunes finales (Vault y entorno)

```powershell
# 6. Clonar tu vault de Obsidian (memoria persistente del workflow), o crear uno nuevo si no existe
git clone <url-de-tu-vault> "<ruta-de-tu-vault>"   # o New-Item + git init si es nuevo

# 7. Declarar variables de entorno en el perfil de PowerShell ($PROFILE)
# $env:OBSIDIAN_VAULT  = "<ruta-de-tu-vault>"           # la misma ruta donde clonaste o creaste el vault
# $env:SDD_CONFIG_REPO = "C:\ruta\a\sdd-global-config"  # dónde quedó clonado este repo
```

Las rutas viven en `$env:OBSIDIAN_VAULT` y `$env:SDD_CONFIG_REPO` — el repo no hardcodea rutas y funciona en cualquier equipo.

El vault contiene la memoria persistente del workflow (`projects/<proyecto>/context.md`, `decisions/`, `archive/`). `context.md` vive en el vault, no en el repo del proyecto (no confundirlo con el campo `context:` de `openspec/config.yaml`, que sí está en el repo); otra máquina lo lee con el vault clonado y `git pull`. Además, contiene la carpeta `projects/<proyecto>/apply/`, donde el Agente guarda una copia completa del resumen del apply con su evidencia: `projects/*/apply/` sigue en el `.gitignore` del vault, y en `/opsx:verify` Claude revisa la nota del change y sube solo esa.

**Sincronización continua:** la fuente de las reglas es `.claude/CLAUDE.md` de este repo. Todo cambio de reglas pasa por un change, su PR y el CI. Después del merge se corre `pwsh scripts/instalar.ps1` en cada máquina, que actualiza el espejo del vault (`$vault\_global\reglas-globales.md`) y `~/.claude/CLAUDE.md`. El encabezado del espejo lleva la huella `instalacion:` de las skills, los comandos y los archivos de Antigravity, así un change que toca solo skills también llega a las otras máquinas con el pull del vault. Si `instalar.ps1 -Comprobar` muestra `repo atrasado`, otra máquina instaló algo nuevo: corré `git pull` en el repo y `pwsh scripts/instalar.ps1`.

## Sumar un proyecto al workflow

```powershell
# Desde la raíz del proyecto nuevo. Iniciar OpenSpec SOLO con el Agente (elegir según el agente del equipo:
# openspec init --tools antigravity   # si el constructor es Antigravity
# openspec init --tools cursor        # si el constructor es Cursor
# No incluir claude en --tools: con claude, init genera copias locales por
# defecto de los comandos y skills que pisan a las globales de ~/.claude.
openspec init --tools antigravity
# o bien:
# openspec init --tools cursor

# Comprobar la instalación según el agente:
# ls .agents\skills\openspec-apply-change\   # si usás Antigravity (debe mostrar SKILL.md)
# ls .cursor\commands\opsx-apply.md          # si usás Cursor

# Sincronizar las reglas del Agente y el workflow de CI en el proyecto:
# -Agentes acepta: cursor, copilot, comun (o combinaciones separadas por coma).
# -PrCheck copia pr-check.yml a .github/workflows/ si no existe.
pwsh "$env:SDD_CONFIG_REPO\scripts\sincronizar-proyecto.ps1" -Proyecto . -Agentes cursor -PrCheck
```

Claude (`~/.claude/CLAUDE.md`) y el Agente Antigravity (`~/.gemini/GEMINI.md`) cargan su configuración global en todas las sesiones: no requieren nada por proyecto. Para Cursor, Copilot u otros agentes, se sincronizan las plantillas correspondientes (`.cursor/rules/sdd-workflow.mdc`, `.github/copilot-instructions.md`, `AGENTS.md`) con `scripts\sincronizar-proyecto.ps1`. Al actualizar un proyecto existente o las reglas globales, correr `scripts\sincronizar-proyecto.ps1 -Proyecto <ruta> -Agentes <agentes>` para sincronizar los archivos conservando lo que el proyecto haya agregado debajo de `## Propio del proyecto`, y actualizar `GEMINI.md` en cada máquina corriendo `scripts\instalar.ps1`.

El modo `-Aviso` (`pwsh "$env:SDD_CONFIG_REPO\scripts\sincronizar-proyecto.ps1" -Proyecto . -Aviso`) controla en modo solo lectura si los archivos del Agente que ya existen en el proyecto están al día con las plantillas del repositorio global. No escribe archivos ni pide los que no existan; Claude lo corre automáticamente al iniciar cada sesión en el proyecto. Si detecta archivos atrasados, indica el comando para actualizarlos; si detecta archivos bloqueados por contenido propio sin marcar, indica mover ese contenido debajo de `## Propio del proyecto` y volver a sincronizar. Recordá que `pr-check.yml` va en la raíz del repo git porque GitHub no lo ejecuta desde una subcarpeta; si está en una subcarpeta, el script avisa sin moverlo.

**Sincronizar varios proyectos.** Para poner al día varios proyectos: (1) detectá los atrasados corriendo `-Aviso` en cada uno; (2) en cada atrasado, corré primero con `-Simular`; (3) pasá en `-Agentes` solo los agentes que el proyecto ya usa (`comun` si tiene `AGENTS.md`, `copilot` si tiene `.github/copilot-instructions.md`, `cursor` si tiene `.cursor/`), así no se crean archivos que el proyecto no usa; (4) no sincronices si alguno de los archivos a reemplazar tiene cambios sin commitear; (5) el script no commitea: los cambios quedan en el árbol de trabajo y se commitean en la rama que corresponda.

**Mejoras a archivos generados.** Los archivos que copia `sincronizar-proyecto.ps1` no se mejoran en el proyecto. Si la mejora sirve para todos, abrí un issue en `sdd-global-config`. Si es propia del proyecto, ponela debajo de `## Propio del proyecto` en los `.md`, o en otro workflow en el caso de `pr-check.yml` (por ejemplo, `.github/workflows/proyecto.yml`), y sincronizá con `-Forzar`.

Para que un proyecto existente pueda usar el flujo ODD, es necesario correr `scripts\sincronizar-proyecto.ps1` en el proyecto para incorporar la sección `## Handoff ODD` en las reglas del Agente y actualizar `pr-check.yml` para aceptar branches `odd/*`. El Agente implementa un ODD con `/odd-apply <nombre>`: en Antigravity es una skill que `scripts\instalar.ps1` instala en `~/.gemini/skills/odd-apply/` (una vez por máquina); en Cursor y Copilot es un comando que `scripts\sincronizar-proyecto.ps1` copia en el proyecto (`.cursor/commands/odd-apply.md` y `.github/prompts/odd-apply.prompt.md`). Cada proyecto declara `## Arquitectura` en su `context:` de `openspec/config.yaml`, y la estructura sugerida está en el `CLAUDE.md` global. La arquitectura se clasifica con una escalera de niveles progresivos (0 a 3); la skill `/arquitectura` permite diagnosticar un proyecto existente y recomendar un nivel, complementada por la guía de estudio en `docs/guia-arquitecturas.md`. Cada proyecto puede declarar además su ficha (alcance de la versión, datos y stack) en el `context:`; la skill `/ficha` permite completarla guiando al usuario sin reescribir lo existente. En cada change, `/opsx:verify` evalúa la puerta de integración con tres preguntas antes del merge: dato inesperado (manejo de datos externos inválidos), seguridad (controles cumplidos, sin credenciales ni escaneos fallidos) y explicabilidad (código comprendido por el usuario).

## Espejo del vault

- **Carga en Claude:** con vault, `scripts/instalar.ps1` deja en `~/.claude/CLAUDE.md` un archivo mínimo que importa el espejo con `@` y la ruta del vault de esa máquina. Sin vault, instala la copia completa.
- **Escritura del espejo:** solo `scripts/instalar.ps1`. Compara antes de escribir: si el espejo fue editado a mano, frena sin tocar nada; con `-Forzar` lo respalda y lo restaura. Si el espejo viene de un commit que el repo local no tiene, frena y pide `git pull`. El encabezado lleva el `commit:` del repo y la huella `instalacion:` de las skills, los comandos y los archivos de Antigravity que se instalan, así un change que toca solo skills o comandos también cambia el espejo y avisa a las otras máquinas.
- **Onboarding de agentes no-Claude:** El Agente no carga `~/.claude/` — lee las reglas desde el espejo del vault via plantillas en `$env:SDD_CONFIG_REPO\templates\`. Al sumar un proyecto al workflow: correr `pwsh $env:SDD_CONFIG_REPO\scripts\sincronizar-proyecto.ps1 -Proyecto .` (y `-Agentes` si hace falta), que conserva `## Propio del proyecto` y frena ante contenido propio sin marcar. `GEMINI.md` se instala con `scripts/instalar.ps1` una sola vez por máquina.
- **En una máquina nueva:** clonar el repo y el vault y correr `pwsh scripts\instalar.ps1` (ver setup arriba).
- **Orden completo ante un cambio de reglas:** editar en el repo → PR y merge → `git pull` y `pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1` en cada máquina, que actualiza el espejo del vault y `~/.claude`.

## Plantillas del Agente

Las reglas del Agente para las distintas herramientas (`templates/comun/AGENTS.md`, `templates/copilot/copilot-instructions.md`, `templates/cursor/sdd-workflow.mdc` y `templates/antigravity/GEMINI.md`) no se editan directamente: se generan desde una fuente única en `templates/fuente/`.

- `templates/fuente/fragmentos/`: fragmentos de texto compartidos (`aviso-vault.md`, `rol-constructor.md`, `reglas-ejecucion.md`, `git.md`, `memoria-proyecto.md`, `handoff-odd.md`).
- `templates/fuente/esqueletos/`: estructura de cada plantilla con directivas `<!-- incluir: fragmento.md -->`.
- `templates/fuente/comandos/`: fuente de los comandos de Claude (`/opsx:*` y `/odd:*`) que se generan en `.claude/commands/`.
- `templates/fuente/comandos-agente/`: fuente de los comandos del Agente; para `/odd-apply`, un `cuerpo.md` común y la cabecera de cada agente (`antigravity.md`, `cursor.md`, `copilot.md`), que se generan en `templates/antigravity/skills/`, `templates/cursor/commands/` y `templates/copilot/prompts/`.

Para regenerar las plantillas luego de modificar un fragmento o esqueleto:

```powershell
pwsh scripts\generar-plantillas.ps1
```

El script también genera el bloque de reglas de `.claude/CLAUDE.md` desde `templates/fuente/fragmentos/reglas-ejecucion.md` y valida que cada plantilla contenga la cabecera generada y la sección `## Propio del proyecto`. En CI, el flag `-Comprobar` controla que el texto del bloque de reglas de `.claude/CLAUDE.md` sea igual al fragmento y falla si alguna plantilla o comando está desincronizado o fue modificado a mano sin regenerar:

```powershell
pwsh scripts\generar-plantillas.ps1 -Comprobar
```

## Arquitectura de software

Claude actúa además como arquitecto de software del sistema, sumando cuatro responsabilidades sin modificar ninguna regla vigente:

1. **ADRs del proyecto (`docs/adr/`):** registro de decisiones de arquitectura que duran más que un change (elección o cambio de stack, nivel de arquitectura, integración externa, patrones transversales o compromisos entre atributos de calidad).
2. **Atributos de calidad (`## Calidad`):** definición de objetivos y prioridades (`rendimiento`, `disponibilidad`, `escalabilidad`, `costo`, `mantenibilidad`) en la ficha del proyecto, evaluados en cada change con verificación explícita.
3. **Visión y hoja de ruta (`docs/arquitectura/vision.md`):** documento vivo con propósito, contexto e integraciones, componentes, decisiones vigentes y hoja de ruta de deuda técnica priorizada.
4. **Revisión de impacto (`## Impacto en el sistema`):** sección en cada `design.md` que analiza componentes fuera del change, atributos de calidad, decisiones de arquitectura y deuda técnica.

### Documentos y responsabilidades

| Documento | Ubicación | Quién lo escribe |
|---|---|---|
| ADRs | `docs/adr/NNNN-<slug>.md` (en el repo) | El Agente, a partir de la sección `## ADR` del `design.md` mediante tareas en `tasks.md` |
| Visión y hoja de ruta | `docs/arquitectura/vision.md` (en el repo) | El Agente, a partir de `## Visión inicial` o actualizaciones en el `design.md` mediante tareas |
| Resumen de arquitectura | `$vault\projects\<proyecto>\arquitectura.md` (en el vault) | Claude, al archivar (`/opsx:archive`), sintetizando nivel, calidad, ADRs y deuda técnica |

Claude no escribe los documentos de arquitectura del repositorio (ADRs y visión): los escribe el Agente; el usuario aprueba toda decisión al aprobar el change.

## Flujo resumido

Todo pedido se clasifica antes de empezar: si agrega o quita comportamiento de specs, toca datos, seguridad, contratos o dependencias va por **SDD**; para cambios chicos, acotados o que modifican requirements de una sola capability va por **ODD** (con change mínimo de spec en `openspec/changes/odd-<nombre>/` si aplica).

### Flujo SDD (cambios con specs)

```
Claude   /opsx:propose <nombre>                                                        → artefactos + branch change/{nombre}
Agente   /openspec-apply-change <nombre> (Antigravity) o /opsx-apply <nombre> (Cursor) → implementa en el branch, commitea
Vos      git push + PR                                                                 → título: [nombre] descripción, body: Spec-ID:
Claude   /opsx:verify <nombre>                                                         → valida vs specs sobre la PR
Claude   /opsx:archive <nombre>                                                        → en la rama, antes del merge: specs + SRS
Vos      merge                                                                         → solo con verify aprobado y archive en la rama
Claude   /opsx:archive <nombre>                                                        → cierre en el vault después del merge
```

**Modo autónomo (opcional):** si se lo pedís a Claude o ejecutás `/opsx:apply <nombre> --auto` (también válido para un ODD aprobado), Claude lanza al constructor (`--con agy|claude|grok`, por defecto `agy`; `--modelo <modelo>`, por defecto el configurado en `agy` o en `grok`, o `sonnet` en Claude), abre el PR, corre el verify y relanza hasta un máximo de 2 reintentos ante desvíos corregibles. Ejemplos: `/opsx:apply <nombre> --auto --con agy --modelo gemini-4-hydrogen-low`, `/opsx:apply <nombre> --auto --con claude --modelo haiku` o `/opsx:apply <nombre> --auto --con grok --modelo grok-4.7` (ver requisitos, costo y privacidad en [`templates/grok/README.md`](templates/grok/README.md)). Si el constructor o el modelo no están disponibles, informa el motivo y los valores válidos y anuncia el handoff manual sin reemplazarlo. Requiere haber corrido `scripts/instalar.ps1` y reiniciado Claude Code y `agy`. Frena y te avisa si hay un código de salida distinto de 0, el subagente falla o se corta, la revisión del constructor falla, el Agente pregunta o informa un bloqueo, faltan commits o evidencia, queda una tarea `(lo corre el usuario)` que no pediste correr, corregir exige cambiar el alcance o una spec, o se agotan los 2 reintentos; el merge siempre lo aprobás vos.

**Tareas `(lo corre el usuario)`:** si querés delegar una tarea `(lo corre el usuario)` al Agente o a Claude, pedíselo explícitamente (al lanzar `--auto`, en el apply o durante el verify). Quien la corre devuelve los pasos ejecutados, el entorno, la salida, la ruta de las capturas en `apply\capturas\` si hay algo visual, qué no se pudo probar, quién la corrió y a pedido de quién. La tarea queda en `[ ]` hasta que la confirmás a mano en el verify.

**Relevo de arquitecto en Antigravity (`/arquitecto`):** si Claude se queda sin tokens o no está disponible, podés abrir una sesión nueva de `agy --model gemini-4-neon-high` y usar `/arquitecto` (solo, para ver el estado y esperar, o con un pedido en la misma línea, por ejemplo `/arquitecto verificá el change <nombre>`). Toma el rol de arquitecto con las mismas skills de `~/.claude/skills/` y los mismos límites; si te olvidás de usarlo y pedís explorar, diseñar, verificar o archivar, `GEMINI.md` te recuerda el comando antes de usar sus skills genéricas. Hay un solo arquitecto a la vez, y cuando Claude vuelve retoma leyendo el vault y el repo.

### Flujo ODD (cambios chicos)

```
Claude   /odd <nombre>                                                                 → documento único docs/odd/<nombre>.md + branch odd/<nombre>
Agente   /odd-apply <nombre>                                                           → implementa en branch odd/<nombre>, completa evidencia en el documento, commitea
Vos      git push + PR (/branch-pr)                                                    → título: [nombre] descripción, body: Spec-ID: odd-<nombre>
Claude   /odd:verify <nombre>                                                          → verify liviano sobre la PR (deja verificado)
Vos      merge                                                                         → solo con verify aprobado
Claude   /odd:close <nombre>                                                           → registra nota en Obsidian (post-merge; no toca el repo)
```

## Reglas de Git

| Regla | Convención |
|---|---|
| Branch | `change/{nombre-change}` — creado por Claude al finalizar propose |
| Commit | `{type}: {desc}` + trailer `Spec-ID: {nombre-change}` |
| PR | Título `[{nombre}] descripción` — merge solo con verify aprobado |
| .gitignore | Mínimo obligatorio: `.env`, `*.env`, `*.key`, `*.pem`, `secrets/` |
| .env | Nunca commitear — verificar en `.gitignore` antes de cada push |

Ver `docs/workflow.md` y `docs/modo-de-uso.md` para el detalle completo.

## Comandos del vault

Comandos de referencia para leer y escribir el vault a mano. Las skills describen cada escritura en su propio paso.

Resolver vault antes de cualquier operación:
```powershell
$vault = $env:OBSIDIAN_VAULT
$p = Split-Path (Get-Location) -Leaf
```
Si `$vault` está vacía, no asumir ninguna ruta: omitir las operaciones de vault y avisarlo en el resumen.

**Leer contexto al iniciar sesión:**
```powershell
Get-Content "$vault\projects\$p\context.md" -ErrorAction SilentlyContinue
Get-ChildItem "$vault\projects\$p\archive\*.md" -ErrorAction SilentlyContinue |
  Sort-Object Name -Descending | Select-Object -First 3 | Get-Content
```

**Escribir nota de decisions (al propose):**
```powershell
$dir = "$vault\projects\$p\decisions"
New-Item -ItemType Directory -Force $dir | Out-Null
$content | Out-File -FilePath "$dir\YYYY-MM-DD-{change}.md" -Encoding utf8
```

**Escribir nota de archive (al archive):**
```powershell
$dir = "$vault\projects\$p\archive"
New-Item -ItemType Directory -Force $dir | Out-Null
$content | Out-File -FilePath "$dir\YYYY-MM-DD-{change}.md" -Encoding utf8
```

**Escribir nota de ODD (al `/odd:close`):**
```powershell
$dir = "$vault\projects\$p\archive"
New-Item -ItemType Directory -Force $dir | Out-Null
$content | Out-File -FilePath "$dir\AAAA-MM-DD-odd-{nombre}.md" -Encoding utf8
```

**Actualizar context.md:**
```powershell
$content | Out-File -FilePath "$vault\projects\$p\context.md" -Encoding utf8
```

**Actualizar estado de una nota:**
```powershell
(Get-Content "$vault\projects\$p\decisions\YYYY-MM-DD-{change}.md") `
  -replace 'status: activo', 'status: archivado' |
  Set-Content "$vault\projects\$p\decisions\YYYY-MM-DD-{change}.md"
```

**Eliminar nota:**
```powershell
Remove-Item "$vault\projects\$p\decisions\YYYY-MM-DD-{change}.md" -ErrorAction SilentlyContinue
```

**Sincronizar reglas globales al vault (tras un merge de reglas):**
```powershell
pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1
```
El espejo no se arma a mano. Para saber si está al día: `pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1 -Comprobar`.

## Licencia

Este repositorio se distribuye bajo la licencia MIT. Ver [LICENSE](LICENSE). Copyright (c) 2026 Lautaro Montecchiani.

