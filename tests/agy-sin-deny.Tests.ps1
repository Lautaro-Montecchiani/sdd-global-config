# tests/agy-sin-deny.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$plantillaPath = Join-Path $repoRoot "templates/antigravity/settings.json"
$readmeAgyPath = Join-Path $repoRoot "templates/antigravity/README.md"
$readmePath = Join-Path $repoRoot "README.md"
$modoDeUsoPath = Join-Path $repoRoot "docs/modo-de-uso.md"

function Leer-Normalizado {
    param([string]$Ruta)
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "\r\n", "`n")
}

function Leer-Plantilla {
    return (Get-Content -Path $plantillaPath -Raw -Encoding UTF8 | ConvertFrom-Json)
}

# test-plan: agy-sin-deny/S01
Probar "S01 Plantilla sin bloqueos / Deny vacío" {
    $cfg = Leer-Plantilla
    Afirmar ($null -ne $cfg.permissions -and $null -ne $cfg.permissions.deny) "permissions.deny debe existir"
    $deny = @($cfg.permissions.deny | Where-Object { $_ })
    Afirmar ($deny.Count -eq 0) "permissions.deny debe tener 0 reglas, tiene $($deny.Count)"
}

# test-plan: agy-sin-deny/S02
Probar "S02 Plantilla sin bloqueos / Allowlist conservada" {
    $cfg = Leer-Plantilla
    $allow = @($cfg.permissions.allow | Where-Object { $_ })
    Afirmar ($allow -contains 'command(git status)') "allow debe contener command(git status)"
    $reglaOpenspec = 'command(regex:openspec[^;&|<>$\x60\r\n]*)'
    Afirmar ($allow -contains $reglaOpenspec) "allow debe contener $reglaOpenspec"
}

# test-plan: agy-sin-deny/S04
Probar "S04 Instalación documentada / Riesgo y vuelta atrás documentados" {
    $readmeAgy = Leer-Normalizado $readmeAgyPath
    Afirmar ($readmeAgy.Contains('`deny`: vacío (ADR 0011)')) "templates/antigravity/README.md debe contener '``deny``: vacío (ADR 0011)'"
    Afirmar ($readmeAgy.Contains('con `deny` vacío nada frena al Agente')) "templates/antigravity/README.md debe contener 'con ``deny`` vacío nada frena al Agente'"
    Afirmar ($readmeAgy.Contains('git show 63dbaaa:templates/antigravity/settings.json')) "templates/antigravity/README.md debe contener 'git show 63dbaaa:templates/antigravity/settings.json'"
    Afirmar (-not $readmeAgy.Contains('`{RUTA-DE-TU-USUARIO}` en `deny`')) "templates/antigravity/README.md no debe contener '``{RUTA-DE-TU-USUARIO}`` en ``deny``'"
}

# test-plan: agy-sin-deny/S05
Probar "S05 Instalación documentada / Guías sin la descripción vieja" {
    foreach ($ruta in @($readmePath, $modoDeUsoPath)) {
        $texto = Leer-Normalizado $ruta
        $nombre = Split-Path $ruta -Leaf
        Afirmar ($texto.Contains('`always-proceed` y `deny` vacío')) "$nombre debe contener '``always-proceed`` y ``deny`` vacío'"
        Afirmar (-not $texto.Contains('`deny` le bloquea')) "$nombre no debe contener '``deny`` le bloquea'"
    }
}

if ($script:HayFallas) { exit 1 }
