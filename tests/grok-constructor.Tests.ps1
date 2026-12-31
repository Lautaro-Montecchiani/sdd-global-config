# tests/grok-constructor.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
. "$repoRoot/scripts/comun.ps1"

function Ejecutar-ScriptPwsh {
    param(
        [string]$ScriptPath,
        [string[]]$Argumentos = @()
    )
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "pwsh"
    $psi.ArgumentList.Add("-NoProfile")
    $psi.ArgumentList.Add("-File")
    $psi.ArgumentList.Add($ScriptPath)
    foreach ($a in $Argumentos) {
        $psi.ArgumentList.Add($a)
    }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $psi.StandardErrorEncoding = [System.Text.UTF8Encoding]::new($false)
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    return @{
        ExitCode = $proc.ExitCode
        Output = ($stdout + "`n" + $stderr).Trim()
    }
}

function Separar-FrontmatterYCuerpo {
    param([string]$Texto)
    $norm = ($Texto -replace "`r`n", "`n")
    if ($norm -match "(?s)\A---\n(.*?)\n---\n(.*)\z") {
        return @{ Frontmatter = $Matches[1]; Cuerpo = $Matches[2] }
    }
    return @{ Frontmatter = ""; Cuerpo = $norm }
}

function Copiar-RepoTemporal {
    param([string]$Dest)
    foreach ($dir in @("scripts", "templates", "skills", ".claude")) {
        $src = Join-Path $repoRoot $dir
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination (Join-Path $Dest $dir) -Recurse -Force
        }
    }
}

# test-plan: grok-constructor/S01
Probar "S01 Agente generado / Mismo cuerpo en los tres y Herramientas de cada agente" {
    $claudeAg = Join-Path $repoRoot ".claude/agents/constructor.md"
    $agyAg = Join-Path $repoRoot "templates/antigravity/agents/constructor.md"
    $grokAg = Join-Path $repoRoot "templates/grok/agents/constructor.md"
    Afirmar (Test-Path $claudeAg) "Debe existir .claude/agents/constructor.md"
    Afirmar (Test-Path $agyAg) "Debe existir templates/antigravity/agents/constructor.md"
    Afirmar (Test-Path $grokAg) "Debe existir templates/grok/agents/constructor.md"

    $c = Separar-FrontmatterYCuerpo (Get-Content -Path $claudeAg -Raw -Encoding UTF8)
    $a = Separar-FrontmatterYCuerpo (Get-Content -Path $agyAg -Raw -Encoding UTF8)
    $g = Separar-FrontmatterYCuerpo (Get-Content -Path $grokAg -Raw -Encoding UTF8)

    Afirmar ($c.Cuerpo -eq $a.Cuerpo -and $c.Cuerpo -eq $g.Cuerpo) "Los tres agentes deben compartir exactamente el mismo cuerpo"
    Afirmar ($g.Cuerpo -match "(?i)contrato del constructor") "Debe incluir el contrato"
    Afirmar ($g.Cuerpo -match "8\. \*\*Respetar la arquitectura:\*\*") "Debe incluir las 8 reglas"
    Afirmar ($g.Cuerpo -match "(?i)## Handoff ODD") "Debe incluir el handoff ODD"

    $clavesGrok = @($g.Frontmatter -split "`n" | Where-Object { $_ -match "^([A-Za-z0-9_-]+):" } | ForEach-Object { $Matches[1] })
    Afirmar ($clavesGrok.Count -eq 2 -and ($clavesGrok -contains "name") -and ($clavesGrok -contains "description")) "Frontmatter de Grok debe tener solo name y description"
}

# test-plan: grok-constructor/S02
Probar "S02 Agente generado / Edición a mano detectada" {
    Con-CarpetaTemporal {
        param($dir)
        Copiar-RepoTemporal -Dest $dir
        $grokAg = Join-Path $dir "templates/grok/agents/constructor.md"
        Add-Content -Path $grokAg -Value "`n<!-- editado a mano -->" -Encoding UTF8
        $res = Ejecutar-ScriptPwsh -ScriptPath (Join-Path $dir "scripts/generar-plantillas.ps1") -Argumentos @("-Comprobar")
        Afirmar ($res.ExitCode -ne 0) "-Comprobar debe fallar si se editó a mano templates/grok/agents/constructor.md"
        Afirmar ($res.Output -match "templates[/\\]grok[/\\]agents[/\\]constructor\.md") "Debe nombrar templates/grok/agents/constructor.md"
    }
}

# test-plan: grok-constructor/S03
Probar "S03 Instalación / Máquina con Grok, sin Antigravity ni Grok, y Agente propio" {
    Con-CarpetaTemporal {
        param($dir)
        $instalar = Join-Path $repoRoot "scripts/instalar.ps1"
        $plantillaGrok = Join-Path $repoRoot "templates/grok/agents/constructor.md"

        # 1. Máquina con Grok y sin Antigravity
        $dest1 = Join-Path $dir "dest1"
        $vault1 = Join-Path $dir "vault1"
        $grokDir1 = Join-Path $dest1 ".grok"
        New-Item -ItemType Directory -Path $grokDir1,$vault1 -Force | Out-Null
        $configToml = Join-Path $grokDir1 "config.toml"
        [System.IO.File]::WriteAllText($configToml, "model = 'grok-4.7'`n", [System.Text.UTF8Encoding]::new($false))

        $res1 = Ejecutar-ScriptPwsh -ScriptPath $instalar -Argumentos @("-Destino", $dest1, "-Vault", $vault1)
        Afirmar ($res1.ExitCode -eq 0) "instalar.ps1 debe terminar con 0 (obtuvo $($res1.ExitCode)): $($res1.Output)"
        $destGrokAg = Join-Path $dest1 ".grok/agents/constructor.md"
        Afirmar (Test-Path $destGrokAg) "Debe instalarse .grok/agents/constructor.md"
        Afirmar ((Obtener-HashNormalizado (Get-Content -Path $destGrokAg -Raw -Encoding UTF8)) -eq (Obtener-HashNormalizado (Get-Content -Path $plantillaGrok -Raw -Encoding UTF8))) "El agente instalado debe ser igual al del repo"
        Afirmar ((Get-Content -Path $configToml -Raw -Encoding UTF8) -eq "model = 'grok-4.7'`n") "config.toml propio no debe cambiar"
        Afirmar (-not (Test-Path (Join-Path $dest1 ".gemini"))) "No debe crear .gemini"

        $manifiesto = Join-Path $dest1 ".claude/.sdd-global-config.json"
        Afirmar (Test-Path $manifiesto) "Debe existir el manifiesto"
        $manTxt = Get-Content -Path $manifiesto -Raw -Encoding UTF8
        Afirmar ($manTxt -match "\.grok/agents/constructor\.md") "El manifiesto debe incluir .grok/agents/constructor.md"

        # 2. Máquina sin Antigravity ni Grok
        $dest2 = Join-Path $dir "dest2"
        $vault2 = Join-Path $dir "vault2"
        New-Item -ItemType Directory -Path $dest2,$vault2 -Force | Out-Null
        $res2 = Ejecutar-ScriptPwsh -ScriptPath $instalar -Argumentos @("-Destino", $dest2, "-Vault", $vault2)
        Afirmar ($res2.ExitCode -eq 0) "instalar.ps1 sin .gemini ni .grok debe terminar con 0"
        Afirmar (-not (Test-Path (Join-Path $dest2 ".gemini"))) "No debe crear .gemini"
        Afirmar (-not (Test-Path (Join-Path $dest2 ".grok"))) "No debe crear .grok"

        # 3. Agente propio con el mismo nombre en .grok
        $dest3 = Join-Path $dir "dest3"
        $vault3 = Join-Path $dir "vault3"
        $agDir3 = Join-Path $dest3 ".grok/agents"
        New-Item -ItemType Directory -Path $agDir3,$vault3 -Force | Out-Null
        $propioAg = Join-Path $agDir3 "constructor.md"
        [System.IO.File]::WriteAllText($propioAg, "agente propio`n", [System.Text.UTF8Encoding]::new($false))
        $res3 = Ejecutar-ScriptPwsh -ScriptPath $instalar -Argumentos @("-Destino", $dest3, "-Vault", $vault3)
        Afirmar ($res3.ExitCode -ne 0) "Debe frenar si hay un agente propio en .grok"
        Afirmar ($res3.Output -match "con cambios locales") "Debe informar 'con cambios locales'"
        Afirmar ((Get-Content -Path $propioAg -Raw -Encoding UTF8) -eq "agente propio`n") "No debe sobrescribir el agente propio sin -Forzar"
    }
}

# test-plan: grok-constructor/S11
Probar "S11 Controles / Sin sesión en grok; Elección / Grok como constructor" {
    $skillApply = Get-Content -Path (Join-Path $repoRoot "skills/openspec-apply-change/SKILL.md") -Raw -Encoding UTF8
    $skillOdd = Get-Content -Path (Join-Path $repoRoot "skills/odd-change/SKILL.md") -Raw -Encoding UTF8
    $claudeMd = Get-Content -Path (Join-Path $repoRoot ".claude/CLAUDE.md") -Raw -Encoding UTF8

    Afirmar ($skillApply -match "agy\|claude\|grok") "openspec-apply-change debe aceptar --con agy|claude|grok"
    Afirmar ($skillApply -match "grok --version") "openspec-apply-change debe controlar grok --version"
    Afirmar ($skillApply -match "grok models") "openspec-apply-change debe controlar grok models"
    Afirmar ($skillApply -match "lanzar-grok\.ps1") "openspec-apply-change debe lanzar con scripts/lanzar-grok.ps1"
    Afirmar ($skillApply -match "grok login") "openspec-apply-change debe indicar que grok login lo corre el usuario"
    Afirmar ($skillOdd -match "agy\|claude\|grok") "odd-change debe aceptar --con agy|claude|grok"
    Afirmar ($claudeMd -match "agy\|claude\|grok") ".claude/CLAUDE.md debe listar --con agy|claude|grok"
}

# test-plan: grok-constructor/S12
Probar "S12 Sin reemplazo / Agente sin instalar y Dato inválido: constructor o modelo desconocido" {
    $skillApply = Get-Content -Path (Join-Path $repoRoot "skills/openspec-apply-change/SKILL.md") -Raw -Encoding UTF8
    Afirmar ($skillApply -match "lanzar-grok\.ps1" -and $skillApply -match "instalar\.ps1") "Debe pedir instalar.ps1 si lanzar-grok.ps1 falla por rol"
    Afirmar ($skillApply -match "agy\|claude\|grok" -and $skillApply -match "no lanza otro constructor") "Debe nombrar valores válidos y no reemplazar el constructor"
}

# test-plan: grok-constructor/S13
Probar "S13 Una carpeta por agente / Estructura y README; Matriz / Grok con su agente" {
    $grokReadmePath = Join-Path $repoRoot "templates/grok/README.md"
    $matrizPath = Join-Path $repoRoot "templates/README.md"
    Afirmar (Test-Path $grokReadmePath) "Debe existir templates/grok/README.md"

    $grokReadme = Get-Content -Path $grokReadmePath -Raw -Encoding UTF8
    Afirmar ($grokReadme -match "~/.grok/agents/constructor\.md") "templates/grok/README.md debe indicar destino ~/.grok/agents/constructor.md"

    $matriz = Get-Content -Path $matrizPath -Raw -Encoding UTF8
    Afirmar ($matriz -match "grok/") "templates/README.md debe listar la carpeta grok/"
    Afirmar ($matriz -match "\|\s*Grok\s*\|") "La matriz debe tener fila Grok"
    Afirmar ($matriz -match "grok/agents/constructor\.md" -and $matriz -match "comun/AGENTS\.md") "La fila de Grok debe nombrar su agente y AGENTS.md"
}

# test-plan: grok-constructor/S14
Probar "S14 Matriz / Aviso de privacidad de Grok; guías con --con agy|claude|grok" {
    $grokReadme = Get-Content -Path (Join-Path $repoRoot "templates/grok/README.md") -Raw -Encoding UTF8
    $readme = Get-Content -Path (Join-Path $repoRoot "README.md") -Raw -Encoding UTF8
    $modoUso = Get-Content -Path (Join-Path $repoRoot "docs/modo-de-uso.md") -Raw -Encoding UTF8

    Afirmar ($grokReadme -match "/privacy" -and $grokReadme -match "(?i)autorizaci[óo]n") "templates/grok/README.md debe avisar sobre /privacy y autorización"
    Afirmar ($readme -match "--con agy\|claude\|grok" -and $readme -match "templates/grok/README\.md") "README.md debe documentar --con agy|claude|grok y enlazar a templates/grok/README.md"
    Afirmar ($modoUso -match "--con agy\|claude\|grok" -and $modoUso -match "templates/grok/README\.md") "docs/modo-de-uso.md debe documentar --con agy|claude|grok y enlazar a templates/grok/README.md"
}

# test-plan: grok-constructor/S15
Probar "S15 Huella / Fuentes de la huella (agente de Grok)" {
    Con-CarpetaTemporal {
        param($dir)
        Copiar-RepoTemporal -Dest $dir
        $h1 = Obtener-HuellaInstalacion -RepoRoot $dir
        $grokAg = Join-Path $dir "templates/grok/agents/constructor.md"
        Add-Content -Path $grokAg -Value "`n<!-- cambio -->" -Encoding UTF8
        $h2 = Obtener-HuellaInstalacion -RepoRoot $dir
        Afirmar ($h1 -ne $h2) "Cambiar templates/grok/agents/constructor.md debe cambiar la huella ($h1 vs $h2)"
    }
}

if ($script:HayFallas) { exit 1 }
exit 0
