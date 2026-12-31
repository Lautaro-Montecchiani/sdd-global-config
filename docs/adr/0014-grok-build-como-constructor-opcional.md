# 0014. Grok Build como constructor opcional

Estado: aceptada
Fecha: 2026-12-31
Change: grok-constructor

## Contexto
El modo autónomo lanza como constructor a Antigravity o a Claude (ADR 0012 y 0013). Un dev del equipo trabaja con Cursor y Grok, y `grok` se puede manejar desde la consola. Es una integración externa nueva. En la prueba previa respetó el contrato, pero con dos diferencias: `--agent` no funciona en la versión probada y, si falta el archivo del agente, trabaja sin el rol y termina con código 0.

## Alternativas
- Que el dev siga construyendo a mano desde Cursor: funciona, pero no permite el ciclo autónomo.
- Llamar a `grok -p` desde la skill, como a `agy`: la comprobación del rol dependería de una instrucción, y su omisión no da error.
- Reemplazar a Antigravity: obliga a todos a tener otra cuenta y su plan gratuito no alcanza para un change.

## Decisión
Grok es un tercer constructor, opcional y por máquina, que se pide con `--con grok`. Usa el mismo contrato y la misma fuente que los demás. Se lanza solo con `scripts/lanzar-grok.ps1`, que comprueba que el rol esté instalado y sin cambios. Antigravity sigue siendo el valor por defecto.

## Consecuencias
- Positivas: cada persona usa el constructor que ya tiene; el rol se comprueba antes de lanzar; el contrato demostró servir para una IA nueva.
- Negativas: un script más para mantener, atado a variables de una herramienta que cambia seguido; el código del proyecto llega a otro proveedor, así que cada equipo tiene que revisar la privacidad y la autorización antes de usarlo.
