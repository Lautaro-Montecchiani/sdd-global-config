# Delta for context-compaction

## MODIFIED Requirements

### Requirement: Umbral de compactación definido en un solo lugar
El umbral de compactación automática de agy SHALL definirse una sola vez en el repositorio, como el valor entero `40` en `scripts/compactacion.ps1`. El valor que `scripts/instalar.ps1` escribe para agy (`"40%"`) SHALL derivarse de ese valor, sin repetir el número en otro script ni en las plantillas. Claude Code SHALL NOT tener umbral configurado por el repositorio.

#### Scenario: Un único lugar con el umbral
- **WHEN** se buscan en `scripts/` y `templates/` las asignaciones del umbral de compactación
- **THEN** solo `scripts/compactacion.ps1` lo define
- **AND** el valor esperado para agy es `"40%"` y el de Claude Code no incluye umbral

### Requirement: Simular y Comprobar cubren la compactación
`instalar.ps1 -Simular` SHALL mostrar las filas de compactación sin escribir `settings.json` ni la variable. `instalar.ps1 -Comprobar` SHALL terminar con código 1 y nombrar en la lista `Error: Los siguientes archivos no están sincronizados:` cada fila de compactación con estado `falta` o `distinta`, con su estado entre paréntesis. Las filas con `json inválido` o `no soportado` SHALL mostrar solo su aviso y SHALL NOT hacer fallar `-Comprobar` por sí solas.

#### Scenario: Comprobar con la compactación prendida
- **WHEN** se corre `instalar.ps1 -Comprobar` con todos los archivos instalados y `autoCompactEnabled` en `true`
- **THEN** termina con código 1
- **AND** la salida contiene `settings: compactación Claude (distinta)`

#### Scenario: Comprobar con la compactación apagada
- **WHEN** se corre `instalar.ps1 -Comprobar` con todos los archivos instalados, `autoCompactEnabled` en `false` y sin `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`
- **THEN** termina con código 0
- **AND** la salida no contiene `settings: compactación Claude (`

#### Scenario: Comprobar con todo igual
- **WHEN** se corre `instalar.ps1 -Comprobar` después de `instalar.ps1`
- **THEN** termina con código 0
- **AND** la salida no nombra ninguna fila de compactación como no sincronizada

#### Scenario: Simular no escribe
- **WHEN** se corre `instalar.ps1 -Simular` sobre un destino sin `.claude/settings.json` y con `.gemini/antigravity-cli/`
- **THEN** no se crea `.claude/settings.json` por la compactación
- **AND** la variable `AGY_CLI_AUTO_COMPACT_OVERRIDE` del archivo de entorno de prueba no se crea

### Requirement: La compactación está documentada
`README.md` y `docs/modo-de-uso.md` SHALL describir que `scripts/instalar.ps1` deja la compactación automática apagada en Claude Code (`autoCompactEnabled` en `false` en `~/.claude/settings.json`) y al 40% en agy (variable de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE`), que en Claude Code conviene usar `/clear` al cambiar de tema o `/compact` para seguir en el mismo chat, que el umbral de agy se cambia solo en `scripts/compactacion.ps1`, y que hay que reiniciar Claude Code y agy para que tomen la configuración.

#### Scenario: Guías con la compactación
- **WHEN** se leen `README.md` y `docs/modo-de-uso.md`
- **THEN** cada uno nombra `autoCompactEnabled: false`, `/clear`, `/compact`, `AGY_CLI_AUTO_COMPACT_OVERRIDE` y `scripts/compactacion.ps1`
- **AND** ninguno dice que la compactación automática de Claude Code queda prendida ni al 40%
- **AND** dice que hay que reiniciar Claude Code y agy

## ADDED Requirements

### Requirement: Compactación de Claude Code apagada por máquina
`scripts/instalar.ps1` SHALL dejar en `<Destino>/.claude/settings.json` la clave `autoCompactEnabled` en `false` y SHALL quitar la clave `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` si existe; si `env` queda vacío por eso, SHALL quitar también `env`. SHALL conservar todas las demás claves del archivo, incluidas las demás claves de `env`, y SHALL crear el archivo si no existe. La fila `settings: compactación Claude` SHALL mostrar `igual` cuando `autoCompactEnabled` es `false` y la clave de umbral no existe, `distinta` cuando `autoCompactEnabled` tiene otro valor o la clave de umbral existe, `falta` cuando el archivo o `autoCompactEnabled` no existe y no hay clave de umbral, y `json inválido` cuando el archivo no es JSON válido. Con `falta` o `distinta`, `instalar.ps1` SHALL aplicar el cambio. Con `json inválido` SHALL NOT escribir el archivo y SHALL mostrar el aviso `Aviso: .claude/settings.json: json inválido, no se cambia`.

#### Scenario: Destino sin settings.json
- **WHEN** se corre `instalar.ps1 -Destino <carpeta> -SinVault` sobre una carpeta sin `.claude/settings.json`
- **THEN** el archivo resultante tiene `autoCompactEnabled` en `false` y no tiene `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`

#### Scenario: Auto compact prendido por una instalación anterior
- **WHEN** `.claude/settings.json` tiene `autoCompactEnabled` en `true`, una clave `model`, una clave `permissions` y `env` con `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` en `"40"` y otra variable `OTRA_VARIABLE`
- **THEN** la fila `settings: compactación Claude` muestra `distinta` antes de escribir
- **AND** después de `instalar.ps1`, `autoCompactEnabled` es `false`, `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` no existe, y `model`, `permissions` y `env.OTRA_VARIABLE` no cambian

#### Scenario: Apagado con el umbral anterior
- **WHEN** `.claude/settings.json` tiene `autoCompactEnabled` en `false` y `env` solo con `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`
- **THEN** la fila muestra `distinta`
- **AND** después de `instalar.ps1` el archivo no tiene la clave `env`

#### Scenario: Dato inválido: settings.json que no es JSON
- **WHEN** `.claude/settings.json` tiene un texto que no es JSON válido
- **THEN** la fila muestra `json inválido`
- **AND** `instalar.ps1` no modifica el archivo y muestra el aviso `Aviso: .claude/settings.json: json inválido, no se cambia`

#### Scenario: Instalar dos veces
- **WHEN** se corre `instalar.ps1` dos veces seguidas sobre el mismo destino
- **THEN** la segunda corrida muestra `igual` en la fila `settings: compactación Claude`
- **AND** el contenido de `.claude/settings.json` no cambia entre la primera y la segunda corrida

## REMOVED Requirements

### Requirement: Compactación de Claude Code instalada por máquina
**Reason**: la compactación automática de Claude Code pasa de prendida al 40% a apagada (issue #95).
**Migration**: lo reemplaza "Compactación de Claude Code apagada por máquina". Correr `scripts/instalar.ps1` en cada máquina apaga la compactación y quita el umbral anterior.
