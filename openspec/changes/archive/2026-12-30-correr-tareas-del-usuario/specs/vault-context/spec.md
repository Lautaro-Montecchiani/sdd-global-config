# Spec Delta

## MODIFIED Requirements

### Requirement: Notas de apply versionadas
Al terminar de contrastar la evidencia, `/opsx:verify` SHALL revisar que la nota de `apply\` del change no tenga credenciales ni datos personales, y SHALL subirla al vault agregando solo ese archivo y sus capturas con `git add -f`. Las capturas SHALL guardarse en `apply\capturas\` con el nombre `AAAA-MM-DD-<change>-<ID>`. `projects/*/apply/` SHALL seguir en el `.gitignore` del vault. El Agente NO SHALL hacer commits en el vault.

#### Scenario: Nota limpia
- **WHEN** el verify termina y la nota no tiene datos sensibles
- **THEN** la nota de ese change queda en el repo del vault y ninguna otra de `apply\` se agrega

#### Scenario: Nota con un dato sensible
- **WHEN** la nota tiene una credencial o un dato personal
- **THEN** Claude no la sube, reemplaza el dato por `<DATO OMITIDO>` y lo avisa en el reporte sin mostrar el valor

#### Scenario: Captura limpia
- **WHEN** la nota nombra una captura y Claude la miró y no tiene datos sensibles
- **THEN** la sube junto con la nota

#### Scenario: Captura con un dato sensible
- **WHEN** una captura muestra una credencial o un dato personal
- **THEN** Claude no la sube y lo avisa en el reporte, sin describir el valor
