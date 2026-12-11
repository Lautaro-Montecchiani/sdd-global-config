---
tipo: odd
nombre: licencia-mit
creado: 2026-12-11
estado: abierto
branch: odd/licencia-mit
---

## Objetivo
El repo declara de forma pública que se distribuye bajo licencia MIT, con el aviso de copyright a nombre de Lautaro Montecchiani.

## Problema
El repo es público y no tiene archivo de licencia: no queda declarado quién tiene el copyright ni bajo qué condiciones se puede reutilizar. Sin licencia, GitHub tampoco muestra ninguna.

## Alcance
- Incluye: crear `LICENSE` en la raíz con el texto MIT estándar y sumar una sección `## Licencia` al final de `README.md` que remita a ese archivo.
- No incluye: encabezados de licencia en cada archivo, cambios en plantillas que se copian a otros proyectos (`templates/`), ni en `AGENTS.md` u otros archivos generados.
- Cambio de spec: ninguno
- Archivos permitidos: `LICENSE`, `README.md`

## Clasificación
ODD: no cambia comportamiento de ninguna spec (K1), no toca datos (K2), seguridad (K3), dependencias (K4), contratos hacia afuera (K5) ni arquitectura (K6, K10); son 2 archivos de documentación (K7); la licencia (MIT) ya la eligió el usuario (K8).

## Checklist
- [ ] 1. Crear `LICENSE` en la raíz con el texto MIT estándar en inglés, sin traducir ni modificar (el de https://opensource.org/license/mit o el de SPDX `MIT`), con la línea de copyright exacta `Copyright (c) 2026 Lautaro Montecchiani`. UTF-8 sin BOM, finales de línea LF.
- [ ] 2. Agregar al final de `README.md` la sección `## Licencia` con el texto: "Este repositorio se distribuye bajo la licencia MIT. Ver [LICENSE](LICENSE). Copyright (c) 2026 Lautaro Montecchiani." Sin tocar el resto del README.
- [ ] 3. Correr la suite de tests del repo y confirmar que no hay fallas nuevas.

## Criterios de aceptación
- CA1: `LICENSE` existe en la raíz, su primera línea es `MIT License` y contiene `Copyright (c) 2026 Lautaro Montecchiani` y el texto MIT completo sin cambios — Evidencia esperada: salida de consola con el contenido del archivo y los primeros 3 bytes (no `EF BB BF`).
- CA2: `README.md` termina con la sección `## Licencia` que enlaza a `LICENSE` y el resto del archivo no cambió — Evidencia esperada: diff de `README.md`.
- CA3: la suite de tests no tiene fallas nuevas respecto de `master` — Evidencia esperada: salida de consola de la suite en la rama.

## Evidencia
<la completa el Agente: por tarea y por criterio>

## Progreso
2026-12-11: documento ODD redactado; licencia MIT elegida por el usuario — Claude

## Próximo paso
Handoff al Agente: `/odd-apply licencia-mit`.
