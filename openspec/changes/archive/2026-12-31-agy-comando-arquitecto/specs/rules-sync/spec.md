# Spec Delta

## MODIFIED Requirements

### Requirement: Huella de lo instalado en el espejo
`instalar.ps1` SHALL calcular una huella de las skills, los comandos, los agentes de Claude y los archivos de Antigravity y de Grok que distribuye a cada máquina, a partir solo de la ruta y el contenido normalizado de sus fuentes en el repo (no del destino ni del vault), y SHALL escribirla como `instalacion: <12 caracteres hexadecimales>` en el encabezado del espejo.

#### Scenario: Fuentes de la huella
- **WHEN** cambia el contenido de un archivo de `skills/`, de un `.md` de `.claude/commands/` o de `.claude/agents/`, o de `templates/antigravity/GEMINI.md`, `templates/antigravity/skills/odd-apply/SKILL.md`, `templates/antigravity/skills/arquitecto/SKILL.md`, `templates/antigravity/agents/constructor.md`, `templates/grok/agents/constructor.md`, `templates/antigravity/statusline.bat` o `templates/antigravity/statusline_new.ps1`
- **THEN** la huella cambia
- **AND** un cambio en `.claude/statusline.sh` o en `.claude/CLAUDE.md` no cambia la huella

#### Scenario: Huella en el encabezado
- **WHEN** se corre `instalar.ps1` con un destino y un vault de prueba
- **THEN** el encabezado de `_global/reglas-globales.md` tiene una línea `instalacion:` con 12 caracteres hexadecimales

#### Scenario: Misma huella con otro destino
- **WHEN** se corre `instalar.ps1` con un destino que tiene `.gemini/antigravity-cli` y, con otro vault de prueba, con un destino vacío, desde el mismo commit del repo
- **THEN** la línea `instalacion:` de los dos espejos es la misma

#### Scenario: Skill nueva cambia la huella
- **WHEN** el espejo del vault de prueba tiene el cuerpo de `.claude/CLAUDE.md` del repo, un `commit:` que existe en el repo y una línea `instalacion:` distinta de la huella actual, y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado` y queda reescrito sin `-Forzar`, con la huella actual y el commit corto del repo
- **AND** el vault tiene un commit nuevo `chore: sdd-global-config — sync reglas`

#### Scenario: Espejo anterior sin huella
- **WHEN** el espejo del vault de prueba tiene el cuerpo de `.claude/CLAUDE.md` del repo y un encabezado sin línea `instalacion:`, y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado`, no como `con cambios locales`
- **AND** queda reescrito con la línea `instalacion:`

#### Scenario: Dato inválido: línea de huella mal formada
- **WHEN** el espejo del vault de prueba tiene `instalacion: no-es-un-hash`, el cuerpo de `.claude/CLAUDE.md` del repo y un `commit:` que existe en el repo, y se corre `instalar.ps1`
- **THEN** el espejo figura como `atrasado`, sin error de ejecución
- **AND** queda reescrito con la huella actual
