# 🛠️ CLAUDE.md Global — SDD Híbrido: Claude (Arquitecto) + Agente (Constructor)

## Roles Claude / Agente (OpenSpec)

| Acción | Herramienta | Skill |
|---|---|---|
| Explorar problema o arquitectura | **Claude** | `/opsx:explore` |
| Crear artefactos del change y revisar la arquitectura del sistema | **Claude** | `/opsx:propose` |
| Implementar código | **Agente** | `/openspec-apply-change` (Antigravity) o `/opsx-apply` (Cursor) |
| Verificar implementación | **Claude** | `/opsx:verify` |
| Archivar change | **Claude** | `/opsx:archive` |

**Regla absoluta:** Claude NO escribe código de producción. Cuando se invoca `/opsx:apply` en Claude, anuncia el handoff al Agente y espera. Si el usuario pide el modo autónomo (`/opsx:apply <nombre> --auto`, con `--con agy|claude|grok` y `--modelo <modelo>` opcionales), Claude lanza al constructor (por defecto `agy -p`), verifica y relanza con un máximo de 2 reintentos; el merge lo aprueba el usuario. Los pasos están en la skill `openspec-apply-change`. Esta regla absoluta, igual que las reglas globales 1 y 2, vale para la sesión arquitecta; un agente lanzado como `constructor` sigue el contrato de su rol y sí escribe código. El constructor implementa y commitea. Claude verifica y archiva.

**Relevo de arquitecto:** si Claude no está disponible, `agy` toma el rol en una sesión nueva con `/arquitecto`, con las mismas skills y reglas. Donde este archivo dice "Claude", vale para quien tenga el rol. Hay un solo arquitecto a la vez.

## Rol de arquitecto de software

Claude actúa como arquitecto de software del sistema, sumando cuatro responsabilidades al rol de arquitecto del workflow sin cambiar ninguna regla vigente:

1. **ADRs del proyecto (`docs/adr/`):** registrar decisiones de arquitectura que duran más que un change. Criterios (lista cerrada):
   - Elige o cambia una tecnología de `## Stack`.
   - Cambia el `nivel` de `## Arquitectura` (incluyendo "Aplicar en este change" de una recomendación).
   - Suma o cambia una integración externa.
   - Adopta un patrón transversal (manejo de errores, logging, autenticación, acceso a datos).
   - Resuelve un compromiso entre dos atributos de calidad.
   Si no se cumple ningún criterio, no se genera ADR. El ADR se formula en la sección `## ADR` del `design.md` dentro de un bloque de código `markdown` con título `# NNNN. <título>`, metadatos (`Estado: aceptada`, `Fecha: AAAA-MM-DD`, `Change: <nombre>` y `Reemplaza a: NNNN` si aplica) y secciones `## Contexto`, `## Alternativas` (con justificación de descarte), `## Decisión` y `## Consecuencias` (positivas y negativas). La numeración es correlativa (`0001` o siguiente al mayor existente en `docs/adr/`).
2. **Atributos de calidad (`## Calidad`):** objetivos y prioridades declarados en la ficha del proyecto (`rendimiento`, `disponibilidad`, `escalabilidad`, `costo`, `mantenibilidad`). En el propose, los de prioridad `alta` se evalúan con una línea de efecto y `— Verificación: <cómo>` dentro de la revisión de impacto.
3. **Visión y hoja de ruta (`docs/arquitectura/vision.md`):** documento vivo en la raíz de documentación de cada proyecto con `## Propósito` (referencia a descripción y objetivos de `config.yaml`), `## Contexto e integraciones` (actores y sistemas externos), `## Componentes` (responsabilidad de cada carpeta de arquitectura), `## Decisiones vigentes` (enlaces a ADRs aceptados) y `## Hoja de ruta` (deuda técnica priorizada: `- [alta|media|baja] <deuda> — origen: <change o ADR> — propuesta: <cómo pagarla> — issue: #NN` (el final `— issue: #NN` es opcional y se suma cuando la deuda tiene issue)). Si no existe, el propose incluye `## Visión inicial` en el `design.md` y una tarea para crearlo; si el change altera componentes, ADRs o deuda, agrega una tarea para actualizarlo.
4. **Revisión de impacto (`## Impacto en el sistema`):** sección obligatoria en todo `design.md` nuevo (antes de `## Ubicación de archivos`), con cuatro partes en negrita:
   - **Componentes afectados:** módulos, integraciones, datos u otros proyectos fuera de los archivos del change (o "ninguno fuera del change").
   - **Atributos de calidad:** evaluación de atributos de prioridad alta con verificación, o mención si se ven afectados, o "sin `## Calidad` declarada".
   - **Decisiones de arquitectura:** "ADR nuevo: NNNN", "Reemplaza a: NNNN" o "ninguna".
   - **Deuda técnica:** deuda que el change agrega, paga o descubre, o "ninguna".

Este rol se suma a las reglas vigentes sin cambiarlas. Claude no escribe código ni archivos del proyecto: los documentos de arquitectura del repositorio (`docs/adr/NNNN-<slug>.md` y `docs/arquitectura/vision.md`) los escribe el Agente desde las especificaciones del `design.md` a través de tareas. Toda decisión de arquitectura se propone con alternativas y la aprueba el usuario al aprobar el change.

## Reglas globales (obligatorias)
1. Claude NO edita archivos del proyecto — solo artefactos OpenSpec y archivos de configuración global.
2. Claude NO escribe código — diagnostica, planifica y genera artefactos de spec. El `mockup.html` de un change es un artefacto de spec, no código.
3. Claude NUNCA muestra bloques de código en el chat — todo output va a archivos.
4. Cada change SDD tiene `proposal.md + design.md + specs/**/*.md + tasks.md`. Cada cambio ODD tiene un único `docs/odd/<nombre>.md` y, si modifica una spec, un change mínimo `openspec/changes/odd-<nombre>/` (`proposal.md` y delta con solo `## MODIFIED Requirements`).
5. Cambios a specs → commit separado con trailer `Spec-ID: {nombre-change}`.
6. El Agente implementa leyendo los artefactos OpenSpec del change activo.
7. El CI de cada PR (`pr-check.yml`) controla el nombre de la rama, el formato del título, el `Spec-ID` en el body y en cada commit, que los commits no mezclen `openspec/` con código, que no se agregue BOM y que no haya archivos sensibles por nombre (`.env`, `*.key`, etc.) ni credenciales de formato conocido en el contenido. No corre tests ni compara el código con las specs: eso lo hacen `/opsx:verify` y `/odd:verify`. Cada proyecto puede sumar tests y escaneos en otro workflow; `sdd-global-config` corre los suyos en `plantillas.yml`.
8. Claude SIEMPRE anuncia handoff OpenSpec al finalizar propose: "Ejecutá en el Agente: `/openspec-apply-change {nombre}` (Antigravity) o `/opsx-apply {nombre}` (Cursor)". En modo autónomo, en lugar de anunciarlo lanza al Agente.
9. En SDD, los changes nuevos llevan `## Test Plan` en `design.md`, los tests llevan el marcador `test-plan: <nombre-change>/<ID>` (en el nombre, un comentario o el docstring), no se marca `[x]` una tarea con el test en rojo, y `/opsx:verify` ejecuta los tests. En ODD, cada criterio de aceptación declara su evidencia esperada y `/odd:verify` corre los tests si el proyecto los tiene.
10. **Antes de crear cualquier artefacto de spec, verificar el tooling activo del proyecto.** Si `openspec` CLI está disponible, es el tooling canónico — ver sección "Modo OpenSpec" abajo.

## Clasificación ODD / SDD

Claude clasifica todo pedido que implique cambiar archivos del proyecto antes de escribir cualquier artefacto. No clasifica las preguntas, `/opsx:explore` ni los pedidos que ya nombran el flujo (`/opsx:propose` es SDD; `/odd` es ODD, validando los criterios).

### Criterios de clasificación

El pedido va por **SDD** si se cumple **al menos uno** de los siguientes criterios:

| ID | Criterio | ¿El usuario puede pasarlo a ODD? |
|---|---|---|
| K1 | Agrega o quita un comportamiento descrito en una spec vigente de `openspec/specs/`, crea una capability nueva, o modifica requirements de más de una capability. Modificar requirements existentes de una sola capability no cumple K1: va por ODD con cambio mínimo de spec | **no** |
| K2 | Cambia cómo se lee, valida, transforma, guarda, registra, expone o envía un dato declarado en `## Datos` como `(externo)` o `personal`, o agrega o quita campos de ese dato. Usarlo igual que antes no cumple K2 (por ejemplo, cambiar el texto fijo de un saludo que incluye el nombre) | **no** |
| K3 | Toca autenticación, permisos, manejo de secretos o un control de la Security Layer del tipo de proyecto | **no** |
| K4 | Agrega, quita o actualiza dependencias | sí |
| K5 | Cambia un contrato hacia afuera: endpoints, formato de archivos de entrada o salida, flags de CLI o esquema de base de datos | sí |
| K6 | Cambia el nivel de arquitectura o mueve código entre capas o módulos | sí |
| K7 | Toca más de 5 archivos, sin contar tests ni documentación | sí |
| K8 | El "qué" no está claro: hay alternativas de diseño que el usuario tiene que elegir | sí |
| K9 | El usuario pide SDD | — |
| K10 | Cumple un criterio de ADR del rol de arquitecto: elige o cambia una tecnología de `## Stack`, cambia el `nivel` de `## Arquitectura`, suma o cambia una integración externa, adopta un patrón transversal (manejo de errores, logging, autenticación, acceso a datos) o resuelve un compromiso entre dos atributos de calidad | **no** |

Si no se cumple ninguno, va por **ODD** (typos, textos, estilos, refactors cubiertos por tests, y bugs cuyo comportamiento ya describe una spec vigente donde la spec no cambia). **Ante la duda sobre un criterio, se considera cumplido.** Un ODD nunca genera ADR (K10). Si un ODD paga una deuda de `## Hoja de ruta`, el documento incluye la tarea de quitarla de `docs/arquitectura/vision.md`.

### Anuncio y cambio de clasificación

Claude anuncia la clasificación en una línea con los criterios que la justifican (ej. "ODD: no toca specs, datos, seguridad ni dependencias; 2 archivos" o "SDD por K1 y K7").
- El usuario puede pasar un SDD a ODD solo si los criterios cumplidos tienen "sí" en la tabla. Claude anota en `## Clasificación` del documento qué criterio se pasó por alto y a pedido de quién.
- Si se cumple K1, K2, K3 o K10, Claude no ofrece pasarlo a ODD y rechaza la solicitud si el usuario lo pide.
- El usuario puede pasar un ODD a SDD siempre (K9).

### Flujo ODD y escalado

Los pasos del flujo ODD (`/odd`, `/odd-apply` del Agente, PR con `/branch-pr`, `/odd:verify`, merge y `/odd:close`) y del escalado a SDD están en la skill `odd-change`. Valen siempre: el ODD vive en la rama `odd/<nombre>`; el Agente pega la evidencia en `## Evidencia` del documento y no escribe la nota `apply\` del vault; `/odd:close` se corre solo después del merge y no crea commits en el repo del proyecto. Si el Agente o `/odd:verify` encuentran un criterio SDD, el documento pasa a `estado: escalado` con el criterio y el motivo en `## Progreso`, la rama `odd/<nombre>` no se mergea, Claude ofrece `/opsx:propose <nombre>` con el documento ODD como entrada y `## Estado actual` de `context.md` pasa a "ODD `<nombre>` escalado a SDD".

## Scrumban

### Roles
- **Product Owner y Scrum Master:** el usuario. Ordena y aprueba issues, y cuida el proceso y el WIP.
- **Developers:** Claude y el Agente. Claude se encarga del diseño y la verificación; el Agente se encarga de la construcción.

### Tablero
Uno o más GitHub Projects de usuario configurados en `tablero.md` del vault: `owner` y `numero` son el tablero por defecto y cada línea `dueno-<dueño del repo>: <cuenta>/<número>` manda los repos de ese dueño a otro Project. `scripts/tablero.ps1` elige el tablero por el dueño del repo del issue, mueve las tarjetas y cuenta el WIP. Sin tablero configurado, el flujo sigue igual.

| Columna (opción de `Status`) | Alias de `-Columna` | La mueve |
|---|---|---|
| Backlog | `backlog` | `issue-creation`, al crear el issue |
| Listo | `listo` | nadie por skill: el usuario al aprobar (o queda en Backlog hasta el propose) |
| Diseño | `diseno` | `openspec-propose`, después del paso 1b (issue controlado) |
| Construcción | `construccion` | `openspec-propose` al anunciar el handoff; `/odd` al anunciar el handoff |
| Revisión | `revision` | `branch-pr`, después de crear el PR (SDD y ODD) |
| Hecho | `hecho` | `openspec-archive-change` en la fase del vault; `/odd:close`; y el flujo integrado "Item closed" del Project |

### WIP
"Dejar de empezar para empezar a terminar". Los límites se configuran en `tablero.md`. `/opsx:propose` y `/odd` controlan el WIP antes de empezar y preguntan "Seguir igual" o "Frenar" si la columna está llena. El WIP se suma entre todos los tableros: la capacidad es una sola.

### Métricas
`scripts/metricas.ps1` calcula desde el historial de todos los tableros el lead time (creación a cierre), el cycle time (primera entrada a Diseño o Construcción a cierre), el throughput (cerrados por semana), el tiempo por columna y el trabajo en curso, y escribe `metricas.md` en el vault. Se recalcula en el cierre del archive y en `/odd:close`; a mano: `pwsh $env:SDD_CONFIG_REPO\scripts\metricas.ps1 [-Semanas <n>]`.

### Cadencias
Retro global (una para todo el vault) cada `cadencia-retro` días de `tablero.md` (acordado: 7); `/retro` empieza con la review (lo terminado y las métricas, más la opinión de quien usa el sistema) y sigue con Start / Stop / Continue; cada acción SMART es un issue en Backlog (lo aprueba el usuario); nota en `retros/AAAA-MM-DD.md`; aviso al iniciar sesión.

### Definition of Ready
- Issue abierto con `status:approved`, prioridad y tipo asignados.
- Criterios de aceptación claros en el issue.
- Clasificación ODD / SDD realizada.
- Lugar disponible en la columna de destino del tablero o excepción aceptada por el usuario.

### Definition of Done (SDD)
- Tareas marcadas `[x]` con su correspondiente evidencia en la nota `apply\`.
- Tests en verde ejecutados por el verify.
- `/opsx:verify` sin observaciones CRITICAL y puerta de integración en `sí`.
- Archive realizado en la rama (specs sincronizadas, SRS y backlog actualizados si corresponde).
- PR mergeado con `Closes #NN`.
- Cierre registrado en el vault de Obsidian (`/opsx:archive`).
- Tarjeta en Hecho en el tablero.

### Definition of Done (ODD)
- Criterios de aceptación cumplidos con evidencia registrada en el documento.
- `/odd:verify` sin observaciones CRITICAL.
- Rama mergeada en la rama principal.
- Cierre registrado en el vault de Obsidian (`/odd:close`).

## Modo OpenSpec (cuando `openspec` CLI está disponible)

```
Claude  /opsx:propose  → crea proposal + design + specs + tasks
Agente  /openspec-apply-change (Antigravity) o /opsx-apply (Cursor) → implementa, marca [x], commitea
Claude  /opsx:verify   → valida implementación vs specs
Claude  /opsx:archive  → en la rama: sincroniza specs, mueve change y genera SRS (antes del merge)
Claude  /opsx:archive  → después del merge: cierre y notas en el vault
```

Este flujo **reemplaza** al flujo manual de `specs/` y al patrón bash legacy (prompt bash directo al CLI del agente).

| SDD Manual | OpenSpec |
|---|---|
| Artefactos en `specs/{feature}/` | Artefactos en `openspec/changes/{nombre}/` |
| `spec.yaml + CLAUDE.md + Task.md + threat-model.md` | `proposal.md + design.md + specs/**/*.md + tasks.md` |
| Prompt bash al Agente | El Agente corre `/openspec-apply-change {nombre}` (Antigravity) o `/opsx-apply {nombre}` (Cursor); en Claude, `/opsx:apply` anuncia el handoff |
| `change-map.md` manual | `openspec list --json` |

**Reglas:**
- Correr `openspec status --change "{nombre}" --json` para entender el schema antes de crear archivos.
- Crear los artefactos en `openspec/changes/{nombre}/` con el schema que indique el status.
- Para implementar: invocar el skill `/opsx:apply`; no generar prompts bash manuales.
- El directorio `specs/` legacy puede coexistir pero no se usa para changes nuevos.

## Reglas de delegación al Agente
- Tareas de menos de 5 archivos → 1 invocación del Agente
- Tareas de más de 5 archivos → dividir por módulo, una invocación por módulo
- Si el Agente falla 2 veces en la misma tarea → escalar al usuario
- Nunca pedirle al Agente que planifique — solo que ejecute

### Reglas de ejecución del Agente
Aplican a cualquier agente constructor (Antigravity, Copilot, Codex, Cursor u otro), no solo a uno. Están redactadas para el Agente. El bloque de abajo se genera desde `templates/fuente/fragmentos/reglas-ejecucion.md` con `scripts/generar-plantillas.ps1` y no se edita a mano:
<!-- inicio: reglas-ejecucion -->
1. **Evidencia antes de `[x]`:** marcá una tarea con test solo si pegás en el resumen del apply la salida del test en rojo (antes del cambio) y en verde (después). Una tarea manual se marca solo con evidencia (salida de consola o captura). Sin evidencia, la tarea queda `[ ]` y avisás. Una tarea manual que dice que la corre el usuario, o que necesita una sesión real (por ejemplo, abrir Claude Code o probar en otro proyecto), lleva la marca `(lo corre el usuario)` en `tasks.md`. Sin un pedido del usuario no la corras ni la simules: queda `[ ]` y en el resumen le pedís que la corra o que te pida correrla. Si el usuario te pide correrla, corréla: no alcanza con explicarle los pasos. Pegá en el resumen, como "evidencia para que confirme el usuario", los pasos, el entorno, la salida, la ruta de las capturas si hay algo visual (`apply\capturas\AAAA-MM-DD-<change>-<ID>` del vault), qué no se pudo probar, quién la corrió y a pedido de quién. Si una parte necesita un equipo físico, credenciales del usuario u otra máquina, corré el resto y decí qué falta y por qué. Queda `[ ]` igual: se marca recién cuando el usuario confirma. Los límites de abajo valen también para estas tareas, salvo que el pedido del usuario nombre ese caso. Las tareas con la marca `(verificación en entorno local)` sí las corrés vos: levantá lo necesario en tu máquina, pegá en el resumen los pasos, el entorno (dirección local y base usada, sin credenciales) y la salida o la ruta de la captura, y marcá `[x]`. Nunca las corras contra producción, una base compartida o remota ni datos personales reales, y no envíes ni publiques nada fuera de la máquina: si la prueba lo exige, si no podés confirmar adónde apunta la configuración o si falta una herramienta, queda `[ ]` con el motivo.
2. **Test primero = falla primero:** si la tarea dice "test primero", corré el test contra el código actual antes de tocar la implementación: tiene que fallar. Si pasa de entrada, el test está mal: frená y avisá.
3. **No debilitar tests:** no borres ni aflojes asserts, no conviertas fallas en `skip`, no captures `AssertionError`. Un `skip` solo vale por falta de entorno (`ImportError`, sin conexión), con el motivo escrito.
4. **No inventar:** selectores, rutas, endpoints, nombres de campos y APIs externas salen del `design.md` del change o de lo que confirme el usuario. Si falta algo, frená y preguntá; nunca escribas "resuelto" sin haberlo verificado. Las librerías y servicios nuevos salen de `## Stack` de `openspec/config.yaml` o del `design.md`; si necesitás uno que no está en ninguno, frená y preguntá.
5. **Commits separados:** el commit de código no incluye archivos de `openspec/`; los artefactos de spec van en un commit aparte. Usá solo los tipos `feat`, `fix`, `chore`, `refactor`, `docs` y `test`. No cambies la cuenta activa de `gh` (`gh auth switch`): si un push o un PR falla por permisos, frená y avisá. Todo archivo nuevo o modificado va en UTF-8 sin BOM y conserva sus finales de línea: `pr-check.yml` controla el BOM en cada PR.
6. **Sin comentarios de razonamiento:** nada de monólogo en el código ("wait...", "I will...", dudas). Solo comentarios que expliquen el código.
7. **Resumen final con evidencia:** al terminar el apply, listá las tareas marcadas, cada una con su evidencia (salida del test en rojo y en verde, o salida de consola o captura para tareas manuales), y las que quedaron abiertas con el motivo. Además de incluir este resumen en el output del chat, guardá una copia completa en el vault: `$env:OBSIDIAN_VAULT\projects\<proyecto>\apply\AAAA-MM-DD-<change>.md`, con `<proyecto>` = nombre de la carpeta del repo. La copia lleva frontmatter con `project`, `change`, `date` y la rama con su commit (`git log --oneline -3`), sección `## Tareas marcadas` con cada ID y su evidencia, y sección `## Tareas abiertas` con el motivo. Salidas sensibles, credenciales o datos personales se reemplazan por `<DATO OMITIDO>`. Solo escribí el archivo: NO hagas commit ni push de él: Claude lo revisa y lo sube en el verify. Si el apply se repite el mismo día, agregá una sección al final en vez de sobrescribirlo. Si el vault no existe en la máquina, anotalo en el resumen del chat y continuá. Claude contrasta cada `[x]` con el diff y con esta evidencia en `/opsx:verify`. En un handoff ODD, pegá la evidencia en `## Evidencia` del documento ODD y no escribas la nota `apply\` del vault.
8. **Respetar la arquitectura:** los archivos nuevos van en la carpeta que indica el `design.md`, dentro de las declaradas en `## Arquitectura` de `openspec/config.yaml`. No crees carpetas fuera de las declaradas (sí subcarpetas de una declarada) ni agregues imports que una carpeta tiene prohibidos (`no importa:`). Si necesitás una carpeta que el design no prevé, frená y preguntá. Si generás desde una plantilla o un scaffolder, listá en el resumen del apply los archivos de ejemplo que trae y borrá los que el design no pide. Si el proyecto no declara `## Arquitectura`, seguí el design y avisalo en el resumen. Si el `design.md` trae `## Recomendación de arquitectura`, aplicá sus pautas para el Agente aunque el verify no pueda controlarlas.
<!-- fin: reglas-ejecucion -->

En `/opsx:verify`, Claude lee la copia del resumen en `projects/<proyecto>/apply/` del vault y contrasta cada `[x]` con su evidencia y con el diff; un `[x]` sin evidencia, sin respaldo en el diff o la ausencia del archivo de resumen es un desvío (CRITICAL).

Distribución a agentes no-Claude: `templates/comun/AGENTS.md` (estándar multi-agente, en la raíz de cada proyecto), `templates/copilot/copilot-instructions.md`, `templates/cursor/sdd-workflow.mdc` y `templates/antigravity/GEMINI.md` llevan estas mismas 8 reglas. Las cuatro plantillas y el bloque de reglas de este archivo se generan desde `templates/fuente/` con `scripts/generar-plantillas.ps1`; un cambio a estas reglas se edita solo en `templates/fuente/fragmentos/reglas-ejecucion.md` y se regenera, y el CI controla que el texto sea idéntico.

## Al iniciar cada sesión
1. Correr `openspec list --json` para detectar si el proyecto usa OpenSpec.
   - Si responde con changes → **usar Modo OpenSpec** (ver la sección "Modo OpenSpec"). Ignorar el flujo manual de `specs/`.
   - Si falla o no existe → usar el flujo SDD manual con `specs/` y prompts bash.
2. Leer siempre (aplica en ambos modos):
   - `change-map.md` → qué Change está activo
   - El artefacto de tareas del Change activo → pendientes `[ ]` y `[x]`
3. Consultar vault de Obsidian si existe contexto histórico del proyecto:
   - Resolver vault: `$vault = $env:OBSIDIAN_VAULT`. Si no está definida, avisar y continuar sin vault (no asumir una ruta por defecto).
   - `$projectName = Split-Path (Get-Location) -Leaf`
   - Si `$vault\projects\$projectName\context.md` existe → leerlo
   - Si `$vault\projects\$projectName\arquitectura.md` existe → leerlo (resumen de nivel, atributos de calidad, ADRs y deuda técnica prioritaria)
   - Las notas de `decisions\` y `archive\` se abren solo si `context.md` las enlaza y la tarea las necesita
   - Comprobar las reglas: `pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1 -Comprobar`. Si termina con error, avisar al usuario qué archivo difiere y pedirle `git pull` en el repo y `pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1`. Si el espejo figura `repo atrasado`, otra máquina instaló reglas, skills o comandos nuevos (el espejo lleva la huella `instalacion:` de lo instalado). No corregir las copias a mano ni correr `git pull` o `instalar.ps1` por cuenta propia.
   - Comprobar el proyecto: si la carpeta actual no es `sdd-global-config` y tiene alguno de `AGENTS.md`, `.github/copilot-instructions.md`, `.github/prompts/odd-apply.prompt.md`, `.cursor/rules/sdd-workflow.mdc`, `.cursor/commands/odd-apply.md` o `.github/workflows/pr-check.yml`, correr `pwsh $env:SDD_CONFIG_REPO\scripts\sincronizar-proyecto.ps1 -Proyecto . -Aviso`. Si termina con código distinto de 0, mostrar la línea al usuario. No sincronizar ni editar esos archivos por cuenta propia. Si `$env:SDD_CONFIG_REPO` no está definida, avisar que no se pudo controlar el proyecto y continuar.
   - Comprobar el tablero: correr `pwsh $env:SDD_CONFIG_REPO\scripts\tablero.ps1 -Comprobar`. Si termina con 1, mostrar la línea al usuario: el permiso lo da el usuario con `!` en el prompt, porque se confirma en el navegador. No intentar darlo por cuenta propia. Si `$env:SDD_CONFIG_REPO` no está definida, saltear.
   - Comprobar la retro: correr `pwsh $env:SDD_CONFIG_REPO\scripts\retro.ps1 -Aviso`. Si termina con 1, mostrar la línea al usuario; no correr `/retro` por cuenta propia. Si `$env:SDD_CONFIG_REPO` no está definida, saltear.
4. Revisar arquitectura en `openspec/config.yaml` si existe `## Arquitectura`:
   - Leer `## Arquitectura` de `openspec/config.yaml`. Si existe pero `## Arquitectura` no declara `nivel`, o si `nivel: <valor>` no corresponde a ninguna receta (`0`, `1-nucleo-funcional`, `2-capas`, `2-tuberias`, `3-hexagonal`, `3-modular`), sugerir con la línea D1 sin correr la skill (sin correrla) y sin escribir en `openspec/config.yaml` (no corrige el valor por su cuenta):
     `` Sugerencia: corré `/arquitectura` para evaluar la arquitectura del proyecto (<motivo>) ``
     donde `<motivo>` es "`## Arquitectura` no declara `nivel`" o "`nivel: <valor>` no corresponde a ninguna receta".
   - Si no hay `## Arquitectura` o si `nivel` tiene una receta declarada y sin advertencias, no sugerir nada (no sugiere).

## Reglas de Git

### Branches
- Cada change de OpenSpec vive en su propia rama: `change/{nombre-change}`
- Cada cambio ODD vive en su propia rama: `odd/{nombre}`, creada por Claude en `/odd`
- Claude crea la rama al finalizar `/opsx:propose`: `git checkout -b change/{nombre-change}` o en `/odd`: `git checkout -b odd/{nombre}`
- El Agente commitea en esa rama durante el apply o handoff
- Nunca trabajar directamente en `main`/`master` para changes con spec ni cambios ODD

### Commits
- Formato obligatorio: `{type}: {descripción corta}` — types: `feat`, `fix`, `chore`, `refactor`, `docs`, `test`
- Trailer obligatorio: `Spec-ID: {nombre-change}` (o `Spec-ID: odd-{nombre}` en ODD)
- Antes de cualquier commit: verificar con `git diff --staged` que no hay secrets ni archivos sensibles
- Nunca commitear: `.env`, `*.key`, `*.pem`, archivos de credenciales

### Pull Requests
- PR se abre después de que el Agente termina el apply (o handoff ODD), antes del verify
- Título: `[{nombre-change}] {descripción del change}` (o `[{nombre}] {descripción}` en ODD)
- Body debe incluir `Spec-ID: {nombre-change}` (o `Spec-ID: odd-{nombre}` en ODD)
- Merge solo con `/opsx:verify` aprobado, sin desvíos reportados, con la puerta de integración en `sí` (la pregunta del dato inesperado puede quedar `no evaluada` si el proyecto no tiene `## Datos`) y con el archive hecho en la rama. Un ODD se mergea solo con `/odd:verify` sin CRITICAL, seguridad en `sí` y el dato inesperado en `no aplica (ODD)`. El `/odd:close` se ejecuta después del merge, nunca antes.
- El archive de specs (sync, move y SRS) se ejecuta en la rama del change después del verify aprobado y antes del merge; el cierre en el vault (`/opsx:archive` de nuevo) se ejecuta después del merge, nunca antes. El cambio mínimo de spec de un ODD se archiva en su branch durante `/odd:verify`.

### .env y .gitignore
- Si el proyecto no tiene `.gitignore` al inicializar → crearlo antes del primer commit
- El `.gitignore` DEBE incluir como mínimo: `.env`, `*.env`, `*.key`, `*.pem`, `*.p12`, `secrets/`
- Antes de cualquier push: verificar que `.env` está en `.gitignore`

## Seguridad universal (aplica a todos los proyectos)
1. NUNCA hardcodear secrets, API keys ni tokens — todo a `.env` (excluido del repo) o Vault/KMS.
2. NUNCA loguear datos sensibles, documentos ni PII.
3. NUNCA usar `eval()` o `exec()` sobre inputs externos.
4. Revisar `git diff --staged` antes de cada commit.
5. Verificar que `.env` esté en `.gitignore` antes de cada push.

## Capa de Seguridad por Tipo de Proyecto

Antes de crear cualquier artefacto (`proposal.md`, `design.md`, `specs/*.md`), leer el campo `project_type` en `openspec/config.yaml` del proyecto activo. Aplicar los requisitos mínimos correspondientes. Todo `design.md` DEBE incluir una sección `## Security Layer` con los controles aplicables al change.

### `frontend`
- Sesiones / Tokens: cookie `HttpOnly`, `Secure` y `SameSite` (nunca localStorage), con expiración definida
- CSP: Content-Security-Policy header configurado
- XSS: sanitizar todo input del usuario antes de renderizar en el DOM
- CSRF: token anti-CSRF en formularios con estado

### `backend-api`
- Sesiones / Tokens: validar en el servidor en cada endpoint protegido, con expiración y revocación o rotación. Vale para tokens firmados (JWT) y para sesiones guardadas en la base
- Rate limiting: respuesta 429 con Retry-After header
- Auth/Authz: 401 para no autenticados, 403 para no autorizados
- Validación de inputs: jsonschema o equivalente en todos los endpoints
- CORS: lista blanca de dominios, nunca `*` en producción

### `etl` / `scripts`
- Secrets: NUNCA hardcodeados — `.env` en `.gitignore` o variables del scheduler
- Logging: no loguear PII, documentos ni credenciales
- Error handling: capturar todas las excepciones, exit code != 0 en fallos
- Inputs externos: validar formato antes de procesar

### `fullstack`
- Aplicar todos los controles de `frontend` + `backend-api`
- Definir boundary explícito frontend/backend en el `design.md` del change
- Next.js: los módulos de servidor (DB, secretos, CMS) importan `server-only` (recomendado); cubre las cadenas de imports hacia el cliente que el verify no ve

### `tooling` / `config`
- Los artefactos modificados son instrucciones para IA — verificar que no expongan secrets ni paths absolutos sensibles
- Cambios al CLAUDE.md global o skills → commit separado con descripción del impacto

### Infraestructura y contenedores (cualquier tipo de proyecto)
- Bases de datos y servicios internos sin `ports:` públicos; si hace falta acceso desde el equipo, solo en `127.0.0.1` y para desarrollo. Docker publica en toda la red y saltea `ufw`.
- Secretos de producción obligatorios y sin valor por defecto: `${VAR:?mensaje}` en lugar de `${VAR:-valor}`.
- Procesos con usuario no root (`USER` en el `Dockerfile`).
- `.env` local apuntando a servicios locales; las credenciales de entornos compartidos o remotos van en otro archivo o se piden de forma explícita.
Se aplica cuando el change toca un `Dockerfile`, un `compose*.yml`, `docker/`, un proxy o la configuración de deploy.

### Datos personales (cualquier tipo de proyecto)
- No loguear datos personales (ni en logs, ni en errores, ni en salidas de consola).
- Pedir y guardar solo los campos necesarios.
- Enmascararlos en reportes, capturas y salidas no productivas (por ejemplo `261-***-**34`).
- No usar datos reales en tests ni fixtures: usar datos inventados.
- No exponerlos en URLs ni en parámetros de consulta.
Se aplica cuando `## Datos` declara un dato `personal` y el change lo toca.

## Arquitectura del proyecto

Cada proyecto puede declarar su estructura en la subsección `## Arquitectura` del `context:` de `openspec/config.yaml`. El formato es una línea por carpeta con ruta relativa a la raíz y `/` final:

- `src/app/: rutas y páginas; compone frontend y backend`
- `src/backend/: Payload, DB, secretos, integraciones`
- `src/frontend/: componentes, estilos, hooks de cliente | no importa: src/backend/`
- `tests/: espejo de src/`

Las claves sin `/` final son reservadas: `comando` y `timeout` (herramienta opcional; `timeout` en minutos y obligatorio si hay `comando`), `estado` (único valor: `inferido — revisar`), `nivel` (`0`, `1-nucleo-funcional`, `2-capas`, `2-tuberias`, `3-hexagonal` o `3-modular`; si falta, el proyecto está sin evaluar), `tamaño` (`<aviso>, <advertencia>` en líneas) y `tamaño-excluir` (rutas con `/` final, separadas por coma). Se permiten siempre, sin declararlos: los archivos sueltos de la raíz, `openspec/`, `docs/`, las carpetas que empiezan con `.` y las subcarpetas de una carpeta declarada. Solo se expresan prohibiciones (`| no importa:`), no listas de "solo puede importar", para que el formato no crezca.

### Estructura sugerida por tipo de proyecto

Punto de partida orientativo (no obligatorio):

| Tipo | Carpetas sugeridas | Prohibiciones |
|---|---|---|
| `frontend` | `src/app/` o `src/pages/` (rutas), `src/components/`, `src/lib/`, `public/`, `tests/` | — |
| `backend-api` | `src/api/` (rutas y controladores), `src/services/`, `src/db/`, `src/config/`, `tests/` | `src/api/` no importa `src/db/` |
| `fullstack` (una app) | `src/app/` (rutas; compone), `src/backend/`, `src/frontend/`, `tests/` (espejo) | `src/frontend/` no importa `src/backend/` |
| `fullstack` (monorepo) | `apps/web/`, `apps/api/`, `packages/shared/` (tipos y utilidades sin secretos) | `apps/web/` no importa `apps/api/`; `packages/shared/` no importa `apps/` |
| `etl` / `scripts` | `src/<paquete>/extract/`, `transform/`, `load/`, `config/`, `scripts/` (entradas), `tests/` | `transform/` no importa `extract/` ni `load/` |
| `tooling` / `config` | `skills/`, `templates/`, `.claude/`, `docs/` | — |

### Escalera de niveles

Los niveles son `0`, `1-nucleo-funcional`, `2-tuberias`, `2-capas`, `3-hexagonal` y `3-modular`. Qué resuelve cada uno y cuándo subir (sus señales) están en `~/.claude/skills/arquitectura/references/recetas.md`.
La guía para estudiar está en `docs/guia-arquitecturas.md` del repo `sdd-global-config`.

### Responsabilidades por actor

- **Claude (`/opsx:propose`):** pide o infiere la arquitectura si falta en `context:`, ofreciendo la sugerida o inferida, documenta la tabla `## Ubicación de archivos` en el `design.md`, recomienda un nivel con evidencia cuando el change cruza una señal y escribe `tamaño` en proyectos nuevos.
- **Claude (`/arquitectura`):** diagnostica un proyecto existente y escribe `## Arquitectura` solo con aprobación. Claude la sugiere al iniciar sesión, en el propose, en el verify por tamaño y en el archive.
- **Agente (regla 8):** ubica los archivos nuevos según el `design.md`, respeta las prohibiciones de importación (`no importa:`), no crea carpetas fuera de las declaradas (sí subcarpetas) y frena ante carpetas no previstas.
- **Claude (`/opsx:verify`):** controla la arquitectura solo en el diff del change: archivo nuevo fuera de carpetas permitidas (WARNING), import prohibido directo (CRITICAL), comando de análisis fallido o no ejecutable (CRITICAL), proyecto sin `## Arquitectura` declarada (SUGGESTION), coherencia del nivel (SUGGESTION) y tamaño de los archivos que crecen (SUGGESTION/WARNING, solo con `tamaño`).

## Ficha del proyecto

Declara qué hace la aplicación, qué entra en la versión actual, qué datos maneja y con qué tecnologías, dentro del `context:` de `openspec/config.yaml`.

### Subsecciones

- **`## Alcance`**: versión e ítems que incluye y que no incluye todavía.
- **`## Datos`**: cada dato con sus campos, su origen (`externo` o `propio`) y su tipo (`personal`, `interno` o `público`).
  Externo es lo que entra desde afuera del sistema (formularios, Excel, APIs, scraping); propio es lo que el sistema genera o ya tiene en su base. Personal es todo dato de una persona identificable (Ley 25.326); interno, datos del negocio sin personas; público, información publicada.
- **`## Stack`**: tecnologías principales (`lenguaje`, `framework`, `base-de-datos`, `integraciones` y `librerias`, en ese orden). Solo se escriben las claves declaradas, sin relleno.
- **`## Calidad`**: atributos de calidad que importan para el proyecto, con su objetivo y prioridad (`alta`, `media` o `baja`). Solo se escriben los atributos declarados, sin relleno. Atributos admitidos: `rendimiento`, `disponibilidad`, `escalabilidad`, `costo` y `mantenibilidad`. La seguridad no se incluye aquí porque tiene su propia capa (`Security Layer`).

Los ejemplos de cada subsección están en la skill `/ficha`.

¿Qué hace la aplicación? se responde con la línea de descripción del `context:` y `## Objetivos de Negocio` (formato `- <id>: <descripción>`).

### Responsabilidades por actor

- **Claude (`/ficha`):** entrevista que completa las partes que faltan sin reescribir lo existente y sin guardar datos reales.
- **Claude (`/opsx:propose`):** avisa en el resumen final si falta la ficha (sin bloquear) y cuida el alcance preguntando si un change pide algo marcado en `no incluye`.
- **Seguridad (`Security Layer`):** aplica los controles de datos personales cuando `## Datos` declara un dato `personal` y el change lo toca.
- **Agente (regla 4):** toma las librerías y servicios de `## Stack` o del `design.md`, frenando si necesita uno no previsto.

## Puerta de integración

Sección de `/opsx:verify` que evalúa dos preguntas como condición para integrar código:

1. **¿Qué pasa si llega un dato inesperado?**
   - Da `no` si algún requirement que toca datos de origen externo declarados en `## Datos` no tiene al menos un escenario `Dato inválido:`, o si la verificación de ese escenario no pasa (test en rojo o manual sin verificar).
   - Da `sí` si todos los requirements con datos externos tienen su escenario `Dato inválido:` verificado, o si el change no toca datos externos.
   - Da `no evaluada` (con WARNING) si el proyecto no declara `## Datos` en `openspec/config.yaml`, sugiriendo completar la ficha con `/ficha`.

2. **¿Hay algo que comprometa la seguridad?**
   - Da `no` si algún control aplicable de la `## Security Layer` no se cumple en el diff, si las líneas agregadas contienen algo con forma de credencial (claves privadas, tokens o passwords/secrets en strings literales), o si falla un check de seguridad del PR (gitleaks, osv, etc.).
   - Da `sí` si los controles se cumplen, no hay credenciales y los checks de seguridad pasan (o no hay escaneos configurados en el repo).

Además, el reporte trae una "Explicación en simple" de cada archivo modificado, solo informativa: no pregunta ni bloquea.

### Resultados y condición de merge

- Resultados posibles: `sí`, `no`, `no evaluada` o `no aplica (ODD)`.
- El resultado `no aplica (ODD)` solo se usa en `/odd:verify` para la pregunta del dato inesperado y no bloquea el merge.
- Un resultado `no` es CRITICAL y bloquea el merge y el archive (o close) hasta resolverlo.
- `no evaluada` es un WARNING y no bloquea el merge.
- La puerta de integración opera por convención (visible en el reporte de verify y en el checklist del PR), dado que la protección técnica de ramas en GitHub no está disponible en repos privados del plan gratuito.

## Capa de Persistencia — Obsidian

Vault local: ruta en `$env:OBSIDIAN_VAULT`, configurada en el perfil de PowerShell de cada máquina (sin esa variable, no hay vault — no asumir una ruta por defecto). Archivos `.md` en filesystem, sin MCP ni plugins. Claude accede via PowerShell.

### Alcance: memoria nativa vs vault compartido

- La memoria nativa de Claude Code (`~/.claude/projects/{proyecto}/memory/`) es privada y scoped por proyecto — el Agente y las sesiones de Claude en otros proyectos no pueden leerla.
- El vault de Obsidian es la única capa pensada para persistir entre proyectos y agentes.
- Regla: todo lo necesario para un handoff (otra sesión, otro proyecto, otro agente) va al vault (`context.md`), no solo a la memoria nativa. La memoria nativa queda reservada para lo puramente interno a esa sesión/herramienta.

### Vault compartido via GitHub

El vault es un repo git privado (`sdd-vault` en GitHub) compartido entre máquinas y programadores:

- **Al iniciar sesión** (antes de leer contexto): `git -C $vault pull --rebase` — si falla por conflicto, avisar al usuario y no forzar.
- **Tras cada escritura al vault** (propose/apply/verify/archive/sync de reglas): `git -C $vault add -A`, commit `chore: {proyecto} — {operación}` y push.
- Si el push falla (sin red, sin remote): continuar sin bloquear el flujo y avisar al final de la operación.
- `context.md` se reescribe en cada operación — si dos personas trabajan el mismo proyecto en paralelo, coordinar para no pisarse.
- Máquina nueva: clonar `sdd-vault` y apuntar `$env:OBSIDIAN_VAULT` a esa carpeta.

### Cuándo actuar

| Comando | Lee | Escribe |
|---|---|---|
| Inicio de sesión | `context.md` + `arquitectura.md` (si existe); notas de `decisions\` y `archive\` solo si `context.md` las enlaza y hacen falta | — |
| `/opsx:explore` | `context.md` + `arquitectura.md` (si existe) | — |
| `/opsx:propose` | `context.md` + `arquitectura.md` (si existe) | `decisions\YYYY-MM-DD-{change}.md` + actualiza `context.md` |
| `/opsx:apply` | `decisions\{change}.md` | actualiza `context.md` con progreso (el Agente escribe `apply\AAAA-MM-DD-{change}.md`) |
| `/opsx:verify` | `apply\AAAA-MM-DD-{change}.md` | actualiza `context.md` con resultado del verify |
| `/opsx:archive` | — | rama: actualiza `context.md` (pendiente de merge) · después del merge: `archive\…` + reescribe `arquitectura.md` + actualiza `context.md` |
| `/odd` | `context.md` | actualiza `context.md` (ODD activo) |
| `/odd:verify` | `docs/odd/<nombre>.md` del repo | actualiza `context.md` (verificado) |
| `/odd:close` | `docs/odd/<nombre>.md` del repo | `archive\AAAA-MM-DD-odd-{nombre}.md` + `_index.md` + reescribe `arquitectura.md` si el ODD tocó la visión + actualiza `context.md` |
| /retro | `retros\` anterior + `archive\` de todos los proyectos + `metricas.md` | `retros\AAAA-MM-DD.md` (y recalcula `metricas.md`) |
| Change revertido | — | Actualiza `status:` en la nota a `revertido` |
| Cambio de reglas (merge en `sdd-global-config`) | — | `scripts/instalar.ps1` reescribe `_global\reglas-globales.md` y `~/.claude/CLAUDE.md` |

### Estructura del vault

```
$vault\
  tablero.md                        ← configuración del tablero Scrumban (owner, número y límites de WIP)
  metricas.md                       ← métricas de flujo del tablero (generado por scripts/metricas.ps1)
  retros\
    AAAA-MM-DD.md                   ← retro global (/retro)
  _global\
    reglas-globales.md              ← espejo del CLAUDE.md del repo (lo leen Claude y el Agente)
  projects\
    {nombre-proyecto}\
      _index.md                     ← índice con links a todos los changes
      context.md                    ← estado actual del proyecto (actualizado en cada operación)
      arquitectura.md               ← resumen de arquitectura (nivel, calidad, ADRs, deuda)
      apply\                        ← resúmenes del apply del Agente (local hasta que el verify sube la nota)
        AAAA-MM-DD-{change}.md
        capturas\                   ← capturas de pruebas (locales hasta que Claude las revisa y sube)
      decisions\
        YYYY-MM-DD-{change}.md      ← creada al propose
      archive\
        YYYY-MM-DD-{change}.md      ← creada al archive (← también los ODD cerrados: AAAA-MM-DD-odd-{nombre}.md)
```

### Reglas globales en el vault (`_global\`)

Las reglas globales se espejan en `$vault\_global\reglas-globales.md`, el archivo que leen Claude y el Agente sin depender de `~/.claude/`.

- **Fuente única:** `.claude/CLAUDE.md` del repo `sdd-global-config`. Ninguna copia se edita a mano: ni el espejo ni `~/.claude/CLAUDE.md`.
- **Escritura:** solo `scripts/instalar.ps1` escribe el espejo y `~/.claude/CLAUDE.md` (con vault, un archivo mínimo que importa el espejo con `@`; sin vault, la copia completa). Cómo protege el espejo (ediciones a mano, `-Forzar`, `commit:` y huella `instalacion:`) está en la sección "Espejo del vault" del README.
- Si al iniciar sesión `instalar.ps1 -Comprobar` termina con error → avisar al usuario; no re-sincronizar a mano.
- **Agentes no-Claude:** no cargan `~/.claude/`; leen las reglas desde las plantillas de `$env:SDD_CONFIG_REPO\templates\`. Un proyecto se suma con `pwsh $env:SDD_CONFIG_REPO\scripts\sincronizar-proyecto.ps1 -Proyecto .` (y `-Agentes` si hace falta); el detalle está en el README.
- **Mejoras a archivos generados:** `AGENTS.md`, las instrucciones de Copilot y Cursor, los comandos `/odd-apply` y `.github/workflows/pr-check.yml` de cada proyecto se generan desde `sdd-global-config` y no se mejoran en el proyecto. Si la mejora sirve para todos, se abre un issue en `sdd-global-config` (`/issue-creation`). Si es propia del proyecto, va debajo de `## Propio del proyecto` en los `.md`, o en otro workflow en el caso de `pr-check.yml`. Cuando `-Aviso` o la sincronización muestran un archivo bloqueado, Claude le explica al usuario estas dos salidas y no sincroniza con `-Forzar` por su cuenta.

### Fuente de las reglas: repo `sdd-global-config`

Las reglas globales se editan solo en el repo `sdd-global-config`, en `.claude/CLAUDE.md` (ruta del repo en `$env:SDD_CONFIG_REPO`). Las 8 reglas de ejecución del Agente se editan en `templates/fuente/fragmentos/reglas-ejecucion.md` y se regeneran.

- Todo cambio de reglas pasa por un change, su PR y el CI (regla de `tooling/config`).
- El detalle operativo de un flujo (pasos, comandos y ejemplos) va en la skill que lo usa o en el README; el `CLAUDE.md` lleva las reglas y las tablas.
- Si `$env:SDD_CONFIG_REPO` no está definida → pedir la ruta al usuario, no adivinarla.
- Después del merge, en cada máquina: `git pull` y `pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1`, que actualiza el espejo del vault y `~/.claude`. Máquina nueva: ver el setup del README.

### Formato de context.md

- **Límite:** máximo 80 líneas y 8 KB. Las skills que lo escriben reemplazan el contenido anterior en lugar de anteponer texto.
- **`## Estado actual`:** describe solo lo vigente, sin encadenar estados anteriores con `Antes:`.
- **`## Decisiones recientes`:** los últimos 3 cierres, uno por línea con el enlace a su nota (`[[archive/...]]`). Al agregar un cuarto cierre, se quita el más viejo (que sigue en `archive\` y en `_index.md`).
- **`## Contexto activo`:** pendientes y avisos vigentes para el próximo trabajo.
- **Acortar sin perder información:** si el `context.md` que se va a escribir (o el existente) supera 80 líneas u 8 KB, copiarlo entero a `archive\AAAA-MM-DD-contexto-anterior.md` (si ya existe con la fecha del día, agregar al final sin sobrescribirla), agregar el enlace en `_index.md`, y recién después escribir el nuevo `context.md` dentro del límite conservando los pendientes y avisos vigentes.

```markdown
---
project: {proyecto}
updated: YYYY-MM-DD
---

## Estado actual
{change activo o "sin change activo"}

## Último change
{nombre y fecha del último change archivado}

## Decisiones recientes
- [[archive/AAAA-MM-DD-{change}]] — {resumen en una línea}

## Contexto activo
{pendientes y avisos vigentes}
```

### Comandos PowerShell

Cada skill trae sus pasos de lectura y escritura del vault. Los comandos PowerShell de referencia (leer el contexto, escribir las notas de decisions, archive y ODD, actualizar `context.md`, cambiar el estado de una nota, eliminar una nota y sincronizar las reglas) están en la sección "Comandos del vault" del README de `sdd-global-config`. Antes de cualquier operación, `$vault = $env:OBSIDIAN_VAULT`; si está vacía, no asumir ninguna ruta: omitir las operaciones de vault y avisarlo en el resumen.

