# Plantillas para Grok Build CLI

Esta carpeta contiene la definición del agente `constructor` para **Grok Build CLI** (`grok`), usado como constructor opcional en el modo autónomo (`--con grok`).

## Archivos y destino

- `agents/constructor.md` → `~/.grok/agents/constructor.md` (instalado automáticamente por `scripts/instalar.ps1` si existe `~/.grok/`).

No se toca `config.toml` ni ningún otro archivo de `~/.grok/`. Además, `grok` lee `AGENTS.md` (`templates/comun/AGENTS.md`) en la raíz de cada proyecto.

## Cómo iniciar sesión y costo

- Iniciá sesión a mano ejecutando `grok login` (lo corre el usuario; ni Claude ni los scripts inician sesión).
- El plan gratuito no alcanza para implementar un change real (en pruebas previas, un change mínimo consumió alrededor del 11% del cupo mensual).

## Privacidad y autorización

- La política de privacidad de Grok permite usar el contenido enviado para entrenar modelos según la configuración de la cuenta.
- Revisá tu configuración de privacidad con `/privacy` dentro de `grok` antes de trabajar.
- Hace falta **autorización** previa antes de usar Grok con repositorios de la empresa.
