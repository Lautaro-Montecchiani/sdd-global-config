# Design

## Context

La sección `## Capa de Seguridad por Tipo de Proyecto` de `.claude/CLAUDE.md` tiene un bloque por tipo y uno transversal, "Datos personales", que se aplica por condición. `docs/workflow.md` tiene una tabla que la resume. Ninguna skill repite los controles: el propose y el verify remiten al `CLAUDE.md`.

## Goals / Non-Goals

**Goals:** que los controles valgan para los esquemas de sesión en uso y cubran los archivos de infraestructura.

**Non-Goals:** los de `proposal.md`.

## Decisions

### D1. Textos de sesiones en `.claude/CLAUDE.md`
- `frontend`: "Sesiones / Tokens: cookie `HttpOnly`, `Secure` y `SameSite` (nunca localStorage), con expiración definida"
- `backend-api`: "Sesiones / Tokens: validar en el servidor en cada endpoint protegido, con expiración y revocación o rotación. Vale para tokens firmados (JWT) y para sesiones guardadas en la base"

El refresh token deja de ser obligatorio: es una forma de rotación propia de JWT.

### D2. Bloque transversal
Va después de `### tooling / config` y antes de `### Datos personales`, con el mismo formato que este último:

`### Infraestructura y contenedores (cualquier tipo de proyecto)`
- "Bases de datos y servicios internos sin `ports:` públicos; si hace falta acceso desde el equipo, solo en `127.0.0.1` y para desarrollo. Docker publica en toda la red y saltea `ufw`."
- "Secretos de producción obligatorios y sin valor por defecto: `${VAR:?mensaje}` en lugar de `${VAR:-valor}`."
- "Procesos con usuario no root (`USER` en el `Dockerfile`)."
- "`.env` local apuntando a servicios locales; las credenciales de entornos compartidos o remotos van en otro archivo o se piden de forma explícita."
- Cierre: "Se aplica cuando el change toca un `Dockerfile`, un `compose*.yml`, `docker/`, un proxy o la configuración de deploy."

Descartado: un `project_type` nuevo `infra`. Los archivos de infraestructura viven dentro de proyectos que ya tienen tipo.

### D3. `docs/workflow.md`
En la tabla de la matriz, las filas `frontend` y `backend-api` dicen "Sesiones / Tokens" en lugar de JWT, y se agrega la fila "Infraestructura y contenedores (cualquier tipo)".

## Risks / Trade-offs

- [Un proyecto con JWT deja de tener escrito "refresh token"] → queda cubierto por "expiración y revocación o rotación".
- [Imágenes que necesitan root, como la oficial de Postgres] → el control es sobre los `Dockerfile` del proyecto; una excepción se justifica en la `## Security Layer`.

## Impacto en proyectos existentes

- Los changes ya escritos no cambian.
- `toyota-yacopini-web` tiene un `compose.yml` que no cumpliría el bloque, según la guía del Agente; se trata en su propio repo.
- Cada máquina recibe las reglas con `git pull` e `instalar.ps1`.

## Impacto en el sistema

- **Componentes afectados:** el propose y el verify de todos los proyectos, que leen la matriz.
- **Atributos de calidad:** mantenibilidad (alta): sin efecto.
- **Decisiones de arquitectura:** ninguna.
- **Deuda técnica:** ninguna.

## Ubicación de archivos

| Archivo nuevo | Carpeta declarada |
|---|---|
| `tests/seguridad-sesiones-e-infra.Tests.ps1` | `tests/` |

## Security Layer

Tipo de proyecto: `tooling`.

- Los controles existentes que no son de JWT no se debilitan — Verificación: C01
- Sin secretos ni direcciones reales en los ejemplos — Verificación: revisión del diff: solo nombres de variables y `127.0.0.1`

## Test Plan

- Comando: `pwsh -NoProfile -File tests/ejecutar.ps1`
- Durante el apply se corre solo el archivo nuevo; la suite completa, una vez al final, porque muchos tests leen `.claude/CLAUDE.md`.
- Cada test acota la búsqueda al bloque que corresponde (`### frontend`, `### backend-api` o el bloque nuevo).
- Cada test lleva el marcador `test-plan: seguridad-sesiones-e-infra/<ID>`.

| ID | Requirement / Escenario | Verificación | Archivo previsto |
|---|---|---|---|
| S01 | Matriz de seguridad en CLAUDE.md global / Matriz presente en el CLAUDE.md global | auto, en verde desde antes del cambio | `tests/seguridad-sesiones-e-infra.Tests.ps1` |
| S02 | Matriz de seguridad en CLAUDE.md global / Proyecto con sesiones en la base | auto | ídem |
| S03 | Controles de infraestructura y contenedores / Base publicada a la red | auto | ídem |
| S04 | Controles de infraestructura y contenedores / Contraseña por defecto | auto | ídem |
| S05 | Controles de infraestructura y contenedores / Change sin infraestructura (la condición de aplicación está escrita) | auto | ídem |

Caracterización:

| ID | Archivo | Qué fija | Cambio intencional |
|---|---|---|---|
| C01 | `tests/seguridad-sesiones-e-infra.Tests.ps1` | Los controles de `.claude/CLAUDE.md` que no cambian: CSP, XSS, CSRF, rate limiting, 401/403, validación de inputs, CORS, los de `etl` / `scripts` y los de datos personales | Los dos ítems de JWT quedan afuera: los cubre S02 |

## Open Questions

Ninguna.
