# Spec Delta

## ADDED Requirements

### Requirement: Controles de infraestructura y contenedores
La Capa de Seguridad del `CLAUDE.md` global SHALL incluir un bloque "Infraestructura y contenedores", válido para cualquier `project_type`, que se aplica solo si el change toca un `Dockerfile`, un `compose*.yml`, `docker/`, un proxy o la configuración de deploy. SHALL pedir: servicios internos sin puertos públicos, secretos de producción obligatorios y sin valor por defecto, proceso con usuario no root y `.env` local separado de los entornos compartidos.

#### Scenario: Base publicada a la red
- **WHEN** un change agrega `ports: - "5432:5432"` al servicio de base de datos de un compose de producción
- **THEN** el control de puertos no se cumple, porque la base solo puede publicarse en `127.0.0.1` y para desarrollo

#### Scenario: Contraseña por defecto
- **WHEN** un compose de producción usa `${POSTGRES_PASSWORD:-postgres}`
- **THEN** el control de secretos no se cumple y la regla indica la forma `${VAR:?mensaje}`

#### Scenario: Change sin infraestructura
- **WHEN** un change solo toca componentes de la web
- **THEN** la `## Security Layer` del design no está obligada a incluir el bloque

## MODIFIED Requirements

### Requirement: Matriz de seguridad en CLAUDE.md global

El CLAUDE.md global SHALL contener una sección `## Capa de Seguridad por Tipo de Proyecto` con los controles mínimos para cada tipo:

**`frontend`**
- Sesiones / Tokens: cookie `HttpOnly`, `Secure` y `SameSite`, nunca en localStorage; con expiración definida
- CSP: Content-Security-Policy header definido
- XSS: sanitizar todo input antes de renderizar en el DOM
- CSRF: token anti-CSRF en formularios con estado

**`backend-api`**
- Sesiones / Tokens: validación en el servidor en cada endpoint protegido, con expiración y revocación o rotación; vale para tokens firmados (JWT) y para sesiones guardadas en la base
- Rate limiting: respuesta 429 con Retry-After header
- Auth/Authz: 401 para no autenticados, 403 para no autorizados
- Validación de inputs: jsonschema o equivalente en todos los endpoints
- CORS: lista blanca de dominios, nunca `*` en producción

**`etl` / `scripts`**
- Secrets: nunca hardcodeados — `.env` en `.gitignore` o variables del scheduler
- Logging: no loguear PII, documentos ni credenciales
- Error handling: capturar todas las excepciones, exit code != 0 en fallos
- Inputs externos: validar formato antes de procesar

**`fullstack`**
- Aplicar todos los controles de `frontend` + `backend-api`
- Definir boundary explícito frontend/backend en el design.md del change

#### Scenario: Matriz presente en el CLAUDE.md global
- **WHEN** se lee el CLAUDE.md global
- **THEN** contiene la sección `## Capa de Seguridad por Tipo de Proyecto`
- **AND** define controles mínimos para `frontend`, `backend-api`, `etl` / `scripts` y `fullstack`

#### Scenario: Proyecto con sesiones en la base
- **WHEN** un proyecto `fullstack` usa sesiones guardadas en la base y no JWT
- **THEN** los controles de "Sesiones / Tokens" se aplican sin exigir JWT ni refresh token
