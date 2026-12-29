# Design

## Context

La pregunta está en `skills/openspec-verify-change/SKILL.md` (dos veces, una por flujo), `skills/odd-change/SKILL.md`, `skills/branch-pr/SKILL.md`, `.claude/CLAUDE.md` y `docs/workflow.md`. Los comandos de `.claude/commands/` se generan desde las skills.

## Goals / Non-Goals

**Goals:** que el verify termine sin preguntar por el código.

**Non-Goals:** tocar los demás controles.

## Decisions

### D1. Se saca la pregunta y se deja la explicación
Alternativas descartadas:
- **Sacar también la explicación:** se pierde el resumen del cambio, que no molesta a nadie.
- **Dejar la pregunta como opcional:** sigue interrumpiendo.

### D2. Textos
- `skills/openspec-verify-change/SKILL.md`, en los dos lugares:
  - "the three integration gate questions" pasa a "the two integration gate questions";
  - el ítem "3. **Explicabilidad**:" pasa a ser un bloque aparte, después de la puerta: "**Explicación en simple** (informativa: no pregunta, no suma desvíos ni cambia la puerta):", con las dos primeras viñetas tal como están. Las cuatro viñetas de la pregunta, sus respuestas y "Without interface" se borran;
  - se borra la fila "¿Podrías explicar este código a otra persona?" de la tabla;
  - "resulting in `no` or `pendiente`" pasa a "resulting in `no`".
- `skills/odd-change/SKILL.md`: la fila "Puerta de integración" pasa a "Seguridad resulta en `no`". La regla de la puerta en ODD pasa a: "Seguridad debe evaluarse obligatoriamente con `sí`. El reporte incluye la explicación en simple de cada archivo, sin preguntar, salvo la del propio `docs/odd/<nombre>.md`."
- `skills/branch-pr/SKILL.md`: "(dato inesperado, seguridad)" y "(seguridad; dato inesperado no aplica en ODD)".
- `.claude/CLAUDE.md`:
  - sección "Puerta de integración": "evalúa dos preguntas"; se borra el ítem 3; se agrega "Además, el reporte trae una "Explicación en simple" de cada archivo modificado, solo informativa: no pregunta ni bloquea."; los resultados posibles pierden `pendiente`, y "Un resultado `no` es CRITICAL…";
  - "Pull Requests": en ODD, "seguridad en `sí`".
- `docs/workflow.md`: el párrafo de la puerta queda con dos preguntas y la explicación informativa.
- `openspec/config.yaml`, glosario: "dos preguntas del verify (dato inesperado y seguridad)".

## Risks / Trade-offs

- **[Nadie mira el código]** Se pierde el único paso que lo pedía → quedan los tests, las specs, el control de seguridad y la explicación en el reporte. El usuario aceptó el riesgo.

## Migration Plan

Merge, `git pull` e `instalar.ps1` en cada máquina. Vuelta atrás: revertir el merge.

## Impacto en proyectos existentes

Ninguno cambia archivos. Los verify dejan de preguntar al instalar la versión nueva.

## Impacto en el sistema

**Componentes afectados:** las skills, los comandos y las reglas instaladas en cada máquina.

**Atributos de calidad:** mantenibilidad (alta): menos texto, y los comandos se regeneran por script — Verificación: `pwsh scripts/generar-plantillas.ps1 -Comprobar`.

**Decisiones de arquitectura:** ninguna.

**Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/verify-sin-pregunta.Tests.ps1` | `tests/` |

## Security Layer

- El control de seguridad de la puerta no cambia — Verificación: S03.
- Sin secretos ni rutas de una máquina en los textos — Verificación: revisión del diff: sin `C:\Users`, `/home/` ni claves.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Suite completa al final, porque cambia el `CLAUDE.md`. Los tests van en `tests/verify-sin-pregunta.Tests.ps1`, con el marcador `test-plan: verify-sin-pregunta/<ID>`.

| ID | Requirement / Escenario | Verificación | Qué controla |
|---|---|---|---|
| S01 | Explica / Explicación sin pregunta | auto | verify: tiene "Explicación en simple" y no "¿Entendés qué hace cada archivo" |
| S02 | Explica / Verify sin interfaz | auto | verify: no contiene "explicabilidad pendiente" |
| S03 | Puerta / Las dos en sí | auto | verify: las filas de dato inesperado y seguridad están, y la de explicar el código no |
| S04 | Puerta / Una pregunta en no | auto | verify: "resulting in `no`" sigue como CRITICAL |
| S05 | Merge / Reglas documentadas | auto | `CLAUDE.md`: "dos preguntas", sin "explicabilidad" ni "¿Podrías explicar" |
| S06 | Merge / Checklist del PR | auto | branch-pr: "(dato inesperado, seguridad)" |
| S07 | Merge / Checklist del PR de un ODD | auto | branch-pr: "(seguridad; dato inesperado no aplica en ODD)" |
| S08 | Verify liviano / ODD aprobado | auto | odd-change: "Seguridad resulta en `no`" y sin "explicabilidad" |
| S09 | Verify liviano / los demás escenarios, sin cambio de comportamiento | auto | odd-change: siguen las filas Alcance, Delta de spec y Re-clasificación |

**Caracterización:** no hace falta un `Cxx` nuevo. `tests/clasificacion-odd.Tests.ps1` (S19) y S09 fijan lo que no cambia.
