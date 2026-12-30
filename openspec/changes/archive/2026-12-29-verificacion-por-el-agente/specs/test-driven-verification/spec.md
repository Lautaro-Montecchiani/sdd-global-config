# Spec Delta

## ADDED Requirements

### Requirement: Niveles de verificación manual
`openspec-propose` SHALL escribir cada verificación manual del Test Plan como `manual (agente): <motivo y pasos>` o `manual (usuario): <motivo y pasos>`, y SHALL usar `agente` salvo en los casos del requirement "Casos que corre el usuario". Un `manual` sin nivel, de un change anterior, SHALL controlarse como hasta ahora.

#### Scenario: Prueba en el navegador
- **WHEN** un escenario pide ver que un filtro funciona en la pantalla y el proyecto se levanta en la máquina local
- **THEN** su fila dice `manual (agente)` con los pasos y su tarea lleva la marca `(verificación en entorno local)`

#### Scenario: Porcentaje de manuales
- **WHEN** el verify calcula el porcentaje de escenarios manuales
- **THEN** suma los dos niveles y los `manual` sin nivel

### Requirement: Casos que corre el usuario
`openspec-propose` SHALL usar `manual (usuario)` solo si la prueba necesita algo que el Agente no tiene: un equipo físico, credenciales propias del usuario o de producción, una sesión real de Claude Code, otra máquina, un programa sin acceso por herramientas o una aprobación.

#### Scenario: Prueba en un celular real
- **WHEN** un escenario pide que un enlace `tel:` abra el teléfono en un celular
- **THEN** su fila dice `manual (usuario)` y su tarea lleva la marca `(lo corre el usuario)`

### Requirement: Límites de las pruebas del Agente
Una tarea `(verificación en entorno local)` SHALL correrse solo contra servicios y datos de la máquina local o de prueba. El Agente NO SHALL usar producción, una base compartida o remota, credenciales de producción ni datos personales reales, y NO SHALL enviar mensajes ni publicar nada fuera de la máquina. Si la prueba lo exige o no puede confirmar adónde apunta la configuración, SHALL dejarla en `[ ]` y avisar.

#### Scenario: Configuración que apunta a una base remota
- **WHEN** el Agente va a levantar el servidor y la conexión configurada apunta a una base remota
- **THEN** no lo levanta, deja la tarea en `[ ]` y avisa el motivo sin mostrar la credencial

#### Scenario: Entorno que no se puede levantar
- **WHEN** falta una herramienta para la prueba, como un navegador
- **THEN** la tarea queda en `[ ]` con el motivo y el Agente no la da por hecha

### Requirement: El verify controla las pruebas del Agente
`openspec-verify-change` SHALL buscar la marca `(verificación en entorno local)` sin distinguir mayúsculas. Una tarea con la marca en `[x]` SHALL tener en la nota de `apply\` los pasos corridos, el entorno usado y la salida o la ruta de la captura; si falta algo, SHALL reportar CRITICAL "tarea sin evidencia". Claude NO SHALL pedirle al usuario que la confirme.

#### Scenario: Prueba con evidencia
- **WHEN** la tarea está en `[x]` y la nota tiene los pasos, el entorno local y una captura
- **THEN** el verify la da por hecha sin preguntar al usuario

#### Scenario: Prueba sin entorno declarado
- **WHEN** la tarea está en `[x]` y la nota no dice en qué entorno se corrió
- **THEN** el verify reporta CRITICAL "tarea sin evidencia" con el ID

#### Scenario: Dato inválido: tarea con las dos marcas
- **WHEN** una tarea tiene `(verificación en entorno local)` y `(lo corre el usuario)`
- **THEN** el verify la trata como `(lo corre el usuario)`

### Requirement: Pruebas del Agente en ODD
En un documento ODD, un criterio de aceptación o una tarea SHALL poder llevar la marca `(verificación en entorno local)`. El Agente SHALL correrla con los mismos límites y pegar la evidencia en `## Evidencia`. `/odd:verify` SHALL exigir los pasos, el entorno y la salida o captura.

#### Scenario: Criterio con captura
- **WHEN** CA1 lleva la marca y `## Evidencia` tiene los pasos, el entorno local y la captura
- **THEN** `/odd:verify` lo da por cumplido
