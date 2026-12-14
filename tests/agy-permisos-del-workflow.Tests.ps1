# tests/agy-permisos-del-workflow.Tests.ps1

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

# Simula Windows: la regla regex: tiene que cubrir la línea completa
function Cubre-Linea {
    param([string[]]$Reglas, [string]$Linea)
    foreach ($patron in (Obtener-PatronesRegex $Reglas)) {
        if ([regex]::IsMatch($Linea, '^(?:' + $patron + ')$')) { return $true }
    }
    return $false
}

# test-plan: agy-permisos-del-workflow/S01
Probar "S01 Baseline de permisos / Permisos replicados desde la plantilla" {
    $cfg = Leer-Plantilla
    Afirmar ($cfg.toolPermission -eq 'request-review') "toolPermission debe ser 'request-review', es '$($cfg.toolPermission)'"
    Afirmar ($cfg.agentMode -eq 'accept-edits') "agentMode debe ser 'accept-edits', es '$($cfg.agentMode)'"
    Afirmar ($cfg.artifactReviewPolicy -eq 'always-proceed') "artifactReviewPolicy debe ser 'always-proceed'"
    Afirmar ($cfg.allowNonWorkspaceAccess -eq $true) "allowNonWorkspaceAccess debe ser true"
}

# test-plan: agy-permisos-del-workflow/S02
Probar "S02 Baseline de permisos / Sin always-proceed en la plantilla" {
    $cfg = Leer-Plantilla
    Afirmar ($cfg.toolPermission -ne 'always-proceed') "toolPermission no debe ser 'always-proceed'"
}

# test-plan: agy-permisos-del-workflow/S03
Probar "S03 Allowlist base / Comandos del workflow permitidos" {
    $allow = Obtener-Lista (Leer-Plantilla) 'allow'
    foreach ($regla in @('command(git status)', 'command(git add)', 'command(git commit)', 'command(openspec)', 'command(npm test)')) {
        Afirmar ($allow -contains $regla) "allow debe contener $regla"
    }
    foreach ($linea in @(
        'git status --short',
        'git commit -m "feat: x" -m "Spec-ID: y"',
        'npx jest tests/a.test.js',
        'pwsh -NoProfile -File tests\ejecutar.ps1'
    )) {
        Afirmar (Cubre-Linea $allow $linea) "Alguna regla regex: de allow debe cubrir: $linea"
    }
    foreach ($linea in @(
        'git status; git push',
        'git status | Out-File x',
        'echo $(whoami)'
    )) {
        Afirmar (-not (Cubre-Linea $allow $linea)) "Ninguna regla regex: de allow debe cubrir: $linea"
    }
}

# test-plan: agy-permisos-del-workflow/S04
Probar "S04 Allowlist base / Sin shells en la allowlist" {
    $allow = Obtener-Lista (Leer-Plantilla) 'allow'
    foreach ($regla in @('command(powershell)', 'command(cmd\.exe)', 'command(cmd.exe)', 'command(pwsh)', 'command(bash)', 'command(sh)', 'command(*)')) {
        Afirmar (-not ($allow -contains $regla)) "allow no debe contener $regla"
    }
    foreach ($patron in (Obtener-PatronesRegex $allow)) {
        Afirmar (-not $patron.Contains('.*')) "La regla regex: de allow no debe contener '.*': $patron"
        Afirmar (-not ($patron -match '\([^)]* [^)]*\)')) "La regla regex: de allow no debe tener un espacio dentro de un grupo: $patron"
    }
}

# test-plan: agy-permisos-del-workflow/S05
Probar "S05 Allowlist base / Allowlist genérica" {
    $texto = Get-Content -Path $plantillaPath -Raw -Encoding UTF8
    foreach ($ruta in @('C:\Users', 'C:/Users', '/home/', 'com.termux')) {
        Afirmar (-not $texto.Contains($ruta)) "La plantilla no debe contener '$ruta'"
    }
}

# test-plan: agy-permisos-del-workflow/S08
Probar "S08 Instalación documentada / Actualizar una máquina que ya tiene settings.json" {
    $subseccion = 'Actualizar una máquina que ya tiene settings.json'
    $readmeAgy = Leer-Normalizado $readmeAgyPath
    Afirmar ($readmeAgy.Contains($subseccion)) "templates/antigravity/README.md debe tener '$subseccion'"
    foreach ($clave in @('permissions', 'toolPermission', 'agentMode')) {
        Afirmar ($readmeAgy.Contains($clave)) "templates/antigravity/README.md debe nombrar '$clave'"
    }
    $lineasAsk = @($readmeAgy -split "`n" | Where-Object { $_.Contains('command(*)') -and $_ -match '\bask\b' })
    Afirmar ($lineasAsk.Count -ge 1) "templates/antigravity/README.md debe advertir sobre 'command(*)' en 'ask' en una misma línea"
    foreach ($ruta in @($readmePath, $modoDeUsoPath)) {
        $texto = Leer-Normalizado $ruta
        Afirmar ($texto.Contains($subseccion)) "$(Split-Path $ruta -Leaf) debe nombrar '$subseccion'"
    }
}

# test-plan: agy-permisos-del-workflow/S09
Probar "S09 Instalación documentada / Comando de tests de un proyecto" {
    $readmeAgy = Leer-Normalizado $readmeAgyPath
    Afirmar ($readmeAgy.Contains('command(uv run pytest)')) "templates/antigravity/README.md debe contener 'command(uv run pytest)'"
    $regla = 'command(regex:uv run pytest[^;&|<>$\x60\r\n]*)'
    Afirmar ($readmeAgy.Contains($regla)) "templates/antigravity/README.md debe contener '$regla'"
}

# test-plan: agy-permisos-del-workflow/S10
Probar "S10 Comandos bloqueados / Push bloqueado" {
    $deny = Obtener-Lista (Leer-Plantilla) 'deny'
    Afirmar ($deny -contains 'command(git push)') "deny debe contener command(git push)"
    foreach ($linea in @('git push origin change/x', 'git push')) {
        Afirmar (Cubre-Linea $deny $linea) "Alguna regla regex: de deny debe cubrir: $linea"
    }
}

# test-plan: agy-permisos-del-workflow/S11
Probar "S11 Comandos bloqueados / Commits masivos bloqueados" {
    $deny = Obtener-Lista (Leer-Plantilla) 'deny'
    foreach ($linea in @('git add -A', 'git add .', 'git add --all', 'git commit -am x', 'git commit -m x -a')) {
        Afirmar (Cubre-Linea $deny $linea) "deny debe cubrir: $linea"
    }
    foreach ($linea in @('git add src/a.js', 'git commit -m "feat: algo"')) {
        Afirmar (-not (Cubre-Linea $deny $linea)) "deny no debe cubrir: $linea"
    }
}

# test-plan: agy-permisos-del-workflow/S12
Probar "S12 Comandos bloqueados / Deploys y credenciales bloqueados" {
    $deny = Obtener-Lista (Leer-Plantilla) 'deny'
    foreach ($linea in @('npx clasp push', 'clasp deploy', 'gh pr merge 3', 'Get-Content C:/x/.clasprc.json', 'cat .env')) {
        Afirmar (Cubre-Linea $deny $linea) "deny debe cubrir: $linea"
    }
    Afirmar (-not (Cubre-Linea $deny 'cat .env.example')) "deny no debe cubrir: cat .env.example"
    foreach ($regla in @(
        'read_file(.clasprc.json)',
        'read_file({RUTA-DE-TU-USUARIO}/.clasprc.json)',
        'read_file(.env)',
        'write_file(.claude/settings.json)',
        'write_file({RUTA-DE-TU-USUARIO}/.gemini/antigravity-cli/settings.json)'
    )) {
        Afirmar ($deny -contains $regla) "deny debe contener $regla"
    }
}

# test-plan: agy-permisos-del-workflow/S13
Probar "S13 Comandos bloqueados / Sin pregunta universal" {
    $ask = Obtener-Lista (Leer-Plantilla) 'ask'
    Afirmar (-not ($ask -contains 'command(*)')) "ask no debe contener command(*)"
}

if ($script:HayFallas) { exit 1 }
