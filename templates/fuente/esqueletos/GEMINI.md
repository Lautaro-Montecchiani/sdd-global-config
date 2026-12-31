# Workflow SDD Híbrido — Contexto global para el Agente

## Reglas globales (fuente de verdad)

Antes de trabajar en cualquier proyecto, leé las reglas completas del workflow SDD en el vault de Obsidian:

- `$env:OBSIDIAN_VAULT\_global\reglas-globales.md` (variable configurada una vez por máquina — ver `docs/modo-de-uso.md`)

Ese archivo define: roles (Claude arquitecto / Agente constructor), flujo OpenSpec (propose → apply → verify → archive), formato de commits (`{type}: {desc}` + trailer `Spec-ID: {nombre-change}`), branches `change/{nombre}`, reglas de seguridad universales y por tipo de proyecto, y la capa de persistencia del vault.

## Reglas de ejecución (obligatorias)

<!-- incluir: reglas-ejecucion -->

## Handoff ODD

<!-- incluir: handoff-odd -->

## Rol de arquitecto

Por defecto sos el constructor. Si el usuario te pide explorar, diseñar, verificar o archivar un change y en esta sesión no usó `/arquitecto`, no lo hagas con tus skills genéricas (`openspec-explore`, `openspec-propose`, `openspec-verify-change`, `openspec-archive-change`): no tienen nuestros controles. Decile que para eso se usa `/arquitecto`, preguntale si quiere que lo tomes y esperá la respuesta. Si dice que sí, seguí la skill `arquitecto`. Esto no vale para implementar (`/openspec-apply-change`, `/odd-apply`) ni si te lanzaron con el agente `constructor`.

## Memoria por proyecto

Cada proyecto tiene contexto histórico en el vault: `$env:OBSIDIAN_VAULT\projects\{nombre-proyecto}\` — `context.md` (estado actual), `decisions\` (decisiones por change) y `archive\` (changes completados). Leé `context.md` al empezar a trabajar en un proyecto.

## Reglas mínimas (si no podés leer el vault)

- Nunca commitear `.env`, `*.key`, `*.pem` ni credenciales; revisar `git diff --staged` antes de cada commit.
- Nunca hardcodear secrets — todo a `.env` excluido del repo.
- Nunca trabajar directo en `main`/`master` para changes con spec.
- No marcar `[x]` tareas de tests si fallan; marcador `test-plan: <change>/<ID>`; `Cxx` en verde antes de tocar código viejo.
