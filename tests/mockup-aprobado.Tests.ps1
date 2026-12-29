# tests/mockup-aprobado.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$proposePath = Join-Path $repoRoot "skills/openspec-propose/SKILL.md"
$verifyPath = Join-Path $repoRoot "skills/openspec-verify-change/SKILL.md"
$claudePath = Join-Path $repoRoot ".claude/CLAUDE.md"

function Leer-Normalizado {
    param([string]$Ruta)
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "\r\n", "`n")
}

function Extraer-Paso4b {
    param([string]$Texto)
    $patron = '(?ms)^4b\. \*\*Mockup \(solo con pantallas\)\*\*\n(.*?)(?=^5\. |\z)'
    $m = [regex]::Match($Texto, $patron)
    if ($m.Success) {
        return $m.Groups[1].Value
    }
    return ""
}

# test-plan: mockup-aprobado/S01
Probar "S01 Antes del handoff / Pantalla nueva" {
    $propose = Leer-Normalizado $proposePath
    $sec = Extraer-Paso4b $propose
    Afirmar ($sec.Length -gt 0) "Debe existir el paso '4b. **Mockup (solo con pantallas)**' en skills/openspec-propose/SKILL.md"
    foreach ($texto in @('mockup.html', 'sin recursos externos', 'datos inventados', 'Aprobar')) {
        Afirmar ($sec.Contains($texto)) "El paso 4b de propose debe incluir: $texto"
    }
}

# test-plan: mockup-aprobado/S02
Probar "S02 Antes del handoff / Pide un cambio" {
    $propose = Leer-Normalizado $proposePath
    $sec = Extraer-Paso4b $propose
    Afirmar ($sec.Contains('volver a preguntar')) "El paso 4b de propose debe incluir 'volver a preguntar'"
}

# test-plan: mockup-aprobado/S03
Probar "S03 Antes del handoff / Seguir sin mockup" {
    $propose = Leer-Normalizado $proposePath
    $sec = Extraer-Paso4b $propose
    Afirmar ($sec.Contains('borrar `mockup.html` y seguir')) "El paso 4b de propose debe incluir 'borrar ``mockup.html`` y seguir'"
}

# test-plan: mockup-aprobado/S04
Probar "S04 Antes del handoff / Sin pantallas" {
    $propose = Leer-Normalizado $proposePath
    $sec = Extraer-Paso4b $propose
    foreach ($texto in @('`frontend` o `fullstack`', 'saltear sin preguntar')) {
        Afirmar ($sec.Contains($texto)) "El paso 4b de propose debe incluir: $texto"
    }
}

# test-plan: mockup-aprobado/S05
Probar "S05 Guía / Tarea de la pantalla" {
    $propose = Leer-Normalizado $proposePath
    $sec = Extraer-Paso4b $propose
    Afirmar ($sec.Contains('Mockup: aprobado (AAAA-MM-DD)')) "El paso 4b de propose debe incluir 'Mockup: aprobado (AAAA-MM-DD)'"

    $claude = Leer-Normalizado $claudePath
    $regla2 = '2. Claude NO escribe código — diagnostica, planifica y genera artefactos de spec. El `mockup.html` de un change es un artefacto de spec, no código.'
    Afirmar ($claude.Contains($regla2)) "CLAUDE.md debe tener en la regla 2: $regla2"
}

# test-plan: mockup-aprobado/S06
Probar "S06 Verify / Falta un elemento" {
    $verify = Leer-Normalizado $verifyPath
    $matchesMockup = [regex]::Matches($verify, '- \*\*Mockup\*\*:[^\n]*WARNING')
    Afirmar ($matchesMockup.Count -eq 2) "verify-change debe tener el control Mockup con WARNING en los dos flujos (encontrados: $($matchesMockup.Count))"
}

# test-plan: mockup-aprobado/S07
Probar "S07 Verify / No se puede abrir la pantalla" {
    $verify = Leer-Normalizado $verifyPath
    $matchesSug = [regex]::Matches($verify, '- \*\*Mockup\*\*:[^\n]*SUGGESTION "pantalla sin mirar[^\n]*Nunca CRITICAL\.')
    Afirmar ($matchesSug.Count -eq 2) "verify-change debe tener SUGGESTION 'pantalla sin mirar' y 'Nunca CRITICAL' en los dos flujos (encontrados: $($matchesSug.Count))"
}

if ($script:HayFallas) { exit 1 }
