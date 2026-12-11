---
tipo: odd
nombre: licencia-mit
creado: 2026-12-11
estado: listo-para-verify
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
- [x] 1. Crear `LICENSE` en la raíz con el texto MIT estándar en inglés, sin traducir ni modificar (el de https://opensource.org/license/mit o el de SPDX `MIT`), con la línea de copyright exacta `Copyright (c) 2026 Lautaro Montecchiani`. UTF-8 sin BOM, finales de línea LF.
- [x] 2. Agregar al final de `README.md` la sección `## Licencia` con el texto: "Este repositorio se distribuye bajo la licencia MIT. Ver [LICENSE](LICENSE). Copyright (c) 2026 Lautaro Montecchiani." Sin tocar el resto del README.
- [x] 3. Correr la suite de tests del repo y confirmar que no hay fallas nuevas.

## Criterios de aceptación
- CA1: `LICENSE` existe en la raíz, su primera línea es `MIT License` y contiene `Copyright (c) 2026 Lautaro Montecchiani` y el texto MIT completo sin cambios — Evidencia esperada: salida de consola con el contenido del archivo y los primeros 3 bytes (no `EF BB BF`).
- CA2: `README.md` termina con la sección `## Licencia` que enlaza a `LICENSE` y el resto del archivo no cambió — Evidencia esperada: diff de `README.md`.
- CA3: la suite de tests no tiene fallas nuevas respecto de `master` — Evidencia esperada: salida de consola de la suite en la rama.

## Evidencia

### Por tarea
- **Tarea 1 (`LICENSE`):** Archivo creado en la raíz con texto MIT estándar, `Copyright (c) 2026 Lautaro Montecchiani`, UTF-8 sin BOM y finales de línea LF. Primeros 3 bytes: `4D 49 54` (`MIT`).
- **Tarea 2 (`README.md`):** Agregada la sección `## Licencia` al final del archivo enlazando a `[LICENSE](LICENSE)` sin modificar el resto. Primeros 3 bytes: `23 20 53` (`# S`).
- **Tarea 3 (Suite de tests):** `pwsh tests/ejecutar.ps1` ejecutado tras los cambios; código de salida `0` (5m13s), todas las pruebas y validaciones (`generar-plantillas.ps1 -Comprobar` y `sincronizar-proyecto.ps1 -Comprobar`) en verde.

### Por criterio de aceptación
- **CA1:**
  ```text
  MIT License

  Copyright (c) 2026 Lautaro Montecchiani

  Permission is hereby granted, free of charge, to any person obtaining a copy
  of this software and associated documentation files (the "Software"), to deal
  in the Software without restriction, including without limitation the rights
  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  copies of the Software, and to permit persons to whom the Software is
  furnished to do so, subject to the following conditions:

  The above copyright notice and this permission notice shall be included in all
  copies or substantial portions of the Software.

  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  SOFTWARE.

  Primeros 3 bytes: 4D 49 54
  ```
- **CA2:**
  ```diff
  diff --git a/README.md b/README.md
  index 103c3b4..92b4335 100644
  --- a/README.md
  +++ b/README.md
  @@ -284,3 +284,7 @@ pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1
   ```
   El espejo no se arma a mano. Para saber si está al día: `pwsh $env:SDD_CONFIG_REPO\scripts\instalar.ps1 -Comprobar`.
   
  +## Licencia
  +
  +Este repositorio se distribuye bajo la licencia MIT. Ver [LICENSE](LICENSE). Copyright (c) 2026 Lautaro Montecchiani.
  +
  ```
- **CA3:**
  ```text
  Command exited with code 0. (Duration: 5m13s)
  OK: Todas las plantillas, comandos y el bloque de reglas están sincronizados.
  OK scripts/generar-plantillas.ps1 -Comprobar
  Comprobar: Todos los archivos están al día.
  OK scripts/sincronizar-proyecto.ps1 -Proyecto C:\Users\analistapi\Desktop\Proyectos\sdd-global-config -Agentes copilot -Comprobar
  ```

## Progreso
2026-12-11: documento ODD redactado; licencia MIT elegida por el usuario — Claude
2026-12-11: implementadas tareas 1-3, evidencia registrada y estado listo-para-verify — Agente

## Próximo paso
Handoff al Agente: `/odd-apply licencia-mit`.
