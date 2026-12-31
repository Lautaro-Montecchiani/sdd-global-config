# Plantilla de Antigravity CLI

Configuración por máquina para **Antigravity CLI** (`agy`).

> **Reglas de ejecución:** Antigravity lee el contexto global de `~/.gemini/GEMINI.md`. Esa plantilla se genera desde la fuente única en `templates/fuente/` con `scripts/generar-plantillas.ps1` y se instala automáticamente en la máquina con `scripts/instalar.ps1`.

## Qué archivos trae

| Archivo | Destino | Alcance |
|---|---|---|
| `GEMINI.md` | `~/.gemini/GEMINI.md` | global por máquina (se instala automáticamente con `scripts/instalar.ps1` si existe `~/.gemini`) |
| `skills/arquitecto/SKILL.md` | `~/.gemini/skills/arquitecto/SKILL.md` | global por máquina (generado; se instala con `scripts/instalar.ps1` si existe `~/.gemini`) |
| `agents/constructor.md` | `~/.gemini/config/agents/constructor.md` | global por máquina (generado; se instala con `scripts/instalar.ps1` si existe `~/.gemini`; ruta y `tools` según [docs subagents](https://antigravity.google/docs/subagents)) |
| `settings.json` | `~/.gemini/antigravity-cli/settings.json` | global por máquina (una sola vez; fusionar a mano si ya existe) |
| `statusline.bat` | `~/.gemini/antigravity-cli/scratch/statusline.bat` | global por máquina (se instala con `scripts/instalar.ps1`) |
| `statusline_new.ps1` | `~/.gemini/antigravity-cli/scratch/statusline_new.ps1` | global por máquina (se instala con `scripts/instalar.ps1`) |

## Instalación

1. **Instalar reglas globales de Antigravity:**  
   `templates/antigravity/GEMINI.md` se copia automáticamente a `~/.gemini/GEMINI.md` al ejecutar:
   ```powershell
   pwsh scripts\instalar.ps1
   ```
   (o con `-Simular` para revisar previamente).

2. **Instalar la baseline de permisos de Antigravity CLI:**  
   Si ya existe un `settings.json` NO se sobrescribe: seguir "Actualizar una máquina que ya tiene settings.json" más abajo. Si no existe:
   ```powershell
   $ag = "$env:USERPROFILE\.gemini\antigravity-cli"
   New-Item -ItemType Directory -Force $ag | Out-Null
   if (-not (Test-Path "$ag\settings.json")) { cp templates\antigravity\settings.json "$ag\settings.json" }
   ```

## Baseline de permisos del Agente (`settings.json`)

La configuración personal del CLI del Agente (`.gemini/`) no se versiona en este repo: contiene rutas de la máquina, workspaces y permisos. Lo que sí se replica en cada máquina es esta baseline (spec `agent-cli-permissions`, ADR 0011):

- `toolPermission` en `always-proceed`, `agentMode` en `accept-edits` y `deny` vacío: el Agente corre todos los comandos y ediciones sin preguntar y sin bloqueos.
- `artifactReviewPolicy` en `always-proceed` y `allowNonWorkspaceAccess` en `true`.
- `allow`: lectura (`cat`, `ls`, `grep`, `Get-Content` y parecidos), git de solo lectura (`git status`, `git diff`, `git log`, `git show`, `git branch`, `git check-ignore`, `git rev-parse`, `git ls-files`), `git restore`, `git add` y `git commit` con archivos explícitos, `openspec` y los comandos de tests (`npm test`, `npx jest`, `pytest`, `pwsh -NoProfile -File tests/ejecutar.ps1`). No hay shells (`powershell`, `cmd.exe`, `bash`) en la lista. Con `always-proceed` esta lista no decide: queda armada para la máquina que vuelva a `request-review`.
- `deny`: vacío (ADR 0011). El Agente puede pushear, deployar, mergear, cambiar la cuenta de `gh` y leer credenciales sin preguntar; eso queda en manos de las reglas del Agente y del verify.
- `ask`: vacío. Cualquier regla en `ask` vuelve a frenar el apply, y un `command(*)` en `ask` hace preguntar por todo, aunque el comando esté en `allow`.
- Entrada `statusLine`: la instala y configura automáticamente `scripts/instalar.ps1` con `"enabled": true` apuntando a `scratch/statusline.bat`.

**Dos formas de cada regla.** Cada comando permitido va dos veces:
- `command(git status)`: en Linux, Mac y Termux el CLI compara por prefijo, palabra por palabra, así que también cubre `git status --short`. En una cadena (`&&`, `;`, `|`) evalúa cada comando por separado.
- `command(regex:git status[^;&|<>$\x60\r\n]*)`: en Windows la regla tiene que cubrir la línea completa. La clase `[^;&|<>$\x60\r\n]*` acepta argumentos pero no `;`, `&`, `|`, `<`, `>`, `$`, backticks ni saltos de línea, así una línea encadenada o con `$(...)` pregunta en vez de correr.

**Completar después de copiar la plantilla** (los valores reales no se versionan):
- `trustedWorkspaces`: reemplazar el ejemplo (`{RUTA-A-TUS-PROYECTOS}\\{proyecto}`) por una entrada por cada carpeta de proyecto de confianza de esa máquina (barras invertidas dobles en JSON). La ruta de `statusLine` la resuelve automáticamente `scripts/instalar.ps1`.

**No incluye** el modelo (`model`) ni el esquema de colores (`colorScheme`): son preferencias de cada máquina.

### Actualizar una máquina que ya tiene settings.json

`scripts/instalar.ps1` solo toca `statusLine`: los permisos se fusionan a mano.

1. Copiar el `settings.json` actual de `~/.gemini/antigravity-cli/` a un respaldo.
2. Reemplazar `permissions`, `toolPermission` y `agentMode` por los de `templates/antigravity/settings.json`.
3. Conservar `trustedWorkspaces`, `statusLine`, `model` y `colorScheme` de la máquina.
4. Si `ask` tiene `command(*)`, quitarlo: hace preguntar por todo, aunque el comando esté en `allow`.
5. Reiniciar el CLI.

### Sumar el comando de tests de un proyecto

Si un proyecto corre sus tests con un comando que no está en la plantilla, se suma a `allow` en cada máquina, en las dos formas. Por ejemplo, para `uv run pytest`:

- `command(uv run pytest)`
- `command(regex:uv run pytest[^;&|<>$\x60\r\n]*)`

En el archivo JSON las barras invertidas van dobles, como en la plantilla: `"command(regex:uv run pytest[^;&|<>$\\x60\\r\\n]*)"`.

> **Ojo:** con `deny` vacío nada frena al Agente: puede pushear, deployar, mergear y leer credenciales sin preguntar. Para volver a los bloqueos, copiá `permissions.deny` de la plantilla del ADR 0010 (`git show 63dbaaa:templates/antigravity/settings.json`) y completá `{RUTA-DE-TU-USUARIO}`. Si preferís que el Agente pregunte por lo que no está en `allow`, cambiá solo `toolPermission` a `request-review`: la allowlist ya está armada.

## Barra de estado

Los scripts `statusline.bat` y `statusline_new.ps1` están versionados en esta carpeta (`templates/antigravity/`) y `scripts/instalar.ps1` los instala automáticamente en `~/.gemini/antigravity-cli/scratch/`, configurando además la clave `statusLine` en `~/.gemini/antigravity-cli/settings.json`. Su comportamiento está especificado en el requisito «Barra de estado» de la spec `agent-cli-permissions` (`openspec/specs/agent-cli-permissions/spec.md`).

### Si la barra no aparece

Si la barra de estado deja de mostrarse o no aparece tras instalar, correr `pwsh scripts/instalar.ps1` (que vuelve a poner `enabled: true` si el CLI lo había desactivado) y reiniciar el CLI.
