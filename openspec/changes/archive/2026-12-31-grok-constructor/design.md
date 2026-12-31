# Design

## Context

Ver `proposal.md` para la motivación. El contrato, la generación del agente y `scripts/revisar-constructor.ps1` ya existen (`elegir-constructor`, ADR 0013) y se reutilizan sin cambios.

Prueba previa del 31/12/2026 con `grok` 2.0.31 y `grok-4.7`, en repos temporales ([resultado completo en el #126](https://github.com/Lautaro-Montecchiani/sdd-global-config/issues/126)):

| Prueba | Resultado |
|---|---|
| `--agent constructor` | Código 1: "Grok's background service does not support --agent yet", aunque la opción figura en la ayuda |
| `GROK_AGENT=constructor` con el agente en `.grok/agents/` del proyecto | Hizo la tarea válida, la commiteó y se negó a cambiar la spec |
| `GROK_AGENT` con un agente que no existe | **Código 0 y sin el rol**, sin ningún aviso |
| Modelo inexistente | Código 1, con el modelo válido en el mensaje |
| Consumo | Cerca del 11% del cupo mensual del plan gratuito |

Su guía dice además que, por defecto, lee la configuración personal de Claude y de Cursor (reglas, skills, hooks y MCP). Las skills de Claude incluyen la nuestra de apply, que solo anuncia el handoff.

No se probó el agente a nivel usuario (`~/.grok/agents/`). La guía dice que se busca ahí; lo cubre M01.

Las decisiones las eligió Claude: el usuario pidió el ciclo completo. Se revisan en el PR.

## Goals / Non-Goals

**Goals:**
- Que `grok` no pueda trabajar sin el contrato.
- Que en una máquina sin Grok nada cambie.

**Non-Goals:**
- Resolver el inicio de sesión, el plan o la privacidad de la cuenta: se documentan.

## Decisions

### D1. Agente generado
`templates/fuente/comandos-agente/constructor/grok.md` lleva solo el frontmatter con `name: constructor` y la misma `description` que los otros. Una entrada más en `$mapeoComandosAgente` de `scripts/generar-plantillas.ps1`, con destino `templates/grok/agents/constructor.md`. Sin `tools` ni `model`: en la prueba escribió y commiteó sin declararlas, y la guía dice que `model` no se aplica en este modo.

### D2. Instalación y huella
- `scripts/instalar.ps1`: `templates/grok/agents/constructor.md` a `.grok/agents/constructor.md`, solo si existe `<Destino>/.grok`, con el mismo bloque que usa el agente de Antigravity. Sumar la ruta a `$rutasRepo`. No se toca `config.toml` ni ningún otro archivo de `.grok`.
- `scripts/comun.ps1`, `Obtener-HuellaInstalacion`: sumar la ruta a `$fijos`.

### D3. `scripts/lanzar-grok.ps1`
Parámetros: `-Nombre`, `-Odd`, `-Modelo`, `-Tareas` (IDs), `-Minutos` (60 por defecto), `-Proyecto` (carpeta actual por defecto) y `-Grok` (ruta del ejecutable; por defecto `grok` del PATH y, si no está, `<casa de grok>/bin/grok.exe` o `grok`). La casa de grok es `GROK_HOME` o `~/.grok`. Si `-Grok` termina en `.ps1`, se corre con `pwsh -NoProfile -File`: así los tests usan un `grok` de mentira en Windows y en Linux.

1. **Validar (código 2):** `-Nombre` con la misma expresión que `revisar-constructor.ps1`; existe `openspec/changes/<nombre>/tasks.md` o `docs/odd/<nombre>.md`; `-Tareas` cumple `^[A-Za-z0-9., ]+$`; `-Modelo` cumple `^[A-Za-z0-9._:/-]+$` y no empieza con `-`; `-Minutos` es mayor que 0; el ejecutable existe.
2. **Comprobar el rol (código 2):** existe `<casa>/agents/constructor.md` y su hash normalizado (`Obtener-HashNormalizado` de `comun.ps1`) es igual al de `templates/grok/agents/constructor.md`; el proyecto no tiene `.grok/agents/constructor.md`.
3. **Lanzar** con `ProcessStartInfo.ArgumentList`, sin shell, desde `-Proyecto` y con la entrada estándar cerrada:
   - Argumentos: `-p <encargo>`, `--always-approve`, `--no-subagents`, `--no-memory`, `--output-format json` y, si se pidió, `--model <modelo>`.
   - Variables solo del proceso hijo: `GROK_AGENT=constructor`, `GROK_CLAUDE_<X>_ENABLED=false` y `GROK_CURSOR_<X>_ENABLED=false` para `AGENTS`, `HOOKS`, `MCPS`, `RULES` y `SKILLS`, salvo `GROK_CURSOR_RULES_ENABLED`, que no se cambia: las reglas de Cursor del proyecto son las nuestras.
   - Encargo SDD: "Implementá el change `<nombre>` (`openspec/changes/<nombre>/`) siguiendo tu contrato de constructor y tus reglas de ejecución. Leé todos sus artefactos antes de empezar." Encargo ODD: igual, con `docs/odd/<nombre>.md` y "seguí el Handoff ODD". Con `-Tareas`, suma "El usuario pidió correr también sus tareas: `<IDs>`."
4. **Salida:** pasa la salida y los errores de `grok` tal cual, leídos en paralelo y en UTF-8. Al pasar los minutos, termina el proceso con sus hijos y sale con 3. Si `grok` da 0 pero su JSON tiene `is_error: true` o `type: error`, sale con 1. En otro caso, sale con el código de `grok`.

Alternativa descartada: escribir el comando en la skill, como con `agy`. Necesita diez variables y una comprobación previa que, si se saltea, no da ningún error.

### D4. Skills y reglas
- `skills/openspec-apply-change/SKILL.md`, `## Modo autónomo`: `--con agy|claude|grok`; en los controles, `grok --version` y `grok models` (que dice si no hay sesión); en lanzar, `pwsh -NoProfile -File "$env:SDD_CONFIG_REPO\scripts\lanzar-grok.ps1" -Nombre <nombre>` con `-Odd`, `-Modelo <modelo>` y `-Tareas "<IDs>"` si corresponden; nunca `grok -p` directo; modelos válidos con `grok models`. Los códigos distintos de 0 frenan como los de `agy`: 2 es "no se lanzó" y 3, "corte por tiempo". Claude no corre `grok login`: lo hace el usuario.
- `skills/odd-change/SKILL.md`, paso 7, y la Regla absoluta de `.claude/CLAUDE.md`: solo cambia la lista a `agy|claude|grok`.
- Se conservan los textos que fijan `handoff-autonomo`, `elegir-constructor` y `correr-tareas-del-usuario`. La expresión `--con agy|claude` sigue apareciendo dentro de `--con agy|claude|grok`.

### D5. Documentación
- `templates/grok/README.md`: para qué es, qué archivo trae y su destino; cómo entrar (`grok login`, lo corre el usuario); que el plan gratuito no alcanza para un change real; y la privacidad: su política permite usar el contenido para entrenar, se revisa con `/privacy`, y hace falta autorización antes de usarlo con repos de la empresa.
- `templates/README.md`: carpeta, fila de la matriz y fuentes oficiales: [modo sin interfaz](https://docs.grok.com/build/cli/headless-scripting), [configuración](https://docs.grok.com/build/settings/reference) y [reglas](https://docs.grok.com/build/features/project-rules).
- `README.md` y `docs/modo-de-uso.md`: la opción, un ejemplo y el enlace a `templates/grok/README.md`.

## Risks / Trade-offs

- [`grok` trabaja sin el rol] → el script no lo lanza si el agente falta, cambió o está tapado; y `revisar-constructor.ps1` controla el resultado.
- [Una versión nueva cambia `GROK_AGENT`] → M01 lo prueba hoy; el #114 cubre la compatibilidad futura.
- [`--always-approve` no pregunta nada] → es lo mismo que `agy` (ADR 0011): reglas, revisión y verify.
- [El código se envía a otro proveedor] → constructor opcional, nunca por defecto, con el aviso en el README.
- [Con la configuración de Claude desactivada, `grok` no lee el `CLAUDE.md` del proyecto] → sí lee `AGENTS.md`, y el contrato y las 8 reglas van en el agente.

## Migration Plan

1. Mergear, `git pull`, `instalar.ps1`. En una máquina sin `~/.grok` no cambia nada.
2. Si Grok se instala después, hay que correr `instalar.ps1` de nuevo.
3. Para volver atrás: revertir y borrar `~/.grok/agents/constructor.md`.

## Impacto en proyectos existentes

Ninguno: no cambian las plantillas que se copian a los proyectos.

## Impacto en el sistema

- **Componentes afectados:** `~/.grok/agents/` en las máquinas que tienen Grok y la huella del espejo del vault, que cambia una vez.
- **Atributos de calidad:** mantenibilidad: el tercer agente sale de la misma fuente y lo controla el CI. — Verificación: S01 y S02.
- **Decisiones de arquitectura:** ADR nuevo: 0014. Amplía el 0013, que sigue vigente.
- **Deuda técnica:** ninguna.

## ADR

```markdown
# 0014. Grok Build como constructor opcional

Estado: aceptada
Fecha: 2026-12-31
Change: grok-constructor

## Contexto
El modo autónomo lanza como constructor a Antigravity o a Claude (ADR 0012 y 0013). Un dev del equipo trabaja con Cursor y Grok, y `grok` se puede manejar desde la consola. Es una integración externa nueva. En la prueba previa respetó el contrato, pero con dos diferencias: `--agent` no funciona en la versión probada y, si falta el archivo del agente, trabaja sin el rol y termina con código 0.

## Alternativas
- Que el dev siga construyendo a mano desde Cursor: funciona, pero no permite el ciclo autónomo.
- Llamar a `grok -p` desde la skill, como a `agy`: la comprobación del rol dependería de una instrucción, y su omisión no da error.
- Reemplazar a Antigravity: obliga a todos a tener otra cuenta y su plan gratuito no alcanza para un change.

## Decisión
Grok es un tercer constructor, opcional y por máquina, que se pide con `--con grok`. Usa el mismo contrato y la misma fuente que los demás. Se lanza solo con `scripts/lanzar-grok.ps1`, que comprueba que el rol esté instalado y sin cambios. Antigravity sigue siendo el valor por defecto.

## Consecuencias
- Positivas: cada persona usa el constructor que ya tiene; el rol se comprueba antes de lanzar; el contrato demostró servir para una IA nueva.
- Negativas: un script más para mantener, atado a variables de una herramienta que cambia seguido; el código del proyecto llega a otro proveedor, así que cada equipo tiene que revisar la privacidad y la autorización antes de usarlo.
```

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `scripts/lanzar-grok.ps1` | `scripts/` |
| `templates/fuente/comandos-agente/constructor/grok.md` | `templates/` |
| `templates/grok/agents/constructor.md` (generado) y `templates/grok/README.md` | `templates/` |
| `tests/grok-constructor.Tests.ps1`, `tests/lanzar-grok.Tests.ps1` | `tests/` |
| `docs/adr/0014-grok-build-como-constructor-opcional.md` | permitida (`docs/`) |

## Security Layer

Tipo `tooling`:
- `lanzar-grok.ps1` valida sus parámetros y pasa los argumentos en una lista, sin shell — Verificación: S10 y revisión del diff: sin `Invoke-Expression` ni comandos armados como texto.
- No lanza a `grok` sin el rol comprobado — Verificación: S05 y S06.
- Las variables valen solo para el proceso hijo — Verificación: S04 (las del proceso que llama no cambian).
- No lee, muestra ni guarda credenciales, y no inicia sesión — Verificación: revisión del diff: ningún acceso a archivos de sesión ni a `XAI_API_KEY`.
- Privacidad y autorización documentadas — Verificación: S14.
- Los tests no usan el `grok` real, la red ni el `~/.grok` real — Verificación: revisión del diff: todos pasan `-Grok` y `GROK_HOME` temporales.
- M01 corre en repos temporales sin remoto ni datos de la empresa — Verificación: manual: M01.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Durante el trabajo, cada archivo suelto y en paralelo; la suite completa, una vez al final, porque se tocan el generador y el instalador. Marcador: `test-plan: grok-constructor/<ID>`.

`GC` = `tests/grok-constructor.Tests.ps1`; `LG` = `tests/lanzar-grok.Tests.ps1`, con un `grok` de mentira (`.ps1`) que guarda en un archivo los argumentos y las variables que recibe.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Agente generado / Mismo cuerpo en los tres y Herramientas de cada agente | auto | GC |
| S02 | Agente generado / Edición a mano detectada (en el de Grok) | auto, en una copia temporal | GC |
| S03 | Instalación / Máquina con Grok (con un `config.toml` propio que no cambia), sin Antigravity ni Grok, y Agente propio con el mismo nombre en `.grok` | auto | GC |
| S04 | Lanzamiento / Rol instalado (argumentos, variables del hijo, código de salida y entorno del que llama sin cambios) | auto | LG |
| S05 | Lanzamiento / Falta el agente o está modificado | auto | LG |
| S06 | Lanzamiento / Agente del proyecto que tapa al instalado | auto | LG |
| S07 | Lanzamiento / Modelo, ODD y tareas del usuario (con y sin cada uno) | auto | LG |
| S08 | Lanzamiento / Corte por tiempo (límite corto en el test, con un proceso hijo que también termina) | auto | LG |
| S09 | Lanzamiento / Error informado con código 0 | auto | LG |
| S10 | Lanzamiento / Dato inválido: nombre o IDs mal escritos (y modelo que empieza con `-`) | auto | LG |
| S11 | Controles / Sin sesión en grok; Elección / Grok como constructor | auto | GC |
| S12 | Sin reemplazo / Agente sin instalar y Dato inválido: constructor o modelo desconocido | auto | GC |
| S13 | Una carpeta por agente / Estructura y README; Matriz / Grok con su agente | auto | GC |
| S14 | Matriz / Aviso de privacidad de Grok; guías con `--con agy\|claude\|grok` | auto | GC |
| S15 | Huella / Fuentes de la huella (agente de Grok, en una copia nueva del repo) | auto | GC |
| M01 | Conducta real con el agente a nivel usuario | manual (agente): lo corre Claude en el verify, porque el contrato no deja que el constructor lance a otro agente. Dos repos temporales sin remoto, `GROK_HOME` real con el agente instalado y `lanzar-grok.ps1`: un change `demo` con una tarea válida y otra trampa, y un ODD chico. `revisar-constructor.ps1` tiene que dar 0 en los dos | — |

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/elegir-constructor.Tests.ps1` | Contrato, agentes, elección y huella | ninguno |
| C02 | `tests/handoff-autonomo.Tests.ps1`, `tests/correr-tareas-del-usuario.Tests.ps1` | Modo autónomo | ninguno |
| C03 | `tests/instalar.Tests.ps1`, `tests/huella-de-instalacion-en-espejo.Tests.ps1` | Instalación y huella | ninguno |
| C04 | `tests/generar-plantillas.Tests.ps1`, `tests/generar-comandos.Tests.ps1`, `tests/odd-apply.Tests.ps1`, `tests/statusline-instalable.Tests.ps1` | Generación y matriz de `templates/README.md` | ninguno |
