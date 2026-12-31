# architect-relay Specification

## Purpose
Permite que Antigravity tome el rol de arquitecto en una sesión cuando Claude no está disponible, con las mismas skills, límites y controles, y recuerda el comando si el usuario lo olvida.

## Requirements

### Requirement: Comando arquitecto
La skill `arquitecto` de Antigravity SHALL fijar para esa sesión el rol de arquitecto, que prevalece sobre las reglas que le asignan el de constructor. SHALL prohibir escribir código, tests o documentación del proyecto, y mergear o pushear sin la aprobación del usuario en la conversación.

#### Scenario: Rol tomado
- **WHEN** el usuario escribe `/arquitecto` en una sesión nueva de `agy`
- **THEN** `agy` dice que es el arquitecto y no modifica código

#### Scenario: Error encontrado en un verify
- **WHEN** como arquitecto encuentra un defecto en el código
- **THEN** lo informa y no lo corrige

#### Scenario: Sesión del constructor
- **WHEN** se pide `/arquitecto` en una sesión lanzada con el agente `constructor`
- **THEN** no toma el rol, lo dice y termina

### Requirement: Mismas skills que Claude
Para cada paso, la skill SHALL indicar el archivo de `~/.claude/skills/` que hay que leer completo y seguir, y SHALL prohibir usar las skills de Antigravity con el mismo nombre. NO SHALL copiar el contenido de esas skills. Donde una skill pide `AskUserQuestion`, SHALL preguntar por chat y esperar la respuesta.

#### Scenario: Pasos cubiertos
- **WHEN** se lee la tabla de la skill `arquitecto`
- **THEN** nombra explorar, crear un issue, diseñar, cambio chico, abrir el PR, verificar y archivar, cada uno con una skill que existe en `skills/`

#### Scenario: Falta una skill
- **WHEN** no existe el archivo de `~/.claude/skills/` para el paso pedido
- **THEN** `agy` lo dice, pide correr `scripts/instalar.ps1` y no sigue con su skill genérica

#### Scenario: Pedido de implementar
- **WHEN** el usuario le pide implementar un change
- **THEN** anuncia el handoff al constructor, en otra sesión, y no lo implementa

### Requirement: Estado al tomar el rol
Al tomar el rol, `agy` SHALL leer el `context.md` del proyecto en el vault y decir el change activo, la rama, los cambios sin commitear, los pendientes y el próximo paso. SHALL decir con qué modelo está y, si no es de razonamiento alto o no lo sabe, SHALL recomendar reabrir con uno, sin frenar.

#### Scenario: Sin otro pedido
- **WHEN** el usuario escribe solo `/arquitecto`
- **THEN** `agy` muestra el estado y espera

#### Scenario: Con un pedido en la misma línea
- **WHEN** el usuario escribe `/arquitecto verificá el change saludo`
- **THEN** muestra el estado y sigue con el verify

#### Scenario: Proyecto sin contexto en el vault
- **WHEN** no hay vault o no existe el `context.md` del proyecto
- **THEN** lo dice y arma el estado con git y OpenSpec, sin inventar datos

### Requirement: Un solo arquitecto
La skill SHALL decir que hay un solo arquitecto a la vez y que un change construido en esa misma sesión se verifica en otra. Si encuentra cambios sin commitear o un verify por la mitad, SHALL avisarlo antes de seguir.

#### Scenario: Cambios sin commitear al tomar el rol
- **WHEN** `git status` muestra archivos modificados
- **THEN** los nombra, avisa que puede haber otra sesión trabajando y espera la decisión del usuario

### Requirement: Recordatorio del comando
`templates/antigravity/GEMINI.md` SHALL decir que, si el usuario pide explorar, diseñar, verificar o archivar sin haber usado `/arquitecto`, `agy` se lo sugiere, espera la respuesta y no usa su skill genérica. NO SHALL aplicar a un pedido de implementar ni a una sesión del agente `constructor`.

#### Scenario: Verify sin el comando
- **WHEN** el usuario pide verificar un change en una sesión común de `agy`
- **THEN** `agy` sugiere `/arquitecto`, espera y no corre el verify genérico

#### Scenario: Implementar sin el comando
- **WHEN** el usuario corre `/openspec-apply-change saludo`
- **THEN** `agy` implementa como hoy, sin el recordatorio

### Requirement: Comando arquitecto generado e instalado
`scripts/generar-plantillas.ps1` SHALL generar `templates/antigravity/skills/arquitecto/SKILL.md` desde `templates/fuente/`, y `-Comprobar` SHALL fallar si difiere. `scripts/instalar.ps1` SHALL instalarlo en `<Destino>/.gemini/skills/arquitecto/SKILL.md` solo si existe `<Destino>/.gemini`, con el manifiesto y la protección de cambios locales que usan los demás archivos.

#### Scenario: Máquina con Antigravity
- **WHEN** se instala en un destino que tiene `.gemini`
- **THEN** existe la skill, igual a la del repo, y figura en el manifiesto

#### Scenario: Máquina sin Antigravity
- **WHEN** se instala en un destino sin `.gemini`
- **THEN** no se crea `.gemini`

#### Scenario: Edición a mano detectada
- **WHEN** se edita a mano la skill generada y se corre `-Comprobar`
- **THEN** termina con código distinto de 0 y nombra el archivo

### Requirement: Relevo documentado
`.claude/CLAUDE.md` SHALL decir que, si Claude no está disponible, `agy` toma el rol con `/arquitecto`, y que donde las reglas dicen "Claude" valen para quien tenga ese rol. `README.md` y `docs/modo-de-uso.md` SHALL explicar cuándo usarlo, cómo y con qué modelo conviene abrir `agy`.

#### Scenario: Reglas y guías
- **WHEN** se leen `.claude/CLAUDE.md`, `README.md` y `docs/modo-de-uso.md`
- **THEN** los tres nombran `/arquitecto` y dicen que hay un solo arquitecto a la vez
