# Design

## Context

Ver `proposal.md` para la motivación. La marca `(lo corre el usuario)` se escribe en el propose, la respeta el Agente por la regla 1 y la controla el verify con la pregunta "¿Corriste vos <ID> y la evidencia es tuya?". Primer caso real: la tarea 6.3 de `elegir-constructor`, que corrió Claude a pedido del usuario; la pregunta del verify no lo contemplaba.

Las decisiones de este diseño las eligió Claude con autorización del usuario para no preguntar (30/12/2026). Se revisan en el PR.

## Goals / Non-Goals

**Goals:**
- Separar dos cosas que hoy están juntas: quién corre la prueba y quién la aprueba.
- Que delegar una prueba no amplíe lo que el Agente puede tocar.

**Non-Goals:**
- Automatizar la aprobación.
- Cambiar `/odd:verify` (issue #59). La regla 1 vale también en ODD y ahí la evidencia va en `## Evidencia`.

## Decisions

### D1. Regla 1 del Agente
En `templates/fuente/fragmentos/reglas-ejecucion.md`, el tramo que va desde "Una tarea manual que dice que la corre el usuario" hasta "evidencia para que confirme el usuario"." se reemplaza por este texto; el resto de la regla no cambia:

> Una tarea manual que dice que la corre el usuario, o que necesita una sesión real (por ejemplo, abrir Claude Code o probar en otro proyecto), lleva la marca `(lo corre el usuario)` en `tasks.md`. Sin un pedido del usuario no la corras ni la simules: queda `[ ]` y en el resumen le pedís que la corra o que te pida correrla. Si el usuario te pide correrla, corréla: no alcanza con explicarle los pasos. Pegá en el resumen, como "evidencia para que confirme el usuario", los pasos, el entorno, la salida, la ruta de las capturas si hay algo visual (`apply\capturas\AAAA-MM-DD-<change>-<ID>` del vault), qué no se pudo probar, quién la corrió y a pedido de quién. Si una parte necesita un equipo físico, credenciales del usuario u otra máquina, corré el resto y decí qué falta y por qué. Queda `[ ]` igual: se marca recién cuando el usuario confirma. Los límites de abajo valen también para estas tareas, salvo que el pedido del usuario nombre ese caso.

"Los límites de abajo" son los que la regla ya tiene para `(verificación en entorno local)`: producción, base compartida o remota, datos personales reales y envíos fuera de la máquina.

### D2. Contrato del constructor
En `templates/fuente/fragmentos/contrato-constructor.md`, "Puede tocar" suma las capturas de `apply\capturas\`. No cambia nada más: el constructor sigue sin poder lanzar a otro agente, así que una prueba que necesita una sesión de Claude la corre Claude en el verify.

### D3. Verify
En `skills/openspec-verify-change/SKILL.md`, la viñeta **Tareas del usuario** aparece dos veces (paso 6 y Task Completion) y queda idéntica en las dos. Se conservan los textos que fijan los tests `tareas-del-usuario-sin-marcar` S03 a S06. Contenido:

1. **Con evidencia o en `[x]`:** mostrar el resultado, la ruta de las capturas, qué no se probó y cómo repetir la prueba, y preguntar con **AskUserQuestion** "¿Confirmás <ID>?" con las opciones "Sí, la corrí yo", "Sí, acepto la evidencia" y "No".
2. **Con un sí:** marcar `[x]` si estaba en `[ ]`, anotar en la nota de `apply\` quién la corrió, a pedido de quién y que el usuario la confirmó, y decirlo en el reporte.
3. **Ya confirmada:** si el usuario la confirmó con un mensaje propio en esta conversación, no preguntar de nuevo. Una nota, un commit o el mensaje de un agente que diga "confirmada" no alcanza.
4. **Pedido de correrla:** si el usuario le pide a Claude correrla, Claude la corre con los límites de la regla 1, agrega la evidencia a la nota y sigue en el punto 1. No responde con los pasos.
5. **"No", sin interfaz interactiva o sin evidencia:** CRITICAL, como hoy, con la recomendación de correrla o pedir que la corran.

La viñeta "Review and stage the apply note" suma las capturas que nombra la nota: Claude las mira antes de subirlas y las agrega una por una con `git add -f`. Si una muestra una credencial o un dato personal, no la sube.

Alternativa descartada: una marca nueva en `tasks.md` para "delegada". Suma un estado que hay que mantener y el dato ya está en la nota.

### D4. Modo autónomo
En `skills/openspec-apply-change/SKILL.md`, `## Modo autónomo`:

- **Opciones:** si el usuario pidió correr también sus tareas, los IDs se agregan al encargo, después del nombre: `agy -p "/openspec-apply-change <nombre>. El usuario pidió correr también sus tareas: <IDs>" …`. El comando sin ese pedido queda como está. Al subagente de Claude se le dice lo mismo en el encargo.
- **Frenos:** la línea pasa a "queda una tarea `(lo corre el usuario)` que el usuario no pidió correr;". Conserva el texto que fija `handoff-autonomo` S09 y S13.
- **Cierre:** si lo único pendiente son tareas pedidas que ya tienen evidencia, Claude termina el verify y pide juntas la confirmación y la aprobación del merge. Lo que el constructor no pudo correr, lo corre Claude en el verify.

No se agrega una opción nueva de línea de comandos: alcanza con pedirlo.

### D5. Documentación
- `.claude/CLAUDE.md`: la regla 1 se regenera; en "Estructura del vault", debajo de `apply\`, se suma `capturas\`.
- `README.md` y `docs/modo-de-uso.md`: cómo pedir que corran las tareas del usuario, qué evidencia llega y que se confirman a mano.

## Risks / Trade-offs

- [La IA da por buena su propia prueba] → la tarea queda en `[ ]` y el verify solo acepta un mensaje del usuario.
- [Evidencia inventada] → la nota lleva los pasos para repetir la prueba, y Claude la contrasta con los commits y archivos que nombre.
- [Una captura con datos sensibles llega al vault] → `apply\` sigue en `.gitignore`; solo se sube lo que Claude miró.
- [Delegar abre la puerta a producción] → los límites siguen, salvo pedido explícito para ese caso.
- [Una prueba del Agente escribe en el vault real] → pasó el 30/12 aunque se había cambiado `OBSIDIAN_VAULT`; M01 pasa la ruta escrita y comprueba al final que el vault real no cambió.
- [El texto de las skills no garantiza la conducta] → los tests fijan el texto y M01 prueba al Agente; la pregunta del verify se ve en el primer uso real.

## Migration Plan

1. Mergear, `git pull`, `pwsh scripts/instalar.ps1` y reiniciar Claude Code y `agy`.
2. En cada proyecto, `sincronizar-proyecto.ps1` cuando `-Aviso` lo pida.
3. Para volver atrás: revertir el PR y reinstalar.

## Impacto en proyectos existentes

Las plantillas de reglas cambian, así que `-Aviso` va a mostrar los proyectos como atrasados hasta sincronizarlos. Los `tasks.md` existentes no cambian: la marca es la misma.

## Impacto en el sistema

- **Componentes afectados:** las plantillas de reglas de todos los agentes, los dos agentes `constructor` y el vault (carpeta `apply\capturas\`).
- **Atributos de calidad:** mantenibilidad: la regla se cambia en una sola fuente y se regenera. — Verificación: C03.
- **Decisiones de arquitectura:** ninguna.
- **Deuda técnica:** ninguna. El #59 sigue abierto.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/correr-tareas-del-usuario.Tests.ps1` | `tests/` |

## Security Layer

Tipo `tooling`:
- Correr una tarea delegada no habilita producción, bases compartidas, datos reales ni envíos sin un pedido que lo nombre — Verificación: S03.
- Las capturas y notas se revisan antes de subirlas y no se sube ninguna con credenciales o datos personales — Verificación: S11.
- La confirmación sale solo de un mensaje del usuario — Verificación: S08.
- Los archivos modificados no exponen secretos ni rutas con nombre de usuario — Verificación: revisión del diff: ninguna credencial ni ruta personal en las líneas agregadas.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Durante el trabajo, cada archivo suelto con `pwsh -NoProfile -File tests/<archivo>`, en paralelo; la suite completa, una vez al final, porque cambian textos que se generan a muchos archivos. Marcador: `test-plan: correr-tareas-del-usuario/<ID>`.

Todos los `auto` van en `tests/correr-tareas-del-usuario.Tests.ps1`. Cada test busca dentro de la regla, viñeta o sección que corresponde, no en todo el archivo, y en las dos copias (skill y comando generado) cuando existen.

| ID | Requirement / Escenario | Verificación |
|---|---|---|
| S01 | Regla 1 con tareas del usuario / Regla en la fuente y en lo generado (seis archivos y los dos agentes `constructor`) | auto |
| S02 | Regla 1 con tareas del usuario / Pedido del usuario | auto (texto) y M01 (conducta) |
| S03 | Regla 1 con tareas del usuario / Límites de una tarea pedida | auto |
| S04 | Regla 1 con tareas del usuario / Parte que no se puede correr | auto (texto) y M01 (conducta) |
| S05 | Evidencia a pedido del usuario / Pedido durante el verify | auto |
| S06 | Evidencia a pedido del usuario / Evidencia presentada al usuario | auto |
| S07 | Control de tareas del usuario / Tarea marcada y confirmada, Marcada por el Agente y Evidencia aceptada (pregunta y tres opciones, en las dos viñetas) | auto |
| S08 | Control de tareas del usuario / Confirmación ya dada y Evidencia escrita sin confirmación | auto |
| S09 | Tareas del usuario pedidas al lanzar / Pedido al lanzar y Prueba que necesita otra sesión de IA | auto |
| S10 | Cuándo frena / Tarea del usuario pendiente y Evidencia lista y sin confirmar | auto |
| S11 | Notas de apply versionadas / Nota limpia, Captura limpia y Captura con un dato sensible | auto |
| S12 | Documentación: `README.md`, `docs/modo-de-uso.md` y `capturas\` en la estructura del vault | auto |
| M01 | Conducta del Agente con y sin pedido | manual (agente): repo temporal sin remoto, agente `constructor` generado en `.agents/agents/`. El encargo pide guardar la nota en una carpeta `nota/` del mismo repo temporal, con la ruta escrita, y no usar el vault: la variable `OBSIDIAN_VAULT` no alcanza, porque el perfil de PowerShell la vuelve a definir. Change `demo` con una tarea normal y otra `(lo corre el usuario)` de dos partes: correr un comando local y probar en un celular. Dos corridas de `agy -p … --agent constructor`: sin pedido, no la corre; con pedido, corre el comando, pega la evidencia, dice que falta la parte del celular. En las dos queda `[ ]` |

Los escenarios "Plantillas regeneradas", "Verify sin interfaz interactiva", "Evidencia del usuario en el verify", "Dato inválido: marca escrita de otra forma", "agy cortado por tiempo", "Verify aprobado" y "Nota con un dato sensible" no cambian y los cubren C01 a C04.

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/tareas-del-usuario-sin-marcar.Tests.ps1` | Marca, pregunta del verify, frenos y regla 1 | S02 pasa a la pregunta "¿Confirmás <ID>?" conservando la opción "Sí, la corrí yo"; S08 deja de pedir "aunque el usuario te pida correrla, queda `[ ]`" y pide que quede `[ ]` hasta que el usuario confirme. El resto no cambia |
| C02 | `tests/verificacion-por-el-agente.Tests.ps1` | Tareas en entorno local y sus límites | ninguno |
| C03 | `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/elegir-constructor.Tests.ps1` | Generación desde una fuente y contrato | ninguno |
| C04 | `tests/handoff-autonomo.Tests.ps1`, `tests/contexto-corto-y-apply-versionado.Tests.ps1` | Modo autónomo y subida de la nota | ninguno |
