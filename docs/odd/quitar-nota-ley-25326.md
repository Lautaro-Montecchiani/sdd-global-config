---
tipo: odd
nombre: quitar-nota-ley-25326
creado: 2026-12-10
estado: verificado
branch: odd/quitar-nota-ley-25326
---

## Objetivo
La sección "Datos personales" de `.claude/CLAUDE.md` ya no dice "La normativa aplicable es la Ley 25.326; ante dudas legales, consultar al área responsable."

## Problema
El usuario no quiere esa frase en las reglas globales (ni en el espejo del vault que escribe `instalar.ps1`).

## Alcance
- Incluye: borrar la frase de la línea "Se aplica cuando..." de `.claude/CLAUDE.md`.
- No incluye: otras menciones de la Ley 25.326 (definición de dato personal en `## Ficha del proyecto`, skill `/ficha`, specs y SRS).
- Cambio de spec: ninguno
- Archivos permitidos: `.claude/CLAUDE.md`

## Clasificación
ODD: K1 no (ninguna spec vigente contiene la frase), K2 no (no cambia cómo se tratan los datos), K3 no (los controles de datos personales quedan iguales; se quita solo la nota legal), K4 a K10 no; 1 archivo.

## Checklist
- [x] 1. Quitar la frase de `.claude/CLAUDE.md` (sección "Datos personales").

## Criterios de aceptación
- CA1: `.claude/CLAUDE.md` no contiene "La normativa aplicable" ni "ante dudas legales" — Evidencia esperada: salida de consola de la búsqueda y diff.

## Evidencia
- Tarea 1 / CA1: `Select-String -Path .claude/CLAUDE.md -Pattern 'La normativa aplicable','ante dudas legales'` → 0 coincidencias. `git diff --stat`: `.claude/CLAUDE.md | 2 +-` (1 inserción, 1 borrado); la línea queda "Se aplica cuando `## Datos` declara un dato `personal` y el change lo toca."
- Primeros 3 bytes: `.claude/CLAUDE.md` 35 32 240; `docs/odd/quitar-nota-ley-25326.md` 45 45 45 (sin BOM).
- `pwsh -NoProfile -File tests/ejecutar.ps1`: código de salida 0, 271 OK.
- Puerta de integración: dato inesperado no aplica (ODD); seguridad sí (sin credenciales, controles de datos personales sin cambio); explicabilidad sí (se borra una frase de texto, pedido explícito del usuario).

## Progreso
2026-12-10: documento redactado y cambio hecho por Claude (texto `.md`, a pedido del usuario, que autorizó push, merge e `instalar.ps1`) — Claude

## Próximo paso
Verificar, PR, merge, `instalar.ps1` y `/odd:close`.
