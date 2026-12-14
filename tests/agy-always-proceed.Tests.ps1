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

function Obtener-Lista {
    param($Config, [string]$Nombre)
    if ($null -eq $Config.permissions) { return @() }
    $lista = $Config.permissions.$Nombre
    if ($null -eq $lista) { return @() }
    return @($lista | Where-Object { $_ })
}

function Obtener-PatronesRegex {
    param([string[]]$Reglas)
    $patrones = @()
    foreach ($regla in $Reglas) {
        $m = [regex]::Match($regla, '^command\(regex:(.*)\)$')
        if ($m.Success) { $patrones += $m.Groups[1].Value }
    }
    return $patrones
}

function Cubre-Linea {
    param([string[]]$Reglas, [string]$Linea)
    foreach ($patron in (Obtener-PatronesRegex $Reglas)) {
        if ([regex]::IsMatch($Linea, '^(?:' + $patron + ')$')) { return $true }
    }
    return $false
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

# test-plan: agy-always-proceed/S03
Probar "S03 Comandos bloqueados / Push con rodeos bloqueado" {
    $deny = Obtener-Lista (Leer-Plantilla) 'deny'
    foreach ($linea in @(
        'git -C C:/x/repo push origin main',
        'git -C "C:/mis proyectos/repo" push',
        'bash -c "git push"',
        'pwsh -Command "git push origin x"',
        'cmd.exe /c git push'
    )) {
        Afirmar (Cubre-Linea $deny $linea) "Alguna regla regex: de deny debe cubrir: $linea"
    }
    foreach ($linea in @(
        'git -C C:/x/repo status',
        'git commit -m "feat: push de la barra"',
        'pwsh -NoProfile -File tests/ejecutar.ps1'
    )) {
        Afirmar (-not (Cubre-Linea $deny $linea)) "Ninguna regla regex: de deny debe cubrir: $linea"
    }
}

# test-plan: agy-always-proceed/S04
Probar "S04 Instalación documentada / Riesgo y vuelta atrás documentados" {
    $readmeAgy = Leer-Normalizado $readmeAgyPath
    Afirmar ($readmeAgy.Contains('always-proceed')) "templates/antigravity/README.md debe contener 'always-proceed'"
    Afirmar ($readmeAgy.Contains('request-review')) "templates/antigravity/README.md debe contener 'request-review'"
    $lineas = @($readmeAgy -split "`n" | Where-Object { $_.Contains('deny') -and $_.Contains('esquiv') })
    Afirmar ($lineas.Count -ge 1) "templates/antigravity/README.md debe tener una línea que contenga 'deny' y 'esquiv'"
    Afirmar ($readmeAgy.Contains('cambiá solo `toolPermission` a `request-review`')) "templates/antigravity/README.md debe contener 'cambiá solo ``toolPermission`` a ``request-review``'"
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
