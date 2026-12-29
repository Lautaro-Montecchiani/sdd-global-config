# Design

## Context

`scripts/sincronizar-proyecto.ps1` arma la lista `$destinos` (en `-Aviso`, los archivos que existen; en los demás modos, según agentes y `-PrCheck`), evalúa cada uno en el paso 3 y después avisa, comprueba o escribe. Todas las rutas se unen a `$proyPath`, sin mirar si es la raíz del repo.

Comprobado el 29/12/2026 con `git -C <carpeta> rev-parse --show-cdup`:

| Carpeta | Salida | Código |
|---|---|---|
| Raíz del repo o de un worktree | vacía | 0 |
| Subcarpeta, también con acentos en el nombre | `../` | 0 |
| Dos niveles abajo | `../../` | 0 |
| Sin repo git | vacía | 128 |

## Goals / Non-Goals

**Goals:**
- Que nadie crea que tiene el control de PR activo cuando GitHub no lo ejecuta.
- Que el resto de la sincronización funcione igual en una subcarpeta.

**Non-Goals:** los de `proposal.md`.

## Decisions

### D1. Detectar la raíz con `git rev-parse --show-cdup`
Devuelve la ruta relativa hasta la raíz, así que sirve para detectar y para armar la ruta correcta (`<cdup>.github/workflows/pr-check.yml`). Es subcarpeta solo si el código es 0 y la salida, sin espacios en los extremos, no está vacía. Si `git` falla o no está instalado, se sigue como hasta ahora y no se muestra su error.

Descartado: comparar `$proyPath` con `--show-toplevel` (falla con mayúsculas, enlaces y acentos en Windows) y buscar la carpeta `.git` hacia arriba (en un worktree es un archivo).

### D2. Sacar `pr-check` de `$destinos` antes de evaluar
Después de armar `$destinos` y antes del paso 3, si es subcarpeta y la lista tiene el destino `pr-check`, se lo saca y se guarda el texto del aviso. Así no se evalúa, respalda ni escribe en ningún modo, y no hace falta tocar el paso 3.

En `-Aviso`, la salida temprana "Este proyecto no tiene archivos del Agente." se decide antes de sacarlo: una subcarpeta que solo tiene `pr-check.yml` tiene que avisar.

### D3. Texto único del aviso
`.github/workflows/pr-check.yml fuera de la raíz del repo: GitHub no lo ejecuta ahí; va en <cdup>.github/workflows/pr-check.yml.`

- `-Aviso`: una sola línea. Si además hay atrasados o bloqueados, el texto se suma al final de la línea actual. Si no los hay, la línea es `Aviso: ` más el texto, sin "reglas del Agente desactualizadas".
- Los demás modos: `Aviso: ` más el texto, después de la tabla y antes de cualquier salida del script.

### D4. Códigos de salida
| Modo | Con `pr-check` en una subcarpeta |
|---|---|
| `-Aviso`, `-Comprobar` | 1 |
| Sincronización, con o sin `-Forzar` | escribe los demás y termina con 1, con el mensaje final "Sincronización completada, salvo .github/workflows/pr-check.yml." |
| `-Simular` | 0, como hoy, con el aviso |

La sincronización termina con 1 porque algo pedido no se hizo. Si hay otros archivos bloqueados sin `-Forzar`, frena sin escribir, como hoy.

Descartado: escribir `pr-check.yml` directamente en la raíz. El script tocaría archivos fuera de la carpeta indicada, y el issue pide solo avisar.

## Risks / Trade-offs

- [Un proyecto con el archivo mal ubicado va a ver el aviso en cada inicio de sesión hasta moverlo] → es lo buscado; el texto dice adónde va.
- [Después de moverlo, `-Aviso` desde la subcarpeta no controla si el de la raíz queda atrasado] → fuera de alcance; se controla corriendo `-Aviso` en la raíz.
- [Un repo git sin GitHub en una subcarpeta también recibe el aviso] → `pr-check.yml` solo sirve en GitHub.

## Impacto en proyectos existentes

- Proyectos en la raíz de su repo o sin git: sin cambios.
- Proyectos en una subcarpeta con `pr-check.yml`: `-Aviso` pasa de 0 a 1 hasta que muevan el archivo.
- Proyectos en una subcarpeta sin `pr-check.yml`: sin cambios.
- No hay que correr nada en las máquinas más que `git pull`: el script se usa desde el repo.

## Impacto en el sistema

- **Componentes afectados:** el paso "Comprobar el proyecto" del inicio de sesión de Claude, que muestra la línea si el código no es 0; no cambia su texto. El workflow `plantillas.yml` corre el script sobre la raíz de este repo, sin cambios.
- **Atributos de calidad:** mantenibilidad (alta): mejora, porque una copia que no se ejecuta deja de figurar al día — Verificación: S01, S05.
- **Decisiones de arquitectura:** ninguna.
- **Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/aviso-pr-check-fuera-de-raiz.Tests.ps1` | `tests/` |

## Security Layer

Tipo de proyecto: `tooling`.

- La salida no expone rutas absolutas en el aviso — Verificación: S01
- No se escribe fuera de la carpeta de `-Proyecto` — Verificación: S04
- La ruta del proyecto se pasa a `git` como argumento, sin armar comandos como texto — Verificación: revisión del diff: sin `Invoke-Expression` ni `cmd /c`
- Sin secretos ni rutas personales en el script y los tests — Verificación: revisión del diff: sin credenciales ni `C:\Users\`

## Test Plan

- Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`
- Durante el apply se corre solo el archivo nuevo; la suite completa, una vez al final, porque cambia un script que usan otros cuatro archivos de tests.
- Cada test lleva el marcador `test-plan: aviso-pr-check-fuera-de-raiz/<ID>`.
- Los repos de prueba se crean con `git init` dentro de `Con-CarpetaTemporal`. No necesitan commits.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Aviso de pr-check fuera de la raíz / Aviso con pr-check en una subcarpeta | auto | `tests/aviso-pr-check-fuera-de-raiz.Tests.ps1` |
| S02 | Aviso de pr-check fuera de la raíz / Aviso con pr-check editado en una subcarpeta y otro archivo atrasado | auto | ídem |
| S03 | pr-check solo en la raíz del repo / Sincronización sobre una subcarpeta | auto | ídem |
| S04 | pr-check solo en la raíz del repo / PrCheck pedido en una subcarpeta | auto | ídem |
| S05 | Aviso de pr-check fuera de la raíz / Comprobar sobre una subcarpeta | auto | ídem |
| S06 | Aviso de pr-check fuera de la raíz / Subcarpeta sin pr-check | auto, en verde desde antes del cambio | ídem |
| S07 | pr-check solo en la raíz del repo / Raíz del repo | auto, en verde desde antes del cambio | ídem |
| S08 | pr-check solo en la raíz del repo / Carpeta sin git | auto, en verde desde antes del cambio | ídem |
| S09 | Documentación de la ubicación de pr-check / Documentación de la ubicación | auto | ídem |
| M01 | Aviso en un proyecto real con el archivo en una subcarpeta | manual: necesita otro proyecto; correr `-Aviso` ahí y ver la línea y el código 1 | — |

Caracterización:

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/pr-check-mejoras-de-proyectos.Tests.ps1` (S04, S05 y S06, sin modificar) | Mensajes y códigos con `pr-check.yml` bloqueado en una carpeta sin git | Ninguno. En una subcarpeta cambia: lo cubren S02 y S03 |
| C02 | `tests/aviso-proyecto-atrasado.Tests.ps1` (sin modificar) | Salida y códigos de `-Aviso` con los demás archivos | Ninguno |

S06, S07 y S08 fijan lo que no tiene que cambiar, así que pasan antes y después.

## Open Questions

Ninguna.
