---
tipo: odd
nombre: explore-preguntas-simples
creado: 2026-12-28
estado: listo-para-verify
branch: odd/explore-preguntas-simples
---

## Objetivo
Que `/opsx:explore`, ante un proyecto o tema nuevo, ayude a sacar las dudas del negocio con preguntas simples y de a una.

## Problema
El explore dice que haga preguntas, pero no cuáles ayudan cuando se arranca de cero ni cómo hacerlas. Se probó resolverlo con un documento nuevo en `/ficha` (issue #99) y se descartó: se superponía con el explore, y las preguntas largas y juntas no se entendían.

## Alcance
- Incluye: una sección corta en la skill explore y su comando generado.
- No incluye: archivos nuevos por proyecto, preguntas en otros comandos, ni cambios en `/ficha`, el propose o el SRS.
- Cambio de spec: ninguno
- Archivos permitidos: `skills/openspec-explore/SKILL.md`, `.claude/commands/opsx/explore.md` (generado), `docs/odd/explore-preguntas-simples.md`

## Clasificación
ODD: ninguna spec vigente describe cómo pregunta el explore (K1); no toca datos, seguridad ni dependencias (K2 a K4); no cambia contratos ni arquitectura (K5, K6, K10); 2 archivos (K7); el qué está claro (K8).

## Checklist
- [x] 1. En `skills/openspec-explore/SKILL.md`, agregar esta sección antes de `## OpenSpec Awareness`, seguida de una línea `---`, con el texto tal cual:

```markdown
## Starting Something New

When the user brings a new project, or a topic whose business rules are not clear yet, help them find what is missing. Use plain, everyday questions, and ask ONE at a time in the conversation (not in a form):

1. "¿Quién lo va a usar?"
2. "¿Qué cosa no puede pasar nunca?"
3. "¿Qué es lo que más se va a hacer ahí?"
4. "¿Hay algo que todavía no sepas o que tenga que definir otra persona?"

- Skip what the user already said or what the repo answers. This is a guide, not a script.
- "No sé" is a valid answer: note it as an open question and move on.
- If the user does not understand a question, give a short example from their own topic instead of repeating it.
- When it is clear, sum it up in a few lines. If the user goes on to `/opsx:propose`, carry it over: what can never happen becomes scenarios in the specs, and what is still unknown is asked before writing the design.
```

- [x] 2. Regenerar `.claude/commands/opsx/explore.md` con `pwsh scripts/generar-plantillas.ps1`, sin editarlo a mano.
- [x] 3. Correr `pwsh -NoProfile -File tests/ejecutar.ps1`.

## Criterios de aceptación
- CA1: la sección está en la skill y en el comando generado, con el mismo texto — Evidencia esperada: diff.
- CA2: el diff no toca otros archivos — Evidencia esperada: salida de `git diff --stat master`.
- CA3: la suite pasa — Evidencia esperada: salida de consola en verde.

## Evidencia
- CA1: la sección "Starting Something New" se agregó con el mismo texto en `skills/openspec-explore/SKILL.md` y `.claude/commands/opsx/explore.md` (16 líneas cada uno). `generar-plantillas.ps1 -Comprobar`: "OK: Todas las plantillas, comandos y el bloque de reglas están sincronizados."
- CA2: `git diff --stat` muestra solo esos dos archivos y este documento.
- CA3: los 27 archivos de `tests/`, cada uno en su proceso aislado y de a 6 en paralelo: `archivos=27 OK=295 FALLA=0 rc!=0: 0 en 268s`. `sincronizar-proyecto.ps1 -Comprobar`: "Todos los archivos están al día."

## Progreso
2026-12-28: documento redactado — Claude
2026-12-28: implementado por Claude a pedido del usuario (son archivos `.md` de configuración global)

## Próximo paso
Merge del PR y `/odd:close explore-preguntas-simples`.
