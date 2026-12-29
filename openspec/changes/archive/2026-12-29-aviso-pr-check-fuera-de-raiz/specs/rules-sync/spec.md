# Spec Delta

## ADDED Requirements

### Requirement: pr-check solo en la raíz del repo
Si la carpeta de `-Proyecto` es una subcarpeta de un repo git, `scripts/sincronizar-proyecto.ps1` NO SHALL crear, actualizar, respaldar, mover ni borrar `.github/workflows/pr-check.yml` en esa carpeta, tampoco con `-PrCheck` o `-Forzar`. SHALL sincronizar igual los demás archivos. Para ese archivo, este requirement prevalece sobre "Sincronización por proyecto" y "Aviso de proyecto atrasado".

#### Scenario: Sincronización sobre una subcarpeta
- **WHEN** se sincroniza con `-Forzar` una subcarpeta de un repo git con un `pr-check.yml` editado a mano y sin `AGENTS.md`
- **THEN** se crea `AGENTS.md` igual a su plantilla y `pr-check.yml` no cambia
- **AND** la salida nombra `../.github/workflows/pr-check.yml` y el código de salida es distinto de 0

#### Scenario: PrCheck pedido en una subcarpeta
- **WHEN** se corre con `-PrCheck` sobre una subcarpeta de un repo git sin `pr-check.yml`
- **THEN** no se crea `.github/workflows/pr-check.yml` en la subcarpeta ni en la raíz
- **AND** la salida nombra la ruta correcta y el código de salida es distinto de 0

#### Scenario: Raíz del repo
- **WHEN** se corre con `-PrCheck` y después con `-Aviso` sobre la raíz de un repo git
- **THEN** se crea `.github/workflows/pr-check.yml` igual a su plantilla y los dos códigos de salida son 0

#### Scenario: Carpeta sin git
- **WHEN** se corre con `-PrCheck` y después con `-Aviso` sobre una carpeta que no está en un repo git
- **THEN** se crea `.github/workflows/pr-check.yml` igual a su plantilla y los dos códigos de salida son 0

### Requirement: Aviso de pr-check fuera de la raíz
Si `pr-check.yml` existe en una subcarpeta de un repo git o se pidió ahí con `-PrCheck`, el script SHALL avisar que GitHub no lo ejecuta fuera de la raíz y nombrar la ruta correcta, relativa al proyecto. `-Aviso`, `-Comprobar` y la sincronización SHALL terminar con código distinto de 0. Este aviso SHALL reemplazar, para ese archivo, a los de atrasado y bloqueado.

#### Scenario: Aviso con pr-check en una subcarpeta
- **WHEN** se corre `-Aviso` sobre una subcarpeta de un repo git cuyo `AGENTS.md` y `.github/workflows/pr-check.yml` son iguales a sus plantillas
- **THEN** la salida es una sola línea que dice que GitHub no ejecuta `pr-check.yml` ahí y nombra `../.github/workflows/pr-check.yml`
- **AND** no dice que las reglas del Agente están desactualizadas ni contiene rutas absolutas
- **AND** el código de salida es distinto de 0 y ningún archivo cambia

#### Scenario: Aviso con pr-check editado en una subcarpeta y otro archivo atrasado
- **WHEN** se corre `-Aviso` sobre una subcarpeta de un repo git, a dos niveles de la raíz, con un `pr-check.yml` editado a mano y `.github/copilot-instructions.md` atrasado
- **THEN** la salida es una sola línea que lista `.github/copilot-instructions.md` como atrasado y nombra `../../.github/workflows/pr-check.yml`
- **AND** no dice que `pr-check.yml` está editado a mano

#### Scenario: Comprobar sobre una subcarpeta
- **WHEN** se corre `-Comprobar` sobre una subcarpeta de un repo git con `AGENTS.md` y `pr-check.yml` iguales a sus plantillas
- **THEN** el código de salida es distinto de 0, la salida nombra la ruta correcta y ningún archivo cambia

#### Scenario: Subcarpeta sin pr-check
- **WHEN** se corre `-Aviso` sobre una subcarpeta de un repo git que tiene solo `AGENTS.md`, igual a su plantilla
- **THEN** el código de salida es 0 y la salida no menciona `pr-check.yml`

### Requirement: Documentación de la ubicación de pr-check
`README.md` y `docs/modo-de-uso.md` SHALL decir que `pr-check.yml` va en la raíz del repo git, porque GitHub no lo ejecuta desde una subcarpeta.

#### Scenario: Documentación de la ubicación
- **WHEN** se leen `README.md` y `docs/modo-de-uso.md`
- **THEN** los dos dicen que `pr-check.yml` va en la raíz del repo git porque GitHub no lo ejecuta desde una subcarpeta
