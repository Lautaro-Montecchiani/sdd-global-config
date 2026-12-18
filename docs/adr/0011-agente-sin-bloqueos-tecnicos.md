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
