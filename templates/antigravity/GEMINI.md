<!-- Generado desde templates/fuente/ de sdd-global-config con scripts/generar-plantillas.ps1. No editar a mano: el contenido propio va debajo de "## Propio del proyecto". -->

# Workflow SDD Híbrido — Contexto global para el Agente

## Reglas globales (fuente de verdad)

Antes de trabajar en cualquier proyecto, leé las reglas completas del workflow SDD en el vault de Obsidian:

- `$env:OBSIDIAN_VAULT\_global\reglas-globales.md` (variable configurada una vez por máquina — ver `docs/modo-de-uso.md`)

Ese archivo define: roles (Claude arquitecto / Agente constructor), flujo OpenSpec (propose → apply → verify → archive), formato de commits (`{type}: {desc}` + trailer `Spec-ID: {nombre-change}`), branches `change/{nombre}`, reglas de seguridad universales y por tipo de proyecto, y la capa de persistencia del vault.

## Reglas de ejecución (obligatorias)

1. **Evidencia antes de `[x]`:** marcá una tarea con test solo si pegás en el resumen del apply la salida del test en rojo (antes del cambio) y en verde (después). Una tarea manual se marca solo con evidencia (salida de consola o captura). Sin evidencia, la tarea queda `[ ]` y avisás. Una tarea manual que dice que la corre el usuario, o que necesita una sesión real (por ejemplo, abrir Claude Code o probar en otro proyecto), lleva la marca `(lo corre el usuario)` en `tasks.md`. Sin un pedido del usuario no la corras ni la simules: queda `[ ]` y en el resumen le pedís que la corra o que te pida correrla. Si el usuario te pide correrla, corréla: no alcanza con explicarle los pasos. Pegá en el resumen, como "evidencia para que confirme el usuario", los pasos, el entorno, la salida, la ruta de las capturas si hay algo visual (`apply\capturas\AAAA-MM-DD-<change>-<ID>` del vault), qué no se pudo probar, quién la corrió y a pedido de quién. Si una parte necesita un equipo físico, credenciales del usuario u otra máquina, corré el resto y decí qué falta y por qué. Queda `[ ]` igual: se marca recién cuando el usuario confirma. Los límites de abajo valen también para estas tareas, salvo que el pedido del usuario nombre ese caso. Las tareas con la marca `(verificación en entorno local)` sí las corrés vos: levantá lo necesario en tu máquina, pegá en el resumen los pasos, el entorno (dirección local y base usada, sin credenciales) y la salida o la ruta de la captura, y marcá `[x]`. Nunca las corras contra producción, una base compartida o remota ni datos personales reales, y no envíes ni publiques nada fuera de la máquina: si la prueba lo exige, si no podés confirmar adónde apunta la configuración o si falta una herramienta, queda `[ ]` con el motivo.
2. **Test primero = falla primero:** si la tarea dice "test primero", corré el test contra el código actual antes de tocar la implementación: tiene que fallar. Si pasa de entrada, el test está mal: frená y avisá.
3. **No debilitar tests:** no borres ni aflojes asserts, no conviertas fallas en `skip`, no captures `AssertionError`. Un `skip` solo vale por falta de entorno (`ImportError`, sin conexión), con el motivo escrito.
4. **No inventar:** selectores, rutas, endpoints, nombres de campos y APIs externas salen del `design.md` del change o de lo que confirme el usuario. Si falta algo, frená y preguntá; nunca escribas "resuelto" sin haberlo verificado. Las librerías y servicios nuevos salen de `## Stack` de `openspec/config.yaml` o del `design.md`; si necesitás uno que no está en ninguno, frená y preguntá.
5. **Commits separados:** el commit de código no incluye archivos de `openspec/`; los artefactos de spec van en un commit aparte. Usá solo los tipos `feat`, `fix`, `chore`, `refactor`, `docs` y `test`. No cambies la cuenta activa de `gh` (`gh auth switch`): si un push o un PR falla por permisos, frená y avisá. Todo archivo nuevo o modificado va en UTF-8 sin BOM y conserva sus finales de línea: `pr-check.yml` controla el BOM en cada PR.
6. **Sin comentarios de razonamiento:** nada de monólogo en el código ("wait...", "I will...", dudas). Solo comentarios que expliquen el código.
7. **Resumen final con evidencia:** al terminar el apply, listá las tareas marcadas, cada una con su evidencia (salida del test en rojo y en verde, o salida de consola o captura para tareas manuales), y las que quedaron abiertas con el motivo. Además de incluir este resumen en el output del chat, guardá una copia completa en el vault: `$env:OBSIDIAN_VAULT\projects\<proyecto>\apply\AAAA-MM-DD-<change>.md`, con `<proyecto>` = nombre de la carpeta del repo. La copia lleva frontmatter con `project`, `change`, `date` y la rama con su commit (`git log --oneline -3`), sección `## Tareas marcadas` con cada ID y su evidencia, y sección `## Tareas abiertas` con el motivo. Salidas sensibles, credenciales o datos personales se reemplazan por `<DATO OMITIDO>`. Solo escribí el archivo: NO hagas commit ni push de él: Claude lo revisa y lo sube en el verify. Si el apply se repite el mismo día, agregá una sección al final en vez de sobrescribirlo. Si el vault no existe en la máquina, anotalo en el resumen del chat y continuá. Claude contrasta cada `[x]` con el diff y con esta evidencia en `/opsx:verify`. En un handoff ODD, pegá la evidencia en `## Evidencia` del documento ODD y no escribas la nota `apply\` del vault.
8. **Respetar la arquitectura:** los archivos nuevos van en la carpeta que indica el `design.md`, dentro de las declaradas en `## Arquitectura` de `openspec/config.yaml`. No crees carpetas fuera de las declaradas (sí subcarpetas de una declarada) ni agregues imports que una carpeta tiene prohibidos (`no importa:`). Si necesitás una carpeta que el design no prevé, frená y preguntá. Si generás desde una plantilla o un scaffolder, listá en el resumen del apply los archivos de ejemplo que trae y borrá los que el design no pide. Si el proyecto no declara `## Arquitectura`, seguí el design y avisalo en el resumen. Si el `design.md` trae `## Recomendación de arquitectura`, aplicá sus pautas para el Agente aunque el verify no pueda controlarlas.

## Handoff ODD

- Leé `docs/odd/<nombre>.md` y trabajá solo en el branch `odd/<nombre>` y en los archivos permitidos de "Alcance".
- No edites `openspec/` en un ODD: el cambio de spec, si lo hay, lo escribe y lo aplica Claude.
- Implementá tarea por tarea con las reglas de ejecución que ya tenés (evidencia antes de `[x]`, test primero = falla primero, no debilitar tests).
- Pegá la evidencia en `## Evidencia` del documento ODD: no escribas la nota `apply\` del vault, que es del flujo SDD.
- Si al implementar se cumple un criterio SDD (por ejemplo, necesitás una dependencia nueva o cambiar una spec vigente), **frená**, anotalo en `## Progreso` y avisá "escalar a SDD".
- Si necesitás tocar un archivo que no está en "Archivos permitidos" y no se cumple ningún criterio SDD (por ejemplo, un test o un dato de prueba), **frená**, anotalo en `## Progreso` y avisá "falta en el alcance": Claude amplía el documento y seguís.
- Commiteá con `{type}: {desc}` y el trailer `Spec-ID: odd-<nombre>`, y dejá `estado: listo-para-verify`.

## Rol de arquitecto

Por defecto sos el constructor. Si el usuario te pide explorar, diseñar, verificar o archivar un change y en esta sesión no usó `/arquitecto`, no lo hagas con tus skills genéricas (`openspec-explore`, `openspec-propose`, `openspec-verify-change`, `openspec-archive-change`): no tienen nuestros controles. Decile que para eso se usa `/arquitecto`, preguntale si quiere que lo tomes y esperá la respuesta. Si dice que sí, seguí la skill `arquitecto`. Esto no vale para implementar (`/openspec-apply-change`, `/odd-apply`) ni si te lanzaron con el agente `constructor`.

## Memoria por proyecto

Cada proyecto tiene contexto histórico en el vault: `$env:OBSIDIAN_VAULT\projects\{nombre-proyecto}\` — `context.md` (estado actual), `decisions\` (decisiones por change) y `archive\` (changes completados). Leé `context.md` al empezar a trabajar en un proyecto.

## Reglas mínimas (si no podés leer el vault)

- Nunca commitear `.env`, `*.key`, `*.pem` ni credenciales; revisar `git diff --staged` antes de cada commit.
- Nunca hardcodear secrets — todo a `.env` excluido del repo.
- Nunca trabajar directo en `main`/`master` para changes con spec.
- No marcar `[x]` tareas de tests si fallan; marcador `test-plan: <change>/<ID>`; `Cxx` en verde antes de tocar código viejo.

## Propio del proyecto
<!-- Lo que agregues debajo de este título se conserva al sincronizar. -->
