# Design

## Context

- `skills/openspec-propose/SKILL.md`: el paso 4 crea los artefactos, el 5 valida, el 6 escribe en el vault y el 7 commitea.
- `skills/openspec-verify-change/SKILL.md` repite los controles en dos flujos: con Test Plan y sin Test Plan.
- El archive mueve la carpeta completa del change, así que el mockup se archiva sin cambios.

## Goals / Non-Goals

**Goals:** ver la pantalla antes de programarla, con una sola pregunta.

**Non-Goals:** exigir fidelidad de píxel.

## Decisions

### D1. Un archivo HTML en la carpeta del change
Alternativas descartadas:
- **Figma o similar:** suma una cuenta y una integración externa.
- **Sistema de diseño por proyecto, como Active Stack:** varios archivos y otra aprobación para un problema que se resuelve con uno.
- **Imagen:** no se ve cómo se adapta al celular ni la puede leer bien el Agente.

### D2. Texto de `skills/openspec-propose/SKILL.md`
Paso nuevo `4b`, después del 4:

```markdown
4b. **Mockup (solo con pantallas)**

   Solo si `project_type` es `frontend` o `fullstack` y el change agrega o cambia una pantalla. Si no, saltear sin preguntar.

   - Crear `mockup.html` en la carpeta del change: un solo archivo, sin recursos externos, que se vea bien en celular y escritorio, con datos inventados y sin nombres de clientes ni sistemas internos. Si la aplicación ya tiene un estilo, seguirlo.
   - Dar al usuario la ruta del archivo para abrirlo en el navegador y preguntar una vez con **AskUserQuestion**: "Aprobar", "Cambiar algo" o "Seguir sin mockup".
   - "Aprobar": agregar `Mockup: aprobado (AAAA-MM-DD)` al `## Context` del `design.md`, y pedir en la tarea de la pantalla que siga `mockup.html`.
   - "Cambiar algo": ajustar el mockup y volver a preguntar.
   - "Seguir sin mockup": borrar `mockup.html` y seguir.
   - Sin respuesta o sin interfaz interactiva: no anunciar el handoff y decir que falta aprobar el mockup.
```

### D3. Texto de `skills/openspec-verify-change/SKILL.md`
En los dos flujos, después de los controles de arquitectura de software:

```markdown
   - **Mockup**: solo si la carpeta del change tiene `mockup.html`. Comparar la pantalla implementada con el mockup (elementos, textos y disposición, no píxeles) y reportar WARNING por cada diferencia. Si no se puede ver la pantalla, comparar con el código y reportar SUGGESTION "pantalla sin mirar: abrirla y compararla con mockup.html". Nunca CRITICAL.
```

### D4. Texto de `.claude/CLAUDE.md`
En "Reglas globales", al final de la regla 2: "El `mockup.html` de un change es un artefacto de spec, no código."

## Risks / Trade-offs

- **[Una pregunta más]** → solo en changes con pantallas, y se puede saltear.
- **[El mockup promete algo caro de programar]** → Claude lo arma después del design, con el alcance ya definido.

## Migration Plan

Merge, `git pull` e `instalar.ps1` en cada máquina. Vuelta atrás: revertir el merge.

## Impacto en proyectos existentes

Solo cambia el propose de los proyectos `frontend` y `fullstack`. Los changes en curso no se tocan.

## Impacto en el sistema

**Componentes afectados:** las skills, los comandos y las reglas instaladas en cada máquina.

**Atributos de calidad:** mantenibilidad (alta): los comandos se regeneran por script — Verificación: `pwsh scripts/generar-plantillas.ps1 -Comprobar`.

**Decisiones de arquitectura:** ninguna.

**Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/mockup-aprobado.Tests.ps1` | `tests/` |

## Security Layer

- El mockup usa datos inventados y no nombra clientes ni sistemas internos — Verificación: S01.
- El mockup no carga recursos externos — Verificación: S01.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Suite completa al final, porque cambia el `CLAUDE.md`. Los tests van en `tests/mockup-aprobado.Tests.ps1`, con el marcador `test-plan: mockup-aprobado/<ID>`.

| ID | Requirement / Escenario | Verificación | Qué controla |
|---|---|---|---|
| S01 | Antes del handoff / Pantalla nueva | auto | propose, `4b`: `mockup.html`, "sin recursos externos", "datos inventados" y "Aprobar" |
| S02 | Antes del handoff / Pide un cambio | auto | propose, `4b`: "volver a preguntar" |
| S03 | Antes del handoff / Seguir sin mockup | auto | propose, `4b`: "borrar `mockup.html` y seguir" |
| S04 | Antes del handoff / Sin pantallas | auto | propose, `4b`: "`frontend` o `fullstack`" y "saltear sin preguntar" |
| S05 | Guía / Tarea de la pantalla | auto | propose, `4b`: "Mockup: aprobado (AAAA-MM-DD)". `CLAUDE.md`: el texto de D4 |
| S06 | Verify / Falta un elemento | auto | verify: el control Mockup con WARNING, dos veces |
| S07 | Verify / No se puede abrir la pantalla | auto | verify: SUGGESTION "pantalla sin mirar" y "Nunca CRITICAL", dos veces |

**Caracterización:** no hace falta: solo se agrega texto, y la suite vigente cubre lo demás.
