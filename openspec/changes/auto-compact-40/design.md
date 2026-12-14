## Context

`scripts/instalar.ps1` deja cada máquina igual a las demás. Instala las reglas, las skills, los comandos y el espejo del vault, y desde `statusline-instalable` (ADR 0005) también la clave `statusLine` del `settings.json` de cada CLI. Para eso usa `scripts/barra-estado.ps1`, que expone tres funciones: `Obtener-BarrasEsperadas`, `Clasificar-Barra` y `Escribir-Barra`. Cada barra suma una fila a la tabla de estado, `-Comprobar` falla si alguna está en `falta` o `atrasado`, y la escritura toca solo la clave `statusLine`.

La compactación automática no la instala nadie. En la PC del trabajo se configuró a mano el 14/12/2026:

- **Claude Code:** `~/.claude/settings.json` tenía `autoCompactEnabled: false`, así que no compactaba. Se dejó en `true` y se agregó `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE: "40"`.
- **agy:** la variable de entorno de usuario de Windows `AGY_CLI_AUTO_COMPACT_OVERRIDE=40%`. agy no tiene una clave de compactación en `~/.gemini/antigravity-cli/settings.json`: hoy solo tiene `agentMode`, `allowNonWorkspaceAccess`, `artifactReviewPolicy`, `colorScheme`, `model`, `permissions`, `statusLine`, `toolPermission` y `trustedWorkspaces`.

Lo que dice la documentación oficial de Claude Code ([variables de entorno](https://code.claude.com/docs/en/env-vars.md) y [configuración del modelo](https://code.claude.com/docs/en/model-config.md)):

- `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` acepta valores de 1 a 100. Es el porcentaje de la *ventana de auto compact* en el que se dispara la compactación. Los valores altos no la retrasan más allá del umbral por defecto. Vale para la conversación principal y para los subagentes.
- `modelSettings.<modelo>.autoCompactWindow` fija esa ventana en tokens (100000 o más, o `"auto"`). En esta PC vale 400000 para `claude-opus-5-5`.
- La documentación no dice si `autoCompactEnabled: false` anula el porcentaje, ni cómo se combinan exactamente el porcentaje y una ventana numérica. Por eso el change deja las dos claves de Claude juntas y verifica la instalación (M01) y el efecto en una sesión real (M02).

`tests/ejecutar.ps1` corre cada test en un proceso con `HOME` y `USERPROFILE` apuntando a una carpeta temporal. Eso aísla los archivos, pero no las variables de entorno de usuario de Windows, que viven en el registro.

## Goals / Non-Goals

**Goals:**
- Que `instalar.ps1` deje en cada máquina la compactación al 40% de Claude Code y de agy.
- Que el umbral esté en un solo lugar del repo (`## Calidad`: mantenibilidad alta).
- Que `-Comprobar`, que corre al iniciar cada sesión, avise si alguna máquina quedó distinta.
- Que los tests no toquen las variables de usuario reales.

**Non-Goals:**
- Tocar `autoCompactWindow`, `modelSettings` o cualquier otra clave de `settings.json`.
- Permitir que una máquina conserve un umbral propio.
- Configurar la compactación de Copilot CLI o de Cursor, o la de cada proyecto.

## Decisions

### D1. Un script nuevo, `scripts/compactacion.ps1`, con el umbral y las funciones
El umbral vive en una sola línea, `$UmbralCompactacion = 40`. Los valores esperados se derivan de él (`"$UmbralCompactacion"` para Claude y `"$UmbralCompactacion%"` para agy). El script tiene las funciones del mismo estilo que `barra-estado.ps1`:

- `Obtener-CompactacionesEsperadas -Destino <ruta>`: devuelve la lista de configuraciones, cada una un hashtable con `CLI`, `FilaTabla`, `RutaRelativa` y los valores esperados. Claude va siempre. agy va solo si existe `<Destino>/.gemini/antigravity-cli/`.
- `Clasificar-Compactacion -Compactacion <hashtable>`: devuelve `igual`, `falta`, `distinta`, `json inválido` (solo Claude) o `no soportado` (solo agy fuera de Windows).
- `Escribir-Compactacion -Compactacion <hashtable>`: Claude lee el JSON, fija `autoCompactEnabled` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`, conserva el resto y escribe con `Escribir-ArchivoUtf8SinBom`. agy usa `Escribir-VariableUsuario`.
- `Leer-VariableUsuario -Nombre` y `Escribir-VariableUsuario -Nombre -Valor`: si está definida la variable de proceso `SDD_ENTORNO_USUARIO_ARCHIVO`, leen y escriben un JSON plano (`{ "<nombre>": "<valor>" }`) en esa ruta. Si no, usan `[Environment]::GetEnvironmentVariable(<nombre>, "User")` y `SetEnvironmentVariable`. Además actualizan la variable del proceso actual, para que un `agy` lanzado desde esa misma consola la tome.

Alternativas descartadas:
- *Sumar las funciones a `barra-estado.ps1`:* mezcla dos responsabilidades en un archivo cuyo nombre dice otra cosa.
- *Sumarlas a `instalar.ps1`:* el archivo ya tiene 604 líneas, por encima del aviso de `tamaño` (500), y la hoja de ruta tiene la deuda #56 para no hacerlo crecer.
- *Una plantilla JSON con el umbral en `templates/`:* un archivo más para un solo número. PowerShell ya es la fuente única del resto de los valores esperados (las barras).

### D2. `instalar.ps1` siempre lleva la máquina al valor del repo
Con `falta` o `distinta`, `instalar.ps1` escribe sin pedir `-Forzar`. A diferencia de la barra propia, que se respeta (ADR 0005), el umbral es una convención del workflow. Además, el caso que motivó el change (`autoCompactEnabled: false`) es justamente un valor distinto que había que corregir. `-Comprobar` lo marca antes, así que nunca cambia sin aviso: el inicio de sesión lo muestra y la persona decide cuándo correr `instalar.ps1`.

Descartado: *tratar un valor distinto como "propio" y no tocarlo.* Deja máquinas con el auto compact apagado sin forma de igualarlas, salvo editando a mano.

### D3. Estados y su efecto en `-Comprobar`

| Estado | Escribe | `-Comprobar` |
|---|---|---|
| `igual` | no | OK |
| `falta` | sí | falla |
| `distinta` | sí | falla |
| `json inválido` | no, avisa | solo aviso |
| `no soportado` | no, avisa | solo aviso |

Igual que las barras, las filas de compactación no entran a la comparación de hashes: van a una lista propia (`$compactacionesDifierenComprobar`) que se suma a `$archivosDifieren` en `-Comprobar`. Los avisos usan la lista de avisos existente, o una paralela que se imprime en los mismos puntos (`-Comprobar`, `-Simular` y la escritura final).

### D4. Aislamiento de las variables de usuario en los tests
`tests/ejecutar.ps1` define en cada proceso de test `SDD_ENTORNO_USUARIO_ARCHIVO = <tempBase>/entorno-usuario.json`. Así ningún test, incluidos los de `statusline-instalable` que crean `.gemini/antigravity-cli/` en el destino, escribe en el registro. Que el código de producción conozca esta variable es el costo de no poder redirigir el registro como se redirige `HOME`. El nombre deja claro que es para pruebas y el README lo documenta.

Descartado: *escribir la variable solo cuando `-Destino` es el perfil real.* Con `USERPROFILE` redirigido por el runner no se puede distinguir de forma confiable, y un test que lo hiciera mal tocaría la máquina.

### D5. Orden dentro de `instalar.ps1`
Se clasifica junto a las barras (después del espejo y antes de mostrar la tabla). Se escribe en el paso 9, después de las barras. Así, `.claude/settings.json` se escribe dos veces seguidas en una máquina nueva (barra y compactación): cada escritura relee el archivo y conserva las claves de la otra.

## Impacto en el sistema

**Componentes afectados:** el inicio de sesión de Claude Code en todas las máquinas (corre `instalar.ps1 -Comprobar`), que va a fallar hasta que cada máquina corra `instalar.ps1`. `~/.claude/settings.json` y las variables de entorno de usuario de Windows de cada máquina. Los tests existentes de `statusline-instalable` e `instalar`, que pasan a correr con `SDD_ENTORNO_USUARIO_ARCHIVO` y ven filas nuevas en la tabla. Ningún otro proyecto.

**Atributos de calidad:** mantenibilidad (alta): mejora, porque el umbral queda en un solo lugar y `-Comprobar` detecta las máquinas distintas — Verificación: S01 y revisión del diff: el número 40 aparece solo en `scripts/compactacion.ps1` dentro de `scripts/` y `templates/`.

**Decisiones de arquitectura:** ninguna. Extiende la decisión del ADR 0005 (instalar escribe configuración de los CLI) a una clave nueva. Ningún criterio de ADR aplica: no cambia el stack, ni el nivel, ni una integración, ni un patrón transversal.

**Deuda técnica:** descubre que agy solo acepta el umbral por variable de entorno de usuario, lo que obliga a un punto de prueba en el código de producción (D4). Si agy suma una clave en `settings.json`, conviene pasar a esa clave. No se agrega a la hoja de ruta: no hay acción hasta que agy cambie.

## Impacto en proyectos existentes

Ninguno de los proyectos cambia: la configuración es de la persona (`~/.claude/settings.json` y las variables de usuario), no del repo de cada proyecto. `sincronizar-proyecto.ps1` y las plantillas de los agentes no cambian. Lo único visible es que el aviso del inicio de sesión (`instalar.ps1 -Comprobar`) va a nombrar `settings: compactación Claude` en cada máquina hasta correr `instalar.ps1`. Retrocompatible: una máquina sin agy no ve la fila de agy.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `scripts/compactacion.ps1` | `scripts/` |
| `tests/auto-compact-40.Tests.ps1` | `tests/` |

## Security Layer

`project_type: tooling`. Los artefactos que cambian escriben configuración de las herramientas de IA en cada máquina.

- No exponer secrets ni rutas absolutas sensibles en los archivos versionados — Verificación: revisión del diff: ningún `C:\Users`, `C:/Users`, nombre de usuario, token ni clave en `scripts/compactacion.ps1`, `tests/auto-compact-40.Tests.ps1`, `README.md` ni `docs/modo-de-uso.md`.
- No pisar la configuración de la persona: solo se escriben `autoCompactEnabled` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`. En particular, `permissions` y las demás claves de `env`, que pueden tener valores sensibles, no se tocan ni se imprimen — Verificación: S03.
- No escribir un `settings.json` inválido ni reemplazarlo — Verificación: S05.
- Los tests no modifican el registro ni los archivos reales de la máquina — Verificación: S11.
- No se imprime el contenido de `settings.json` ni de las variables de usuario, solo el estado de cada fila — Verificación: revisión del diff: ningún `Write-Host` con el JSON o con valores de `env`.
- Cambios de configuración global en un commit con descripción del impacto (regla `tooling/config`) — Verificación: revisión del diff: el commit de código dice que `instalar.ps1` pasa a escribir la compactación en cada máquina.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1` (timeout 5 min). Se fuerza la suite completa porque el change toca `instalar.ps1` y `tests/ejecutar.ps1`, que usan todos los tests de instalación. Cada test lleva el marcador `test-plan: auto-compact-40/<ID>` en un comentario arriba del bloque `Probar`, igual que `tests/statusline-instalable.Tests.ps1`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Umbral definido en un solo lugar / Un único lugar con el umbral | auto | `tests/auto-compact-40.Tests.ps1` |
| S02 | Compactación de Claude Code / Destino sin settings.json | auto | `tests/auto-compact-40.Tests.ps1` |
| S03 | Compactación de Claude Code / Auto compact apagado | auto | `tests/auto-compact-40.Tests.ps1` |
| S04 | Compactación de Claude Code / Umbral distinto | auto | `tests/auto-compact-40.Tests.ps1` |
| S05 | Compactación de Claude Code / Dato inválido: settings.json que no es JSON | auto | `tests/auto-compact-40.Tests.ps1` |
| S06 | Compactación de Claude Code / Instalar dos veces | auto | `tests/auto-compact-40.Tests.ps1` |
| S07 | Compactación de agy / agy sin la variable | auto (con `SDD_ENTORNO_USUARIO_ARCHIVO`) | `tests/auto-compact-40.Tests.ps1` |
| S08 | Compactación de agy / agy con otro valor | auto (con `SDD_ENTORNO_USUARIO_ARCHIVO`) | `tests/auto-compact-40.Tests.ps1` |
| S09 | Compactación de agy / Máquina sin agy | auto | `tests/auto-compact-40.Tests.ps1` |
| S10 | Simular y Comprobar / Simular no escribe | auto | `tests/auto-compact-40.Tests.ps1` |
| S11 | Compactación de agy / Tests aislados del registro | auto: lee `SDD_ENTORNO_USUARIO_ARCHIVO` dentro del proceso de test y comprueba que está dentro de la carpeta temporal; en Windows compara la variable de usuario real antes y después de correr `instalar.ps1` | `tests/auto-compact-40.Tests.ps1` |
| S12 | Simular y Comprobar / Comprobar con la compactación apagada | auto | `tests/auto-compact-40.Tests.ps1` |
| S13 | Simular y Comprobar / Comprobar con todo igual | auto | `tests/auto-compact-40.Tests.ps1` |
| S14 | La compactación está documentada / Guías con la compactación | auto | `tests/auto-compact-40.Tests.ps1` |
| M01 | Instalación real en la máquina | manual: lo corre el Agente en la PC del trabajo desde la rama del change: `pwsh scripts/instalar.ps1`; en un proceso `pwsh -NoProfile` nuevo, `[Environment]::GetEnvironmentVariable('AGY_CLI_AUTO_COMPACT_OVERRIDE','User')` devuelve `40%` y `pwsh scripts/instalar.ps1 -Comprobar` termina en 0; `~/.claude/settings.json` tiene `autoCompactEnabled: true` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE: "40"` | — |
| M02 | Efecto real en las sesiones | manual: (lo corre el usuario) después de M01, reiniciar Claude Code y agy; `/context` muestra el auto compact activo con el umbral cerca del 40% de la ventana; abrir Claude Code en otro proyecto (por ejemplo, uno de los de la empresa) y confirmar que el inicio de sesión no muestra filas de compactación pendientes y que `/context` muestra el auto compact activo. Necesita una sesión real, por eso no la corre el Agente | — |

Las filas en `S07`, `S08`, `S10` y `S11` leen el archivo de `SDD_ENTORNO_USUARIO_ARCHIVO` para comprobar la variable de agy, nunca el registro.

Caracterización:

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `scripts/instalar.ps1` | Con un destino ya instalado (barras y archivos iguales) y sin `.gemini/antigravity-cli/`, `-Comprobar` termina en 0; la tabla tiene las filas actuales de archivos y de `settings: barra Claude` | Después del change, la tabla suma `settings: compactación Claude`. El test se actualiza en la tarea de implementación para que el destino instalado incluya la compactación (lo cubren S12 y S13). |
| C02 | `scripts/instalar.ps1` | Al escribir la barra de Claude sobre un `settings.json` con `permissions` y `model`, esas claves se conservan | Ninguno: tiene que seguir pasando con la escritura de la compactación en el mismo archivo. |

Los tests existentes `tests/statusline-instalable.Tests.ps1` e `tests/instalar.Tests.ps1` ya cubren parte de C01 y C02. La tarea de caracterización confirma cuál bloque los cubre y suma el que falte con el marcador `test-plan: auto-compact-40/C0x`.

## Risks / Trade-offs

- [La documentación no dice si `autoCompactEnabled: false` anula el porcentaje] → se escriben las dos claves juntas y M02 confirma el efecto en una sesión real.
- [El 40% se calcula sobre `autoCompactWindow` (400000 en esta PC) y no sobre la ventana completa del modelo, así que se compacta cerca de los 160.000 tokens] → no se toca `modelSettings` (non-goal). M02 muestra el umbral real en `/context`, y si la persona quiere otro umbral efectivo, ajusta la ventana con `/autocompact`.
- [Toda máquina va a ver el aviso al iniciar sesión hasta correr `instalar.ps1`] → es el comportamiento buscado, y el README dice qué correr.
- [Escribir una variable de usuario en Windows no la ve una consola ya abierta] → `Escribir-VariableUsuario` también fija la variable del proceso actual, y el README pide reiniciar los CLI.
- [Punto de prueba (`SDD_ENTORNO_USUARIO_ARCHIVO`) en el código de producción] → nombre explícito, documentado y usado solo por el runner (D4).

## Open Questions

- Ninguna que bloquee el apply. Lo no documentado (cómo se combinan `autoCompactEnabled` y la ventana) se resuelve con M02.
