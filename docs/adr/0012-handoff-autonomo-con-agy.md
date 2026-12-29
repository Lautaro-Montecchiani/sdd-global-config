# 0012. Handoff autónomo con agy

Estado: aceptada
Fecha: 2026-12-29
Change: handoff-autonomo

## Contexto
El handoff entre Claude y el Agente lo hacía el usuario: copiaba el comando en Antigravity, esperaba y volvía a Claude para el verify, y repetía el ciclo con cada corrección. `agy -p` permite correr al Agente sin interfaz y devuelve un código de salida y un JSON con el estado. Es un compromiso entre fluidez (que el ciclo avance sin el usuario) y control (que alguien mire lo que hace un Agente sin bloqueos técnicos, ver ADR 0011).

## Alternativas
- Seguir con el handoff manual: el usuario tiene que estar presente en cada paso.
- Que Claude implemente: rompe la separación entre quien diseña y quien construye.
- Un script que lleve el bucle: el verify y las correcciones necesitan criterio; el script solo cubriría el lanzamiento.
- Modo autónomo por defecto: el usuario perdería el control sin haberlo pedido.

## Decisión
Modo autónomo opcional. Claude lanza a Antigravity con `agy -p`, decide con el código de salida, los commits y la evidencia, corre el verify y relanza con un máximo de 2 reintentos. Frena ante errores, preguntas, tareas del usuario o cambios de alcance. El merge siempre lo aprueba el usuario.

## Consecuencias
- Positivas: el ciclo de un change avanza sin intervención; los roles no cambian; el tope evita bucles y consumo sin límite.
- Negativas: el Agente trabaja sin supervisión y sin bloqueos técnicos hasta el verify; el modo depende de las opciones de `agy` y no sirve para Cursor ni Copilot.
