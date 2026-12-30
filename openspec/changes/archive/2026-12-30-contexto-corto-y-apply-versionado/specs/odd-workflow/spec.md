# Spec Delta

## MODIFIED Requirements

### Requirement: Cierre en el vault de Obsidian
Después del merge, `/odd:close <nombre>` SHALL escribir una nota en `$vault\projects\<proyecto>\archive\AAAA-MM-DD-odd-<nombre>.md` con frontmatter `tipo: odd`, `change`, `proyecto`, `fecha`, `status: cerrado` y `pr`, y las secciones Objetivo, Qué cambió, Evidencia, Clasificación y Documento completo, más la línea `Spec:` con la capability modificada y la carpeta archivada (o "sin cambios de spec") y la línea `SRS:` que dice si el SRS se regeneró en el branch (o "sin cambios de spec"). NO SHALL recomendar `/srs-generate` después del merge. SHALL agregar el link en `_index.md`, reescribir `arquitectura.md` del vault solo si el diff del ODD tocó `docs/arquitectura/vision.md`, actualizar `context.md` (`## Estado actual` y `## Último change`), y commitear el vault con `chore: {proyecto} — odd-close {nombre}` y pushearlo. NO SHALL crear commits ni pushear en el repo del proyecto: el documento ODD queda con `estado: verificado` y el cierre queda registrado solo en la nota del vault. NO SHALL copiar código ni valores sensibles en la nota. NO SHALL usar otra capa de memoria que el vault.

#### Scenario: Cierre después del merge
- **WHEN** el branch `odd/typo-bienvenida` está mergeado y se corre `/odd:close typo-bienvenida`
- **THEN** existe `archive/AAAA-MM-DD-odd-typo-bienvenida.md` en el vault con `tipo: odd` y `status: cerrado`
- **AND** `_index.md` tiene el link a la nota
- **AND** `## Último change` de `context.md` dice "ODD `typo-bienvenida`" con la fecha
- **AND** el vault tiene un commit `chore: odd-prueba-p — odd-close typo-bienvenida` pusheado
- **AND** el repo del proyecto no tiene commits nuevos y el documento sigue con `estado: verificado`

#### Scenario: Cierre de un ODD con cambio de spec
- **WHEN** el branch `odd/saludo-sin-coma` mergeado archivó su change mínimo y regeneró el SRS, y se corre `/odd:close saludo-sin-coma`
- **THEN** la nota tiene la línea `SRS:` que dice que se regeneró en el branch
- **AND** el resumen final no recomienda `/srs-generate`

#### Scenario: Cierre de un ODD que tocó la visión
- **WHEN** el branch `odd/renombrar-variables` mergeado modificó `docs/arquitectura/vision.md` y se corre `/odd:close renombrar-variables`
- **THEN** `arquitectura.md` del vault se reescribe y ya no lista la deuda pagada

#### Scenario: Cierre sin merge
- **WHEN** se corre `/odd:close` sobre un branch `odd/*` que no está mergeado
- **THEN** Claude frena y lo dice
- **AND** no escribe nada en el vault

#### Scenario: El inicio de sesión lee la nota
- **WHEN** se abre una sesión nueva en el proyecto después de un `/odd:close`
- **THEN** Claude lee `context.md`, que tiene el cierre del ODD en `## Decisiones recientes` con el enlace a su nota
