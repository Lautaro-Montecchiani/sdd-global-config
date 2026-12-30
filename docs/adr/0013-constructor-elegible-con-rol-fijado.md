# 0013. Constructor elegible con el rol fijado al lanzarlo

Estado: aceptada
Fecha: 2026-12-30
Change: elegir-constructor

## Contexto
El ADR 0012 permitió que Claude lance a Antigravity como constructor. El usuario quiere elegir también a Claude como constructor, con un modelo más económico que el del arquitecto. Si las dos IA pueden construir, "Claude es arquitecto y el Agente es constructor" deja de alcanzar para saber quién hace qué, y los subagentes de Claude cargan la regla que les prohíbe escribir código. Es un compromiso entre costo (usar modelos livianos y repartir el consumo) y control (que cada uno respete su rol).

## Alternativas
- Solo instrucciones en el encargo: simple, pero el rol depende de cómo se redacte cada vez.
- Bloqueos técnicos por herramienta: el constructor necesita la terminal y desde ahí puede editar cualquier archivo; además contradice el ADR 0011.
- Mantener un solo constructor posible: no permite trabajar con una sola IA ni elegir el costo.

## Decisión
El rol se define con un contrato que no nombra a ninguna IA y se fija al lanzar un agente con nombre, `constructor`, generado desde una sola fuente para Claude y para Antigravity. Al terminar, `scripts/revisar-constructor.ps1` controla con git que haya commiteado y que no haya cambiado specs ni diseño. Antigravity sigue siendo el constructor por defecto. Este ADR amplía el 0012, que sigue vigente.

## Consecuencias
- Positivas: se elige constructor y modelo por change; el rol no depende de la IA; el control se basa en hechos; sumar otra IA es agregar un frontmatter.
- Negativas: un archivo más por IA para instalar; salirse del rol se detecta después, no se impide; con una sola IA, constructor y verificador pueden compartir errores.
