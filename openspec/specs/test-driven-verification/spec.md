# test-driven-verification Specification

## Purpose
Define cómo se verifica un change con tests ejecutados en vez de inferencia: Test Plan por escenario en el `design.md`, marcadores de ID, tests primero y de caracterización en `tasks.md`, ejecución segura en el verify con suite completa cuando se modifica código existente, verificación manual justificada y compatibilidad con changes sin Test Plan.

## Requirements

### Requirement: Test Plan por escenario en el diseño
Al crear un change, `openspec-propose` (skill y comando `/opsx:propose`) SHALL incluir en `design.md` una sección `## Test Plan` que liste cada escenario de las delta specs del change con un ID estable dentro del change (`S01`, `S02`…), el requirement y el escenario al que corresponde, y su verificación: un test automático (archivo previsto) o `manual` con motivo y pasos concretos. La sección SHALL indicar el comando de tests que se va a usar, tomado de la subsección `## Tests` del `context:` de `openspec/config.yaml`.

#### Scenario: Change con escenarios testeables
- **WHEN** se hace propose de un change cuyas delta specs tienen escenarios y el proyecto declara un comando de tests
- **THEN** `design.md` contiene `## Test Plan` con una fila por escenario, cada una con su ID `Sxx` y un test automático
- **AND** la sección indica el comando de tests del proyecto

#### Scenario: Escenario sin forma de testearse automáticamente
- **WHEN** un escenario no se puede cubrir con un test automático (por ejemplo, UI sin framework de test o Power Query)
- **THEN** su fila del Test Plan dice `manual`, con el motivo y los pasos para verificarlo a mano

#### Scenario: Proyecto sin subsección Tests
- **WHEN** se hace propose en un proyecto cuyo `context:` no tiene `## Tests`
- **THEN** la skill pregunta una sola vez el comando, el tiempo máximo y los requisitos de entorno
- **AND** los guarda en la subsección `## Tests` del `context:` (capability `project-context-schema`) antes de escribir el Test Plan

### Requirement: Marcador de ID en cada test
Cada test automático del Test Plan SHALL llevar, en su nombre o en un comentario o docstring, el marcador `test-plan: <nombre-change>/<ID>` (por ejemplo `test-plan: patentamientos-etl-multiformato/S03`). El verify SHALL buscar los tests por ese marcador y NO SHALL depender del nombre ni de la ruta del archivo de test.

#### Scenario: Test movido o renombrado
- **WHEN** el Agente implementa el test de `S03` en un archivo o con un nombre distinto del previsto en el Test Plan, pero con el marcador correcto
- **THEN** el verify lo encuentra por el marcador y no reporta el escenario como faltante

#### Scenario: Test sin marcador
- **WHEN** ningún test del repo contiene el marcador de un ID automático del Test Plan
- **THEN** el verify reporta CRITICAL "Escenario <ID> sin test"

### Requirement: Tests primero en tasks.md
`openspec-propose` SHALL ordenar `tasks.md` de modo que las tareas de tests precedan a las de implementación que cubren: los tests de caracterización antes de modificar el código existente que fijan, y los tests de escenarios antes de implementar esos escenarios. Cada tarea de test SHALL indicar los IDs que cubre y el comando para correrla. Si el proyecto no tiene infraestructura de tests pero declara un comando, SHALL agregar una tarea inicial para armarla y mencionarlo en `proposal.md`.

#### Scenario: Orden de las tareas
- **WHEN** se genera `tasks.md` de un change con Test Plan automático
- **THEN** las tareas que escriben los tests de `Sxx` aparecen antes que las tareas que implementan esos escenarios
- **AND** cada tarea de test nombra sus IDs y el comando para correrla

#### Scenario: Proyecto sin infraestructura de tests
- **WHEN** el proyecto declara un comando de tests pero todavía no tiene carpeta de tests ni dependencias de test
- **THEN** la primera tarea del change arma esa infraestructura
- **AND** `proposal.md` lo menciona en Impact

### Requirement: Tests de caracterización del código existente modificado
Cuando un change modifica código existente (funciones, variables o constantes globales, endpoints que ya existían), el Test Plan SHALL incluir tests de caracterización (`C01`, `C02`…) que fijen el comportamiento actual de las partes tocadas, con el archivo existente al que corresponden. En `tasks.md`, el Agente SHALL escribirlos y correrlos en verde antes de modificar ese código, y correrlos de nuevo después. Si el change cambia ese comportamiento a propósito, el Test Plan SHALL explicarlo y la tarea SHALL actualizar el test.

#### Scenario: Change que mueve funciones existentes
- **WHEN** el diseño prevé mover o modificar funciones de un archivo existente
- **THEN** el Test Plan tiene al menos un `Cxx` para ese archivo, con las funciones que fija
- **AND** en `tasks.md` la tarea del `Cxx` aparece antes que la tarea que modifica ese archivo

#### Scenario: Cambio de comportamiento intencional
- **WHEN** el change modifica a propósito el comportamiento de una parte existente
- **THEN** el Test Plan explica qué cambia y por qué, de una de dos formas: el `Cxx` fija el comportamiento actual y dice cómo cambia (y la tarea actualiza ese test), o el `Cxx` deja afuera la parte que cambia y lo indica en su columna "Cambio intencional", con el `Sxx` que cubre el comportamiento nuevo
- **AND** ninguna parte del comportamiento existente que se modifica queda sin un `Cxx` o un `Sxx` que la cubra

### Requirement: Verify ejecuta los tests del plan
Para un change con `## Test Plan`, `openspec-verify-change` (skill y comando `/opsx:verify`) SHALL ejecutar el comando de tests declarado y reportar como CRITICAL cada ID automático (`Sxx` o `Cxx`) sin test encontrado por su marcador o con su test fallando. Si los tests no se pueden ejecutar (comando ausente, entorno no disponible, error de ejecución o tiempo máximo superado), SHALL reportar CRITICAL "no se pudo ejecutar" con el motivo y NO SHALL dar el change por verificado.

#### Scenario: Todos los tests del plan pasan
- **WHEN** cada ID automático tiene su test y el comando de tests termina con todos ellos en verde
- **THEN** el reporte marca esos IDs como cubiertos, sin issues CRITICAL por tests

#### Scenario: Un test del plan falla
- **WHEN** el test con marcador `S02` falla al ejecutar el comando
- **THEN** el verify reporta CRITICAL "Escenario S02: test fallando", con el nombre del test

#### Scenario: Entorno de test no disponible
- **WHEN** la subsección `## Tests` declara un entorno (por ejemplo, un servicio de docker compose) que no está levantado o no responde
- **THEN** el verify reporta CRITICAL "no se pudo ejecutar" con el motivo
- **AND** no intenta levantar otro entorno ni usar configuración de producción

### Requirement: Suite completa cuando el change modifica código existente
El verify SHALL determinar con el diff contra la rama principal (`main` o `master`) si el change modifica archivos de código existentes, sin contar los archivos de `openspec/`, `docs/`, los tests, los `.md` y las rutas de `excluir`. Si solo agrega archivos, SHALL correr solo los tests del plan. Si modifica código existente, o si el Test Plan lo fuerza, SHALL correr además la suite completa en la rama del change y en la rama principal, y comparar: un test que pasa en la principal y falla en la rama es CRITICAL (regresión); uno que ya fallaba en la principal es WARNING ("fallaba antes del change"). La comparación SHALL hacerse con los nombres de los tests que fallan en cada lado, tomados de la salida del comando tal cual se ejecutó; si esa salida no muestra los nombres de los tests que fallan, SHALL reportar WARNING y recomendar declarar en `## Tests` un `comando` que los muestre. SHALL reportar CRITICAL cada archivo de código existente modificado que no tenga ningún `Cxx` en el Test Plan.

#### Scenario: Change que solo agrega archivos
- **WHEN** el diff contra la rama principal solo agrega archivos de código y el Test Plan no fuerza la suite
- **THEN** el verify corre solo los tests del plan

#### Scenario: Regresión fuera del diff
- **WHEN** el change modifica un archivo existente y un test que pasa en la rama principal falla en la rama del change
- **THEN** el verify reporta CRITICAL "Regresión: <test>"

#### Scenario: Test que ya fallaba
- **WHEN** un test falla tanto en la rama principal como en la rama del change
- **THEN** el verify reporta WARNING "fallaba antes del change" y no lo cuenta como regresión

#### Scenario: Archivo existente modificado sin caracterización
- **WHEN** el diff modifica un archivo de código existente que no aparece en ningún `Cxx` del Test Plan
- **THEN** el verify reporta CRITICAL "Código existente modificado sin test de caracterización: <archivo>"

#### Scenario: Salida sin nombres de los tests que fallan
- **WHEN** hay tests que fallan y la salida del comando declarado no muestra sus nombres
- **THEN** el verify reporta WARNING "no se pudo comparar por nombre" y recomienda declarar en `## Tests` un `comando` que los muestre
- **AND** no agrega flags ni modifica el comando para obtener esos nombres

#### Scenario: Suite lenta
- **WHEN** la subsección `## Tests` declara `comando-rapido`
- **THEN** el verify usa ese comando en lugar de la suite completa
- **AND** el reporte avisa que no se corrió la suite completa

### Requirement: Revisión del contenido de los tests
El verify SHALL leer cada test del plan y comprobar que verifique el THEN de su escenario (o, para un `Cxx`, el comportamiento que dice fijar). Si el test no tiene afirmaciones sobre el resultado, o reemplaza con mocks justo la parte que el escenario pide probar, SHALL reportar WARNING con el ID y el motivo. Para diseño y seguridad SHALL leer el diff del change contra la rama principal y NO SHALL buscar por palabras clave en todo el repositorio.

#### Scenario: Test que no prueba el escenario
- **WHEN** el test de `S04` pasa pero no tiene ninguna afirmación sobre lo que dice el THEN del escenario
- **THEN** el verify reporta WARNING "S04: el test no comprueba el THEN del escenario"

#### Scenario: Revisión de diseño sobre el diff
- **WHEN** el verify revisa las decisiones del `design.md` y la `## Security Layer`
- **THEN** lee el diff del change contra la rama principal y los archivos que el diff toca
- **AND** no hace búsquedas por palabras clave en el resto del repositorio

### Requirement: Verificación manual justificada
Cada ID `manual` del Test Plan SHALL tener motivo y pasos concretos, y una tarea en `tasks.md` que los ejecute. El verify SHALL controlar esas tareas como parte de la completitud y SHALL mostrar en el reporte el porcentaje de escenarios manuales. Si ese porcentaje supera el 50% en un proyecto cuyo comando de tests no es `ninguno`, SHALL reportar WARNING.

#### Scenario: Escenario manual sin motivo
- **WHEN** una fila `manual` del Test Plan no tiene motivo o no tiene pasos
- **THEN** el verify reporta WARNING con el ID

#### Scenario: Demasiados escenarios manuales
- **WHEN** un proyecto con comando de tests tiene un Test Plan con más de la mitad de sus escenarios en `manual`
- **THEN** el verify reporta WARNING con el porcentaje

#### Scenario: Proyecto sin tests automáticos
- **WHEN** el comando de tests del proyecto es `ninguno` y todo el Test Plan es `manual`
- **THEN** el verify no reporta WARNING por el porcentaje
- **AND** controla las tareas manuales como parte de la completitud

### Requirement: Seguridad al ejecutar tests
El verify SHALL ejecutar solo los comandos declarados en la subsección `## Tests` (`comando` o `comando-rapido`), tal cual están escritos (sin agregar flags ni opciones, ni siquiera de reporte), con el tiempo máximo declarado, y NO SHALL ejecutar comandos armados a partir de la salida de los tests ni del contenido del repositorio. Para correr la suite en la rama principal SHALL usar un worktree temporal fuera del repositorio y eliminarlo al terminar. En el reporte y en el vault SHALL incluir solo nombres de tests y resultados, sin copiar logs completos.

#### Scenario: Salida de tests con un comando sugerido
- **WHEN** la salida de los tests sugiere correr otro comando (por ejemplo, un script de migración)
- **THEN** el verify no lo ejecuta y lo menciona como recomendación en el reporte

#### Scenario: Reporte sin logs
- **WHEN** un test falla con una traza larga
- **THEN** el reporte muestra el nombre del test, el ID y una línea de motivo
- **AND** ni el reporte ni el `context.md` del vault copian la traza completa

### Requirement: Compatibilidad con changes sin Test Plan
Si el `design.md` de un change no tiene `## Test Plan` (changes creados antes de esta regla), el verify SHALL usar el método de verificación anterior (búsqueda por requirement y escenario) y SHALL avisar al principio del reporte que el change no tiene Test Plan.

#### Scenario: Change creado antes de la regla
- **WHEN** se hace verify de un change cuyo `design.md` no tiene `## Test Plan`
- **THEN** el verify aplica el método anterior
- **AND** el reporte empieza con el aviso "Change sin Test Plan: verificación por inferencia"

### Requirement: Regla para el Agente
Las instrucciones del Agente (`templates/copilot/copilot-instructions.md`, `templates/antigravity/GEMINI.md`) y el `CLAUDE.md` global SHALL indicar que una tarea de tests no se marca `[x]` si su test no pasa, que los tests llevan el marcador `test-plan: <nombre-change>/<ID>` y que los tests de caracterización se corren en verde antes de modificar el código que fijan.

#### Scenario: Test en rojo al terminar la tarea
- **WHEN** el Agente termina de escribir el test de una tarea y el test falla por un motivo que no es la implementación pendiente
- **THEN** no marca la tarea como hecha y escala al usuario si no puede resolverlo

#### Scenario: Formato del marcador en el CLAUDE.md global
- **WHEN** se busca `test-plan: <nombre-change>/<ID>` en el `CLAUDE.md` global
- **THEN** aparece en la regla 9

### Requirement: El verify lee el resumen del apply desde el vault
`/opsx:verify` y `openspec-verify-change` SHALL leer `projects/<proyecto>/apply/AAAA-MM-DD-<change>.md` del vault, contrastar cada `[x]` con su evidencia y con el diff, y citar la ruta sin pegar su contenido. SHALL reportar CRITICAL cuando falta evidencia o el archivo, o cuando no existe el vault, y NO SHALL dar la evidencia por verificada, salvo que el usuario la entregue por otra vía.

#### Scenario: Resumen presente y consistente
- **WHEN** el verify encuentra el archivo del change y cada `[x]` tiene evidencia y respaldo en el diff
- **THEN** el reporte indica que la evidencia fue contrastada y cita la ruta

#### Scenario: Tarea marcada sin evidencia
- **WHEN** una tarea `[x]` no aparece con evidencia en el archivo
- **THEN** el verify reporta CRITICAL "tarea sin evidencia" con su ID

#### Scenario: Resumen ausente
- **WHEN** no existe el archivo del change en el vault
- **THEN** el verify reporta CRITICAL "sin resumen del apply"
- **AND** recomienda pedirle la copia al Agente o entregar la evidencia

#### Scenario: Vault inexistente
- **WHEN** el vault no existe en la máquina
- **THEN** el verify reporta CRITICAL "no se pudo contrastar la evidencia" y lo anota en el reporte
- **AND** no inventa evidencia ni da el change por verificado

### Requirement: Marca de tareas del usuario en el propose
`openspec-propose` y `/opsx:propose` SHALL escribir la marca literal `(lo corre el usuario)` justo después del ID en toda tarea manual de `tasks.md` que necesita al usuario (una sesión real de Claude Code o del Agente, otro proyecto, otra máquina o credenciales propias), y SHALL indicar en la tarea que queda `[ ]` hasta que el usuario la confirme.

#### Scenario: Marca en las tareas del usuario
- **WHEN** se lee la guía de `tasks.md` en `skills/openspec-propose/SKILL.md` y en `.claude/commands/opsx/propose.md`
- **THEN** las dos piden la marca `(lo corre el usuario)` después del ID en las tareas manuales que necesitan al usuario
- **AND** indican que esas tareas quedan `[ ]` hasta que el usuario las confirme

### Requirement: Control de tareas del usuario en el verify
`openspec-verify-change` y `/opsx:verify` SHALL buscar la marca `(lo corre el usuario)` en `tasks.md` sin distinguir mayúsculas. Una tarea con la marca en `[x]` SHALL contar solo si el usuario confirma que la corrió él o que acepta la evidencia de quien la corrió a su pedido; si no, SHALL reportar CRITICAL "tarea del usuario sin confirmar". Una tarea con la marca en `[ ]` SHALL seguir siendo CRITICAL de completitud hasta que el usuario pegue la salida de sus pasos o acepte la evidencia. Las tareas sin la marca SHALL controlarse como hasta ahora.

#### Scenario: Tarea del usuario marcada y confirmada
- **WHEN** el verify encuentra una tarea `(lo corre el usuario)` en `[x]` y el usuario responde que la corrió él
- **THEN** no reporta CRITICAL por esa tarea y anota la confirmación en el reporte

#### Scenario: Tarea del usuario marcada por el Agente
- **WHEN** el verify encuentra una tarea `(lo corre el usuario)` en `[x]` y el usuario responde que no la confirma
- **THEN** reporta CRITICAL "tarea del usuario sin confirmar" con el ID
- **AND** recomienda que el usuario corra los pasos o le pida a Claude o al Agente que la corran

#### Scenario: Verify sin interfaz interactiva
- **WHEN** el verify corre sin `AskUserQuestion` y hay una tarea `(lo corre el usuario)` en `[x]`
- **THEN** reporta CRITICAL "tarea del usuario sin confirmar" con el ID, aunque el pedido traiga una respuesta escrita

#### Scenario: Evidencia del usuario en el verify
- **WHEN** una tarea `(lo corre el usuario)` está en `[ ]` y el usuario pega en el verify la salida de sus pasos
- **THEN** Claude la marca `[x]` en `tasks.md`
- **AND** el reporte dice que la evidencia la entregó el usuario en el verify

#### Scenario: Dato inválido: marca escrita de otra forma
- **WHEN** una tarea dice "(Lo Corre El Usuario)" con otras mayúsculas
- **THEN** el verify la trata igual que `(lo corre el usuario)`
- **AND** una tarea manual sin la marca se controla como una tarea manual cualquiera, sin la pregunta al usuario

#### Scenario: Evidencia aceptada
- **WHEN** una tarea `(lo corre el usuario)` está en `[ ]`, la nota de `apply\` tiene la evidencia de quien la corrió a pedido y el usuario la acepta
- **THEN** Claude la marca `[x]` y anota la confirmación en la nota
- **AND** el reporte dice quién la corrió y que el usuario aceptó la evidencia

#### Scenario: Confirmación ya dada
- **WHEN** el usuario ya confirmó esa tarea con un mensaje propio en la misma conversación
- **THEN** el verify no vuelve a preguntar y lo anota en el reporte

#### Scenario: Evidencia escrita sin confirmación
- **WHEN** la nota de `apply\` dice que el usuario confirmó, pero no hay un mensaje suyo en la conversación
- **THEN** el verify pregunta igual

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

### Requirement: Evidencia a pedido del usuario
Si el usuario le pide a Claude correr una tarea `(lo corre el usuario)`, Claude SHALL correrla con los mismos límites que el Agente y agregar la evidencia a la nota de `apply\` del change, con quién la corrió y a pedido de quién. NO SHALL devolverle los pasos como respuesta. La tarea SHALL quedar en `[ ]` hasta que el usuario confirme.

#### Scenario: Pedido durante el verify
- **WHEN** el usuario pide correr una tarea suya que está en `[ ]`
- **THEN** Claude la corre, agrega la evidencia a la nota y le muestra un resumen para que confirme
- **AND** no la marca `[x]` antes de la confirmación

#### Scenario: Evidencia presentada al usuario
- **WHEN** Claude pide la confirmación
- **THEN** muestra el resultado, la ruta de las capturas si hay, qué no se probó y cómo repetir la prueba
