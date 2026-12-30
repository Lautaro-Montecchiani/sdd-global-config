# Spec Delta

## ADDED Requirements

### Requirement: pr-check controla el BOM
`.github/workflows/pr-check.yml` SHALL fallar si un archivo agregado en el PR empieza con BOM UTF-8 (`EF BB BF`) o si un archivo modificado lo tiene y no lo tenía en la base. NO SHALL fallar por un archivo que ya tenía BOM ni por un `.csv`, que Excel necesita con BOM.

#### Scenario: Archivo nuevo con BOM
- **WHEN** el PR agrega `src/nuevo.ps1` con BOM
- **THEN** el control falla y nombra `src/nuevo.ps1`

#### Scenario: BOM que ya estaba
- **WHEN** el PR modifica un archivo que ya tenía BOM en la base
- **THEN** el control no falla por ese archivo

#### Scenario: BOM agregado a un archivo existente
- **WHEN** el PR modifica un archivo sin BOM en la base y queda con BOM
- **THEN** el control falla y nombra el archivo

### Requirement: pr-check controla los commits
`pr-check.yml` SHALL fallar si un commit del PR, sin contar los merges, no tiene una línea `Spec-ID: <valor>` en su mensaje, o si toca una carpeta `openspec/` y también archivos fuera de `openspec/` y `docs/`. SHALL nombrar cada commit con su hash corto y su título.

#### Scenario: Commit que mezcla spec y código
- **WHEN** un commit toca `openspec/changes/x/tasks.md` y `src/app.ts`
- **THEN** el control falla y nombra el commit

#### Scenario: Commit de spec con documentación
- **WHEN** un commit toca `openspec/config.yaml` y `docs/srs.md`
- **THEN** el control no falla por mezcla

#### Scenario: Commit sin Spec-ID
- **WHEN** un commit no tiene la línea `Spec-ID:`
- **THEN** el control falla y nombra el commit

#### Scenario: Merge de la rama principal
- **WHEN** el PR tiene un commit de merge sin `Spec-ID`
- **THEN** el control no falla por ese commit

### Requirement: pr-check busca credenciales en el contenido
`pr-check.yml` SHALL fallar si una línea agregada en el PR tiene una clave privada o un token de formato conocido (AWS, GitHub, Slack, Google o `sk-`). Si asigna un texto literal a un nombre como `password`, `secret`, `token` o `api_key`, SHALL avisar sin fallar. SHALL informar el archivo, la línea y el tipo, y NO SHALL mostrar el valor.

#### Scenario: Token en el código
- **WHEN** el PR agrega un token de GitHub en la línea 3 de `src/cliente.py`
- **THEN** el control falla y nombra `src/cliente.py`, la línea 3 y el tipo
- **AND** la salida no contiene el token

#### Scenario: Asignación sospechosa
- **WHEN** el PR agrega `password = "clave-inventada-1"` en un archivo
- **THEN** el control avisa con el archivo y la línea, sin el valor, y no falla

#### Scenario: Credencial quitada
- **WHEN** el PR borra una línea que tenía un token
- **THEN** el control no falla

#### Scenario: PR sin problemas
- **WHEN** el PR cumple todos los controles
- **THEN** el paso termina con código 0

### Requirement: pr-check no ejecuta código del PR
El paso que lee el contenido SHALL usar solo comandos de `git` y lectura de archivos, SHALL recibir los datos del PR por variables de entorno y NO SHALL guardar credenciales en el checkout. Los permisos del workflow SHALL seguir en solo lectura.

#### Scenario: Paso seguro
- **WHEN** se lee `pr-check.yml`
- **THEN** el checkout tiene `persist-credentials: false`, el script del paso no contiene `${{` y `permissions:` tiene solo permisos `read`

### Requirement: Mensaje para ramas de Dependabot
Si la rama del PR empieza con `dependabot/`, el error de nombre de rama SHALL decir que la actualización se integra desde una rama `odd/<nombre>` o `change/<nombre>`.

#### Scenario: PR de Dependabot
- **WHEN** se lee el paso "Check branch name" de `pr-check.yml`
- **THEN** tiene un mensaje propio para `dependabot/` con las dos ramas posibles

### Requirement: El Agente no pega los bytes a mano
La regla 5 de ejecución del Agente SHALL pedir UTF-8 sin BOM y conservar los finales de línea, y NO SHALL pedir pegar los primeros 3 bytes en el resumen. La regla 7 de `.claude/CLAUDE.md` SHALL listar los controles nuevos de `pr-check.yml`.

#### Scenario: Reglas actualizadas
- **WHEN** se leen `reglas-ejecucion.md`, las cuatro plantillas y `.claude/CLAUDE.md`
- **THEN** la regla 5 dice `UTF-8 sin BOM` y no dice `primeros 3 bytes`
- **AND** la regla 7 de `.claude/CLAUDE.md` nombra el BOM, el `Spec-ID` de cada commit, los commits separados y las credenciales en el contenido
