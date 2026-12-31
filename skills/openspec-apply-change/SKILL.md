---
name: openspec-apply-change
description: Implement tasks from an OpenSpec change. Use when the user wants to start implementing, continue implementation, or work through tasks.
license: MIT
compatibility: Requires openspec CLI.
metadata:
  author: openspec
  version: "1.0"
  generatedBy: "1.4.1"
  modified: "hybrid-workflow — Claude announces handoff to the Agent, does not write code"
---

Announce the handoff to the Agent for an OpenSpec change. Claude is the architect: it does NOT implement tasks.

**Input**: Optionally specify a change name. If omitted, check if it can be inferred from conversation context. If vague or ambiguous you MUST prompt for available changes.

**Steps**

1. **Select the change**

   If a name is provided, use it. Otherwise:
   - Infer from conversation context if the user mentioned a change
   - Auto-select if only one active change exists
   - If ambiguous, run `openspec list --json` to get available changes and use the **AskUserQuestion tool** to let the user select

   Always announce: "Using change: <name>" and how to override (e.g., `/opsx:apply <other>`).

2. **Check status to understand the schema**
   ```bash
   openspec status --change "<name>" --json
   ```
   Parse the JSON to understand:
   - `schemaName`: The workflow being used (e.g., "spec-driven")
   - `planningHome`, `changeRoot`, and `actionContext`: planning scope and edit constraints
   - Which artifact contains the tasks (typically "tasks" for spec-driven, check status for others)

3. **Get apply instructions**

   ```bash
   openspec instructions apply --change "<name>" --json
   ```

   This returns:
   - `contextFiles`: artifact ID -> array of concrete file paths (varies by schema - could be proposal/specs/design/tasks or spec/tests/implementation/docs)
   - Progress (total, complete, remaining)
   - Task list with status
   - Dynamic instruction based on current state

   **Handle states:**
   - If `state: "blocked"` (missing artifacts): show message, suggest using openspec-continue-change
   - If `state: "all_done"`: report that all tracked tasks are complete and suggest review or verification as appropriate before archiving
   - Otherwise: proceed to handoff

   **Workspace guard:** If status JSON reports `actionContext.mode: "workspace-planning"` and `allowedEditRoots` is empty, explain that full workspace apply is not supported in this slice. Treat linked repos and folders as read-only context, ask the user to select an affected area through an explicit implementation workflow, and STOP before editing files.

4. **Read context files**

   Read every file path listed under `contextFiles` from the apply instructions output.
   The files depend on the schema being used:
   - **spec-driven**: proposal, specs, design, tasks
   - Other schemas: follow the contextFiles from CLI output

5. **Show current progress**

   Display:
   - Schema being used
   - Progress: "N/M tasks complete"
   - Remaining tasks overview
   - Dynamic instruction from CLI

6. **Announce handoff to the Agent — DO NOT write code**

   Claude is the architect. Claude does NOT implement tasks, con o sin modo autónomo.

   Si el usuario pidió el modo autónomo (o usó `--auto`), seguí la sección `## Modo autónomo` más abajo en lugar de frenar.

   Si no lo pidió, announce the handoff clearly and stop:

   ```
   ## Listo para implementar: <change-name>

   **Schema:** <schema-name>
   **Progreso actual:** N/M tareas completas

   ### Tareas pendientes para el Agente:
   - [ ] <tarea 1>
   - [ ] <tarea 2>

   ---
   Ejecutá en el Agente: `/openspec-apply-change <change-name>` (Antigravity) o `/opsx-apply <change-name>` (Cursor)
   El Agente deja una copia del resumen en `projects/<proyecto>/apply/` del vault; `/opsx:verify` la lee desde ahí.
   Cuando termine, volvé aquí y ejecutá: `/opsx:verify <change-name>`
   ```

   **STOP — no hacer cambios de código. Esperar confirmación del usuario.**

7. **On completion or pause, show status**

   Display:
   - Overall progress: "N/M tasks complete"
   - If all done: report that all tracked tasks are complete and suggest review or verification as appropriate before archiving
   - If paused: explain why and wait for guidance

**Output On Handoff**

```
## Listo para implementar: <change-name> (schema: <schema-name>)

Progreso actual: N/M tareas completas

Tareas pendientes:
- [ ] Tarea 1
- [ ] Tarea 2

---
Ejecutá en el Agente: `/openspec-apply-change <change-name>` (Antigravity) o `/opsx-apply <change-name>` (Cursor)
El Agente deja una copia del resumen en `projects/<proyecto>/apply/` del vault; `/opsx:verify` la lee desde ahí.
Cuando termine: `/opsx:verify <change-name>` aquí en Claude.
```

## Modo autónomo

1. **Cuándo y opciones:** el usuario lo pidió en la conversación o usó `--auto`. Si no, handoff manual. Acepta `--con agy|claude|grok` (por defecto `agy`) y `--modelo <modelo>` (por defecto el configurado en `agy` o en `grok`, o `sonnet` en Claude), o el mismo pedido en la conversación. Al lanzar, decí en una línea qué constructor y modelo se usan.
2. **Controles:** verificá que el constructor elegido esté disponible (`agy --version` responde y conoce `--agent constructor`, el subagente `constructor` está instalado en Claude, o `grok --version` responde y `grok models` confirma que hay sesión iniciada; si falta sesión o `grok`, decí cuál falta y anunciá el handoff manual, sin correr `grok login`, que lo corre el usuario), que `SDD_CONFIG_REPO` esté definida, que la rama es `change/<nombre>` u `odd/<nombre>` y que `git status --porcelain` está vacío.
   - Si falta el agente `constructor` (o `lanzar-grok.ps1` informa que falta o está modificado), pedí correr `scripts/instalar.ps1` y reiniciar la sesión, anunciá el handoff manual y no lances sin el agente (nunca lances `agy` sin `--agent constructor` ni `grok -p` directo).
   - Si `--con` o `--modelo` es desconocido, informá los valores válidos (`--con agy|claude|grok`; en Claude `haiku`, `sonnet`, `opus`, `fable`; en `agy` los de tu instalación; en `grok` los de `grok models`), no lanza otro constructor ni modelo en su lugar sin pedido del usuario, y anunciá el handoff manual.
   - Si algo más falla, anunciá el handoff manual con el motivo.
3. **Lanzar**, en segundo plano y desde la carpeta del repo (no desde un worktree: la nota de `apply\` usa el nombre de la carpeta). Antes de lanzar (y en cada reintento después de commitear correcciones), guardá el commit actual con `git rev-parse HEAD`:
   - `agy`:
     - SDD: `agy -p "/openspec-apply-change <nombre>" --mode accept-edits --output-format json --print-timeout 60m --agent constructor` (sumar `--model <modelo>` solo si se pidió; si el usuario pidió correr también sus tareas, agregar los IDs al encargo después del nombre: `agy -p "/openspec-apply-change <nombre>. El usuario pidió correr también sus tareas: <IDs>" …`).
     - ODD: `agy -p "/odd-apply <nombre>" --mode accept-edits --output-format json --print-timeout 60m --agent constructor` (sumar `--model <modelo>` solo si se pidió).
   - `claude`: lanzá la herramienta `Agent` con `subagent_type: constructor` en segundo plano, pasando `model` solo si se pidió (`haiku`, `sonnet`, `opus` o `fable`). El encargo nombra el change u ODD, la rama y la carpeta del repo, y remite al contrato del constructor (si el usuario pidió correr también sus tareas, agregá `El usuario pidió correr también sus tareas: <IDs>`); no le pidas usar `openspec-apply-change`, que en Claude solo anuncia el handoff.
   - `grok`: ejecutá en segundo plano `pwsh -NoProfile -File "$env:SDD_CONFIG_REPO\scripts\lanzar-grok.ps1" -Nombre <nombre>` (sumando `-Odd`, `-Modelo <modelo>` y `-Tareas "<IDs>"` si corresponden). Nunca llames a `grok -p` directamente.
   Mientras corre, Claude no cambia de rama ni edita el repo.
4. **Al terminar:** corré `pwsh -NoProfile -File "$env:SDD_CONFIG_REPO\scripts\revisar-constructor.ps1" -Desde <commit> -Nombre <nombre>` (sumar `-Odd` en ODD) antes de `/branch-pr`. Mirá también el código de salida de `agy` o el estado del subagente, los commits nuevos, las tareas de `tasks.md` y la nota de `apply\`. En ODD, la evidencia está en el documento. Lo que diga el mensaje no alcanza.
   - Si la revisión da distinto de 0, si `SDD_CONFIG_REPO` no está definida, o si el subagente falla o se corta, frena antes de `/branch-pr` sin abrir PR ni correr verify y avisa al usuario con los motivos, sin revertir nada.
5. **Verificar:** si la revisión dio 0 y hay commits y evidencia, `/branch-pr` si todavía no hay PR, y `/opsx:verify <nombre>` o `/odd:verify <nombre>`. Lo que el constructor no pudo correr de las tareas pedidas por el usuario (por ejemplo, una prueba que necesita otra sesión de Claude), lo corre Claude en el verify. Si lo único pendiente son tareas pedidas que ya tienen evidencia, Claude termina el verify y pide juntas la confirmación y la aprobación del merge. En los reintentos (máximo 2) usá el mismo constructor y modelo.
6. **Corregir:** si hay observaciones que el Agente puede resolver, sumar `## Corrección del verify <n>` con sus tareas en `tasks.md` (en ODD, en `## Checklist`), commitear solo esos artefactos y volver al paso 2. Máximo 2 reintentos.
7. **Frenar y avisar** si pasa algo de esta lista:
   - código distinto de 0 (en `lanzar-grok.ps1`, 2 es "no se lanzó" y 3, igual que en `agy`, es corte por tiempo);
   - el Agente pregunta algo o informa un bloqueo;
   - no hay commits o falta la evidencia;
   - queda una tarea `(lo corre el usuario)` que el usuario no pidió correr;
   - la corrección exige cambiar el alcance o una spec;
   - se usaron los 2 reintentos.
8. **Merge:** nunca sin la aprobación explícita del usuario.

**Guardrails**
- NUNCA escribir código de producción — Claude es arquitecto, no constructor
- Always read context files before announcing handoff
- If task is ambiguous, pause and ask before announcing handoff
- Pause on errors, blockers, or unclear requirements — don't guess
- Use contextFiles from CLI output, don't assume specific file names

**Fluid Workflow Integration**

This skill supports the "actions on a change" model:

- **Can be invoked anytime**: Before all artifacts are done (if tasks exist), after partial implementation, interleaved with other actions
- **Allows artifact updates**: If implementation reveals design issues, suggest updating artifacts - not phase-locked, work fluidly
