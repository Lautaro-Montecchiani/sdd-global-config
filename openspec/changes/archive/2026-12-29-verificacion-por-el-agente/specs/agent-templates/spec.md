# Spec Delta

## ADDED Requirements

### Requirement: Regla 1 con pruebas en entorno local
La regla 1 de ejecución del Agente, en `templates/fuente/fragmentos/reglas-ejecucion.md` y en todo lo que se genera desde ella, SHALL decir que el Agente corre las tareas con la marca `(verificación en entorno local)`, que las marca `[x]` con los pasos, el entorno y la salida o captura, y que nunca las corre contra producción ni una base compartida. SHALL conservar sin cambios lo que dice de `(lo corre el usuario)`.

#### Scenario: Regla en la fuente y en lo generado
- **WHEN** se lee la regla 1 en la fuente, en las cuatro plantillas y en `.claude/CLAUDE.md`
- **THEN** los seis archivos nombran las dos marcas y el límite de producción y base compartida
