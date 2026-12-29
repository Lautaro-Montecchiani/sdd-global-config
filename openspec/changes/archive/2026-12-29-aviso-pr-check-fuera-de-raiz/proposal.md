Issue: #106

# Proposal

## Why

`scripts/sincronizar-proyecto.ps1` acepta como destino cualquier carpeta. Si `-Proyecto` es una subcarpeta de un repo git, da por válido `<subcarpeta>/.github/workflows/pr-check.yml`, pero GitHub solo ejecuta los workflows de la raíz del repo. El control de los PR no corre y nadie se entera.

Caso real confirmado el 29/12/2026: un proyecto con el archivo en una subcarpeta tiene 0 workflows registrados y 0 ejecuciones en GitHub, con Actions habilitado.

## What Changes

- `-Aviso` informa si `pr-check.yml` está en una subcarpeta del repo, dice dónde va y termina con código distinto de 0.
- La sincronización no crea ni actualiza `pr-check.yml` en una subcarpeta: avisa, sincroniza los demás archivos y termina con código distinto de 0.
- `-Comprobar` y `-Simular` muestran el mismo aviso.
- En la raíz de un repo y en una carpeta sin git no cambia nada.

Archivo global que se modifica: `scripts/sincronizar-proyecto.ps1`, porque es el que elige el destino y el que corre Claude al iniciar cada sesión. Se actualizan también `README.md` y `docs/modo-de-uso.md`.

## Non-goals

- Mover, copiar o borrar el `pr-check.yml` mal ubicado: lo hace el usuario o el Agente en cada proyecto.
- Arreglar el proyecto afectado: va en un issue de su propio repo.
- Controlar desde una subcarpeta si el `pr-check.yml` de la raíz está al día.
- Avisar por `AGENTS.md` y los archivos de Copilot o Cursor en subcarpetas.
- Cambiar el contenido de `pr-check.yml`.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `rules-sync`: se agregan los requirements "pr-check solo en la raíz del repo", "Aviso de pr-check fuera de la raíz" y "Documentación de la ubicación de pr-check".

## Impact

- `scripts/sincronizar-proyecto.ps1`: detección de la raíz y aviso.
- `tests/aviso-pr-check-fuera-de-raiz.Tests.ps1`: tests nuevos.
- `README.md` y `docs/modo-de-uso.md`: una oración en cada uno.
- Sin dependencias nuevas: usa `git`, que el script ya necesita.
