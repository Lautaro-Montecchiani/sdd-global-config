# tests/agy-always-proceed.Tests.ps1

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

# test-plan: agy-always-proceed/S01
Probar "S01 Baseline de permisos sin preguntas / Permisos replicados desde la plantilla" {
    $cfg = Leer-Plantilla
    Afirmar ($cfg.toolPermission -eq 'always-proceed') "toolPermission debe ser 'always-proceed', es '$($cfg.toolPermission)'"
    Afirmar ($cfg.agentMode -eq 'accept-edits') "agentMode debe ser 'accept-edits', es '$($cfg.agentMode)'"
    Afirmar ($cfg.artifactReviewPolicy -eq 'always-proceed') "artifactReviewPolicy debe ser 'always-proceed'"
    Afirmar ($cfg.allowNonWorkspaceAccess -eq $true) "allowNonWorkspaceAccess debe ser true"
}

# test-plan: agy-always-proceed/S02
Probar "S02 Baseline de permisos sin preguntas / Sin preguntas en la plantilla" {
    $cfg = Leer-Plantilla
    Afirmar ($cfg.toolPermission -ne 'request-review' -and $cfg.toolPermission -ne 'strict') "toolPermission no debe ser 'request-review' ni 'strict', es '$($cfg.toolPermission)'"
    Afirmar ($null -ne $cfg.permissions -and $null -ne $cfg.permissions.ask) "permissions.ask debe existir"
    $ask = @($cfg.permissions.ask | Where-Object { $_ })
    Afirmar ($ask.Count -eq 0) "permissions.ask debe tener 0 reglas, tiene $($ask.Count)"
}

# test-plan: agy-always-proceed/S05
Probar "S05 Instalación documentada / Guías sin la descripción vieja" {
    foreach ($ruta in @($readmePath, $modoDeUsoPath)) {
        $texto = Leer-Normalizado $ruta
        $nombre = Split-Path $ruta -Leaf
        Afirmar ($texto.Contains('always-proceed')) "$nombre debe contener 'always-proceed'"
        Afirmar (-not $texto.Contains('corre solo la lectura')) "$nombre no debe contener 'corre solo la lectura'"
    }
}

if ($script:HayFallas) { exit 1 }
