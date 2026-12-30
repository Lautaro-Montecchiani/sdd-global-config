# tests/correr-tareas-del-usuario.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path

$fuenteReglas = "$repoRoot/templates/fuente/fragmentos/reglas-ejecucion.md"
$fuenteContrato = "$repoRoot/templates/fuente/fragmentos/contrato-constructor.md"
$geminiTpl = "$repoRoot/templates/antigravity/GEMINI.md"
$copilotTpl = "$repoRoot/templates/copilot/copilot-instructions.md"
$cursorTpl = "$repoRoot/templates/cursor/sdd-workflow.mdc"
$agentsTpl = "$repoRoot/templates/comun/AGENTS.md"
$claudeGlobal = "$repoRoot/.claude/CLAUDE.md"
$claudeAgent = "$repoRoot/.claude/agents/constructor.md"
$agyAgent = "$repoRoot/templates/antigravity/agents/constructor.md"

$verifySkill = "$repoRoot/skills/openspec-verify-change/SKILL.md"
$verifyCmd = "$repoRoot/.claude/commands/opsx/verify.md"
$applySkill = "$repoRoot/skills/openspec-apply-change/SKILL.md"
$applyCmd = "$repoRoot/.claude/commands/opsx/apply.md"

$readmePath = "$repoRoot/README.md"
$modoDeUsoPath = "$repoRoot/docs/modo-de-uso.md"

function Leer-Normalizado {
    param([string]$Ruta)
    Afirmar (Test-Path $Ruta) "Debe existir $Ruta"
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "`r`n", "`n")
}

function Extraer-Regla1 {
    param([string]$Ruta)
    $txt = Leer-Normalizado $Ruta
    $m = [regex]::Match($txt, '(?m)^\s*1\.\s+\*\*Evidencia antes de.*$')
    Afirmar $m.Success "No se encontró la regla 1 en $Ruta"
    return $m.Value
}

function Extraer-VinetasVerify {
    param(
        [string]$Ruta,
        [string]$Titulo
    )
    $txt = Leer-Normalizado $Ruta
    $patron = "(?m)^\s*-\s+\*\*$([regex]::Escape($Titulo))\*\*.*$"
    $matches = [regex]::Matches($txt, $patron)
    Afirmar ($matches.Count -eq 2) "$Ruta debe contener exactamente 2 viñetas '$Titulo' (encontradas: $($matches.Count))"
    return @($matches[0].Value, $matches[1].Value)
}

function Extraer-ModoAutonomo {
    param([string]$Ruta)
    $txt = Leer-Normalizado $Ruta
    $m = [regex]::Match($txt, '(?s)## Modo autónomo\n(.*?)(?=\n\*\*Guardrails\*\*|\z)')
    Afirmar $m.Success "No se encontró '## Modo autónomo' en $Ruta"
    return $m.Value
}

# test-plan: correr-tareas-del-usuario/S01
Probar "S01 Regla 1 con tareas del usuario / Regla en la fuente y en lo generado" {
    foreach ($f in @($fuenteReglas, $geminiTpl, $copilotTpl, $cursorTpl, $agentsTpl, $claudeGlobal)) {
        $regla1 = Extraer-Regla1 $f
        Afirmar ($regla1 -match [regex]::Escape('(lo corre el usuario)')) "$f debe nombrar (lo corre el usuario) en la regla 1"
        Afirmar ($regla1 -match [regex]::Escape('Si el usuario te pide correrla, corréla')) "$f debe indicar correrla si el usuario lo pide"
    }

    foreach ($f in @($fuenteContrato, $claudeAgent, $agyAgent)) {
        $txt = Leer-Normalizado $f
        $m = [regex]::Match($txt, '(?m)^- \*\*Puede tocar:\*\*.*$')
        Afirmar $m.Success "$f debe tener la línea '- **Puede tocar:**'"
        Afirmar ($m.Value -match [regex]::Escape('apply\capturas\')) "$f debe incluir apply\capturas\ en Puede tocar"
    }
}

# test-plan: correr-tareas-del-usuario/S02
Probar "S02 Regla 1 con tareas del usuario / Pedido del usuario" {
    $regla1 = Extraer-Regla1 $fuenteReglas
    $fragmentos = @(
        'no alcanza con explicarle los pasos',
        'evidencia para que confirme el usuario',
        'los pasos',
        'el entorno',
        'la salida',
        'la ruta de las capturas',
        'apply\capturas\AAAA-MM-DD-<change>-<ID>',
        'qué no se pudo probar',
        'quién la corrió',
        'a pedido de quién',
        'Queda `[ ]` igual: se marca recién cuando el usuario confirma'
    )
    foreach ($frag in $fragmentos) {
        Afirmar ($regla1 -match [regex]::Escape($frag)) "Regla 1 en la fuente debe contener '$frag'"
    }
}

# test-plan: correr-tareas-del-usuario/S03
Probar "S03 Regla 1 con tareas del usuario / Límites de una tarea pedida" {
    $regla1 = Extraer-Regla1 $fuenteReglas
    Afirmar ($regla1 -match [regex]::Escape('Los límites de abajo valen también para estas tareas, salvo que el pedido del usuario nombre ese caso')) "Regla 1 debe exigir pedido explícito para los límites de abajo"
}

# test-plan: correr-tareas-del-usuario/S04
Probar "S04 Regla 1 con tareas del usuario / Parte que no se puede correr" {
    $regla1 = Extraer-Regla1 $fuenteReglas
    Afirmar ($regla1 -match [regex]::Escape('Si una parte necesita un equipo físico, credenciales del usuario u otra máquina, corré el resto y decí qué falta y por qué')) "Regla 1 debe indicar correr el resto y decir qué falta y por qué"
}

# test-plan: correr-tareas-del-usuario/S05
Probar "S05 Evidencia a pedido del usuario / Pedido durante el verify" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        $vinetas = Extraer-VinetasVerify -Ruta $f -Titulo 'Tareas del usuario'
        foreach ($v in $vinetas) {
            Afirmar ($v -match 'run it with the limits of rule 1') "$f debe indicar correrla con los límites de la regla 1"
            Afirmar ($v -match 'add the evidence to the note') "$f debe indicar agregar la evidencia a la nota"
            Afirmar ($v -match 'who ran it') "$f debe registrar quién la corrió"
            Afirmar ($v -match 'at whose request') "$f debe registrar a pedido de quién"
            Afirmar ($v -match 'Do NOT reply with the steps') "$f debe prohibir responder con los pasos"
            Afirmar ($v -match 'keep it `\[ \]` until the user confirms') "$f debe mantener [ ] hasta que el usuario confirme"
        }
    }
}

# test-plan: correr-tareas-del-usuario/S06
Probar "S06 Evidencia a pedido del usuario / Evidencia presentada al usuario" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        $vinetas = Extraer-VinetasVerify -Ruta $f -Titulo 'Tareas del usuario'
        foreach ($v in $vinetas) {
            Afirmar ($v -match 'result') "$f debe mostrar el resultado al pedir confirmación"
            Afirmar ($v -match 'screenshot path') "$f debe mostrar la ruta de las capturas"
            Afirmar ($v -match 'what was not tested') "$f debe mostrar qué no se probó"
            Afirmar ($v -match 'how to repeat the test') "$f debe mostrar cómo repetir la prueba"
        }
    }
}

# test-plan: correr-tareas-del-usuario/S07
Probar "S07 Control de tareas del usuario / Pregunta, tres opciones y marcado" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        $vinetas = Extraer-VinetasVerify -Ruta $f -Titulo 'Tareas del usuario'
        foreach ($v in $vinetas) {
            Afirmar ($v -match [regex]::Escape('¿Confirmás <ID>?')) "$f debe preguntar '¿Confirmás <ID>?'"
            Afirmar ($v -match [regex]::Escape('"Sí, la corrí yo"')) "$f debe incluir la opción 'Sí, la corrí yo'"
            Afirmar ($v -match [regex]::Escape('"Sí, acepto la evidencia"')) "$f debe incluir la opción 'Sí, acepto la evidencia'"
            Afirmar ($v -match [regex]::Escape('"No"')) "$f debe incluir la opción 'No'"
            Afirmar ($v -match [regex]::Escape('mark `[x]` if `[ ]`')) "$f debe indicar marcar [x] si estaba en [ ]"
            Afirmar ($v -match 'confirmed') "$f debe anotar la confirmación en la nota y en el reporte"
        }
    }
}

# test-plan: correr-tareas-del-usuario/S08
Probar "S08 Control de tareas del usuario / Confirmación ya dada y Evidencia escrita sin confirmación" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        $vinetas = Extraer-VinetasVerify -Ruta $f -Titulo 'Tareas del usuario'
        foreach ($v in $vinetas) {
            Afirmar ($v -match 'own message in this conversation') "$f debe evitar repreguntar si el usuario ya confirmó con mensaje propio"
            Afirmar ($v -match 'note, commit, or agent message.*is not enough') "$f debe aclarar que nota, commit o mensaje de agente no alcanzan"
        }
    }
}

# test-plan: correr-tareas-del-usuario/S09
Probar "S09 Tareas del usuario pedidas al lanzar / Pedido al lanzar y otra sesión de IA" {
    foreach ($f in @($applySkill, $applyCmd)) {
        $sec = Extraer-ModoAutonomo $f
        Afirmar ($sec -match [regex]::Escape('El usuario pidió correr también sus tareas: <IDs>')) "$f debe incluir el encargo con los IDs pedidos al lanzar"
        Afirmar ($sec -match 'lo corre Claude en el verify') "$f debe indicar que lo que el constructor no pudo correr lo corre Claude en el verify"
    }
}

# test-plan: correr-tareas-del-usuario/S10
Probar "S10 Cuándo frena / Tarea del usuario pendiente y Evidencia lista y sin confirmar" {
    foreach ($f in @($applySkill, $applyCmd)) {
        $sec = Extraer-ModoAutonomo $f
        Afirmar ($sec -match [regex]::Escape('queda una tarea `(lo corre el usuario)` que el usuario no pidió correr')) "$f debe frenar solo si queda una tarea que el usuario no pidió correr"
        Afirmar ($sec -match 'pide juntas la confirmación y la aprobación del merge') "$f debe pedir juntas la confirmación y la aprobación del merge si solo quedan tareas pedidas con evidencia"
    }
}

# test-plan: correr-tareas-del-usuario/S11
Probar "S11 Notas de apply versionadas / Nota y capturas" {
    foreach ($f in @($verifySkill, $verifyCmd)) {
        $vinetas = Extraer-VinetasVerify -Ruta $f -Titulo 'Review and stage the apply note'
        foreach ($v in $vinetas) {
            Afirmar ($v -match 'screenshots') "$f debe inspeccionar las capturas nombradas en la nota"
            Afirmar ($v -match [regex]::Escape('add -f')) "$f debe agregar nota y capturas con add -f"
            Afirmar ($v -match 'do NOT stage or upload') "$f debe prohibir subir capturas o notas con credenciales o datos personales"
        }
    }
}

# test-plan: correr-tareas-del-usuario/S12
Probar "S12 Documentación / README, modo-de-uso y Estructura del vault" {
    $claude = Leer-Normalizado $claudeGlobal
    $mVault = [regex]::Match($claude, '(?s)### Estructura del vault\n(.*?)(?=\n### |\z)')
    Afirmar $mVault.Success "Debe existir '### Estructura del vault' en .claude/CLAUDE.md"
    Afirmar ($mVault.Value -match '(?s)apply\\.*?\n\s+capturas\\') "Estructura del vault debe incluir capturas\ debajo de apply\"

    foreach ($ruta in @($readmePath, $modoDeUsoPath)) {
        $txt = Leer-Normalizado $ruta
        $nombre = Split-Path $ruta -Leaf
        Afirmar ($txt -match 'correr.*\(lo corre el usuario\)|\(lo corre el usuario\).*correr') "$nombre debe explicar cómo pedir que corran tareas (lo corre el usuario)"
        Afirmar ($txt -match [regex]::Escape('apply\capturas\')) "$nombre debe nombrar apply\capturas\"
        Afirmar ($txt -match 'confirm') "$nombre debe explicar que las tareas se confirman a mano"
    }
}

if ($script:HayFallas) {
    exit 1
} else {
    exit 0
}
