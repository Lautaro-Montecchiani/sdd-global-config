# tests/auto-compact-40.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$scriptInstalar = "$repoRoot/scripts/instalar.ps1"

function Ejecutar-Instalar {
    param(
        [string]$Argumentos = ""
    )
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "pwsh"
    $psi.Arguments = "-NoProfile -File `"$scriptInstalar`" $Argumentos"
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    return @{
        ExitCode = $proc.ExitCode
        Output = $stdout + $stderr
        Stdout = $stdout
        Stderr = $stderr
    }
}

function Limpiar-EntornoPrueba {
    if ($env:SDD_ENTORNO_USUARIO_ARCHIVO -and (Test-Path $env:SDD_ENTORNO_USUARIO_ARCHIVO)) {
        Remove-Item -LiteralPath $env:SDD_ENTORNO_USUARIO_ARCHIVO -Force -ErrorAction SilentlyContinue
    }
}

function Leer-EntornoPrueba {
    if (-not $env:SDD_ENTORNO_USUARIO_ARCHIVO -or -not (Test-Path $env:SDD_ENTORNO_USUARIO_ARCHIVO)) {
        return @{}
    }
    $raw = Get-Content -LiteralPath $env:SDD_ENTORNO_USUARIO_ARCHIVO -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($raw)) { return @{} }
    return ($raw | ConvertFrom-Json -AsHashtable)
}

# test-plan: claude-sin-auto-compact/S01
Probar "claude-sin-auto-compact/S01 Umbral definido en un solo lugar / Un unico lugar con el umbral" {
    $compactacionScript = "$repoRoot/scripts/compactacion.ps1"
    Afirmar (Test-Path $compactacionScript) "Debe existir scripts/compactacion.ps1"

    $archivos = @(Get-ChildItem -Path "$repoRoot/scripts", "$repoRoot/templates" -Recurse -File)
    $conUmbral = @()
    foreach ($f in $archivos) {
        $txt = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
        if ($txt -match '\$UmbralCompactacion\s*=\s*40\b' -or $txt -match 'CLAUDE_AUTOCOMPACT_PCT_OVERRIDE"\s*=\s*"40"' -or $txt -match 'AGY_CLI_AUTO_COMPACT_OVERRIDE"\s*=\s*"40%"') {
            $conUmbral += $f.FullName.Replace('\', '/')
        }
    }
    Afirmar ($conUmbral.Count -eq 1 -and $conUmbral[0].EndsWith("/scripts/compactacion.ps1")) "Solo scripts/compactacion.ps1 debe definir el umbral"

    . "$repoRoot/scripts/comun.ps1"
    . $compactacionScript
    Con-CarpetaTemporal { param($temp)
        New-Item -ItemType Directory -Path (Join-Path $temp ".gemini/antigravity-cli") -Force | Out-Null
        $esperadas = Obtener-CompactacionesEsperadas -Destino $temp
        $claude = $esperadas | Where-Object { $_.CLI -eq "claude" } | Select-Object -First 1
        $agy = $esperadas | Where-Object { $_.CLI -eq "agy" } | Select-Object -First 1
        Afirmar ($null -ne $claude -and $claude.ValorEnabled -eq $false) "ValorEnabled para Claude debe ser false"
        Afirmar (-not $claude.ContainsKey("ValorPct")) "Claude no debe incluir ValorPct"
        Afirmar ($null -ne $agy -and $agy.Valor -eq "40%") "Valor esperado para agy debe ser '40%'"
    }
}

# test-plan: claude-sin-auto-compact/S02
Probar "claude-sin-auto-compact/S02 Compactacion de Claude Code / Destino sin settings.json" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        $settingsPath = Join-Path $temp ".claude/settings.json"
        Afirmar (Test-Path $settingsPath) "Debe crearse .claude/settings.json"
        $json = Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
        Afirmar ($json["autoCompactEnabled"] -eq $false) "autoCompactEnabled debe ser false"
        $tieneUmbral = $json.ContainsKey("env") -and ($json["env"] -is [System.Collections.IDictionary]) -and $json["env"].ContainsKey("CLAUDE_AUTOCOMPACT_PCT_OVERRIDE")
        Afirmar (-not $tieneUmbral) "No debe tener env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE"
    }
}

# test-plan: claude-sin-auto-compact/S03
Probar "claude-sin-auto-compact/S03 Compactacion de Claude Code / Auto compact prendido por una instalacion anterior" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $claudeDir = Join-Path $temp ".claude"
        New-Item -ItemType Directory -Path $claudeDir -Force | Out-Null
        $settingsPath = Join-Path $claudeDir "settings.json"
        $inicial = [ordered]@{
            autoCompactEnabled = $true
            model = "modelo-ejemplo"
            permissions = @{
                allow = @("command(git status)")
            }
            env = @{
                CLAUDE_AUTOCOMPACT_PCT_OVERRIDE = "40"
                OTRA_VARIABLE = "valor-ejemplo"
            }
        } | ConvertTo-Json -Depth 5
        Set-Content -LiteralPath $settingsPath -Value $inicial -Encoding UTF8

        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        Afirmar ($res.Output -match "settings:\s*compactación Claude\s+distinta") "La fila debe mostrar distinta antes de escribir: $($res.Output)"

        $json = Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
        Afirmar ($json["autoCompactEnabled"] -eq $false) "autoCompactEnabled debe quedar en false"
        Afirmar (-not $json["env"].ContainsKey("CLAUDE_AUTOCOMPACT_PCT_OVERRIDE")) "CLAUDE_AUTOCOMPACT_PCT_OVERRIDE debe quitarse"
        Afirmar ($json["model"] -eq "modelo-ejemplo") "model no debe cambiar"
        Afirmar ($json["permissions"]["allow"][0] -eq "command(git status)") "permissions no debe cambiar"
        Afirmar ($json["env"]["OTRA_VARIABLE"] -eq "valor-ejemplo") "OTRA_VARIABLE en env no debe cambiar"
    }
}

# test-plan: claude-sin-auto-compact/S04
Probar "claude-sin-auto-compact/S04 Compactacion de Claude Code / Apagado con el umbral anterior" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $claudeDir = Join-Path $temp ".claude"
        New-Item -ItemType Directory -Path $claudeDir -Force | Out-Null
        $settingsPath = Join-Path $claudeDir "settings.json"
        $inicial = [ordered]@{
            autoCompactEnabled = $false
            env = @{
                CLAUDE_AUTOCOMPACT_PCT_OVERRIDE = "40"
            }
        } | ConvertTo-Json -Depth 5
        Set-Content -LiteralPath $settingsPath -Value $inicial -Encoding UTF8

        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        Afirmar ($res.Output -match "settings:\s*compactación Claude\s+distinta") "La fila debe mostrar distinta"

        $json = Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
        Afirmar ($json["autoCompactEnabled"] -eq $false) "autoCompactEnabled debe seguir en false"
        Afirmar (-not $json.ContainsKey("env")) "env debe quitarse al quedar vacio"
    }
}

# test-plan: claude-sin-auto-compact/S05
Probar "claude-sin-auto-compact/S05 Compactacion de Claude Code / Dato invalido: settings.json que no es JSON" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $claudeDir = Join-Path $temp ".claude"
        New-Item -ItemType Directory -Path $claudeDir -Force | Out-Null
        $settingsPath = Join-Path $claudeDir "settings.json"
        Set-Content -LiteralPath $settingsPath -Value '{ "model": ' -NoNewline -Encoding UTF8
        $bytesBefore = [System.IO.File]::ReadAllBytes($settingsPath)

        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        $bytesAfter = [System.IO.File]::ReadAllBytes($settingsPath)
        Afirmar (($bytesBefore -join ",") -eq ($bytesAfter -join ",")) "El archivo no debe modificarse"
        Afirmar ($res.Output -match "settings:\s*compactación Claude\s+json inválido") "La fila debe mostrar json inválido"
        Afirmar ($res.Output.Contains("Aviso: .claude/settings.json: json inválido, no se cambia")) "Debe mostrar el aviso esperado"
    }
}

# test-plan: claude-sin-auto-compact/S06
Probar "claude-sin-auto-compact/S06 Compactacion de Claude Code / Instalar dos veces" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $res1 = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res1.ExitCode -eq 0) "Primera corrida debe salir en 0"
        $settingsPath = Join-Path $temp ".claude/settings.json"
        $bytes1 = [System.IO.File]::ReadAllBytes($settingsPath)

        $res2 = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res2.ExitCode -eq 0) "Segunda corrida debe salir en 0"
        $bytes2 = [System.IO.File]::ReadAllBytes($settingsPath)

        Afirmar ($res2.Output -match "settings:\s*compactación Claude\s+igual") "Segunda corrida debe mostrar igual"
        Afirmar (($bytes1 -join ",") -eq ($bytes2 -join ",")) "settings.json no debe cambiar entre la primera y la segunda corrida"
    }
}

# test-plan: auto-compact-40/S07
Probar "auto-compact-40/S07 Compactacion de agy / agy sin la variable" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        New-Item -ItemType Directory -Path (Join-Path $temp ".gemini/antigravity-cli") -Force | Out-Null
        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        Afirmar ($res.Output -match "entorno:\s*compactación agy\s+falta") "La fila debe mostrar falta: $($res.Output)"
        $entorno = Leer-EntornoPrueba
        Afirmar ($entorno["AGY_CLI_AUTO_COMPACT_OVERRIDE"] -eq "40%") "La variable debe quedar en '40%'"
    }
}

# test-plan: auto-compact-40/S08
Probar "auto-compact-40/S08 Compactacion de agy / agy con otro valor" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        New-Item -ItemType Directory -Path (Join-Path $temp ".gemini/antigravity-cli") -Force | Out-Null
        $dirEnt = Split-Path $env:SDD_ENTORNO_USUARIO_ARCHIVO -Parent
        if (-not (Test-Path $dirEnt)) { New-Item -ItemType Directory -Path $dirEnt -Force | Out-Null }
        (@{ AGY_CLI_AUTO_COMPACT_OVERRIDE = "80%" } | ConvertTo-Json) | Set-Content -LiteralPath $env:SDD_ENTORNO_USUARIO_ARCHIVO -Encoding UTF8

        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        Afirmar ($res.Output -match "entorno:\s*compactación agy\s+distinta") "La fila debe mostrar distinta: $($res.Output)"
        $entorno = Leer-EntornoPrueba
        Afirmar ($entorno["AGY_CLI_AUTO_COMPACT_OVERRIDE"] -eq "40%") "La variable debe actualizarse a '40%'"
    }
}

# test-plan: auto-compact-40/S09
Probar "auto-compact-40/S09 Compactacion de agy / Maquina sin agy" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        Afirmar (-not ($res.Output -match "entorno:\s*compactación agy")) "No debe aparecer la fila de agy"
        $entorno = Leer-EntornoPrueba
        Afirmar (-not $entorno.ContainsKey("AGY_CLI_AUTO_COMPACT_OVERRIDE")) "No debe escribirse AGY_CLI_AUTO_COMPACT_OVERRIDE"
    }
}

# test-plan: claude-sin-auto-compact/S07
Probar "claude-sin-auto-compact/S07 Simular y Comprobar / Simular no escribe" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        New-Item -ItemType Directory -Path (Join-Path $temp ".gemini/antigravity-cli") -Force | Out-Null
        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault -Simular"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0: $($res.Output)"
        Afirmar ($res.Output -match "settings:\s*compactación Claude") "Simular debe mostrar fila de Claude"
        Afirmar ($res.Output -match "entorno:\s*compactación agy") "Simular debe mostrar fila de agy"
        Afirmar (-not (Test-Path (Join-Path $temp ".claude/settings.json"))) "Simular no debe crear .claude/settings.json"
        $entorno = Leer-EntornoPrueba
        Afirmar (-not $entorno.ContainsKey("AGY_CLI_AUTO_COMPACT_OVERRIDE")) "Simular no debe escribir AGY_CLI_AUTO_COMPACT_OVERRIDE"
    }
}

# test-plan: auto-compact-40/S11
Probar "auto-compact-40/S11 Compactacion de agy / Tests aislados del registro" {
    Limpiar-EntornoPrueba
    $tmpRoot = ([System.IO.Path]::GetTempPath()).TrimEnd('\', '/').ToLowerInvariant()
    $entFile = if ($env:SDD_ENTORNO_USUARIO_ARCHIVO) { $env:SDD_ENTORNO_USUARIO_ARCHIVO.ToLowerInvariant() } else { "" }
    Afirmar (-not [string]::IsNullOrWhiteSpace($entFile)) "SDD_ENTORNO_USUARIO_ARCHIVO debe estar definida"
    Afirmar ($entFile.StartsWith($tmpRoot)) "SDD_ENTORNO_USUARIO_ARCHIVO ($entFile) debe estar dentro de la carpeta temporal ($tmpRoot)"

    $antesReal = if ($IsWindows) { [Environment]::GetEnvironmentVariable("AGY_CLI_AUTO_COMPACT_OVERRIDE", "User") } else { $null }
    Con-CarpetaTemporal { param($temp)
        New-Item -ItemType Directory -Path (Join-Path $temp ".gemini/antigravity-cli") -Force | Out-Null
        $res = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "ExitCode debe ser 0"
    }
    if ($IsWindows) {
        $despuesReal = [Environment]::GetEnvironmentVariable("AGY_CLI_AUTO_COMPACT_OVERRIDE", "User")
        Afirmar ($antesReal -eq $despuesReal) "La variable de usuario real de Windows no debe cambiar"
    }
}

# test-plan: claude-sin-auto-compact/S08
Probar "claude-sin-auto-compact/S08 Simular y Comprobar / Comprobar con la compactacion prendida" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        $res1 = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res1.ExitCode -eq 0) "Instalacion previa debe salir en 0"

        $settingsPath = Join-Path $temp ".claude/settings.json"
        $json = Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
        $json["autoCompactEnabled"] = $true
        ($json | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath $settingsPath -Encoding UTF8

        $res2 = Ejecutar-Instalar "-Destino `"$temp`" -SinVault -Comprobar"
        Afirmar ($res2.ExitCode -eq 1) "Comprobar debe terminar en 1: $($res2.Output)"
        Afirmar ($res2.Output.Contains("settings: compactación Claude (distinta)")) "Comprobar debe nombrar settings: compactación Claude (distinta): $($res2.Output)"
    }
}

# test-plan: claude-sin-auto-compact/S09
Probar "claude-sin-auto-compact/S09 Simular y Comprobar / Comprobar con todo igual" {
    Limpiar-EntornoPrueba
    Con-CarpetaTemporal { param($temp)
        New-Item -ItemType Directory -Path (Join-Path $temp ".gemini/antigravity-cli") -Force | Out-Null
        $res1 = Ejecutar-Instalar "-Destino `"$temp`" -SinVault"
        Afirmar ($res1.ExitCode -eq 0) "Instalacion previa debe salir en 0"

        $res2 = Ejecutar-Instalar "-Destino `"$temp`" -SinVault -Comprobar"
        Afirmar ($res2.ExitCode -eq 0) "Comprobar debe terminar en 0: $($res2.Output)"
        Afirmar (-not $res2.Output.Contains("compactación Claude (")) "No debe listar compactación Claude como no sincronizada"
        Afirmar (-not $res2.Output.Contains("compactación agy (")) "No debe listar compactación agy como no sincronizada"
    }
}

# test-plan: claude-sin-auto-compact/S10
Probar "claude-sin-auto-compact/S10 La compactacion esta documentada / Guias con la compactacion" {
    $readme = Get-Content -LiteralPath "$repoRoot/README.md" -Raw -Encoding UTF8
    $modoUso = Get-Content -LiteralPath "$repoRoot/docs/modo-de-uso.md" -Raw -Encoding UTF8
    foreach ($guia in @(@{ Nombre = "README.md"; Texto = $readme }, @{ Nombre = "docs/modo-de-uso.md"; Texto = $modoUso })) {
        Afirmar ($guia.Texto.Contains("autoCompactEnabled: false")) "$($guia.Nombre) debe nombrar autoCompactEnabled: false"
        Afirmar ($guia.Texto.Contains("/clear")) "$($guia.Nombre) debe nombrar /clear"
        Afirmar ($guia.Texto.Contains("/compact")) "$($guia.Nombre) debe nombrar /compact"
        Afirmar ($guia.Texto.Contains("AGY_CLI_AUTO_COMPACT_OVERRIDE")) "$($guia.Nombre) debe nombrar AGY_CLI_AUTO_COMPACT_OVERRIDE"
        Afirmar ($guia.Texto -match "scripts[/\\]compactacion\.ps1") "$($guia.Nombre) debe nombrar scripts/compactacion.ps1"
        Afirmar (-not $guia.Texto.Contains("CLAUDE_AUTOCOMPACT_PCT_OVERRIDE")) "$($guia.Nombre) no debe decir que Claude Code queda al 40% con CLAUDE_AUTOCOMPACT_PCT_OVERRIDE"
        Afirmar ($guia.Texto -match "reiniciar.*Claude Code.*agy|reiniciar.*agy.*Claude Code") "$($guia.Nombre) debe indicar que hay que reiniciar Claude Code y agy"
    }
}

if ($script:HayFallas) { exit 1 } else { exit 0 }
