Issue: #100

# Proposal

## Why

En un change con pantallas el usuario aprueba un texto y ve el resultado recién cuando el Agente ya programó. Corregir ahí cuesta una vuelta entera.

## What Changes

- En proyectos `frontend` y `fullstack`, si el change agrega o cambia una pantalla, `/opsx:propose` arma `mockup.html` en la carpeta del change y pide aprobarlo antes del handoff.
- El Agente sigue el mockup aprobado.
- `/opsx:verify` compara la pantalla real con el mockup y avisa las diferencias, sin bloquear.

## Capabilities

### New Capabilities

- `ui-mockup`: mockup de un change con pantallas: cuándo se hace, cómo se aprueba y cómo se compara.

### Modified Capabilities

Ninguna.

## Non-goals

- Sistema de diseño por proyecto (colores, tipografías, componentes).
- Configuración por proyecto: se decide por `project_type` y por el change.
- Mockups en ODD.
- Capturas automáticas ni herramientas nuevas (Playwright, Figma).

## Impact

- Archivo global modificado: `.claude/CLAUDE.md`, para aclarar que el mockup es un artefacto del change y no código de producción.
- Skills: `openspec-propose` y `openspec-verify-change`, con sus comandos generados.
