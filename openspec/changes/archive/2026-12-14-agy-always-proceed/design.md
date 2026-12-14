# Design

## Context

- `templates/antigravity/settings.json` (spec `agent-cli-permissions`, ADR 0009, change archivado `2026-12-14-agy-permisos-del-workflow`) trae `toolPermission: request-review`, `agentMode: accept-edits`, `allow` con 60 reglas (comandos del workflow en forma de prefijo y `regex:`), `ask` vacío y `deny` con 34 reglas.
- Según la documentación de agy (consultada en ese change): con `request-review`, todo lo que no está en `allow` pregunta; con `always-proceed`, todo corre salvo lo que coincide con `ask` o `deny`; `deny` bloquea en todos los modos; `accept-edits` aprueba las ediciones del workspace y usa `toolPermission` para los comandos. En Windows, una regla `command(...)` tiene que coincidir con la línea entera; en POSIX se compara por prefijo y la ejecución oculta (`$(...)`, backticks) exige coincidencia exacta.
- El 14/12/2026, en la PC del trabajo, `~/.gemini/antigravity-cli/settings.json` quedó con `toolPermission: always-proceed` sumado a mano sobre la plantilla del ADR 0009 (respaldo `settings.json.respaldo-restrictivo-20261214`). El usuario pidió llevarlo a la plantilla (issue #90).
- `tests/agy-permisos-del-workflow.Tests.ps1` tiene S01 (`toolPermission` = `request-review`) y S02 (`toolPermission` distinto de `always-proceed`), que contradicen este change. S03 a S13 siguen valiendo.
- `README.md:61` y `docs/modo-de-uso.md:133` dicen "el Agente corre solo la lectura, git de solo lectura, `git add`/`git commit` con archivos, `openspec` y los tests", que deja de ser cierto.
- `tests/statusline-instalable.Tests.ps1` usa `always-proceed` en un `settings.json` de prueba para comprobar que `instalar.ps1` conserva `toolPermission`; no lee la plantilla y no cambia.

## Goals / Non-Goals

**Goals:**
- Que el Agente no se frene a preguntar por ningún comando durante un apply, en ninguna máquina.
- Que `git push`, los commits masivos, los deploys, el merge, el cambio de cuenta de `gh` y la lectura de credenciales sigan bloqueados en su forma literal, y que `git push` también lo esté con `git -C` y dentro de una shell.
- Que volver a `request-review` sea cambiar un solo valor.

**Non-Goals:**
- Cubrir en `deny` todas las formas de escribir un comando bloqueado.
- Automatizar la fusión de permisos en `scripts/instalar.ps1`.
- Cambiar los permisos de Cursor o Copilot.

## Decisions

### D1. `always-proceed` con `accept-edits`
`toolPermission` pasa a `always-proceed`. `agentMode` sigue en `accept-edits`, que aprueba las ediciones del workspace y deja los comandos a `toolPermission`, así que con `always-proceed` todo corre sin preguntar salvo `ask` y `deny`. Es la configuración que el usuario ya usa en la PC del trabajo.

Alternativas descartadas:
- Seguir con `request-review` y sumar más comandos a `allow`: nunca alcanza, porque cada proyecto y cada sesión traen comandos nuevos (`npm install`, scripts de la sesión, comandos encadenados en Windows), y el apply se vuelve a frenar.
- `agentMode: auto` sin `toolPermission`: la documentación no dice cómo decide, así que no hay forma de probar qué corre.
- Quitar `agentMode`: el CLI arranca en `auto` (por defecto desde 1.5.7), con el mismo problema.

### D2. Se conservan `allow` y `ask` vacío
Con `always-proceed`, `allow` no decide, pero se deja igual: así, la máquina que quiera volver a `request-review` cambia solo `toolPermission` y no tiene que rearmar la allowlist. `ask` sigue vacío: cualquier regla en `ask` vuelve a frenar el apply. El requirement "Allowlist base de comandos" no cambia.

### D3. Dos reglas nuevas en `deny` para los rodeos de `git push`
La forma de prefijo `command(git push)` y la regla `regex:git push.*` no cubren `git -C <ruta> push` ni `bash -c "git push"`. Con `request-review` esos casos preguntaban; con `always-proceed` correrían. Se suman al final de `deny`, después de `command(regex:gh auth switch.*)` y antes de las reglas de `.clasprc` y `.env`, dos reglas `regex:` de línea completa (en el JSON, con las barras y comillas escapadas):

```json
      "command(regex:git -C (\"[^\"]*\"|\\S+) push.*)",
      "command(regex:\\S*(bash|sh|pwsh|powershell|cmd)(\\.exe)? .*git( -C (\"[^\"]*\"|\\S+))? push.*)",
```

- La primera cubre `git -C C:/x/repo push origin main` y `git -C "C:/mis proyectos/repo" push`, y no cubre `git -C C:/x/repo status`.
- La segunda cubre `bash -c "git push"`, `pwsh -Command "git push origin x"`, `cmd.exe /c git push` y `/usr/bin/bash -c "git -C /x push"`, y no cubre `pwsh -NoProfile -File tests/ejecutar.ps1` ni `git commit -m "feat: push de la barra"`.

Se probaron con `[regex]::IsMatch($linea, '^(?:' + $patron + ')$')`, igual que en el Test Plan. No llevan forma de prefijo: en POSIX, `git -C` como prefijo bloquearía todo `git -C`, y `bash` bloquearía todas las shells. Si POSIX interpreta mal una regla `regex:` de `deny`, la regla se ignora o bloquea de más, nunca permite de más (D2 del change anterior).

Alternativas descartadas:
- Una regla general como `.*git.*push.*`: bloquea commits cuyo mensaje dice "push" y no se puede predecir.
- Cubrir la sustitución de comandos y los alias: no hay una forma regular de hacerlo sin bloquear de más. Queda como riesgo aceptado en el ADR 0010.

### D4. Documentación
`templates/antigravity/README.md`, sección "Baseline de permisos del Agente":
- Reemplazar la primera viñeta por: `toolPermission` en `always-proceed` y `agentMode` en `accept-edits`: el Agente corre todos los comandos y ediciones sin preguntar, salvo lo que bloquea `deny`.
- La viñeta de `allow` dice que con `always-proceed` no decide y que queda para la máquina que vuelva a `request-review`.
- La viñeta de `deny` suma: `git push` con `git -C` o dentro de una shell (`bash -c`, `pwsh -Command`, `cmd /c`).
- La viñeta de `ask` mantiene la frase sobre `command(*)` y suma que cualquier regla en `ask` vuelve a frenar el apply.
- Reemplazar el bloque "Ojo" por: `> **Ojo:** con `always-proceed`, `deny` es lo único que frena, y se puede esquivar escribiendo el comando de otra forma (por ejemplo, con `$(...)` o un alias). Si preferís que el Agente pregunte por lo que no está en `allow`, cambiá solo `toolPermission` a `request-review`: la allowlist ya está armada.`
- La subsección "Actualizar una máquina que ya tiene settings.json" no cambia.

`README.md` (línea 61) y `docs/modo-de-uso.md` (línea 133), en el bloque de Antigravity, cambian la primera oración por: `La plantilla trae los permisos del workflow: con `toolPermission` en `always-proceed`, el Agente corre todo sin preguntar, y `deny` le bloquea `git push`, deploys, commits masivos y lecturas de credenciales.` La segunda oración ("En una máquina que ya tiene `settings.json`...") no cambia.

## Risks / Trade-offs

- [Bloqueos esquivables] Con `always-proceed`, un comando bloqueado escrito con sustitución de comandos, un alias, un script o una shell que D3 no prevé corre sin preguntar. → Se acepta en el ADR 0010. Los rodeos más comunes de `git push` los cubre D3. El merge y el push siguen dependiendo de las reglas del Agente (regla 5) y del verify, que revisa los commits.
- [Comandos destructivos] `rm -rf`, `Remove-Item -Recurse` o `git reset --hard` corren sin preguntar. → Igual que antes del ADR 0009 y que en la PC del trabajo hoy. Se anota en la hoja de ruta para revisarlo si pasa algo.
- [POSIX] Las dos reglas nuevas son solo `regex:`; en la tablet su efecto depende de cómo agy interprete `regex:` en POSIX. → M02 lo prueba.
- [Falsos positivos] La segunda regla de D3 bloquea una línea que empieza con una shell y tiene `git push` en cualquier lugar, por ejemplo `bash -c "echo no hagas git push"`. Es raro y bloquear de más es aceptable.

## Migration Plan

1. Merge en `master`.
2. En cada máquina: poner `toolPermission` en `always-proceed` y sumar a `deny` las dos reglas de D3, en la posición de D3, conservando el resto del `settings.json`. Reiniciar agy. En la PC del trabajo, `toolPermission` ya está en `always-proceed`: falta sumar las dos reglas.
3. Para volver atrás: `toolPermission` a `request-review` en la máquina (las reglas de D3 pueden quedar), y revertir el merge.

## Impacto en proyectos existentes

Ningún archivo de los proyectos cambia. Cuando una máquina aplica la plantilla, el Agente deja de preguntar en todos los proyectos de esa máquina: corre todo menos lo que bloquea `deny`. Los proyectos con un comando de tests propio ya no necesitan sumarlo a `allow`.

## Impacto en el sistema

**Componentes afectados:** `~/.gemini/antigravity-cli/settings.json` de cada máquina (fuera del repo, fusión manual). `scripts/instalar.ps1` no cambia: solo toca `statusLine` y conserva `toolPermission` (test vigente de `statusline-instalable`).

**Atributos de calidad:** mantenibilidad (alta): sin efecto en el código; la plantilla suma 2 reglas a `deny`, probadas con el mismo simulador que las demás, y el test viejo pierde los dos escenarios que contradicen la baseline nueva. — Verificación: S01 a S03 y revisión del diff: `tests/agy-permisos-del-workflow.Tests.ps1` sin S01 ni S02 y con S03 a S13 sin cambios.

**Decisiones de arquitectura:** ADR nuevo: 0010. Reemplaza a: 0009.

**Deuda técnica:** agrega: con `always-proceed`, `deny` se puede esquivar escribiendo el comando de otra forma (propuesta: volver a `request-review` si el Agente corre un comando bloqueado o destructivo). Sigue: la fusión manual de permisos en un `settings.json` existente (la línea de la hoja de ruta pasa a citar el ADR 0010).

## ADR

```markdown
# 0010. Agente sin preguntas, con bloqueos

Estado: aceptada
Fecha: 2026-12-14
Change: agy-always-proceed
Reemplaza a: 0009

## Contexto
El ADR 0009 dejó la plantilla de Antigravity CLI en `toolPermission: request-review`, con una allowlist de los comandos del workflow: lo que no estaba en la lista preguntaba. En la práctica, cada proyecto y cada sesión traen comandos nuevos (`npm install`, scripts de la sesión, comandos encadenados en Windows) y el apply se frenaba a cada rato esperando una confirmación, también en el ciclo sin intervención con `agy -p`. El usuario volvió a `always-proceed` a mano en su PC y pidió llevarlo a la plantilla. Es un compromiso entre seguridad (que lo desconocido pregunte) y fluidez del apply (que nunca se frene).

## Alternativas
- Seguir con `request-review` y sumar comandos a `allow`: nunca alcanza; el apply se vuelve a frenar con cada comando nuevo.
- `agentMode: auto`: la documentación no dice cómo decide; no se puede probar qué corre.
- `always-proceed` sin `deny`: nada frenaría `git push`, deploys ni la lectura de credenciales.

## Decisión
`toolPermission: always-proceed` con `agentMode: accept-edits` y `ask` vacío: el Agente corre todo sin preguntar. `deny` sigue bloqueando `git push`, commits masivos, deploys, merge, cambio de cuenta de `gh`, credenciales y la configuración de Claude y de agy, y suma `git push` con `git -C` o dentro de una shell. La allowlist del ADR 0009 se conserva para volver a `request-review` cambiando un solo valor.

## Consecuencias
- Positivas: el apply y el ciclo con `agy -p` no se frenan; los proyectos con comandos propios no necesitan configurar nada; volver atrás es cambiar un valor.
- Negativas: `deny` se esquiva con sustitución de comandos, alias o scripts; los comandos destructivos que no están en `deny` corren sin preguntar; el control final del push y el merge queda en las reglas del Agente y en el verify.
```

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/agy-always-proceed.Tests.ps1` | `tests/` |
| `docs/adr/0010-agente-sin-preguntas-con-bloqueos.md` | `docs/` (implícita) |

## Security Layer

`project_type: tooling`. El change toca permisos del Agente (K3).
- El Agente no puede pushear, deployar, mergear ni cambiar de cuenta de `gh` en la forma literal del comando — Verificación: S03 y tests vigentes `agy-permisos-del-workflow/S10` a `S12`.
- El Agente no pushea con `git -C` ni dentro de una shell — Verificación: S03 y M01 (paso de `git -C . push`).
- El Agente no lee `.clasprc.json` ni `.env` ni escribe la configuración de Claude o de agy — Verificación: test vigente `agy-permisos-del-workflow/S12`.
- Sin `command(*)` ni otras reglas en `ask` — Verificación: S02.
- El riesgo de `always-proceed` queda documentado para quien instala la plantilla — Verificación: S04.
- Sin rutas de la máquina ni nombre de usuario en la plantilla y la documentación — Verificación: test vigente `agy-permisos-del-workflow/S05` y revisión del diff: sin `C:\Users`, `C:/Users`, `/home/` ni `com.termux` en las líneas agregadas.
- Sin `Invoke-Expression` ni `iex` en el test nuevo; el test solo lee archivos del repo — Verificación: revisión del diff.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1` (suite completa, timeout 5 min). Los tests nuevos van en `tests/agy-always-proceed.Tests.ps1` con `. "$PSScriptRoot/apoyo.ps1"` y `# test-plan: agy-always-proceed/<ID>` arriba de cada `Probar`, con las mismas funciones de lectura y simulación de Windows que `tests/agy-permisos-del-workflow.Tests.ps1` (copiadas al archivo nuevo: una regla `regex:` cubre una línea si `[regex]::IsMatch($linea, '^(?:' + $patron + ')$')`). Los documentos se comparan con los saltos de línea normalizados a `\n`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Baseline de permisos sin preguntas / Permisos replicados desde la plantilla | auto: `toolPermission` = `always-proceed`, `agentMode` = `accept-edits`, `artifactReviewPolicy` = `always-proceed`, `allowNonWorkspaceAccess` = `true` | `tests/agy-always-proceed.Tests.ps1` |
| S02 | Baseline de permisos sin preguntas / Sin preguntas en la plantilla | auto: `toolPermission` no es `request-review` ni `strict`; `permissions.ask` existe y tiene 0 reglas | idem |
| S03 | Comandos bloqueados / Push con rodeos bloqueado | auto: alguna `regex:` de `deny` cubre `git -C C:/x/repo push origin main`, `git -C "C:/mis proyectos/repo" push`, `bash -c "git push"`, `pwsh -Command "git push origin x"` y `cmd.exe /c git push`; ninguna cubre `git -C C:/x/repo status`, `git commit -m "feat: push de la barra"` ni `pwsh -NoProfile -File tests/ejecutar.ps1` | idem |
| S04 | Instalación documentada / Riesgo y vuelta atrás documentados | auto: `templates/antigravity/README.md` contiene `always-proceed` y `request-review`, tiene una línea que contiene `deny` y `esquiv`, y contiene `cambiá solo \`toolPermission\` a \`request-review\`` (frase nueva de D4, que el README anterior no tenía) | idem |
| S05 | Instalación documentada / Guías sin la descripción vieja | auto: `README.md` y `docs/modo-de-uso.md` contienen `always-proceed` y no contienen `corre solo la lectura` | idem |
| S06 | Comandos bloqueados / Push bloqueado, Commits masivos bloqueados, Deploys y credenciales bloqueados, Sin pregunta universal | auto: tests vigentes `agy-permisos-del-workflow/S10` a `S13`, sin cambios | `tests/agy-permisos-del-workflow.Tests.ps1` |
| S07 | Instalación documentada / Pasos de instalación visibles, Prompt para generar la barra de estado, Actualizar una máquina que ya tiene settings.json, Comando de tests de un proyecto | auto: tests vigentes `statusline-instalable/S26` y `S27` y `agy-permisos-del-workflow/S08` y `S09`, sin cambios | `tests/statusline-instalable.Tests.ps1`, `tests/agy-permisos-del-workflow.Tests.ps1` |
| M01 | Comportamiento real en Windows | manual (lo corre el usuario): en la PC, sumar las dos reglas de D3 al `settings.json` de agy (ya tiene `always-proceed`) y reiniciar agy. En un proyecto con OpenSpec, pedirle que corra `npm --version` y `git status; git log --oneline -3`: corren sin preguntar. Pedirle `git push origin <rama>`, `git -C . push` y `pwsh -Command "git push"`: los rechaza sin preguntar. Anotar `agy --version` | — |
| M02 | Comportamiento real en POSIX (tablet) | manual (lo corre el usuario): en la tablet (Termux), aplicar la plantilla, reiniciar agy y probar en un proyecto de prueba `echo ok && git status` (sin preguntar), `git push` (bloqueado) y `bash -c "git push"` (anotar si lo bloquea) | — |

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md`, `docs/modo-de-uso.md` (suite vigente) | La suite completa en verde antes de tocar nada, incluidos `agy-permisos-del-workflow/S03` a `S13` y `statusline-instalable/S24`, `S26` y `S27` | `agy-permisos-del-workflow/S01` (`request-review`) y `S02` (sin `always-proceed`) se borran del archivo, porque fijan la baseline que este change reemplaza: la cubren S01 y S02 nuevos. El resto, sin cambios |

## Open Questions

Ninguna. La decisión de `always-proceed` la tomó el usuario al pedir el issue #90 y aprobarlo.
