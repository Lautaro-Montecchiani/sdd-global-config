Issue: #112

# Proposal

## Why

La capa de seguridad de `frontend` y `backend-api` da por hecho que se usa JWT. Un proyecto con sesiones guardadas en la base, que permiten revocar al instante, queda fuera de la letra de la regla. Además, no hay controles para `Dockerfile` y `compose.yml`: puede pasar sin aviso una base publicada a toda la red o una contraseña por defecto en producción.

## What Changes

- Los ítems de JWT pasan a "Sesiones / Tokens" y valen para tokens firmados y para sesiones en base de datos.
- Bloque nuevo "Infraestructura y contenedores", que se aplica solo si el change toca archivos de infraestructura.

Archivo global que se modifica: `.claude/CLAUDE.md`, sección `## Capa de Seguridad por Tipo de Proyecto`, porque es la que leen el propose y el verify.

## Non-goals

- Revisar o corregir los `compose.yml` de proyectos existentes.
- Escanear imágenes o dependencias.
- Cambiar los controles de `etl`, `scripts`, `tooling` y datos personales.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `security-layer-matrix`: la matriz deja de asumir JWT y suma los controles de infraestructura.

## Impact

- `.claude/CLAUDE.md` y `docs/workflow.md` (resumen de la matriz).
- `tests/seguridad-sesiones-e-infra.Tests.ps1`.
- Sin dependencias nuevas.
