# ui-mockup Specification

## Purpose
Permite ver y aprobar la pantalla de un change antes de programarla, con un mockup HTML que el Agente sigue y el verify compara.

## Requirements

### Requirement: Mockup antes del handoff
Si `project_type` es `frontend` o `fullstack` y el change agrega o cambia una pantalla, `/opsx:propose` SHALL crear `mockup.html` en la carpeta del change: un solo archivo, sin recursos externos, que se vea bien en celular y escritorio y use datos inventados. SHALL pedir la aprobación una vez, con las opciones "Aprobar", "Cambiar algo" y "Seguir sin mockup". Sin respuesta, NO SHALL anunciar el handoff. En cualquier otro caso NO SHALL crear el mockup ni preguntar.

#### Scenario: Change con una pantalla nueva
- **WHEN** se propone una pantalla de turnos en un proyecto `fullstack`
- **THEN** el change tiene `mockup.html` y el propose pide aprobarlo antes del handoff

#### Scenario: El usuario pide un cambio
- **WHEN** el usuario elige "Cambiar algo"
- **THEN** Claude ajusta `mockup.html` y vuelve a pedir la aprobación

#### Scenario: Seguir sin mockup
- **WHEN** el usuario elige "Seguir sin mockup"
- **THEN** se borra `mockup.html` y el propose sigue

#### Scenario: Change sin pantallas
- **WHEN** el proyecto es `etl`, o el change solo toca el backend
- **THEN** no hay mockup ni pregunta

### Requirement: El mockup guía la implementación
Con un mockup aprobado, el `design.md` SHALL decir `Mockup: aprobado (AAAA-MM-DD)` y `tasks.md` SHALL pedir que la pantalla siga `mockup.html`. El mockup es un artefacto del change, no código de producción, y SHALL archivarse con el change.

#### Scenario: Tarea de la pantalla
- **WHEN** el mockup está aprobado
- **THEN** la tarea de la pantalla nombra `mockup.html`

### Requirement: El verify compara la pantalla
Si el change tiene `mockup.html`, `/opsx:verify` SHALL comparar la pantalla implementada con el mockup y listar las diferencias como WARNING. Si no puede ver la pantalla, SHALL comparar con el código y decirlo como SUGGESTION. NO SHALL dar CRITICAL por este control.

#### Scenario: Falta un elemento
- **WHEN** el mockup tiene el botón "Confirmar" y la pantalla no
- **THEN** el reporte tiene un WARNING que lo nombra

#### Scenario: No se puede abrir la pantalla
- **WHEN** el verify no puede ver la aplicación
- **THEN** compara con el código y el reporte dice que falta mirarla
