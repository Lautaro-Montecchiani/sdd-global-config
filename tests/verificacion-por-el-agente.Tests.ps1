# tests/verificacion-por-el-agente.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path

$proposeSkill = "$repoRoot/skills/openspec-propose/SKILL.md"
$proposeCmd = "$repoRoot/.claude/commands/opsx/propose.md"

$verifySkill = "$repoRoot/skills/openspec-verify-change/SKILL.md"
$verifyCmd = "$repoRoot/.claude/commands/opsx/verify.md"

$oddSkill = "$repoRoot/skills/odd-change/SKILL.md"

$fuenteReglas = "$repoRoot/templates/fuente/fragmentos/reglas-ejecucion.md"
$geminiTpl = "$repoRoot/templates/antigravity/GEMINI.md"
$copilotTpl = "$repoRoot/templates/copilot/copilot-instructions.md"
$cursorTpl = "$repoRoot/templates/cursor/sdd-workflow.mdc"
$agentsTpl = "$repoRoot/templates/comun/AGENTS.md"
$claudeGlobal = "$repoRoot/.claude/CLAUDE.md"

# test-plan: verificacion-por-el-agente/S01
Probar "S01 Niveles de verificación manual / Prueba en el navegador" {
    $textoTestPlan = '`auto`, `manual (agente): <reason>` or `manual (usuario): <reason>`, both with steps'
    $textoTasks = 'Write the literal marker `(verificación en entorno local)` right after the ID of every `manual (agente)` task'

    foreach ($f in @($proposeSkill, $proposeCmd)) {
        Afirmar (Test-Path $f) "Debe existir $f"
        $txt = Get-Content -Path $f -Raw -Encoding UTF8
        Afirmar ($txt -match [regex]::Escape($textoTestPlan)) "$f debe incluir los dos niveles manual (agente) y manual (usuario) en Test Plan"
        Afirmar ($txt -match 'manual \(agente\).*default|default.*manual \(agente\)|use `manual \(agente\)` unless|salvo') "$f debe indicar que manual (agente) es el nivel por defecto"
        Afirmar ($txt -match [regex]::Escape($textoTasks)) "$f debe incluir la marca (verificación en entorno local) en tasks.md"
    }
}

# test-plan: verificacion-por-el-agente/S02
Probar "S02 Casos que corre el usuario / Prueba en un celular real" {
    foreach ($f in @($proposeSkill, $proposeCmd)) {
        Afirmar (Test-Path $f) "Debe existir $f"
        $txt = Get-Content -Path $f -Raw -Encoding UTF8
        Afirmar ($txt -match 'manual \(usuario\)') "$f debe nombrar manual (usuario)"
        Afirmar ($txt -match 'equipo f[ií]sico|physical device') "$f debe listar equipo físico en casos de usuario"
        Afirmar ($txt -match 'credenciales.*producci[oó]n|own or production credentials|user''s own credentials') "$f debe listar credenciales propias o de producción"
        Afirmar ($txt -match 'sesi[oó]n real de Claude Code|real Claude Code session') "$f debe listar sesión real de Claude Code"
        Afirmar ($txt -match 'otra m[aá]quina|another machine') "$f debe listar otra máquina"
        Afirmar ($txt -match 'sin acceso por herramientas|without tool access|approval|aprobaci[oó]n') "$f debe listar programa sin acceso o aprobación"
        Afirmar ($txt -match [regex]::Escape('(lo corre el usuario)')) "$f debe mantener (lo corre el usuario)"
    }
}

# test-plan: verificacion-por-el-agente/S03
Probar "S03 Niveles de verificación manual / Porcentaje de manuales" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        Afirmar (Test-Path $f) "Debe existir $f"
        $txt = Get-Content -Path $f -Raw -Encoding UTF8
        $lineaPorcentaje = ($txt -split '\r?\n') | Where-Object { $_ -match 'manual percentage' } | Select-Object -First 1
        Afirmar ($null -ne $lineaPorcentaje) "$f debe tener la línea de manual percentage"
        Afirmar ($lineaPorcentaje -match 'manual \(agente\)' -and $lineaPorcentaje -match 'manual \(usuario\)' -and $lineaPorcentaje -match 'manual') "$f debe aclarar que el porcentaje suma manual (agente), manual (usuario) y manual sin nivel"
    }
}

# test-plan: verificacion-por-el-agente/S04
Probar "S04 Límites de las pruebas del Agente / Configuración que apunta a una base remota" {
    Afirmar (Test-Path $fuenteReglas) "Debe existir $fuenteReglas"
    $lineas = Get-Content -Path $fuenteReglas -Encoding UTF8
    $lineaRegla1 = $lineas | Where-Object { $_ -match '^\s*1\.\s+.*Evidencia antes de' } | Select-Object -First 1
    Afirmar ($null -ne $lineaRegla1) "Debe encontrarse la regla 1 en $fuenteReglas"
    Afirmar ($lineaRegla1 -match 'producci[oó]n') "La regla 1 debe prohibir producción"
    Afirmar ($lineaRegla1 -match 'base compartida o remota') "La regla 1 debe prohibir base compartida o remota"
    Afirmar ($lineaRegla1 -match 'datos personales reales') "La regla 1 debe prohibir datos personales reales"
    Afirmar ($lineaRegla1 -match 'sin credenciales') "La regla 1 debe prohibir credenciales en la evidencia"
    Afirmar ($lineaRegla1 -match 'no pod[eé]s confirmar ad[oó]nde apunta') "La regla 1 debe indicar frenar si no se confirma adónde apunta la configuración"
}

# test-plan: verificacion-por-el-agente/S05
Probar "S05 Límites de las pruebas del Agente / Entorno que no se puede levantar" {
    Afirmar (Test-Path $fuenteReglas) "Debe existir $fuenteReglas"
    $lineas = Get-Content -Path $fuenteReglas -Encoding UTF8
    $lineaRegla1 = $lineas | Where-Object { $_ -match '^\s*1\.\s+.*Evidencia antes de' } | Select-Object -First 1
    Afirmar ($null -ne $lineaRegla1) "Debe encontrarse la regla 1 en $fuenteReglas"
    Afirmar ($lineaRegla1 -match 'si falta una herramienta.*queda `\[ \]` con el motivo') "La regla 1 debe indicar que si falta una herramienta queda [ ] con el motivo"
}

# test-plan: verificacion-por-el-agente/S06
Probar "S06 El verify controla las pruebas del Agente / Prueba con evidencia y Prueba sin entorno declarado" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        Afirmar (Test-Path $f) "Debe existir $f"
        $txt = Get-Content -Path $f -Raw -Encoding UTF8
        $matches = [regex]::Matches($txt, '-\s+\*\*Tareas en entorno local\*\*')
        Afirmar ($matches.Count -eq 2) "$f debe contener exactamente dos veces '- **Tareas en entorno local**'. Encontradas: $($matches.Count)"
        Afirmar ($txt -match [regex]::Escape('(verificación en entorno local)')) "$f debe nombrar (verificación en entorno local)"
        Afirmar ($txt -match 'case-insensitive') "$f debe indicar búsqueda case-insensitive"
        Afirmar ($txt -match 'tarea sin evidencia') "$f debe reportar CRITICAL tarea sin evidencia si falta entorno, pasos o salida/captura"
        Afirmar ($txt -match 'do NOT ask the user|NO SHALL|not ask the user|sin preguntar al usuario|never ask the user') "$f debe indicar que Claude no pide confirmación al usuario"
    }
}

# test-plan: verificacion-por-el-agente/S07
Probar "S07 El verify controla las pruebas del Agente / Dato inválido: tarea con las dos marcas" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        Afirmar (Test-Path $f) "Debe existir $f"
        $txt = Get-Content -Path $f -Raw -Encoding UTF8
        $vinetas = ($txt -split '\r?\n') | Where-Object { $_ -match '-\s+\*\*Tareas en entorno local\*\*' }
        Afirmar ($vinetas.Count -eq 2) "$f debe tener dos viñetas de Tareas en entorno local"
        foreach ($v in $vinetas) {
            Afirmar ($v -match [regex]::Escape('(lo corre el usuario)')) "Cada viñeta de Tareas en entorno local en $f debe tratar la tarea con ambas marcas como (lo corre el usuario)"
        }
    }
}

# test-plan: verificacion-por-el-agente/S08
Probar "S08 Regla 1 con pruebas en entorno local / Regla en la fuente y en lo generado" {
    $archivos = @(
        $fuenteReglas,
        $geminiTpl,
        $copilotTpl,
        $cursorTpl,
        $agentsTpl,
        $claudeGlobal
    )

    foreach ($f in $archivos) {
        Afirmar (Test-Path $f) "Debe existir $f"
        $lineas = Get-Content -Path $f -Encoding UTF8
        $lineaRegla1 = $lineas | Where-Object { $_ -match '^\s*1\.\s+.*Evidencia antes de' } | Select-Object -First 1
        Afirmar ($null -ne $lineaRegla1) "No se encontró la regla 1 en $f"
        Afirmar ($lineaRegla1 -match [regex]::Escape('(verificación en entorno local)')) "La regla 1 en $f debe nombrar (verificación en entorno local)"
        Afirmar ($lineaRegla1 -match [regex]::Escape('(lo corre el usuario)')) "La regla 1 en $f debe conservar (lo corre el usuario)"
        Afirmar ($lineaRegla1 -match 'producci[oó]n' -and $lineaRegla1 -match 'base compartida') "La regla 1 en $f debe nombrar el límite de producción y base compartida"
    }
}

# test-plan: verificacion-por-el-agente/S09
Probar "S09 Pruebas del Agente en ODD / Criterio con captura" {
    Afirmar (Test-Path $oddSkill) "Debe existir $oddSkill"
    $txt = Get-Content -Path $oddSkill -Raw -Encoding UTF8
    Afirmar ($txt -match [regex]::Escape('(verificación en entorno local)')) "$oddSkill debe incluir la marca (verificación en entorno local)"
    $filaCA = ($txt -split '\r?\n') | Where-Object { $_ -match '^\|\s*Criterios de aceptaci[oó]n\s*\|' } | Select-Object -First 1
    Afirmar ($null -ne $filaCA) "$oddSkill debe tener la fila Criterios de aceptación"
    Afirmar ($filaCA -match [regex]::Escape('(verificación en entorno local)')) "La fila Criterios de aceptación en $oddSkill debe controlar (verificación en entorno local)"
    Afirmar ($filaCA -match 'pasos' -and $filaCA -match 'entorno' -and $filaCA -match 'captura') "La fila Criterios de aceptación en $oddSkill debe exigir pasos, entorno y salida o captura"
}

if ($script:HayFallas) {
    exit 1
} else {
    exit 0
}
