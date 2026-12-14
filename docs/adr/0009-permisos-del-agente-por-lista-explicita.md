# 0009. Permisos del Agente por listas explícitas

Estado: reemplazada por 0010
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
