# Tasks

## 1. Lo que no cambia

- [ ] 1.1 Crear `tests/seguridad-sesiones-e-infra.Tests.ps1`, sin BOM, con C01 y S01, y correrlo en verde antes de tocar `.claude/CLAUDE.md`

## 2. Tests primero

- [ ] 2.1 Agregar S02 a S05 en `tests/seguridad-sesiones-e-infra.Tests.ps1` y pegar la salida en rojo

## 3. Implementación

- [ ] 3.1 En `.claude/CLAUDE.md`, sección `## Capa de Seguridad por Tipo de Proyecto`, cambiar los dos ítems de JWT con los textos de D1. S02 en verde
- [ ] 3.2 En `.claude/CLAUDE.md`, agregar el bloque de D2 entre `### tooling / config` y `### Datos personales`. S03 a S05 en verde
- [ ] 3.3 En `docs/workflow.md`, actualizar la tabla de la matriz (D3)

## 4. Cierre

- [ ] 4.1 Correr el archivo nuevo y después la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 Verificar que el cambio aplica en un proyecto de prueba: correr `scripts/instalar.ps1 -Destino <carpeta temporal> -SinVault` con la variable de entorno `SDD_ENTORNO_USUARIO_ARCHIVO` apuntando a un archivo dentro de esa carpeta, nunca sobre la máquina real, y pegar las líneas del bloque nuevo leídas de `<carpeta temporal>/.claude/CLAUDE.md`; borrar la carpeta temporal al terminar
