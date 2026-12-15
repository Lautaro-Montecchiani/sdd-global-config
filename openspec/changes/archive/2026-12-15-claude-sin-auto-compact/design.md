# Design: claude-sin-auto-compact

## Context

`scripts/compactacion.ps1` define las compactaciones esperadas, las clasifica y las escribe; `scripts/instalar.ps1` solo recorre esa lista, así que no necesita cambios. Hoy la entrada de Claude Code espera `autoCompactEnabled: true` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE: "40"`.

Mediciones del 14 y 15/12/2026 sobre registros locales, comparadas con los 50 días de uso anteriores: el gasto por pedido bajó un 33% con la compactación prendida, pero el día con más cortes encadenados el 56% del gasto fue reescritura de caché. Son dos días y el tipo de trabajo influye. El usuario eligió apagarla conociendo estos datos.

## Goals / Non-Goals

**Goals:** que cada máquina que corra `instalar.ps1` quede con la compactación automática de Claude Code apagada y sin restos de la configuración anterior.

**Non-Goals:** cambiar agy, `modelSettings` o `autoCompactWindow`; agregar avisos o hooks.

## Decisions

### D1. Escribir `false` en vez de dejar de administrar la clave
- **Decisión**: la entrada de Claude Code se mantiene con `ValorEnabled = $false`.
- **Motivo**: las máquinas que ya instalaron tienen la clave en `true`; si el instalador solo dejara de tocarla, seguirían compactando.
- **Alternativas descartadas**: quitar la entrada de Claude Code (no corrige las máquinas ya instaladas); una opción por máquina (más configuración para una decisión única).

### D2. Quitar la clave de umbral anterior
- **Decisión**: `Clasificar-Compactacion` devuelve `distinta` si existe `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`, y `Escribir-Compactacion` la quita; si `env` queda vacío, quita `env`. `ValorPct` desaparece de la entrada de Claude Code y `ClaveEnv` queda para saber qué quitar.
- **Motivo**: una clave sin efecto confunde, y volvería a valer si alguien prende la compactación a mano.
- **Orden de estados**: `json inválido`, `distinta` (valor distinto de `false` o umbral presente), `falta`, `igual`.

### D3. Actualizar los tests existentes en su archivo
- **Decisión**: los tests que fijaban la compactación prendida se cambian en `tests/auto-compact-40.Tests.ps1`, con el marcador de este change. Los de agy no se tocan.
- **Motivo**: mantener dos archivos con expectativas opuestas sobre la misma clave haría fallar la suite.

## Risks / Trade-offs

- **Sin compactación, el contexto crece y cada mensaje cuesta más** → las guías indican usar `/clear` al cambiar de tema y `/compact` para seguir; `/context` muestra lo ocupado.
- **El chat puede llegar al límite del modelo** → `/compact` y `/clear` siguen disponibles.

## Impacto en proyectos existentes

Los repositorios de los proyectos no cambian. Cambia Claude Code en cada máquina, para todos los proyectos, después de `git pull` e `instalar.ps1`. Hasta entonces, `-Comprobar` avisa la diferencia al iniciar sesión. Volver atrás es revertir el change y correr `instalar.ps1`.

## Impacto en el sistema

**Componentes afectados:** `~/.claude/settings.json` de cada máquina.

**Atributos de calidad:**
- `mantenibilidad` (alta): se mantiene un solo lugar para la configuración y el control con `-Comprobar`. — Verificación: S01, S08

**Decisiones de arquitectura:** ninguna. Es un valor de configuración que se revierte con un cambio.

**Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| ninguno | — |

## Security Layer

Tipo de proyecto: `tooling`.

- No pisar la configuración del usuario en `settings.json` — Verificación: S03
- No escribir sobre un archivo que no se puede interpretar — Verificación: S05
- No exponer secrets ni rutas absolutas de una máquina en el repo — Verificación: revisión del diff: sin credenciales ni rutas de usuario

## Test Plan

Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`. Cada test automático lleva el marcador `test-plan: claude-sin-auto-compact/<ID>`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Umbral en un solo lugar / Un único lugar con el umbral | auto | `tests/auto-compact-40.Tests.ps1` |
| S02 | Claude Code / Destino sin settings.json | auto | `tests/auto-compact-40.Tests.ps1` |
| S03 | Claude Code / Auto compact prendido por una instalación anterior | auto | `tests/auto-compact-40.Tests.ps1` |
| S04 | Claude Code / Apagado con el umbral anterior | auto | `tests/auto-compact-40.Tests.ps1` |
| S05 | Claude Code / Dato inválido: settings.json que no es JSON | auto (ya pasa antes del cambio) | `tests/auto-compact-40.Tests.ps1` |
| S06 | Claude Code / Instalar dos veces | auto (ya pasa antes del cambio) | `tests/auto-compact-40.Tests.ps1` |
| S07 | Simular y Comprobar / Simular no escribe | auto (ya pasa antes del cambio) | `tests/auto-compact-40.Tests.ps1` |
| S08 | Simular y Comprobar / Comprobar con la compactación prendida | auto | `tests/auto-compact-40.Tests.ps1` |
| S09 | Simular y Comprobar / Comprobar con todo igual y Comprobar con la compactación apagada | auto (ya pasa antes del cambio) | `tests/auto-compact-40.Tests.ps1` |
| S10 | La compactación está documentada / Guías con la compactación | auto | `tests/auto-compact-40.Tests.ps1` |
| M01 | Claude Code / Auto compact prendido por una instalación anterior | manual: en una sesión real, después de instalar y reiniciar, `/config` muestra el auto-compact apagado | — |

| ID | Archivo existente | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/auto-compact-40.Tests.ps1` (`auto-compact-40/S07`, `S08`, `S09` y `S11`) | La compactación de agy al 40% y el aislamiento de los tests | ninguno |
| C02 | `tests/statusline-instalable.Tests.ps1` | La barra de estado en el mismo `settings.json` | ninguno |

## Open Questions

Ninguna. Al archivar, actualizar a mano `## Purpose` de `openspec/specs/context-compaction/spec.md`, que hoy dice "al mismo umbral" para los dos CLI.
