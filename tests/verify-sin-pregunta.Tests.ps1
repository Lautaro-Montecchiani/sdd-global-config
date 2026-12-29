# tests/verify-sin-pregunta.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$verifyPath = Join-Path $repoRoot "skills/openspec-verify-change/SKILL.md"
$oddPath = Join-Path $repoRoot "skills/odd-change/SKILL.md"
$branchPrPath = Join-Path $repoRoot "skills/branch-pr/SKILL.md"
$claudePath = Join-Path $repoRoot ".claude/CLAUDE.md"

function Leer-Normalizado {
    param([string]$Ruta)
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "\r\n", "`n")
}

# test-plan: verify-sin-pregunta/S01
Probar "S01 Explica / Explicación sin pregunta" {
    $verify = Leer-Normalizado $verifyPath
    Afirmar ($verify.Contains("Explicación en simple")) "skills/openspec-verify-change/SKILL.md debe contener 'Explicación en simple'"
    Afirmar (-not $verify.Contains("¿Entendés qué hace cada archivo")) "skills/openspec-verify-change/SKILL.md no debe contener '¿Entendés qué hace cada archivo'"
}

# test-plan: verify-sin-pregunta/S02
Probar "S02 Explica / Verify sin interfaz" {
    $verify = Leer-Normalizado $verifyPath
    Afirmar (-not $verify.Contains("explicabilidad pendiente")) "skills/openspec-verify-change/SKILL.md no debe contener 'explicabilidad pendiente'"
}

# test-plan: verify-sin-pregunta/S03
Probar "S03 Puerta / Las dos en sí" {
    $verify = Leer-Normalizado $verifyPath
    Afirmar ($verify.Contains("| ¿Qué pasa si llega un dato inesperado? |")) "verify debe tener la fila de dato inesperado"
    Afirmar ($verify.Contains("| ¿Hay algo que comprometa la seguridad? |")) "verify debe tener la fila de seguridad"
    Afirmar (-not $verify.Contains("| ¿Podrías explicar este código a otra persona? |")) "verify no debe tener la fila de explicar el código"
}

# test-plan: verify-sin-pregunta/S04
Probar "S04 Puerta / Una pregunta en no" {
    $verify = Leer-Normalizado $verifyPath
    Afirmar ($verify.Contains('resulting in `no`')) 'verify debe mantener "resulting in `no`" como CRITICAL'
}

# test-plan: verify-sin-pregunta/S05
Probar "S05 Merge / Reglas documentadas" {
    $claude = Leer-Normalizado $claudePath
    Afirmar ($claude.Contains("dos preguntas")) "CLAUDE.md debe contener 'dos preguntas'"
    Afirmar (-not ($claude -match '(?i)explicabilidad')) "CLAUDE.md no debe contener 'explicabilidad'"
    Afirmar (-not $claude.Contains("¿Podrías explicar")) "CLAUDE.md no debe contener '¿Podrías explicar'"
}

# test-plan: verify-sin-pregunta/S06
Probar "S06 Merge / Checklist del PR" {
    $branchPr = Leer-Normalizado $branchPrPath
    Afirmar ($branchPr.Contains("(dato inesperado, seguridad)")) "skills/branch-pr/SKILL.md debe contener '(dato inesperado, seguridad)'"
}

# test-plan: verify-sin-pregunta/S07
Probar "S07 Merge / Checklist del PR de un ODD" {
    $branchPr = Leer-Normalizado $branchPrPath
    Afirmar ($branchPr.Contains("(seguridad; dato inesperado no aplica en ODD)")) "skills/branch-pr/SKILL.md debe contener '(seguridad; dato inesperado no aplica en ODD)'"
}

# test-plan: verify-sin-pregunta/S08
Probar "S08 Verify liviano / ODD aprobado" {
    $odd = Leer-Normalizado $oddPath
    Afirmar ($odd.Contains('Seguridad resulta en `no`')) 'skills/odd-change/SKILL.md debe contener "Seguridad resulta en `no`"'
    Afirmar (-not ($odd -match '(?i)explicabilidad')) "skills/odd-change/SKILL.md no debe contener 'explicabilidad'"
}

# test-plan: verify-sin-pregunta/S09
Probar "S09 Verify liviano / los demás escenarios, sin cambio de comportamiento" {
    $odd = Leer-Normalizado $oddPath
    Afirmar ($odd.Contains("| Alcance |")) "skills/odd-change/SKILL.md debe conservar la fila Alcance"
    Afirmar ($odd.Contains("| Delta de spec |")) "skills/odd-change/SKILL.md debe conservar la fila Delta de spec"
    Afirmar ($odd.Contains("| Re-clasificación |")) "skills/odd-change/SKILL.md debe conservar la fila Re-clasificación"
}

if ($script:HayFallas) { exit 1 }
