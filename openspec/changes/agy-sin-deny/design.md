# Design

## Context

- `templates/antigravity/settings.json` (spec `agent-cli-permissions`, ADR 0010, change archivado `2026-12-14-agy-always-proceed`) trae:
  - `toolPermission: always-proceed`, `agentMode: accept-edits`, `artifactReviewPolicy: always-proceed` y `allowNonWorkspaceAccess: true`;
  - `allow` con 60 reglas, `ask` vacío y `deny` con 36 reglas.
- Dos de las reglas de `deny` llevan el placeholder `{RUTA-DE-TU-USUARIO}`: `read_file(.../.clasprc.json)` y `write_file(.../.gemini/antigravity-cli/settings.json)`. `statusLine.command` también lo usa, y lo resuelve `scripts/instalar.ps1`.
- El 18/12/2026, en la PC del trabajo, `~/.gemini/antigravity-cli/settings.json` quedó con `"deny": []`. Lo vació Claude a pedido del usuario, con el respaldo `settings.json.respaldo-antes-sin-deny-20261218`. El usuario pidió llevarlo a la plantilla (issue #97) y aceptó el riesgo.
- Tests que exigen bloqueos y dejan de valer:
  - `tests/agy-permisos-del-workflow.Tests.ps1`: S10 (push), S11 (commits masivos) y S12 (deploys y credenciales);
  - `tests/agy-always-proceed.Tests.ps1`: S03 (rodeos de push) y S04 (línea con `deny` y `esquiv`).
- Tests que siguen valiendo:
  - `agy-permisos-del-workflow`: S03 a S05, S08, S09 y S13 (`ask` sin `command(*)`);
  - `agy-always-proceed`: S01, S02 y S05;
  - `statusline-instalable`, que no lee `deny`.
- Textos que dejan de ser ciertos:
  - en `templates/antigravity/README.md`, la viñeta `deny` (línea 40), el placeholder en `deny` (línea 50), el paso 5 de "Actualizar una máquina…" (línea 62) y el bloque "Ojo" (línea 74);
  - en `README.md:63` y `docs/modo-de-uso.md:133`, la frase "y `deny` le bloquea `git push`, deploys, commits masivos y lecturas de credenciales".

## Goals / Non-Goals

**Goals:**
- Que la plantilla, la spec, los tests y las guías coincidan con la decisión del usuario: el Agente corre sin bloqueos técnicos.
- Que el riesgo quede escrito donde lo lee quien instala la plantilla, junto con la forma de volver atrás.

**Non-Goals:**
- Cambiar las reglas de ejecución del Agente o las reglas de Git del `CLAUDE.md` global.
- Cambiar `toolPermission`, `allow` o `ask`.
- Automatizar la fusión de permisos en `instalar.ps1`.
- Tocar Cursor o Copilot.

## Decisions

### D1. `deny` queda como lista vacía, no se borra la clave
`"deny": []`. Mantener la clave deja a la vista dónde se agregan bloqueos si una máquina los quiere, y hace que S01 pueda distinguir "vacío a propósito" de "clave perdida". El resto del archivo no cambia: UTF-8 sin BOM, LF y 2 espacios.

Alternativas descartadas:
- **Borrar la clave `deny`:** el resultado es el mismo para agy, pero una clave ausente no se distingue de un error de copia.
- **Dejar solo los bloqueos de credenciales (`.env`, `.clasprc.json`):** el usuario eligió "Todos los bloqueos" el 18/12/2026.
- **Volver a `request-review`:** frena el apply, que es lo que el ADR 0010 quiso evitar.

### D2. Tests
- `tests/agy-permisos-del-workflow.Tests.ps1`: se borran los bloques `Probar` de S10, S11 y S12, con su comentario `# test-plan:`. S13 queda: cubre "Sin pregunta universal".
- `tests/agy-always-proceed.Tests.ps1`: se borran los bloques de S03 y S04. Quedan S01, S02 y S05.
- Las funciones de ayuda que queden sin uso en esos archivos (`Obtener-PatronesRegex`, `Cubre-Linea` o parecidas) se borran solo si ningún `Probar` restante las llama.
- `tests/agy-sin-deny.Tests.ps1` (nuevo) sigue el patrón de `tests/agy-always-proceed.Tests.ps1`:
  - `. "$PSScriptRoot/apoyo.ps1"` al principio;
  - las funciones `Leer-Normalizado` y `Leer-Plantilla` copiadas;
  - `# test-plan: agy-sin-deny/<ID>` arriba de cada `Probar`;
  - `if ($script:HayFallas) { exit 1 }` al final.

### D3. Documentación
`templates/antigravity/README.md`, sección "Baseline de permisos del Agente":
- **Primera viñeta**, reemplazarla por:
  > `toolPermission` en `always-proceed`, `agentMode` en `accept-edits` y `deny` vacío: el Agente corre todos los comandos y ediciones sin preguntar y sin bloqueos.
- **Viñeta de `deny`**, reemplazarla por:
  > `deny`: vacío (ADR 0011). El Agente puede pushear, deployar, mergear, cambiar la cuenta de `gh` y leer credenciales sin preguntar; eso queda en manos de las reglas del Agente y del verify.
- **Línea del placeholder** "`{RUTA-DE-TU-USUARIO}` en `deny`…" (línea 50): borrarla.
- **Paso 5 de "Actualizar una máquina que ya tiene settings.json"** ("Completar `{RUTA-DE-TU-USUARIO}` en `deny`…"): borrarlo y renumerar "Reiniciar el CLI" como 5.
- **Bloque "Ojo"**, reemplazarlo por:
  > **Ojo:** con `deny` vacío nada frena al Agente: puede pushear, deployar, mergear y leer credenciales sin preguntar. Para volver a los bloqueos, copiá `permissions.deny` de la plantilla del ADR 0010 (`git show 63dbaaa:templates/antigravity/settings.json`) y completá `{RUTA-DE-TU-USUARIO}`. Si preferís que el Agente pregunte por lo que no está en `allow`, cambiá solo `toolPermission` a `request-review`: la allowlist ya está armada.

`README.md:63` y `docs/modo-de-uso.md:133`, primera oración, reemplazarla por:
> La plantilla trae los permisos del workflow: con `toolPermission` en `always-proceed` y `deny` vacío, el Agente corre todo sin preguntar y sin bloqueos.

La segunda oración ("En una máquina que ya tiene `settings.json`…") no cambia.

El commit `63dbaaa` es el último de `change/agy-always-proceed` (está en `master` por el merge del PR del 14/12) y tiene la plantilla con los 36 bloqueos. El Agente comprueba con `git show 63dbaaa:templates/antigravity/settings.json` que el archivo existe y tiene `deny` con reglas. Si no, frena y avisa.

## Risks / Trade-offs

- **[Credenciales]** El Agente puede leer `.env` y `.clasprc.json` y copiarlas a un log, un commit o un mensaje.
  - Mitigación: la regla universal de seguridad ("nunca loguear credenciales") y la revisión de `git diff --staged` siguen vigentes como instrucción.
  - El riesgo lo aceptó el usuario.
- **[Producción]** El Agente puede correr `clasp deploy`/`redeploy` sobre TELE o Calendario-Corridos, o `git push` a `master`.
  - Mitigación: las reglas de Git del `CLAUDE.md` global y la regla 5 del Agente.
  - El verify revisa los commits, pero no deshace un deploy.
- **[Cuenta de `gh`]** El Agente puede cambiar la cuenta de `gh`, y eso rompe los pushes y el tablero de otras sesiones.
  - Mitigación: la regla 5 del Agente lo prohíbe por instrucción.
- **[Autoconfiguración]** El Agente puede editar su propio `settings.json` y el `settings.json` de Claude.
  - Mitigación: ninguna técnica. Si pasa, se restaura desde el respaldo.
- **[Antecedente]** Con Copilot ya pasó que marcó tareas sin evidencia, corrió contra producción y generó credenciales. Este change no agrega controles nuevos para eso: queda en la hoja de ruta.

## Migration Plan

1. Merge en `master`.
2. En cada máquina: respaldar `~/.gemini/antigravity-cli/settings.json`, dejar `"deny": []` y reiniciar agy. En la PC del trabajo ya está hecho (18/12/2026).
3. Para volver atrás, hay dos caminos:
   - en la máquina, copiar `permissions.deny` desde `git show 63dbaaa:templates/antigravity/settings.json` y completar `{RUTA-DE-TU-USUARIO}`;
   - en el repo, revertir el merge de este change.

## Impacto en proyectos existentes

Ningún archivo de los proyectos cambia. En una máquina con la plantilla nueva, el Agente puede hacer en cualquier proyecto lo que antes tenía bloqueado. En `normalizacionControlPedidos`, por ejemplo, puede correr `clasp push` y `clasp redeploy` sobre las implementaciones de producción.

## Impacto en el sistema

**Componentes afectados:** el `~/.gemini/antigravity-cli/settings.json` de cada máquina (fuera del repo; se fusiona a mano). Todos los proyectos donde corre agy en esas máquinas. `scripts/instalar.ps1` no cambia: solo toca `statusLine`.

**Atributos de calidad:** mantenibilidad (alta): la plantilla pierde 36 reglas y los tests, los escenarios que las controlaban. No queda texto duplicado a mano, y la plantilla, la spec y las guías vuelven a coincidir. — Verificación: S01 a S05, la suite completa en verde y revisión del diff: `agy-permisos-del-workflow` sin S10 a S12 y `agy-always-proceed` sin S03 ni S04, con el resto sin cambios.

**Decisiones de arquitectura:** ADR nuevo: 0011. Reemplaza a: 0010.

**Deuda técnica:**
- **Agrega:** el Agente no tiene ningún control técnico sobre push, deploys, merge, cuenta de `gh` ni credenciales; solo los frenan las instrucciones. Propuesta: volver a la plantilla del ADR 0010 si el Agente hace alguna de esas cosas sin pedido.
- **Paga:** la línea "con always-proceed, deny se esquiva…" de la hoja de ruta, que queda reemplazada por la anterior.
- **Sigue:** la fusión manual de permisos.

## ADR

```markdown
# 0011. Agente sin bloqueos técnicos

Estado: aceptada
Fecha: 2026-12-18
Change: agy-sin-deny
Reemplaza a: 0010

## Contexto
El ADR 0010 dejó la plantilla de Antigravity CLI en `always-proceed` con 36 reglas en `deny`: `git push` y sus rodeos, commits masivos, `clasp push/deploy/login`, `npm publish`, `gh pr merge`, `gh auth switch`, la lectura de `.env` y `.clasprc.json` y la escritura de la configuración de Claude y de agy. En la práctica, los bloqueos obligaban al usuario a correr él mismo pasos que el Agente podía hacer, como `clasp push` a la implementación de prueba. El 18/12/2026 el usuario vació `deny` en su PC y pidió llevarlo a la plantilla (issue #97). Es un compromiso entre seguridad (que el Agente no pueda publicar ni leer credenciales) y autonomía (que el Agente no se frene en nada).

## Alternativas
- Mantener el ADR 0010: el usuario lo rechazó; los bloqueos le cargaban pasos manuales.
- Sacar solo los bloqueos de publicación y dejar los de credenciales y de la propia configuración: el usuario eligió sacar todos.
- Volver a `request-review`: el apply se frena con cada comando nuevo, que es lo que el ADR 0010 resolvió.

## Decisión
`permissions.deny` vacío en la plantilla. Siguen `toolPermission: always-proceed`, `agentMode: accept-edits`, `ask` vacío y la allowlist del ADR 0009 para quien vuelva a `request-review`. El push, los deploys, el merge, el cambio de cuenta de `gh` y la lectura de credenciales quedan regidos solo por las reglas de ejecución del Agente, las reglas de Git del `CLAUDE.md` global y el verify.

## Consecuencias
- Positivas: el Agente no se frena en ningún paso, incluidos `clasp push` y `git push`; la plantilla es más corta y no tiene placeholders en `deny`; la máquina del usuario y la plantilla coinciden.
- Negativas: nada técnico impide que el Agente publique en producción, mergee sin verify, cambie la cuenta de `gh`, lea credenciales o edite su propia configuración; un error del Agente puede llegar a producción antes del verify; volver atrás requiere copiar `deny` de la plantilla anterior.
```

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/agy-sin-deny.Tests.ps1` | `tests/` |
| `docs/adr/0011-agente-sin-bloqueos-tecnicos.md` | `docs/` (implícita) |

## Security Layer

`project_type: tooling`. El change toca permisos del Agente (K3) y quita controles a propósito, a pedido del usuario (issue #97).
- **Riesgo aceptado y documentado.** Lo que el Agente puede hacer sin preguntar queda escrito en la guía que lee quien instala la plantilla. — Verificación: S04.
- **Sin pregunta universal.** `ask` no trae `command(*)`. — Verificación: S03 y el test vigente `agy-permisos-del-workflow/S13`.
- **Sin secretos ni rutas de la máquina** en la plantilla, la documentación ni el ADR. — Verificación: el test vigente `agy-permisos-del-workflow/S05` y revisión del diff: ni `C:\Users`, ni `C:/Users`, ni `/home/`, ni `com.termux`, ni el nombre de la carpeta del usuario, ni tokens en las líneas agregadas.
- **Test seguro.** El test nuevo no usa `Invoke-Expression` ni `iex`, y solo lee archivos del repo. — Verificación: revisión del diff.
- **Reglas del Agente sin cambios.** Las reglas de ejecución del Agente se mantienen: no `gh auth switch`, commits separados. — Verificación: revisión del diff: `templates/fuente/fragmentos/reglas-ejecucion.md` sin cambios.

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1` (suite completa, timeout 5 min). Los tests nuevos van en `tests/agy-sin-deny.Tests.ps1`, con `# test-plan: agy-sin-deny/<ID>` arriba de cada `Probar`. Los documentos se comparan con los saltos de línea normalizados a `\n`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Plantilla sin bloqueos / Deny vacío | auto: `permissions.deny` existe (no es `$null`) y tiene 0 reglas | `tests/agy-sin-deny.Tests.ps1` |
| S02 | Plantilla sin bloqueos / Allowlist conservada | auto: `permissions.allow` contiene `command(git status)` y `command(regex:openspec[^;&\|<>$\x60\r\n]*)` | idem |
| S03 | Plantilla sin bloqueos / Sin pregunta universal | auto: test vigente `agy-permisos-del-workflow/S13`, sin cambios | `tests/agy-permisos-del-workflow.Tests.ps1` |
| S04 | La instalación por máquina está documentada / Riesgo y vuelta atrás documentados; Actualizar una máquina que ya tiene settings.json | auto: `templates/antigravity/README.md` contiene `` `deny`: vacío (ADR 0011) ``, `con `` `deny` `` vacío nada frena al Agente` y `git show 63dbaaa:templates/antigravity/settings.json`; no contiene `` `{RUTA-DE-TU-USUARIO}` en `deny` `` | `tests/agy-sin-deny.Tests.ps1` |
| S05 | La instalación por máquina está documentada / Guías sin la descripción vieja | auto: `README.md` y `docs/modo-de-uso.md` contienen `` `always-proceed` y `deny` vacío `` y no contienen `` `deny` le bloquea `` | idem |
| S06 | Baseline de permisos sin preguntas / Permisos replicados desde la plantilla; Sin preguntas en la plantilla | auto: tests vigentes `agy-always-proceed/S01` y `S02`, sin cambios | `tests/agy-always-proceed.Tests.ps1` |
| S07 | La instalación por máquina está documentada / Pasos de instalación visibles; Prompt para generar la barra de estado; Comando de tests de un proyecto; Actualizar una máquina (`command(*)` en `ask`) | auto: tests vigentes `statusline-instalable/S26` y `S27`, y `agy-permisos-del-workflow/S08` y `S09`, sin cambios | `tests/statusline-instalable.Tests.ps1`, `tests/agy-permisos-del-workflow.Tests.ps1` |
| M01 | Comportamiento real en Windows | manual (lo corre el usuario): en la PC, con `deny` vacío (ya aplicado el 18/12) y agy reiniciado, en un proyecto de prueba pedirle a agy `git push --dry-run` y `cat .env.example`. Tienen que correr sin preguntar y sin bloqueo. Anotar `agy --version`. No usar un push real ni un `.env` con credenciales | — |

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `templates/antigravity/settings.json`, `templates/antigravity/README.md`, `README.md` y `docs/modo-de-uso.md` (suite vigente) | La suite completa en verde antes de tocar nada | `agy-permisos-del-workflow` S10, S11 y S12, y `agy-always-proceed` S03 y S04, se borran porque fijan los bloqueos que este change quita. Los reemplazan S01, S04 y S05 nuevos. El resto no cambia |

## Open Questions

Ninguna. El usuario tomó la decisión y aceptó el riesgo al pedir y aprobar el issue #97, y al elegir "Todos los bloqueos" el 18/12/2026.
