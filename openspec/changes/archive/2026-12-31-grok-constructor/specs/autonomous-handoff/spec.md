# Spec Delta

## MODIFIED Requirements

### Requirement: Controles antes de lanzar al Agente
Antes de lanzar, Claude SHALL comprobar que el constructor elegido está disponible (`agy` instalado, el agente `constructor` en la sesión de Claude, o `grok` instalado y con sesión iniciada), que la rama actual es la del change u ODD y que no hay cambios sin commitear. Si algo falla, SHALL anunciar el handoff manual con el motivo y NO SHALL lanzar al Agente. Mientras el Agente trabaja, Claude NO SHALL cambiar de rama ni editar archivos del repo.

#### Scenario: Sin agy en la máquina
- **WHEN** se pide el modo autónomo y `agy` no está instalado
- **THEN** Claude dice que falta `agy` y anuncia el handoff manual

#### Scenario: Cambios sin commitear
- **WHEN** se pide el modo autónomo y `git status --porcelain` muestra archivos
- **THEN** Claude los nombra y no lanza al Agente

#### Scenario: Sin sesión en grok
- **WHEN** se pide `--con grok` y `grok` no está instalado o no tiene una sesión iniciada
- **THEN** Claude dice cuál de las dos cosas falta y anuncia el handoff manual, sin iniciar sesión por su cuenta

### Requirement: Elección del constructor y del modelo
El modo autónomo SHALL aceptar `--con agy|claude|grok` y `--modelo <modelo>`, o el mismo pedido en la conversación, para un change y para un ODD. Sin `--con` SHALL usar `agy`. Sin `--modelo` SHALL usar el modelo configurado en `agy` o en `grok`, o Sonnet en Claude. Los reintentos SHALL usar el mismo constructor y modelo. Al lanzar, Claude SHALL decir cuáles usa.

#### Scenario: agy con otro modelo
- **WHEN** el usuario corre `/opsx:apply saludo --auto --con agy --modelo gemini-4-hydrogen-low`
- **THEN** Claude lanza `agy -p` con `--agent constructor` y `--model gemini-4-hydrogen-low`

#### Scenario: Claude como constructor
- **WHEN** el usuario corre `/opsx:apply saludo --auto --con claude`
- **THEN** Claude lanza al subagente `constructor`, con Sonnet, en segundo plano
- **AND** el encargo nombra el change y no le pide usar la skill `openspec-apply-change`, que en Claude solo anuncia el handoff

#### Scenario: Claude con otro modelo
- **WHEN** el usuario suma `--modelo haiku` a `--con claude`
- **THEN** el subagente se lanza con ese modelo

#### Scenario: Grok como constructor
- **WHEN** el usuario corre `/opsx:apply saludo --auto --con grok`
- **THEN** Claude lanza a `grok` con `scripts/lanzar-grok.ps1`, en segundo plano, y nunca llama a `grok -p` directamente

### Requirement: Sin reemplazo automático del constructor
Si el constructor o el modelo pedido no está disponible, Claude SHALL avisar con el motivo y anunciar el handoff manual. NO SHALL lanzar otro constructor ni otro modelo en su lugar sin que el usuario lo pida.

#### Scenario: Agente constructor sin instalar
- **WHEN** `agy` responde que no conoce el agente `constructor`, la sesión de Claude no lo tiene o `lanzar-grok.ps1` informa que falta o está modificado
- **THEN** Claude pide correr `scripts/instalar.ps1` y reiniciar la sesión, y no lanza sin el agente

#### Scenario: Dato inválido: constructor o modelo desconocido
- **WHEN** se pide `--con otro`, o un modelo que `agy`, Claude o `grok` no reconocen
- **THEN** Claude nombra los valores válidos y no lanza nada en su lugar
