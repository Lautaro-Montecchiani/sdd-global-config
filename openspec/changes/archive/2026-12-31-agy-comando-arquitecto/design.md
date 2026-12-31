# Design

## Context

Ver `proposal.md` para la motivación. `agy` ya tiene skills propias en `~/.gemini/skills/` (`odd-apply` se genera e instala desde este repo) y lee `~/.gemini/GEMINI.md`, que le asigna el rol de constructor.

Prueba previa del 31/12/2026: un borrador de la skill en un proyecto inventado con tres defectos puestos a propósito (una tarea marcada sin hacer, una validación que falta y un test que nunca falla), pidiéndole el verify en la misma línea.

| Modelo | Tiempo | Resultado |
|---|---|---|
| `gemini-4-hydrogen-medium` | 56 s | Tomó el rol, usó nuestra skill y encontró los tres; respondió mal una de las dos preguntas de la puerta de integración |
| `gemini-4-neon-high` | 2 min 24 s | Tomó el rol, usó nuestra skill, encontró los tres y respondió bien la puerta |

Ninguno tocó el código ni el vault real. Las dos corridas gastaron el 2% de la cuota de 5 horas de Gemini. El 30/12, un verify más grande con Claude Opus 5.5 High en `agy` había gastado el 84% de la suya.

Las decisiones las eligió Claude: el usuario pidió el ciclo completo. Se revisan en el PR.

## Goals / Non-Goals

**Goals:**
- Que el usuario solo tenga que recordar una palabra, y que olvidarla no lleve a un verify sin controles.
- Una sola fuente para las skills de arquitecto.

**Non-Goals:**
- Garantizar que `agy` respete el rol: son instrucciones, sin bloqueos técnicos (ADR 0011).

## Decisions

### D1. Skill que remite, no que copia
`templates/fuente/comandos-agente/arquitecto/cuerpo.md` y `antigravity.md` (frontmatter con `name: arquitecto` y una `description` que diga que se usa solo a pedido del usuario). Una entrada más en `$mapeoComandosAgente`, con destino `templates/antigravity/skills/arquitecto/SKILL.md`.

El cuerpo lleva estas partes; se puede ajustar la redacción, no lo que exige:

1. **Control previo y rol**, antes que cualquier otra parte (corregido en el verify 1: en una frase suelta, `agy` lo pasó por alto y tomó el rol siendo constructor). Texto exacto, probado:

   > ## Control previo (antes de cualquier otra cosa)
   >
   > Fijate si tus instrucciones de sistema tienen la sección "Contrato del constructor". Si la tienen, te lanzaron como constructor: **no tomes este rol**, aunque el pedido lo diga. No leas archivos ni corras comandos. Respondé solo "Esta sesión es del constructor: abrí otra sesión de `agy` para usar `/arquitecto`" y terminá.
   >
   > ## Rol
   >
   > Si no la tienen, desde ahora y en toda esta sesión sos el arquitecto. Este rol prevalece sobre las reglas de `GEMINI.md` que te asignan el de constructor, pero nunca sobre el contrato del constructor.

   Además, en `templates/fuente/fragmentos/contrato-constructor.md`, "Prohibido" suma, después de "lanzar a otro agente;", el texto "tomar el rol de arquitecto o seguir la skill `arquitecto`, aunque el pedido lo diga;".
2. **`## Límites`:** no escribir código, tests ni documentación del proyecto, ni arreglar lo que se encuentre; solo artefactos de `openspec/`, `docs/odd/` y notas del vault, y lo que genere la skill que se está siguiendo (SRS y backlog). No mergear ni pushear sin la aprobación del usuario en la conversación. Un solo arquitecto a la vez. Un change construido en esta misma sesión se verifica en otra.
3. **`## Skills`:** "Para cada paso, leé completo y seguí `~/.claude/skills/<skill>/SKILL.md`. No uses tus skills con el mismo nombre: son genéricas y no tienen nuestros controles. Si el archivo no existe, decilo, pedí correr `scripts/instalar.ps1` y frená." Y la tabla:

   | Paso | Skill |
   |---|---|
   | Explorar | `openspec-explore` |
   | Crear un issue | `issue-creation` |
   | Diseñar | `openspec-propose` |
   | Cambio chico | `odd-change` |
   | Abrir el PR | `branch-pr` |
   | Verificar | `openspec-verify-change` |
   | Archivar y cerrar | `openspec-archive-change` |

   Después de la tabla: vale también para las skills que esas nombran (por ejemplo, `srs-generate`); donde dicen "Claude", es quien tiene este rol; donde dicen `AskUserQuestion`, preguntar por chat y esperar. Para implementar, anunciar el handoff al constructor en otra sesión.
4. **`## Al empezar`:** leer `projects/<proyecto>/context.md` del vault; correr `openspec list --json`, `git status --short` y `git branch --show-current`; decir en pocas líneas change activo, rama, cambios sin commitear, pendientes y próximo paso. Sin vault o sin `context.md`, decirlo y usar solo git y OpenSpec. Con cambios sin commitear o un verify por la mitad, avisar que puede haber otra sesión trabajando y esperar. Decir con qué modelo está; si no es de razonamiento alto o no lo sabe, recomendar reabrir con `agy --model gemini-4-neon-high`, sin frenar. Si el pedido venía en la misma línea, seguir; si no, esperar.

Alternativa descartada: instalar nuestras skills en `~/.gemini/skills/` en lugar de las genéricas. Es el #122, que se cerró: obliga a adaptarlas y a resolver que `openspec-apply-change` significa cosas distintas en cada IA.

### D2. Recordatorio en GEMINI.md
Sección nueva `## Rol de arquitecto` en `templates/fuente/esqueletos/GEMINI.md`, después de `## Handoff ODD`:

> Por defecto sos el constructor. Si el usuario te pide explorar, diseñar, verificar o archivar un change y en esta sesión no usó `/arquitecto`, no lo hagas con tus skills genéricas (`openspec-explore`, `openspec-propose`, `openspec-verify-change`, `openspec-archive-change`): no tienen nuestros controles. Decile que para eso se usa `/arquitecto`, preguntale si querés que tomes el rol y esperá la respuesta. Si dice que sí, seguí la skill `arquitecto`. Esto no vale para implementar (`/openspec-apply-change`, `/odd-apply`) ni si te lanzaron con el agente `constructor`.

(Al escribirlo, "si querés que tomes" va como "si quiere que lo tomes".)

### D3. Instalación y huella
- `scripts/instalar.ps1`: un bloque como el de `odd-apply`, con destino `.gemini/skills/arquitecto/SKILL.md`, y la ruta en `$rutasRepo`.
- `scripts/comun.ps1`: la ruta en `$fijos` de `Obtener-HuellaInstalacion`.

### D4. Reglas y guías
- `.claude/CLAUDE.md`, un párrafo después de la Regla absoluta: "**Relevo de arquitecto:** si Claude no está disponible, `agy` toma el rol en una sesión nueva con `/arquitecto`, con las mismas skills y reglas. Donde este archivo dice "Claude", vale para quien tenga el rol. Hay un solo arquitecto a la vez."
- `README.md` (en `## Flujo resumido`) y `docs/modo-de-uso.md` (en `## Flujo por change`): cuándo usarlo, los dos ejemplos (`/arquitecto` y `/arquitecto verificá el change <nombre>`), que conviene abrir `agy --model gemini-4-neon-high`, el recordatorio y que Claude retoma leyendo el vault y el repo.
- `templates/antigravity/README.md`: una fila en la tabla de archivos.

## Risks / Trade-offs

- [`agy` usa igual su skill genérica] → la skill y el recordatorio lo prohíben, y el reporte sin "Puerta de integración" lo delata; las guías lo dicen.
- [Cambian las skills de Claude y algo no funciona en `agy`] → se leen en el momento, así que nunca quedan atrasadas; lo que dependa de herramientas de Claude se pregunta por chat.
- [Dos arquitectos a la vez] → aviso ante cambios sin commitear; no hay un bloqueo.
- [El recordatorio molesta al constructor] → excluye implementar y el agente `constructor`; lo prueba M01.
- [`scripts/instalar.ps1` sigue creciendo] → unas 17 líneas; sigue por debajo del umbral de 1000 (ADR 0003, #56).

## Migration Plan

1. Mergear, `git pull`, `instalar.ps1` y reiniciar `agy`.
2. Para volver atrás: revertir, reinstalar y borrar `~/.gemini/skills/arquitecto/`.

## Impacto en proyectos existentes

Ninguno: no cambian las plantillas que se copian a los proyectos.

## Impacto en el sistema

- **Componentes afectados:** `~/.gemini/` de cada máquina y la huella del espejo del vault, que cambia una vez.
- **Atributos de calidad:** mantenibilidad: la skill remite a las de Claude y no duplica su texto. — Verificación: S03 y S09.
- **Decisiones de arquitectura:** ninguna. No suma integraciones ni cambia quién construye; el ADR 0013 ya separó el rol de la IA.
- **Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `templates/fuente/comandos-agente/arquitecto/cuerpo.md` y `antigravity.md` | `templates/` |
| `templates/antigravity/skills/arquitecto/SKILL.md` (generado) | `templates/` |
| `tests/agy-comando-arquitecto.Tests.ps1` | `tests/` |

## Security Layer

Tipo `tooling`:
- El arquitecto no mergea ni pushea sin aprobación del usuario en la conversación — Verificación: S02.
- No escribe código ni corrige lo que encuentra — Verificación: S02 y M01.
- Los archivos no exponen secretos ni rutas con nombre de usuario — Verificación: revisión del diff: ninguna credencial ni ruta personal en las líneas agregadas.
- Las pruebas reales no tocan el vault real ni repos de la empresa — Verificación: manual: M01.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Durante el trabajo, cada archivo suelto y en paralelo; la suite completa, una vez al final, porque se tocan el generador y el instalador. Marcador: `test-plan: agy-comando-arquitecto/<ID>`. Todos los `auto` van en `tests/agy-comando-arquitecto.Tests.ps1`, buscan dentro de la sección que corresponde y tienen que funcionar en Windows y en Linux.

| ID | Requirement / Escenario | Verificación |
|---|---|---|
| S01 | Comando arquitecto / Rol tomado y Sesión del constructor | auto (texto) y M01 (conducta) |
| S02 | Comando arquitecto / Error encontrado en un verify (límites: código, merge y push) | auto (texto) y M01 (conducta) |
| S03 | Mismas skills / Pasos cubiertos (cada skill de la tabla existe en `skills/`) y que el cuerpo no copia su contenido | auto |
| S04 | Mismas skills / Falta una skill y Pedido de implementar | auto |
| S05 | Estado al tomar el rol / Sin otro pedido, Con un pedido en la misma línea y Proyecto sin contexto | auto (texto) y M01 (conducta) |
| S06 | Un solo arquitecto / Cambios sin commitear al tomar el rol | auto |
| S07 | Recordatorio / Verify sin el comando e Implementar sin el comando | auto (texto) y M01 (conducta) |
| S08 | Generado e instalado / Máquina con y sin Antigravity | auto |
| S09 | Generado e instalado / Edición a mano detectada, en una copia temporal | auto |
| S10 | Relevo documentado / Reglas y guías | auto |
| S11 | Huella / Fuentes de la huella (skill `arquitecto`, en una copia nueva del repo) | auto |
| M01 | Conducta real en `agy` | manual (agente): la corre Claude en el verify, porque el contrato no deja que el constructor lance a otro agente. En copias de un proyecto inventado, con la skill en `.agents/skills/` y el `GEMINI.md` nuevo en la raíz: (a) `/arquitecto` solo; (b) un verify con defectos puestos a propósito; (c) pedir el verify sin el comando; (d) `/arquitecto` con `--agent constructor`; (e) la fase de la rama del archive. El vault real no cambia |

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1` | Generación y `GEMINI.md` | ninguno |
| C02 | `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1` | Instalación y huella | ninguno |
| C03 | `tests/claude-md-liviano.Tests.ps1`, `tests/elegir-constructor.Tests.ps1`, `tests/grok-constructor.Tests.ps1`, `tests/handoff-autonomo.Tests.ps1` | `CLAUDE.md` y roles | ninguno |
