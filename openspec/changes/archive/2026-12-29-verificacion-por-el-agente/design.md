# Design

## Context

La regla 1 dice que una tarea manual "que necesita una sesión real (por ejemplo, abrir Claude Code o probar en otro proyecto)" queda `[ ]`. `openspec-propose` marca `(lo corre el usuario)` toda tarea manual que necesita al usuario, sin decir qué puede hacer el Agente solo. `tests/tareas-del-usuario-sin-marcar.Tests.ps1` fija literalmente esos textos.

## Goals / Non-Goals

**Goals:** que el usuario corra solo lo que nadie más puede correr, sin que el Agente toque entornos compartidos.

**Non-Goals:** los de `proposal.md`.

## Decisions

### D1. Dos variantes de `manual`, no una categoría nueva
`manual (agente)` y `manual (usuario)`. Los requirements y tests que hablan de `manual` siguen valiendo y los changes anteriores no cambian.

Descartado: reemplazar `manual` por `agente` y `usuario`. Obliga a cambiar requirements y tests que funcionan.

### D2. Regla 1
Se agrega al final, sin tocar lo que ya dice:

"Las tareas con la marca `(verificación en entorno local)` sí las corrés vos: levantá lo necesario en tu máquina, pegá en el resumen los pasos, el entorno (dirección local y base usada, sin credenciales) y la salida o la ruta de la captura, y marcá `[x]`. Nunca las corras contra producción, una base compartida o remota ni datos personales reales, y no envíes ni publiques nada fuera de la máquina: si la prueba lo exige, si no podés confirmar adónde apunta la configuración o si falta una herramienta, queda `[ ]` con el motivo."

### D3. `openspec-propose`
- En la guía del Test Plan, `` `auto` or `manual: <reason>` with steps `` pasa a `` `auto`, `manual (agente): <reason>` or `manual (usuario): <reason>`, both with steps ``. Se agrega la lista cerrada de casos de `usuario` del requirement "Casos que corre el usuario".
- En la guía de `tasks.md`, después de la oración que pide `(lo corre el usuario)`, que no cambia: "Write the literal marker `(verificación en entorno local)` right after the ID of every `manual (agente)` task, with the local environment it needs."

### D4. `openspec-verify-change`
- Viñeta nueva `**Tareas en entorno local**` después de cada una de las dos viñetas `**Tareas del usuario**` (con Test Plan y método anterior), con el control del requirement "El verify controla las pruebas del Agente".
- La línea del porcentaje de manuales aclara que suma los dos niveles.

### D5. `odd-change`
- En la plantilla del documento, la línea de criterios admite la marca.
- En la tabla de `/odd:verify`, la fila "Criterios de aceptación" agrega: "o con la marca `(verificación en entorno local)` sin los pasos, el entorno y la salida o captura".

### D6. `docs/modo-de-uso.md`
Un párrafo con los tres niveles y un ejemplo de cada uno.

## Risks / Trade-offs

- [El Agente levanta un servidor con un `.env` que apunta a una base remota] → la regla pide confirmar adónde apunta antes de levantar y frenar si no es local. Es una instrucción, no un bloqueo técnico.
- [Evidencia inventada] → el verify exige pasos, entorno y salida o captura, y puede abrir la captura.
- [Clasificar mal y volver a cargar al usuario] → la lista de casos de `usuario` es cerrada.

## Impacto en proyectos existentes

- Las tareas ya escritas no cambian.
- Cada proyecto recibe la regla 1 nueva al sincronizarse; cada máquina, con `git pull` e `instalar.ps1`.
- En un proyecto sin sincronizar, el Agente no conoce la marca y deja la tarea en `[ ]`.

## Impacto en el sistema

- **Componentes afectados:** reglas del Agente en todas las máquinas y proyectos, y las skills de propose, verify y ODD.
- **Atributos de calidad:** mantenibilidad (alta): la regla se edita en la fuente y se genera — Verificación: S08 y `generar-plantillas.ps1 -Comprobar` dentro de la suite.
- **Decisiones de arquitectura:** ninguna.
- **Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/verificacion-por-el-agente.Tests.ps1` | `tests/` |

## Security Layer

Tipo de proyecto: `tooling`.

- El Agente no corre pruebas contra producción ni bases compartidas — Verificación: S04 y S08
- La evidencia no incluye credenciales — Verificación: S04
- Sin secretos ni rutas personales en skills y reglas — Verificación: revisión del diff: sin credenciales ni `C:\Users\`

## Test Plan

- Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`
- Durante el apply se corren solo los archivos afectados; la suite completa, una vez al final, porque cambian reglas y skills que leen muchos tests.
- Son instrucciones: los tests leen el texto en la sección, viñeta o regla que corresponde, no en todo el archivo.
- Cada test lleva el marcador `test-plan: verificacion-por-el-agente/<ID>`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Niveles de verificación manual / Prueba en el navegador | auto | `tests/verificacion-por-el-agente.Tests.ps1` |
| S02 | Casos que corre el usuario / Prueba en un celular real | auto | ídem |
| S03 | Niveles de verificación manual / Porcentaje de manuales | auto | ídem |
| S04 | Límites de las pruebas del Agente / Configuración que apunta a una base remota | auto | ídem |
| S05 | Límites de las pruebas del Agente / Entorno que no se puede levantar | auto | ídem |
| S06 | El verify controla las pruebas del Agente / Prueba con evidencia y Prueba sin entorno declarado | auto | ídem |
| S07 | El verify controla las pruebas del Agente / Dato inválido: tarea con las dos marcas | auto | ídem |
| S08 | Regla 1 con pruebas en entorno local / Regla en la fuente y en lo generado | auto | ídem |
| S09 | Pruebas del Agente en ODD / Criterio con captura | auto | ídem |

Caracterización:

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/tareas-del-usuario-sin-marcar.Tests.ps1` (sin modificar) | Marca y control de `(lo corre el usuario)` y su texto en la regla 1 | Ninguno |
| C02 | `tests/clasificacion-odd.Tests.ps1` (sin modificar) | Secciones y controles de la skill de ODD | Ninguno; S09 cubre el agregado |
| C03 | `tests/generar-plantillas.Tests.ps1` (sin modificar) | Generación de plantillas y del bloque de reglas | Ninguno; S08 cubre el texto nuevo |

## Open Questions

Ninguna.
