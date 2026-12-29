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

1. **Cuándo:** el usuario lo pidió en la conversación o usó `--auto`. Si no, handoff manual.
2. **Controles:** `agy --version` responde; la rama es `change/<nombre>` u `odd/<nombre>`; `git status --porcelain` está vacío. Si algo falla, handoff manual con el motivo.
3. **Lanzar**, en segundo plano y desde la carpeta del repo (no desde un worktree: la nota de `apply\` usa el nombre de la carpeta):
   - SDD: `agy -p "/openspec-apply-change <nombre>" --mode accept-edits --output-format json --print-timeout 60m`
   - ODD: `agy -p "/odd-apply <nombre>" --mode accept-edits --output-format json --print-timeout 60m`
   Mientras corre, Claude no cambia de rama ni edita el repo.
4. **Al terminar:** mirar el código de salida, los commits nuevos, las tareas de `tasks.md` y la nota de `apply\`. En ODD, la evidencia está en el documento. Lo que diga el mensaje no alcanza.
5. **Verificar:** `/branch-pr` si todavía no hay PR, y `/opsx:verify <nombre>` o `/odd:verify <nombre>`.
6. **Corregir:** si hay observaciones que el Agente puede resolver, sumar `## Corrección del verify <n>` con sus tareas en `tasks.md` (en ODD, en `## Checklist`), commitear solo esos artefactos y volver al paso 2. Máximo 2 reintentos.
7. **Frenar y avisar** si pasa algo de esta lista:
   - código distinto de 0 (3 es corte por tiempo);
   - el Agente pregunta algo o informa un bloqueo;
   - no hay commits o falta la evidencia;
   - queda una tarea `(lo corre el usuario)`;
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
