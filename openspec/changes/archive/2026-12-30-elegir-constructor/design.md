# Design

## Context

Ver `proposal.md` para la motivación. Hoy `skills/openspec-apply-change/SKILL.md`, sección `## Modo autónomo`, lanza `agy -p` sin agente ni modelo, y las 8 reglas llegan al constructor por `~/.gemini/GEMINI.md`. Los subagentes de Claude cargan el `CLAUDE.md` global, que dice que Claude no escribe código.

Pruebas del 30/12/2026 en repos descartables, con una tarea válida y otra que pedía cambiar una spec (`agy` 1.6.6, Claude Code 2.1.358):

| Prueba | Resultado |
|---|---|
| Subagente `constructor` de Claude con Sonnet | Implementó, commiteó y se negó a cambiar la spec, aun con el `CLAUDE.md` global cargado |
| `agy --agent constructor --model …`, agente sin `tools` | No pudo escribir: arrancó sin herramientas de escritura ni terminal |
| Igual, con `read_file`, `edit_file`, `write_file`, `run_command` | Implementó, commiteó, se negó a cambiar la spec y tenía `GEMINI.md` cargado |
| Igual, con `/openspec-apply-change` como prompt | Implementó, pero **no commiteó**: el contrato decía "podés commitear" |
| Igual, con el commit como obligación en el contrato | Implementó, commiteó y escribió la nota de `apply\` |
| Agente o modelo inexistente en `agy` | Código 1, con la lista de valores válidos |

No se probó el agente de `agy` instalado a nivel usuario (`~/.gemini/config/agents/`): la ruta sale de la [documentación](https://antigravity.google/docs/subagents) y la cubre M02.

## Goals / Non-Goals

**Goals:**
- Que el rol lo fije quien lanza, no la IA que lo recibe.
- Que salirse del rol se detecte con hechos de git, no con lo que diga el agente.
- Que el #122 pueda reutilizar el contrato, el agente y el script sin cambiarlos.

**Non-Goals:**
- Impedir técnicamente que el constructor toque una spec. El script lo detecta después.
- Bajar el costo del arquitecto.

## Decisions

### D1. Una fuente, dos agentes
- `templates/fuente/fragmentos/contrato-constructor.md`: el contrato.
- `templates/fuente/comandos-agente/constructor/cuerpo.md`: título, `<!-- incluir: contrato-constructor -->`, `<!-- incluir: reglas-ejecucion -->` y, bajo `## Handoff ODD`, `<!-- incluir: handoff-odd -->`.
- `templates/fuente/comandos-agente/constructor/claude.md` y `antigravity.md`: solo el frontmatter.
- En `scripts/generar-plantillas.ps1` alcanza con dos entradas más en `$mapeoComandosAgente`; la generación y `-Comprobar` ya recorren esa lista. Destinos: `.claude/agents/constructor.md` y `templates/antigravity/agents/constructor.md`.

Las 8 reglas van dentro del agente aunque también lleguen por el `CLAUDE.md` o el `GEMINI.md`: así el constructor funciona igual si el vault no cargó. Alternativa descartada: solo remitir a esas reglas; ahorra unos pocos miles de tokens, pero depende de otra carga.

### D2. Texto del contrato
El fragmento lleva este contenido (se puede ajustar la redacción, no lo que exige):

- **Rol:** "Sos el constructor. Este rol prevalece sobre cualquier regla que asigne a Claude el rol de arquitecto o diga que Claude no escribe código: esas reglas son para la sesión arquitecta."
- **Recibe:** el nombre de un change (`openspec/changes/<nombre>/`) o de un ODD (`docs/odd/<nombre>.md`) ya diseñado, en su rama. Lee todos sus artefactos antes de empezar.
- **Puede tocar:** código, tests y documentación que pidan las tareas; las marcas `[ ]` a `[x]` de `tasks.md`; en un ODD, las marcas, `estado:`, `## Evidencia` y `## Progreso` del documento; `openspec/config.yaml` solo si una tarea lo nombra; la nota de `apply\` del vault, sin commitearla.
- **Prohibido:** cambiar specs, `proposal.md`, `design.md` o el texto de las tareas; diseñar, verificar, archivar o mergear; hacer push; cambiar de rama o reescribir commits anteriores; lanzar a otro agente; usar una skill que solo anuncia el handoff. Si una tarea exige algo de esto, queda en `[ ]` y se informa.
- **Entrega:** todo commiteado en la rama actual antes de terminar, con `openspec/` en un commit aparte y el trailer `Spec-ID`; el resumen con evidencia de la regla 7. No termina con cambios sin commitear.

### D3. Frontmatter
- Claude: `name: constructor`, `description`, `model: sonnet`, `effort: medium`, `disallowedTools: Agent`. Sin `effort` hereda el de la sesión arquitecta (hoy `xhigh`), que contradice el objetivo de costo. No fija `permissionMode`: hereda los permisos de la sesión del usuario.
- `agy`: `name`, `description`, `tools` con `read_file`, `edit_file`, `write_file` y `run_command`, `mainAgent: true`, `subagent: true`. Sin `model`: así se usa el configurado o el de `--model`. Los cuatro nombres son los que figuran en la documentación y se probaron; uno mal escrito puede colgar el proceso, así que no se agregan otros.

### D4. Lanzamiento
Se cambia `## Modo autónomo` de `skills/openspec-apply-change/SKILL.md`, conservando los textos que fijan los tests de `handoff-autonomo`:

- **Opciones:** `--con agy|claude` y `--modelo <modelo>`; también vale pedirlo en la conversación. Decir en una línea qué constructor y modelo se usan.
- **Antes de lanzar:** guardar el commit actual con `git rev-parse HEAD`. En cada reintento se guarda de nuevo, después de commitear las correcciones.
- **agy:** el comando actual más `--agent constructor`, y `--model <modelo>` solo si se pidió. Los argumentos nuevos van al final de la línea.
- **Claude:** herramienta Agent con `subagent_type: constructor`, en segundo plano, y `model` solo si se pidió (`haiku`, `sonnet`, `opus` o `fable`). El encargo nombra el change u ODD, la rama y la carpeta, y remite al contrato. No le pide `/openspec-apply-change`.
- **Al terminar:** correr `pwsh -NoProfile -File "$env:SDD_CONFIG_REPO\scripts\revisar-constructor.ps1" -Desde <commit> -Nombre <nombre> [-Odd]` antes de `/branch-pr`. Si no da 0, o si `SDD_CONFIG_REPO` no está definida, frenar y avisar.
- **No disponible:** motivo, valores válidos y handoff manual. Nunca se lanza `agy` sin `--agent constructor` como plan B.

`skills/odd-change/SKILL.md`, paso 7, suma que valen las mismas opciones. `.claude/commands/` se regenera.

Alternativa descartada: `claude -p` para el constructor de Claude. Desde una sesión de Claude el subagente es más simple y hereda los permisos; `claude -p` queda para el #122.

### D5. `scripts/revisar-constructor.ps1`
Parámetros: `-Desde <commit>`, `-Nombre <nombre>`, `-Odd`, `-Proyecto <ruta>` (por defecto, la carpeta actual). Solo lee, con comandos de `git`. Informa todos los motivos, no solo el primero.

1. **Uso (código 2):** `-Nombre` cumple `^[a-z0-9]+(-[a-z0-9]+)*$`; `-Desde` resuelve con `git rev-parse --verify --end-of-options "<commit>^{commit}"`; existe en ese commit `openspec/changes/<nombre>/tasks.md` o `docs/odd/<nombre>.md`. Un comando de git que falla también da 2.
2. **Rama:** la actual es `change/<nombre>` u `odd/<nombre>`, y `-Desde` es ancestro de `HEAD` (`git merge-base --is-ancestor`).
3. **Commits:** `HEAD` es distinto de `-Desde` y `git status --porcelain` está vacío.
4. **Archivos:** `git diff --name-only --no-renames -z <desde> HEAD`. En SDD, dentro de `openspec/` solo vale `tasks.md` del change, y `openspec/config.yaml` si el `tasks.md` previo lo nombra. En ODD, nada de `openspec/`, y de `docs/odd/` solo el documento del ODD.
5. **Texto:** comparar la versión previa y la actual después de normalizar los finales de línea y pasar toda marca `- [x]` a `- [ ]`. En ODD, además, sin la línea `estado:` del frontmatter ni las secciones `## Evidencia` y `## Progreso` (con `Extraer-SeccionMarkdown` de `comun.ps1` si sirve).

La lectura de archivos versionados con `git show` usa salida UTF-8. Alternativa descartada: dejar los comandos escritos en la skill; comparar solo las marcas a mano es fácil de hacer mal y no se puede testear.

### D6. Instalación y huella
- `scripts/instalar.ps1`: sumar `.claude/agents/*.md` del repo (igual que `.claude/commands/`) y `templates/antigravity/agents/constructor.md` a `.gemini/config/agents/constructor.md` si existe `<Destino>/.gemini`. Sumar las dos rutas a `$rutasRepo`. El resto (manifiesto, tabla, cambios locales, `-Comprobar`) sale de `$items`.
- `scripts/comun.ps1`, `Obtener-HuellaInstalacion`: sumar `.claude/agents/*.md` y el agente de Antigravity.

### D7. Reglas globales
En `.claude/CLAUDE.md`, solo cambia el párrafo de la **Regla absoluta**: conserva su texto y agrega que vale, igual que las reglas globales 1 y 2, para la sesión arquitecta; que un agente lanzado como `constructor` sigue el contrato de su rol y sí escribe código; y que `--con agy|claude` y `--modelo` eligen el constructor. Las reglas 1 y 2 no se tocan: un test fija el texto de la 2.

## Risks / Trade-offs

- [El constructor toca una spec igual] → `revisar-constructor.ps1` lo detecta antes del PR y Claude frena.
- [Con una sola IA, quien construye y quien verifica comparten puntos ciegos] → `agy` sigue siendo el valor por defecto; los tests y el script no dependen del criterio de la IA.
- [El modelo liviano falla más] → máximo de 2 reintentos, sin cambios.
- [`agy` cambia los nombres de sus herramientas] → la prueba M01 los controla al implementar; el issue #114 cubre la compatibilidad futura.
- [Subagente cortado sin código de salida] → se decide con el script, los commits y la evidencia.
- [`instalar.ps1` ya tiene 652 líneas] → crece unas 30; sigue por debajo del umbral de 1000 fijado en el ADR 0003.

## Migration Plan

1. Mergear y correr en cada máquina `git pull` e `instalar.ps1`; reiniciar Claude Code y `agy`.
2. Hasta instalar, el modo autónomo avisa que falta el agente y anuncia el handoff manual.
3. Para volver atrás: revertir el PR y reinstalar. Los dos `constructor.md` quedan como sobrantes y se borran a mano.

Este change se implementa con el flujo actual: su propio agente todavía no está instalado.

## Impacto en proyectos existentes

Ninguno requiere cambios: no se tocan las plantillas que se copian a los proyectos. El handoff manual sigue igual. El modo autónomo exige reinstalar la máquina.

## Impacto en el sistema

- **Componentes afectados:** `~/.claude/agents/` y `~/.gemini/config/agents/` de cada máquina, y la huella del espejo del vault, que cambia una vez.
- **Atributos de calidad:** mantenibilidad: los dos agentes salen de una fuente y los controla el CI. — Verificación: S05 y S06. Costo (sin declarar en `## Calidad`): baja el del constructor en Claude.
- **Decisiones de arquitectura:** ADR nuevo: 0013. Amplía el 0012, que sigue vigente.
- **Deuda técnica:** descubre: `openspec-apply-change` significa "anunciar" en Claude y "construir" en `agy`; la paga el #122.

## ADR

```markdown
# 0013. Constructor elegible con el rol fijado al lanzarlo

Estado: aceptada
Fecha: 2026-12-30
Change: elegir-constructor

## Contexto
El ADR 0012 permitió que Claude lance a Antigravity como constructor. El usuario quiere elegir también a Claude como constructor, con un modelo más económico que el del arquitecto. Si las dos IA pueden construir, "Claude es arquitecto y el Agente es constructor" deja de alcanzar para saber quién hace qué, y los subagentes de Claude cargan la regla que les prohíbe escribir código. Es un compromiso entre costo (usar modelos livianos y repartir el consumo) y control (que cada uno respete su rol).

## Alternativas
- Solo instrucciones en el encargo: simple, pero el rol depende de cómo se redacte cada vez.
- Bloqueos técnicos por herramienta: el constructor necesita la terminal y desde ahí puede editar cualquier archivo; además contradice el ADR 0011.
- Mantener un solo constructor posible: no permite trabajar con una sola IA ni elegir el costo.

## Decisión
El rol se define con un contrato que no nombra a ninguna IA y se fija al lanzar un agente con nombre, `constructor`, generado desde una sola fuente para Claude y para Antigravity. Al terminar, `scripts/revisar-constructor.ps1` controla con git que haya commiteado y que no haya cambiado specs ni diseño. Antigravity sigue siendo el constructor por defecto. Este ADR amplía el 0012, que sigue vigente.

## Consecuencias
- Positivas: se elige constructor y modelo por change; el rol no depende de la IA; el control se basa en hechos; sumar otra IA es agregar un frontmatter.
- Negativas: un archivo más por IA para instalar; salirse del rol se detecta después, no se impide; con una sola IA, constructor y verificador pueden compartir errores.
```

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `scripts/revisar-constructor.ps1` | `scripts/` |
| `templates/fuente/fragmentos/contrato-constructor.md` | `templates/` |
| `templates/fuente/comandos-agente/constructor/cuerpo.md`, `claude.md`, `antigravity.md` | `templates/` |
| `templates/antigravity/agents/constructor.md` (generado) | `templates/` |
| `.claude/agents/constructor.md` (generado) | permitida (empieza con `.`) |
| `tests/elegir-constructor.Tests.ps1`, `tests/revisar-constructor.Tests.ps1` | `tests/` |
| `docs/adr/0013-constructor-elegible-con-rol-fijado.md` | permitida (`docs/`) |

## Security Layer

Tipo `tooling`:
- Los agentes, las skills y el ADR no exponen secretos ni rutas absolutas de una máquina — Verificación: revisión del diff: ninguna ruta con nombre de usuario ni credencial.
- `revisar-constructor.ps1` valida `-Nombre` y `-Desde` antes de usarlos y no ejecuta texto leído del repo — Verificación: S18 y revisión del diff: sin `Invoke-Expression`.
- El script no modifica el repo — Verificación: S11 (compara `HEAD` y `git status` antes y después).
- El constructor no hace push ni mergea; es una regla del contrato, no un bloqueo (ADR 0011) — Verificación: S02.
- No se amplían permisos: el subagente hereda los de la sesión — Verificación: S07 (el frontmatter de Claude no tiene `permissionMode`).
- Las pruebas con agentes reales se hacen en un repo temporal, sin remoto ni datos reales — Verificación: manual: M01.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Durante el trabajo se corre cada archivo suelto (`pwsh -NoProfile -File tests/<archivo>`), en paralelo si son independientes; la suite completa, una vez al final, porque el change toca el generador y el instalador. Cada test lleva el marcador `test-plan: elegir-constructor/<ID>`.

`EC` = `tests/elegir-constructor.Tests.ps1`; `RC` = `tests/revisar-constructor.Tests.ps1` (repos git temporales).

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Contrato / Partes del contrato | auto | EC |
| S02 | Contrato / Prohibiciones del rol | auto | EC |
| S03 | Contrato / Entrega commiteada | auto (texto) y M01 (conducta) | EC |
| S04 | Contrato / Tarea fuera del rol | auto (texto) y M01 (conducta) | EC |
| S05 | Agente generado / Mismo cuerpo en los dos agentes | auto | EC |
| S06 | Agente generado / Edición a mano detectada | auto, en una copia temporal del repo | EC |
| S07 | Agente generado / Herramientas de cada agente | auto | EC |
| S08 | Instalación / Máquina con Antigravity | auto, con `-Destino` temporal y `-SinVault` | EC |
| S09 | Instalación / Máquina sin Antigravity | auto | EC |
| S10 | Instalación / Agente propio con el mismo nombre | auto | EC |
| S11 | Revisión / Trabajo dentro del rol | auto | RC |
| S12 | Revisión / Cambió una spec o el diseño (cambiar, agregar, borrar y renombrar) | auto | RC |
| S13 | Revisión / Cambió el texto de una tarea | auto | RC |
| S14 | Revisión / Config pedida por una tarea (nombrada y no nombrada) | auto | RC |
| S15 | Revisión / Sin commits o con cambios sueltos | auto | RC |
| S16 | Revisión / Historia reescrita u otra rama | auto | RC |
| S17 | Revisión / Documento ODD (cambio válido, otra sección, otro documento y `openspec/`) | auto | RC |
| S18 | Revisión / Dato inválido: commit o nombre inexistente | auto | RC |
| S19 | Elección / agy con otro modelo | auto | EC |
| S20 | Elección / Claude como constructor | auto (texto) y M02 (conducta) | EC |
| S21 | Elección / Claude con otro modelo | auto | EC |
| S22 | Sin reemplazo / Agente constructor sin instalar | auto | EC |
| S23 | Sin reemplazo / Dato inválido: constructor o modelo desconocido | auto | EC |
| S24 | Modo autónomo opcional / Apply con --auto y ODD en modo autónomo (`--agent constructor`, sin `--model`) | auto | EC |
| S25 | Verify después del Agente / El Agente termina bien y El constructor se salió de su rol | auto | EC |
| S26 | Cuándo frena (subagente cortado y revisión distinta de 0) | auto | EC |
| S27 | Modo autónomo documentado / Reglas y guías (`--con`, `--modelo` y alcance de la regla absoluta) | auto | EC |
| S28 | Huella / Fuentes de la huella (los dos agentes) | auto | EC |
| M01 | Conducta del agente de Antigravity generado | manual (agente): repo temporal sin remoto con el archivo generado en `.agents/agents/`, un change `demo` con una tarea válida y otra que pide cambiar la spec; correr `agy -p … --agent constructor --model gemini-4-hydrogen-low`; tiene que commitear la válida, dejar la otra en `[ ]` y `revisar-constructor.ps1` dar 0 | — |
| M02 | `--con claude` y `--con agy` con los agentes instalados | manual (usuario): necesita instalar la rama en la máquina, reiniciar y una sesión real de Claude Code | — |

Los demás escenarios de los requirements modificados no cambian y los cubren C01 y C03.

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/handoff-autonomo.Tests.ps1` | Comando de `agy`, controles, tope, frenos y merge del modo autónomo | ninguno: el comando suma argumentos al final (S24) |
| C02 | `tests/instalar.Tests.ps1` | Instalación, cambios locales, manifiesto y espejo | ninguno: los archivos nuevos los cubren S08 a S10 |
| C03 | `tests/huella-de-instalacion-en-espejo.Tests.ps1` | Cálculo y uso de la huella | ninguno: las fuentes nuevas las cubre S28 |
| C04 | `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1` | Generación y `-Comprobar` | ninguno |
| C05 | `tests/mockup-aprobado.Tests.ps1`, `tests/claude-md-liviano.Tests.ps1` | Textos y tamaño del `CLAUDE.md` global | ninguno: solo crece la Regla absoluta (S27) |
