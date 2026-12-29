---
tipo: odd
nombre: regla-7-ci-real
creado: 2026-12-29
estado: verificado
branch: odd/regla-7-ci-real
---

## Objetivo
Que la regla global 7 diga qué controla realmente el CI y qué queda a cargo del verify.

## Problema
La regla 7 dice «CI obliga: spec_lint → verify_spec_parity → unit+contract tests → security scans». Ni `spec_lint` ni `verify_spec_parity` existen en el repo, y `pr-check.yml`, el workflow que se copia a los proyectos, no corre tests ni escanea el contenido en busca de secretos: solo mira nombres de archivo. La regla promete controles que no hay.

## Alcance
- Incluye: el texto de la regla 7 de `## Reglas globales (obligatorias)` en `.claude/CLAUDE.md`.
- No incluye: sumar controles al CI, cambiar los workflows ni las otras reglas.
- Cambio de spec: ninguno
- Archivos permitidos: `.claude/CLAUDE.md`, `docs/odd/regla-7-ci-real.md`

Texto nuevo:

> 7. El CI de cada PR (`pr-check.yml`) controla el nombre de la rama, el formato del título, el `Spec-ID` en el body y que no haya archivos sensibles por nombre (`.env`, `*.key`, etc.). No corre tests ni compara el código con las specs: eso lo hacen `/opsx:verify` y `/odd:verify`. Cada proyecto puede sumar tests y escaneos en otro workflow; `sdd-global-config` corre los suyos en `plantillas.yml`.

## Clasificación
ODD: ninguna spec vigente ni test menciona el texto de la regla 7 (K1); no toca datos (K2); describe los controles de seguridad del CI sin cambiarlos (K3); sin dependencias, contratos ni arquitectura (K4, K5, K6, K10); 1 archivo más este documento (K7); el qué está claro (K8).

## Checklist
- [x] 1. Reemplazar la regla 7 de `.claude/CLAUDE.md` por el texto nuevo.
- [x] 2. Correr `pwsh -NoProfile -File tests/ejecutar.ps1`.

## Criterios de aceptación
- CA1: la regla 7 tiene el texto nuevo y `spec_lint` y `verify_spec_parity` no aparecen en `.claude/CLAUDE.md` — Evidencia esperada: diff y `git grep`.
- CA2: la suite está en verde — Evidencia esperada: salida de consola.
- CA3: `.claude/CLAUDE.md` sigue en UTF-8 sin BOM y con sus finales de línea — Evidencia esperada: primeros 3 bytes y `git diff --stat` con 1 línea cambiada.

## Evidencia
- Tarea 1 / CA1: `git diff --stat` da `.claude/CLAUDE.md | 2 +-` (1 inserción, 1 borrado) y `git grep -nE "spec_lint|verify_spec_parity" -- .claude/CLAUDE.md` no tiene coincidencias.
- Tarea 2 / CA2: `tests/ejecutar.ps1` termina con código 0: 314 líneas OK, 0 FALLA.
- CA3: primeros 3 bytes de `.claude/CLAUDE.md`: `23 20 F0` (sin BOM); el diff cambia 1 sola línea.

## Progreso
2026-12-29: documento redactado — Claude.
2026-12-29: aprobado por el usuario, que eligió que lo aplicara Claude; tareas 1 y 2 completadas — Claude.

## Próximo paso
`/branch-pr` y `/odd:verify regla-7-ci-real`.
