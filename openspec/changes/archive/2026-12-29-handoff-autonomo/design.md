# Design

## Context

`skills/openspec-apply-change/SKILL.md` termina en "STOP — Esperar confirmación del usuario" y `skills/odd-change/SKILL.md` anuncia `/odd-apply` y frena. `.claude/commands/opsx/apply.md` y `odd.md` se generan desde esas skills.

Comprobado el 29/12/2026 con agy 1.6.5:

| Prueba | Resultado |
|---|---|
| `agy -p "<texto>" --mode accept-edits --output-format json` | código 0 y un JSON con `status: SUCCESS`, `response` y `conversation_id` |
| Con `--print-timeout 1s` | código 3, `status: ERROR`, `finished_reason: print_timeout` |
| Opciones de `agy --help` | `-p`, `--mode`, `--print-timeout` (`0` espera hasta el final), `--resume` y `--conversation`; no figura `-r` |

## Goals / Non-Goals

**Goals:** que el usuario no tenga que copiar comandos entre ventanas, sin perder la separación de roles ni el control del merge.

**Non-Goals:** los de `proposal.md`.

## Decisions

### D1. Los pasos van en una sola skill
La sección `## Modo autónomo` vive en `skills/openspec-apply-change/SKILL.md`. La skill de ODD y el `CLAUDE.md` remiten a ella, para no repetir el texto.

Descartado: un script `scripts/ciclo.ps1`. El verify y las correcciones los decide Claude; un script solo cubriría el lanzamiento, que es una línea.

### D2. Contenido de `## Modo autónomo`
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

### D3. Texto para la skill de ODD
Después del anuncio del paso 7: "Si el usuario pidió el modo autónomo, en lugar de frenar seguí la sección `## Modo autónomo` de la skill `openspec-apply-change` con `/odd-apply <nombre>`."

### D4. Textos para `.claude/CLAUDE.md`
- Regla absoluta, después de "anuncia el handoff al Agente y espera": "Si el usuario pide el modo autónomo (`/opsx:apply <nombre> --auto`), Claude lanza al Agente con `agy -p`, verifica y relanza con un máximo de 2 reintentos; el merge lo aprueba el usuario. Los pasos están en la skill `openspec-apply-change`."
- Regla 8, al final: "En modo autónomo, en lugar de anunciarlo lanza al Agente."

### D5. El tope son 2 reintentos, 3 lanzamientos en total
Coincide con la regla vigente "Si el Agente falla 2 veces en la misma tarea → escalar al usuario" y con lo que pidió el usuario.

## Risks / Trade-offs

- [El Agente corre con `always-proceed` y sin nadie mirando] → los controles son las reglas del Agente, el verify y el merge aprobado por el usuario. Los bloqueos técnicos se tratan en el #109.
- [Dos agentes sobre la misma carpeta] → Claude no edita mientras el Agente trabaja, y el control de cambios sin commitear frena si hay trabajo de otro.
- [Consumo de tokens sin supervisión] → tope de reintentos y límite de 60 minutos por lanzamiento.
- [agy cambia sus opciones] → el código distinto de 0 frena el ciclo; la comprobación de CLIs está en el #114.

## Impacto en proyectos existentes

- El modo es opcional: ningún proyecto cambia si no se pide.
- Cada máquina necesita `git pull` e `instalar.ps1` para tener las skills nuevas.
- En proyectos con Cursor o Copilot como Agente sigue el handoff manual.

## Impacto en el sistema

- **Componentes afectados:** skills y comandos de Claude en cada máquina, y Antigravity, que pasa a ser lanzado por Claude.
- **Atributos de calidad:** mantenibilidad (alta): los pasos están en un solo lugar y los comandos se generan — Verificación: revisión del diff: los pasos de D2 solo en `skills/openspec-apply-change/SKILL.md` y su comando generado.
- **Decisiones de arquitectura:** ADR nuevo: 0012.
- **Deuda técnica:** ninguna.

## ADR

```markdown
# 0012. Handoff autónomo con agy

Estado: aceptada
Fecha: 2026-12-29
Change: handoff-autonomo

## Contexto
El handoff entre Claude y el Agente lo hacía el usuario: copiaba el comando en Antigravity, esperaba y volvía a Claude para el verify, y repetía el ciclo con cada corrección. `agy -p` permite correr al Agente sin interfaz y devuelve un código de salida y un JSON con el estado. Es un compromiso entre fluidez (que el ciclo avance sin el usuario) y control (que alguien mire lo que hace un Agente sin bloqueos técnicos, ver ADR 0011).

## Alternativas
- Seguir con el handoff manual: el usuario tiene que estar presente en cada paso.
- Que Claude implemente: rompe la separación entre quien diseña y quien construye.
- Un script que lleve el bucle: el verify y las correcciones necesitan criterio; el script solo cubriría el lanzamiento.
- Modo autónomo por defecto: el usuario perdería el control sin haberlo pedido.

## Decisión
Modo autónomo opcional. Claude lanza a Antigravity con `agy -p`, decide con el código de salida, los commits y la evidencia, corre el verify y relanza con un máximo de 2 reintentos. Frena ante errores, preguntas, tareas del usuario o cambios de alcance. El merge siempre lo aprueba el usuario.

## Consecuencias
- Positivas: el ciclo de un change avanza sin intervención; los roles no cambian; el tope evita bucles y consumo sin límite.
- Negativas: el Agente trabaja sin supervisión y sin bloqueos técnicos hasta el verify; el modo depende de las opciones de `agy` y no sirve para Cursor ni Copilot.
```

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/handoff-autonomo.Tests.ps1` | `tests/` |
| `docs/adr/0012-handoff-autonomo-con-agy.md` | `docs/` (implícita) |

## Security Layer

Tipo de proyecto: `tooling`.

- El merge queda fuera del modo autónomo — Verificación: S14
- El ciclo tiene un tope y motivos cerrados para frenar — Verificación: S11 y S13
- No se usa `--dangerously-skip-permissions` — Verificación: revisión del diff: la opción no aparece en skills ni comandos
- Sin secretos ni rutas personales en las skills — Verificación: revisión del diff: sin credenciales ni `C:\Users\`

## Test Plan

- Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`
- Durante el apply se corren solo los archivos afectados; la suite completa, una vez al final, porque cambian skills y reglas que leen muchos tests.
- Las skills son instrucciones: los tests comprueban que cada regla está escrita en la sección correcta. Cada test acota la búsqueda a `## Modo autónomo`, no a todo el archivo.
- Cada test lleva el marcador `test-plan: handoff-autonomo/<ID>`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Modo autónomo opcional / Apply con --auto | auto | `tests/handoff-autonomo.Tests.ps1` |
| S02 | Modo autónomo opcional / Apply sin --auto | auto, en verde desde antes | ídem |
| S03 | Modo autónomo opcional / ODD en modo autónomo | auto | ídem |
| S04 | Controles antes de lanzar al Agente / Sin agy en la máquina | auto | ídem |
| S05 | Controles antes de lanzar al Agente / Cambios sin commitear | auto | ídem |
| S06 | Verify después del Agente / El Agente termina bien | auto | ídem |
| S07 | Verify después del Agente / El Agente dice que terminó sin dejar evidencia | auto | ídem |
| S08 | Reintentos con tope / Desvío corregible | auto | ídem |
| S09 | Cuándo frena el modo autónomo / Tarea del usuario pendiente | auto | ídem |
| S10 | Cuándo frena el modo autónomo / agy cortado por tiempo | auto | ídem |
| S11 | Reintentos con tope / Tope alcanzado | auto | ídem |
| S12 | Modo autónomo documentado / Reglas y guías | auto | ídem |
| S13 | Cuándo frena el modo autónomo (la lista de motivos está completa) | auto | ídem |
| S14 | Cuándo frena el modo autónomo / Verify aprobado | auto | ídem |
| S15 | Rol de Claude en apply / El handoff nombra el comando de cada agente | auto, en verde desde antes | ídem |
| S16 | Rol de Claude en apply / apply anuncia el handoff en lugar de implementar (el paso 6 remite al modo autónomo) | auto | ídem |
| M01 | Ciclo real con `agy -p` | manual: la corre Claude en el verify, porque necesita una sesión de Claude que lance al Agente; comparar el ciclo de este change con los pasos de D2 | — |

Caracterización:

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/generar-comandos.Tests.ps1` (sin modificar) | Los comandos se generan desde las skills | Ninguno |
| C02 | `tests/clasificacion-odd.Tests.ps1` (sin modificar) | Secciones y pasos de la skill de ODD | Ninguno; S03 cubre el agregado |
| C03 | `tests/claude-md-liviano.Tests.ps1` (sin modificar) | El detalle operativo queda fuera del `CLAUDE.md` | Ninguno; S12 cubre el agregado |

## Open Questions

Ninguna.
