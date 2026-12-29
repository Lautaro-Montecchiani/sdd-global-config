Issue: #110

# Proposal

## Why

`pr-check.yml` busca archivos sensibles solo por nombre: un token dentro de un `.py` o un `.ts` pasa sin aviso en los proyectos que no tienen otro escaneo. Tampoco controla que cada commit lleve `Spec-ID` ni que el código vaya separado de `openspec/`. Y el Agente pega a mano los primeros 3 bytes de cada archivo tocado, algo que el CI puede comprobar solo.

## What Changes

- `pr-check.yml` suma un paso que lee el contenido del PR y falla si:
  - un archivo nuevo empieza con BOM UTF-8, o uno modificado pasa a tenerlo;
  - un commit mezcla `openspec/` con código;
  - un commit no tiene `Spec-ID`;
  - una línea agregada tiene una credencial de formato conocido.
- Las asignaciones sospechosas (por ejemplo, `password = "..."`) avisan sin fallar.
- En una rama `dependabot/*`, el mensaje dice cómo integrarla.
- La regla 5 del Agente deja de pedir los 3 bytes. Sigue pidiendo UTF-8 sin BOM.

Archivos globales que se modifican: `.github/workflows/pr-check.yml`, porque se distribuye a todos los proyectos; `templates/fuente/fragmentos/reglas-ejecucion.md`, por la regla 5; y `.claude/CLAUDE.md`, por la regla 7 y el bloque generado.

## Non-goals

- Huella de sincronización y línea `Issue:` en el CI: siguen en el #58, porque cambian todos los archivos generados.
- Sumar gitleaks u otra acción de terceros.
- Correr tests o comparar el código con las specs en `pr-check.yml`.
- Limpiar el BOM de archivos que ya lo tienen.
- Sincronizar los proyectos existentes.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `rules-sync`: se agregan los requirements de los controles de contenido, de commits y de la regla 5.

## Impact

- `.github/workflows/pr-check.yml`, `templates/fuente/fragmentos/reglas-ejecucion.md` y las plantillas generadas, `.claude/CLAUDE.md`.
- `tests/pr-check-controles-mecanicos.Tests.ps1`.
- Usa `actions/checkout@v4`, que `plantillas.yml` ya usa.
