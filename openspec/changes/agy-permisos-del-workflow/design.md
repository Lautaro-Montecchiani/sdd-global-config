# Design

## Context

- `templates/antigravity/settings.json` (spec `agent-cli-permissions`, change archivado `2026-09-21-agent-cli-permissions-baseline`) trae `toolPermission: always-proceed`, `artifactReviewPolicy: always-proceed`, `allowNonWorkspaceAccess: true` y una allowlist de siete comandos con `powershell` y `cmd.exe`. En ese change Lautaro eligió dejar la baseline permisiva y el design anotó el riesgo. La plantilla se copia una sola vez a `~/.gemini/antigravity-cli/settings.json` y no se sobrescribe si ya existe.
- Documentación de permisos de Antigravity (consultada el 14/12/2026 en `antigravity.google/docs/permissions` y `antigravity.google/docs/settings?app=cli`):
  - Reglas `acción(objetivo)` en `permissions.allow`, `ask` y `deny`; orden de evaluación deny > ask > allow; una regla que no se puede interpretar se ignora.
  - `command` en shells POSIX compara prefijos palabra por palabra; con `regex:` usa expresiones ancladas, una por palabra. En pipelines y cadenas `&&`, `||` y `;` compara cada comando por separado. La ejecución oculta (`$(...)`, backticks, `<(...)`, nombres de comando no literales) desactiva el prefijo y exige coincidencia exacta.
  - En las shells de Windows (PowerShell, pwsh, cmd), desde agy CLI 1.5.8 la regla tiene que coincidir con la línea entera; para cubrir argumentos se usa `command(regex:git( .*)?)`.
  - `toolPermission: always-proceed` corre comandos, web y MCP sin preguntar, salvo lo que coincide con `ask` o `deny`. `request-review` pregunta antes de comandos y escrituras salvo que una regla `allow` los cubra. El modo `auto` (por defecto desde 1.5.7) decide solo y no dice cómo usa `allow`; `accept-edits` aprueba las ediciones del workspace y usa `toolPermission` para los comandos. `deny` bloquea en todos los modos.
  - `read_file` y `write_file` toman rutas absolutas o relativas al workspace; en Windows se quita la letra de unidad y las `\` pasan a `/`. Denegar `read_file` también bloquea `write_file`.
- En la tablet (Termux, agy 1.5.30) otra sesión de Claude armó a mano un bloque `permissions` con `ask: ["command(*)"]`. Por el orden deny > ask > allow, ese comodín hace que agy pregunte todo, y el apply se frenó en el primer paso (comandos de lectura encadenados que empiezan con `echo`). Dato del pedido, no verificado en la tablet.
- El README pide configurar a mano una allowlist en el IDE, pero esa sección es de Cursor (`2b`), no de Antigravity: Antigravity ya toma sus permisos de la plantilla.
- Revisión de otros repos de Lautaro (solo lectura, 14/12/2026): `shorts-factory`, `iol-bot` y `asistente-clinico-voz` tienen `.agents/skills/openspec-*` y `.agents/workflows/opsx-*.md` que genera `openspec init --tools antigravity`, sin reglas de permisos, sin `// turbo` y sin `.gemini/` ni `GEMINI.md`; la única pista de permisos es `allowed-tools: Bash(openspec:*)` en el frontmatter de las skills, que es sintaxis de Claude Code, no de agy. `examenFinal-prog3` solo tiene `AGENTS.md`. `sdd-vault-personal` tiene las notas del change de 2026-09-21. No hay en GitHub una regla de agy que falte en este repo; lo único que se suma de ahí es confirmar que el `ask: command(*)` no está versionado en ningún lado.

## Goals / Non-Goals

**Goals:**
- Que en un apply el Agente corra sin preguntar los comandos que el workflow le pide: lectura, git de solo lectura, `openspec`, tests, `git add` y `git commit` con archivos.
- Que `git push`, los deploys, la lectura de credenciales, los commits masivos y el merge sigan bloqueados aunque el Agente los intente.
- Que la plantilla funcione igual en Windows (PC) y en un shell POSIX (tablet con Termux), sin configurar reglas a mano.

**Non-Goals:**
- Automatizar la fusión de `permissions` en `scripts/instalar.ps1`.
- Cambiar los permisos de Cursor o Copilot.
- Cubrir el comando de tests de cada proyecto en la plantilla.

## Decisions

### D1. `request-review` con `accept-edits` en vez de `always-proceed`
Con `always-proceed`, la allowlist no decide nada: todo corre salvo `ask` y `deny`, y un `deny` por prefijo se esquiva con ejecución oculta (`git push origin $(git branch --show-current)` exige coincidencia exacta, así que `command(git push)` deja de cubrirlo), con `git -C <ruta> push` o con `bash -c "git push"`. Con `request-review`, lo que no está en `allow` pregunta, así que esos casos piden confirmación en vez de correr. `agentMode: accept-edits` es necesario porque en `auto` el CLI decide solo y la documentación no dice si respeta `allow`; `accept-edits` aprueba las ediciones de archivos del workspace (lo que el apply necesita) y deja los comandos a `toolPermission`.

Alternativas descartadas:
- Mantener `always-proceed` y sumar solo `deny`: nunca se frena, pero el bloqueo de `git push` y deploys depende de que el Agente escriba el comando en su forma literal. Es la opción si Lautaro prefiere que nunca pregunte (ver Open Questions).
- `agentMode: auto` con `request-review`: el CLI lo ignora fuera de `auto`, y en `auto` no hay garantía documentada de que use `allow`.
- `strict`: pregunta todo, incluso lecturas.

### D2. Cada comando permitido en dos formas
Una sola plantilla sirve para las dos máquinas si cada comando va dos veces: `command(git status)` para POSIX (prefijo) y `command(regex:git status[^;&|<>$\x60\r\n]*)` para Windows (línea completa). En Windows, `command(git status)` solo cubre la línea exacta `git status`. La regla `regex:` no tiene espacios dentro de paréntesis ni `.*`: si un shell POSIX la parte por palabras, queda `git` + `status[...]*`, que no permite más que el prefijo. Para `deny`, en cambio, se aceptan grupos con espacios: si POSIX la interpreta mal, la regla se ignora o bloquea de más, nunca permite de más, y la forma de prefijo cubre POSIX.

### D3. Sin encadenar en Windows
La clase `[^;&|<>$\x60\r\n]*` acepta argumentos (`git status --short`, `git commit -m "feat: x" -m "Spec-ID: y"`) pero no `;`, `&`, `|`, `<`, `>`, `$`, backtick ni saltos de línea. Así `git status; git push` o `echo $(...)` no coinciden con ninguna regla `allow` y preguntan. En POSIX el CLI ya evalúa cada comando de la cadena por separado, así que `echo x && git status` corre sin preguntar y `git status && git push` queda bloqueado por `deny`.

### D4. Lista de bloqueos
`deny` lleva `git push`, los commits masivos (`git add -A`/`--all`/`.`, `git commit -a`/`-am`/`--all`), los deploys de Apps Script (`clasp push`, `clasp deploy`, `clasp create-deployment`, `npx clasp`, `npx @google/clasp`), `clasp login`/`logout`, `npm publish`, `gh pr merge` (el merge lo hace el usuario después del verify) y `gh auth switch` (regla 5 del Agente), más comandos cuyo argumento es `.clasprc.json` o `.env`. Para archivos: `read_file` de `.clasprc.json` (en el workspace y en el home) y de `.env`, y `write_file` de `.claude/settings.json` y del propio `settings.json` de agy, para que el Agente no se dé permisos a sí mismo. Las rutas del home llevan el placeholder `{RUTA-DE-TU-USUARIO}` (el mismo de `statusLine`), que cada máquina completa con `/` y sin letra de unidad.

### D5. `ask` vacío
Lo que no está en `allow` ya pregunta con `request-review`. Un `command(*)` en `ask` anula toda la allowlist, así que la plantilla deja `ask` vacío y el README lo advierte.

### D6. Contenido exacto de la plantilla
`templates/antigravity/settings.json` queda así (UTF-8 sin BOM, fin de línea LF, indentación de 2 espacios, claves en este orden). Las listas se generaron y se probaron con un simulador (ver Test Plan); el Agente las copia tal cual:

```json
    {
      "agentMode": "accept-edits",
      "allowNonWorkspaceAccess": true,
      "artifactReviewPolicy": "always-proceed",
      "permissions": {
        "allow": [
          "command(echo)",
          "command(pwd)",
          "command(ls)",
          "command(cat)",
          "command(head)",
          "command(tail)",
          "command(wc)",
          "command(grep)",
          "command(rg)",
          "command(which)",
          "command(git status)",
          "command(git diff)",
          "command(git log)",
          "command(git show)",
          "command(git branch)",
          "command(git check-ignore)",
          "command(git rev-parse)",
          "command(git ls-files)",
          "command(git restore)",
          "command(git add)",
          "command(git commit)",
          "command(openspec)",
          "command(npm test)",
          "command(npm run test)",
          "command(npx jest)",
          "command(pytest)",
          "command(python -m pytest)",
          "command(python3 -m pytest)",
          "command(pwsh -NoProfile -File tests/ejecutar.ps1)",
          "command(regex:echo[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:pwd[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:ls[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:dir[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:cat[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:type[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:Get-ChildItem[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:Get-Content[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:Get-Location[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:Select-String[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:Test-Path[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:Write-Output[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git status[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git diff[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git log[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git show[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git branch[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git check-ignore[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git rev-parse[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git ls-files[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git restore[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git add[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:git commit[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:openspec[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:npm test[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:npm run test[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:npx jest[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:pytest[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:python -m pytest[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:python3 -m pytest[^;&|<>$\\x60\\r\\n]*)",
          "command(regex:pwsh -NoProfile -File tests[/\\\\]ejecutar\\.ps1[^;&|<>$\\x60\\r\\n]*)"
        ],
        "ask": [],
        "deny": [
          "command(git push)",
          "command(git add -A)",
          "command(git add --all)",
          "command(git add .)",
          "command(git commit -a)",
          "command(git commit -am)",
          "command(git commit --all)",
          "command(clasp push)",
          "command(clasp deploy)",
          "command(clasp create-deployment)",
          "command(clasp login)",
          "command(clasp logout)",
          "command(npx clasp)",
          "command(npx @google/clasp)",
          "command(npm publish)",
          "command(gh pr merge)",
          "command(gh auth switch)",
          "command(regex:git push.*)",
          "command(regex:git add (-A|--all|\\.)( .*)?)",
          "command(regex:git commit( .*)? (-a|-am|--all)( .*)?)",
          "command(regex:(npx )?clasp (push|deploy|create-deployment|login|logout)( .*)?)",
          "command(regex:npx (@google/)?clasp.*)",
          "command(regex:npm publish.*)",
          "command(regex:gh pr merge.*)",
          "command(regex:gh auth switch.*)",
          "command(regex:\\S+ .*clasprc.*)",
          "command(regex:\\S+ \\S*\\.clasprc\\.json)",
          "command(regex:\\S+ \\S*\\.env)",
          "command(regex:\\S+ (.* )?(\\S*[/\\\\])?\\.env( .*)?)",
          "read_file(.clasprc.json)",
          "read_file({RUTA-DE-TU-USUARIO}/.clasprc.json)",
          "read_file(.env)",
          "write_file(.claude/settings.json)",
          "write_file({RUTA-DE-TU-USUARIO}/.gemini/antigravity-cli/settings.json)"
        ]
      },
      "statusLine": {
        "type": "command",
        "command": "{RUTA-DE-TU-USUARIO}/.gemini/antigravity-cli/scratch/statusline.bat",
        "enabled": true
      },
      "toolPermission": "request-review",
      "trustedWorkspaces": [
        "{RUTA-A-TUS-PROYECTOS}\\{proyecto}"
      ]
    }
```

### D7. Documentación
`templates/antigravity/README.md`, sección "Baseline de permisos del Agente":
- Reemplazar las viñetas de `toolPermission` y de la allowlist por: `toolPermission` en `request-review` y `agentMode` en `accept-edits` (lo que no está en `allow` pregunta), `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`; qué permite `allow` (lectura, git de solo lectura, `git add`/`git commit` con archivos, `openspec` y tests); qué bloquea `deny` (push, commits masivos, deploys, credenciales, merge, cambio de cuenta de `gh`, configuración de Claude y de agy).
- Explicar las dos formas de cada regla (prefijo para POSIX, `regex:` de línea completa para Windows) y la clase `[^;&|<>$\x60\r\n]*`.
- Subsección "Actualizar una máquina que ya tiene settings.json": reemplazar `permissions`, `toolPermission` y `agentMode` por los de la plantilla, conservar `trustedWorkspaces`, `statusLine`, `model` y `colorScheme`, quitar `command(*)` de `ask` (advertir que hace preguntar por todo, aunque esté en `allow`), completar `{RUTA-DE-TU-USUARIO}` en `deny` con `/` y sin letra de unidad, y reiniciar el CLI.
- Subsección "Sumar el comando de tests de un proyecto": ejemplo con `command(uv run pytest)` y `command(regex:uv run pytest[^;&|<>$\x60\r\n]*)`.
- Cambiar el bloque "Ojo" por: la plantilla ya no es permisiva; si se vuelve a `always-proceed`, `allow` deja de decidir y solo frenan `ask` y `deny`.

`README.md` (2a) y `docs/modo-de-uso.md` (2a): sumar una línea al bloque de Antigravity que diga que la plantilla trae los permisos del workflow y que en una máquina con `settings.json` hay que seguir "Actualizar una máquina que ya tiene settings.json" de `templates/antigravity/README.md`. La sección de Cursor (2b) no cambia.

## Risks / Trade-offs

- [Preguntas nuevas] Comandos fuera de la lista (`npm install`, `node script.js`, comandos encadenados en Windows) ahora piden confirmación, cuando antes corrían. → Se suman por proyecto en la máquina, como dice D7.
- [Semántica de `regex:` en POSIX] La documentación dice "una expresión por palabra" sin ejemplo. Si agy en Termux no la interpreta como prefijo, las reglas de Windows se ignoran ahí y valen las de prefijo. → M02 lo prueba en la tablet.
- [Bloqueos por prefijo en POSIX] `git commit -m x -a` y `cat -n .env` no los cubre ninguna regla de prefijo y corren en POSIX, porque `git commit` y `cat` están permitidos. En Windows los cubre la regla `regex:`. → Se anota; el riesgo es menor que antes, cuando todo corría.
- [Falsos positivos] La regla de `.env` bloquea `git add .env` y `cat config/.env` (deseado) pero no `.env.example`. `git commit -m "... -a ..."` en Windows queda bloqueado si el mensaje tiene ` -a ` suelto.
- [`agentMode`] Si la versión instalada de agy no lee `agentMode` desde `settings.json`, arranca en `auto`. → M01 y M02 lo comprueban; si pasa, se agrega `--mode accept-edits` o el equivalente que muestre `agy --help`, en un change aparte.

## Migration Plan

1. Merge en `master`.
2. En cada máquina (PC y tablet), seguir "Actualizar una máquina que ya tiene settings.json" de `templates/antigravity/README.md` y reiniciar agy.
3. Para volver atrás: restaurar el `settings.json` anterior de la máquina (conviene copiarlo antes de fusionar) y revertir el merge.

## Impacto en proyectos existentes

Ningún archivo de los proyectos cambia. Cambia qué corre el Agente en todos los proyectos de una máquina una vez que esa máquina fusiona la plantilla: los comandos del workflow siguen corriendo solos, los demás piden confirmación y los bloqueados no corren. Un proyecto con un comando de tests propio (por ejemplo `uv run pytest`) lo tiene que sumar a `allow` en cada máquina.

## Impacto en el sistema

**Componentes afectados:** `~/.gemini/antigravity-cli/settings.json` de cada máquina (fuera del repo, fusión manual). `scripts/instalar.ps1` no cambia: solo toca `statusLine` y conserva `permissions` y `toolPermission` (test vigente de `statusline-instalable`).

**Atributos de calidad:** mantenibilidad (alta): sin efecto en el código; la plantilla crece de 7 a 94 reglas, pero queda probada por un test que la lee y aplica las reglas `regex:` a líneas de ejemplo. — Verificación: S03 y S10 a S12.

**Decisiones de arquitectura:** ADR nuevo: 0009.

**Deuda técnica:** agrega: la fusión de `permissions` en un `settings.json` existente es manual (propuesta: que `instalar.ps1` la haga con `-Permisos`, cuando se pague #56). Descubre: `allowNonWorkspaceAccess` figura como `"on"`/`"off"` en la documentación de agy y la plantilla usa `true` (ver Open Questions).

## ADR

```markdown
# 0009. Permisos del Agente por listas explícitas

Estado: aceptada
Fecha: 2026-12-14
Change: agy-permisos-del-workflow

## Contexto
La baseline de Antigravity CLI usaba `toolPermission: always-proceed` con `powershell` y `cmd.exe` en la allowlist: el Agente corría cualquier comando sin preguntar y nada bloqueaba `git push`, deploys ni la lectura de credenciales. En otra máquina, un `ask: command(*)` armado a mano hacía preguntar todo y frenaba el apply. En Windows las reglas exigen coincidencia de línea completa y en POSIX comparan por prefijo.

## Alternativas
- Mantener `always-proceed` y sumar `deny`: nunca pregunta, pero el bloqueo se esquiva con sustitución de comandos, `git -C` o `bash -c`. Descartada como base; queda como opción del usuario.
- `strict`: pregunta hasta las lecturas y frena el apply.
- Una plantilla por sistema operativo: duplica el mantenimiento; con las dos formas en un solo archivo alcanza.

## Decisión
`toolPermission: request-review` con `agentMode: accept-edits`, una allowlist con los comandos del workflow en forma de prefijo (POSIX) y `regex:` de línea completa que no acepta encadenamientos (Windows), una denylist para push, commits masivos, deploys, merge, cambio de cuenta y credenciales, y `ask` sin comodín.

## Consecuencias
- Positivas: el apply corre sin frenarse en los comandos del workflow; lo desconocido pregunta y lo peligroso no corre; la misma plantilla sirve en la PC y en la tablet.
- Negativas: cada proyecto con un comando de tests propio lo suma en cada máquina; comandos nuevos del workflow requieren actualizar la plantilla; la fusión en máquinas existentes es manual.
```

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/agy-permisos-del-workflow.Tests.ps1` | `tests/` |
| `docs/adr/0009-permisos-del-agente-por-lista-explicita.md` | `docs/` (implícita) |

## Security Layer

`project_type: tooling`. El change toca permisos del Agente (K3).
- El Agente no puede pushear, deployar, mergear ni cambiar de cuenta de `gh` sin que el usuario lo haga — Verificación: S10, S12 y M01/M02 (paso de `git push` bloqueado).
- El Agente no lee `.clasprc.json` ni `.env` ni escribe la configuración de Claude o de agy — Verificación: S12 y revisión del diff: `read_file` y `write_file` de D4 presentes en `deny`.
- Sin shells ni comodines en `allow` y sin `command(*)` en `ask` — Verificación: S04 y S13.
- Sin rutas de la máquina ni nombre de usuario en la plantilla y la documentación — Verificación: S05 y revisión del diff: sin `C:\Users`, `C:/Users` ni `/home/` o `/data/data/com.termux`.
- Sin `Invoke-Expression` ni `iex` en el test nuevo; el test solo lee archivos del repo — Verificación: revisión del diff.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1` (suite completa, timeout 5 min). Los tests nuevos van en `tests/agy-permisos-del-workflow.Tests.ps1` con `. "$PSScriptRoot/apoyo.ps1"` y `# test-plan: agy-permisos-del-workflow/<ID>` arriba de cada `Probar`. Leen `templates/antigravity/settings.json` con `ConvertFrom-Json`. Para las reglas `regex:` simulan Windows: una línea coincide si `[regex]::IsMatch($linea, '^(?:' + $patron + ')$')`. Para POSIX comparan la forma de prefijo por igualdad de texto. Los documentos se comparan con los saltos de línea normalizados a `\n`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Baseline de permisos / Permisos replicados desde la plantilla | auto: `toolPermission` = `request-review`, `agentMode` = `accept-edits`, `artifactReviewPolicy` = `always-proceed`, `allowNonWorkspaceAccess` = `true` | `tests/agy-permisos-del-workflow.Tests.ps1` |
| S02 | Baseline de permisos / Sin always-proceed en la plantilla | auto: `toolPermission` distinto de `always-proceed` | idem |
| S03 | Allowlist base / Comandos del workflow permitidos | auto: `allow` contiene `command(git status)`, `command(git add)`, `command(git commit)`, `command(openspec)` y `command(npm test)`; alguna `regex:` de `allow` cubre `git status --short`, `git commit -m "feat: x" -m "Spec-ID: y"`, `npx jest tests/a.test.js` y `pwsh -NoProfile -File tests\ejecutar.ps1`; ninguna cubre `git status; git push`, `git status \| Out-File x` ni `echo $(whoami)` | idem |
| S04 | Allowlist base / Sin shells en la allowlist | auto: `allow` sin `command(powershell)`, `command(cmd\.exe)`, `command(cmd.exe)`, `command(pwsh)`, `command(bash)`, `command(sh)` ni `command(*)`; ninguna `regex:` de `allow` contiene `.*` ni un espacio entre `(` y su `)` | idem |
| S05 | Allowlist base / Allowlist genérica | auto: el archivo no contiene `C:\Users`, `C:/Users`, `/home/` ni `com.termux` | idem |
| S06 | Instalación documentada / Pasos de instalación visibles | auto: test vigente `statusline-instalable/S26`, sin cambios | `tests/statusline-instalable.Tests.ps1` |
| S07 | Instalación documentada / Prompt para generar la barra de estado | auto: test vigente `statusline-instalable/S27`, sin cambios | `tests/statusline-instalable.Tests.ps1` |
| S08 | Instalación documentada / Actualizar una máquina que ya tiene settings.json | auto: `templates/antigravity/README.md` tiene `Actualizar una máquina que ya tiene settings.json`, nombra `permissions`, `toolPermission` y `agentMode`, y contiene `command(*)` junto a la palabra `ask`; `README.md` y `docs/modo-de-uso.md` nombran esa subsección | `tests/agy-permisos-del-workflow.Tests.ps1` |
| S09 | Instalación documentada / Comando de tests de un proyecto | auto: `templates/antigravity/README.md` contiene `command(uv run pytest)` y `command(regex:uv run pytest[^;&\|<>$\x60\r\n]*)` | idem |
| S10 | Comandos bloqueados / Push bloqueado | auto: alguna `regex:` de `deny` cubre `git push origin change/x` y `git push`; `deny` contiene `command(git push)` | idem |
| S11 | Comandos bloqueados / Commits masivos bloqueados | auto: `deny` cubre `git add -A`, `git add .`, `git add --all`, `git commit -am x` y `git commit -m x -a`; no cubre `git add src/a.js` ni `git commit -m "feat: algo"` | idem |
| S12 | Comandos bloqueados / Deploys y credenciales bloqueados | auto: `deny` cubre `npx clasp push`, `clasp deploy`, `gh pr merge 3`, `Get-Content C:/x/.clasprc.json` y `cat .env`; no cubre `cat .env.example`; contiene los cinco `read_file`/`write_file` de D4 | idem |
| S13 | Comandos bloqueados / Sin pregunta universal | auto: `ask` no contiene `command(*)` | idem |
| M01 | Comportamiento real en Windows | manual (lo corre el usuario): en la PC, copiar el `settings.json` actual, fusionar la plantilla como dice el README y reiniciar agy. En un proyecto con OpenSpec, pedirle a agy que corra `git status --short`, `git log --oneline -3`, `openspec list` y el comando de tests: corren sin preguntar. Pedirle `git status; git log`: pregunta. Pedirle `git push origin <rama>` y `npx clasp push`: los rechaza sin preguntar. Anotar la versión de `agy --version` | — |
| M02 | Comportamiento real en POSIX (tablet) | manual (lo corre el usuario): igual que M01 en la tablet (Termux), más `echo ok && git status` (corre sin preguntar) y `cat .env` en un proyecto con `.env` (anotar si lo bloquea). Confirmar que `ask` ya no tiene `command(*)` | — |

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md`, `docs/modo-de-uso.md` (suite vigente) | La suite completa en verde antes de tocar nada, incluidos `statusline-instalable/S24` (`statusLine.enabled` en la plantilla), `S26` y `S27` | Ninguno sobre esos tests. La baseline y la allowlist nuevas las cubren S01 a S05 |

## Open Questions

- Decisión de Lautaro (D1): `request-review` con allowlist (recomendado: lo peligroso no corre aunque el Agente lo escriba de otra forma, y lo desconocido pregunta) o seguir con `always-proceed` más `deny` (nunca pregunta, pero el bloqueo se puede esquivar). Si elige la segunda, en el apply se cambian `toolPermission` y `agentMode` de D6 y los escenarios S01 y S02.
- `allowNonWorkspaceAccess`: la documentación de agy lo lista con valores `"on"`/`"off"`; la plantilla y la spec usan `true`. No se cambia en este change; M01 y M02 anotan si agy lo respeta.
