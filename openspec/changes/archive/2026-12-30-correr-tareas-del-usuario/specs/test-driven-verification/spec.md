# Spec Delta

## ADDED Requirements

### Requirement: Evidencia a pedido del usuario
Si el usuario le pide a Claude correr una tarea `(lo corre el usuario)`, Claude SHALL correrla con los mismos límites que el Agente y agregar la evidencia a la nota de `apply\` del change, con quién la corrió y a pedido de quién. NO SHALL devolverle los pasos como respuesta. La tarea SHALL quedar en `[ ]` hasta que el usuario confirme.

#### Scenario: Pedido durante el verify
- **WHEN** el usuario pide correr una tarea suya que está en `[ ]`
- **THEN** Claude la corre, agrega la evidencia a la nota y le muestra un resumen para que confirme
- **AND** no la marca `[x]` antes de la confirmación

#### Scenario: Evidencia presentada al usuario
- **WHEN** Claude pide la confirmación
- **THEN** muestra el resultado, la ruta de las capturas si hay, qué no se probó y cómo repetir la prueba

## MODIFIED Requirements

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
