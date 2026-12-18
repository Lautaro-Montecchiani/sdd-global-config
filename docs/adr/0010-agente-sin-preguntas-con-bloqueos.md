# 0010. Agente sin preguntas, con bloqueos

Estado: reemplazada por 0011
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
