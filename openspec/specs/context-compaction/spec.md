# context-compaction Specification

## Purpose
Instalar por máquina, con `scripts/instalar.ps1`, la compactación automática del contexto de Claude Code y de agy al mismo umbral, definido en un solo lugar (`scripts/compactacion.ps1`). `instalar.ps1 -Comprobar` controla que siga aplicada.

## Requirements

### Requirement: Umbral de compactación definido en un solo lugar
El umbral de compactación automática SHALL definirse una sola vez en el repositorio, como el valor entero `40` en `scripts/compactacion.ps1`. Los valores que `scripts/instalar.ps1` escribe para Claude Code (`"40"`) y para agy (`"40%"`) SHALL derivarse de ese valor, sin repetir el número en otro script ni en las plantillas.

#### Scenario: Un único lugar con el umbral
- **WHEN** se buscan en `scripts/` y `templates/` las asignaciones del umbral de compactación
- **THEN** solo `scripts/compactacion.ps1` lo define
- **AND** los valores esperados para Claude Code y agy son `"40"` y `"40%"`

### Requirement: Compactación de Claude Code instalada por máquina
`scripts/instalar.ps1` SHALL dejar en `<Destino>/.claude/settings.json` la clave `autoCompactEnabled` en `true` y la clave `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` en el umbral como texto (`"40"`). SHALL conservar todas las demás claves del archivo, incluidas las demás claves de `env`, y SHALL crear el archivo si no existe. La fila `settings: compactación Claude` de la tabla de estado SHALL mostrar `igual` cuando las dos claves tienen el valor esperado, `falta` cuando el archivo o alguna de las dos claves no existe, `distinta` cuando alguna tiene otro valor y `json inválido` cuando el archivo no es JSON válido. Con `falta` o `distinta`, `instalar.ps1` SHALL escribir las dos claves. Con `json inválido` SHALL NOT escribir el archivo y SHALL mostrar el aviso `Aviso: .claude/settings.json: json inválido, no se cambia`.

#### Scenario: Destino sin settings.json
- **WHEN** se corre `instalar.ps1 -Destino <carpeta> -SinVault` sobre una carpeta sin `.claude/settings.json`
- **THEN** el archivo resultante tiene `autoCompactEnabled` en `true` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` en `"40"`

#### Scenario: Auto compact apagado
- **WHEN** `.claude/settings.json` tiene `autoCompactEnabled` en `false`, una clave `model`, una clave `permissions` y `env` con otra variable `OTRA_VARIABLE`
- **THEN** la fila `settings: compactación Claude` muestra `distinta` antes de escribir
- **AND** después de `instalar.ps1`, `autoCompactEnabled` es `true`, `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` es `"40"`, y `model`, `permissions` y `env.OTRA_VARIABLE` no cambian

#### Scenario: Umbral distinto
- **WHEN** `.claude/settings.json` tiene `autoCompactEnabled` en `true` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` en `"70"`
- **THEN** la fila muestra `distinta`
- **AND** después de `instalar.ps1` el valor es `"40"`

#### Scenario: Dato inválido: settings.json que no es JSON
- **WHEN** `.claude/settings.json` tiene un texto que no es JSON válido
- **THEN** la fila muestra `json inválido`
- **AND** `instalar.ps1` no modifica el archivo y muestra el aviso `Aviso: .claude/settings.json: json inválido, no se cambia`

#### Scenario: Instalar dos veces
- **WHEN** se corre `instalar.ps1` dos veces seguidas sobre el mismo destino
- **THEN** la segunda corrida muestra `igual` en la fila `settings: compactación Claude`
- **AND** el contenido de `.claude/settings.json` no cambia entre la primera y la segunda corrida

### Requirement: Compactación de agy instalada por máquina
Cuando existe `<Destino>/.gemini/antigravity-cli/`, `scripts/instalar.ps1` SHALL dejar la variable de entorno de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE` en el umbral seguido de `%` (`40%`). La fila `entorno: compactación agy` de la tabla de estado SHALL mostrar `igual`, `falta` o `distinta`, y con `falta` o `distinta` `instalar.ps1` SHALL escribir la variable. Cuando la carpeta de agy no existe, la fila SHALL NOT aparecer y la variable SHALL NOT escribirse. En un sistema que no es Windows, la fila SHALL mostrar `no soportado`, `instalar.ps1` SHALL NOT escribir la variable y SHALL mostrar el aviso `Aviso: AGY_CLI_AUTO_COMPACT_OVERRIDE: variable de usuario no soportada en este sistema, no se cambia`. Las variables de entorno de usuario SHALL leerse y escribirse con funciones de `scripts/compactacion.ps1` que, cuando está definida la variable de proceso `SDD_ENTORNO_USUARIO_ARCHIVO`, usan ese archivo JSON en lugar de las variables reales del usuario.

#### Scenario: agy sin la variable
- **WHEN** existe `.gemini/antigravity-cli/` en el destino y la variable de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE` no existe
- **THEN** la fila `entorno: compactación agy` muestra `falta`
- **AND** después de `instalar.ps1` la variable vale `40%`

#### Scenario: agy con otro valor
- **WHEN** la variable de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE` vale `80%`
- **THEN** la fila muestra `distinta`
- **AND** después de `instalar.ps1` la variable vale `40%`

#### Scenario: Máquina sin agy
- **WHEN** el destino no tiene `.gemini/antigravity-cli/`
- **THEN** la tabla no tiene la fila `entorno: compactación agy`
- **AND** `instalar.ps1` no escribe la variable

#### Scenario: Tests aislados del registro
- **WHEN** `tests/ejecutar.ps1` corre los tests
- **THEN** cada proceso de test tiene `SDD_ENTORNO_USUARIO_ARCHIVO` apuntando a un archivo dentro de la carpeta temporal de la corrida
- **AND** la variable de usuario real `AGY_CLI_AUTO_COMPACT_OVERRIDE` de la máquina no cambia

### Requirement: Simular y Comprobar cubren la compactación
`instalar.ps1 -Simular` SHALL mostrar las filas de compactación sin escribir `settings.json` ni la variable. `instalar.ps1 -Comprobar` SHALL terminar con código 1 y nombrar en la lista `Error: Los siguientes archivos no están sincronizados:` cada fila de compactación con estado `falta` o `distinta`, con su estado entre paréntesis. Las filas con `json inválido` o `no soportado` SHALL mostrar solo su aviso y SHALL NOT hacer fallar `-Comprobar` por sí solas.

#### Scenario: Comprobar con la compactación apagada
- **WHEN** se corre `instalar.ps1 -Comprobar` con todos los archivos instalados y `autoCompactEnabled` en `false`
- **THEN** termina con código 1
- **AND** la salida contiene `settings: compactación Claude (distinta)`

#### Scenario: Comprobar con todo igual
- **WHEN** se corre `instalar.ps1 -Comprobar` después de `instalar.ps1`
- **THEN** termina con código 0
- **AND** la salida no nombra ninguna fila de compactación como no sincronizada

#### Scenario: Simular no escribe
- **WHEN** se corre `instalar.ps1 -Simular` sobre un destino sin `.claude/settings.json` y con `.gemini/antigravity-cli/`
- **THEN** no se crea `.claude/settings.json` por la compactación
- **AND** la variable `AGY_CLI_AUTO_COMPACT_OVERRIDE` del archivo de entorno de prueba no se crea

### Requirement: La compactación está documentada
`README.md` y `docs/modo-de-uso.md` SHALL describir que `scripts/instalar.ps1` deja la compactación automática al 40% en Claude Code (`autoCompactEnabled` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` en `~/.claude/settings.json`) y en agy (variable de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE`), que el umbral se cambia solo en `scripts/compactacion.ps1`, y que hay que reiniciar Claude Code y agy para que tomen la configuración.

#### Scenario: Guías con la compactación
- **WHEN** se leen `README.md` y `docs/modo-de-uso.md`
- **THEN** cada uno nombra `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`, `AGY_CLI_AUTO_COMPACT_OVERRIDE` y `scripts/compactacion.ps1`
- **AND** dice que hay que reiniciar Claude Code y agy
