## 1. Caracterización (antes de tocar código)

- [x] 1.1 C01 y C02: en `tests/instalar.Tests.ps1` y `tests/statusline-instalable.Tests.ps1`, identificar los bloques que ya fijan que `-Comprobar` termina en 0 con un destino instalado y que la escritura de la barra conserva `permissions` y `model` de `.claude/settings.json`. Si falta alguno, sumarlo en `tests/auto-compact-40.Tests.ps1` con el marcador `test-plan: auto-compact-40/C01` o `C02`. Correr `pwsh -NoProfile -File tests/ejecutar.ps1` y pegar la salida en verde antes de modificar `scripts/instalar.ps1`.

## 2. Tests primero (tienen que fallar contra el código actual)

- [x] 2.1 En `tests/ejecutar.ps1`, definir en cada proceso de test `SDD_ENTORNO_USUARIO_ARCHIVO` apuntando a `<tempBase>/entorno-usuario.json` (D4). Esto va antes de los tests nuevos, para que ningún test escriba en el registro.
- [x] 2.2 Crear `tests/auto-compact-40.Tests.ps1` con S01 a S14, cada uno con su marcador `test-plan: auto-compact-40/Sxx`, siguiendo el estilo de `tests/statusline-instalable.Tests.ps1` (`Probar`, `Afirmar`, `Ejecutar-Instalar` con `-Destino <temporal> -SinVault`). Los tests de agy (S07, S08, S10 y S11) crean `.gemini/antigravity-cli/` en el destino y leen la variable desde el archivo de `SDD_ENTORNO_USUARIO_ARCHIVO`, nunca del registro. Usar datos inventados (`OTRA_VARIABLE`, `"model": "modelo-ejemplo"`), sin rutas ni nombres reales.
- [x] 2.3 Correr `pwsh -NoProfile -File tests/ejecutar.ps1` y pegar la salida: S01 a S14 en rojo y el resto de la suite en verde.

## 3. Implementación

- [x] 3.1 Crear `scripts/compactacion.ps1` con `$UmbralCompactacion = 40` y las funciones `Obtener-CompactacionesEsperadas`, `Clasificar-Compactacion`, `Escribir-Compactacion`, `Leer-VariableUsuario` y `Escribir-VariableUsuario` según D1 y D3 del design. La escritura de `.claude/settings.json` conserva todas las demás claves, incluidas las otras claves de `env`, y usa `Escribir-ArchivoUtf8SinBom` de `scripts/comun.ps1`. `Escribir-VariableUsuario` también fija la variable del proceso actual. En sistemas que no son Windows, `Clasificar-Compactacion` devuelve `no soportado` para agy.
- [x] 3.2 En `scripts/instalar.ps1`: cargar `compactacion.ps1` junto a `barra-estado.ps1`; clasificar las compactaciones después de las barras y sumar sus filas a `$filasTabla`; sumar `falta` y `distinta` a la lista que `-Comprobar` muestra como no sincronizada; mostrar los avisos de `json inválido` y `no soportado` en `-Comprobar`, `-Simular` y al final; escribir las compactaciones en el paso 9, después de las barras; actualizar el comentario de la línea 2. Si C01 fijaba la lista exacta de filas, actualizar ese test.
- [x] 3.3 Correr `pwsh -NoProfile -File tests/ejecutar.ps1` y pegar la salida: S01 a S14, C01, C02 y el resto de la suite en verde.

## 4. Documentación

- [x] 4.1 `README.md`: en el setup por máquina, explicar que `instalar.ps1` deja la compactación al 40% (`autoCompactEnabled` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` en `~/.claude/settings.json`, y la variable de usuario `AGY_CLI_AUTO_COMPACT_OVERRIDE` si agy está instalado), que el umbral se cambia solo en `scripts/compactacion.ps1`, que hay que reiniciar Claude Code y agy, y que `SDD_ENTORNO_USUARIO_ARCHIVO` es solo para los tests.
- [x] 4.2 `docs/modo-de-uso.md`: el mismo contenido de 4.1 para quien usa el workflow, sin la nota de los tests.
- [x] 4.3 `docs/arquitectura/vision.md`: en `## Componentes`, en la línea de `scripts/`, cambiar "instalación por máquina (incluye la barra de estado)" por "instalación por máquina (incluye la barra de estado y la compactación automática de Claude Code y agy, con el umbral en `compactacion.ps1`)".
- [x] 4.4 Correr `pwsh -NoProfile -File tests/ejecutar.ps1` y pegar la salida con S14 en verde.

## 5. Verificación manual

- [x] 5.1 M01: en la PC del trabajo, desde la rama `change/auto-compact-40` (no hace falta esperar el merge), correr `pwsh scripts/instalar.ps1`. Después, en un proceso `pwsh -NoProfile` nuevo, correr `[Environment]::GetEnvironmentVariable('AGY_CLI_AUTO_COMPACT_OVERRIDE','User')`, que tiene que devolver `40%`, y `pwsh scripts/instalar.ps1 -Comprobar`, que tiene que terminar en 0 sin filas de compactación pendientes. Pegar en el resumen del apply la salida de los tres comandos y las claves `autoCompactEnabled` y `env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` de `~/.claude/settings.json`, sin copiar el resto del archivo.
- [ ] 5.2 M02 (lo corre el usuario): después de 5.1, reiniciar Claude Code y agy. En Claude Code, `/context` muestra el auto compact activo con el umbral cerca del 40% de la ventana. Abrir Claude Code en otro proyecto y confirmar que el inicio de sesión no nombra filas de compactación pendientes y que `/context` también muestra el auto compact activo. Queda `[ ]` hasta que el usuario lo confirme en el verify.
