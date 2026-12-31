# tests/lanzar-grok.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$scriptLanzar = Join-Path $repoRoot "scripts/lanzar-grok.ps1"
$plantillaGrok = Join-Path $repoRoot "templates/grok/agents/constructor.md"

function Nueva-GrokFalso {
    param(
        [string]$Dir,
        [string]$Modo = "ok",
        [int]$CodigoSalida = 0,
        [string]$SalidaJson = '{"type":"result","is_error":false,"result":"ok"}'
    )
    $scriptFalso = Join-Path $Dir "grok-falso.ps1"
    $registroArgs = Join-Path $Dir "registro.json"
    $marcaLlamado = Join-Path $Dir "llamado.txt"
    $pidHijo = Join-Path $Dir "hijo.pid"

    $contenido = @"
Set-Content -Path '$($marcaLlamado -replace "'","''")' -Value 'SI' -Encoding UTF8
`$datos = [ordered]@{
    Args = @(`$args)
    GROK_AGENT = `$env:GROK_AGENT
    GROK_CLAUDE_AGENTS_ENABLED = `$env:GROK_CLAUDE_AGENTS_ENABLED
    GROK_CLAUDE_HOOKS_ENABLED = `$env:GROK_CLAUDE_HOOKS_ENABLED
    GROK_CLAUDE_MCPS_ENABLED = `$env:GROK_CLAUDE_MCPS_ENABLED
    GROK_CLAUDE_RULES_ENABLED = `$env:GROK_CLAUDE_RULES_ENABLED
    GROK_CLAUDE_SKILLS_ENABLED = `$env:GROK_CLAUDE_SKILLS_ENABLED
    GROK_CURSOR_AGENTS_ENABLED = `$env:GROK_CURSOR_AGENTS_ENABLED
    GROK_CURSOR_HOOKS_ENABLED = `$env:GROK_CURSOR_HOOKS_ENABLED
    GROK_CURSOR_MCPS_ENABLED = `$env:GROK_CURSOR_MCPS_ENABLED
    GROK_CURSOR_RULES_ENABLED = `$env:GROK_CURSOR_RULES_ENABLED
    GROK_CURSOR_SKILLS_ENABLED = `$env:GROK_CURSOR_SKILLS_ENABLED
    Cwd = (Get-Location).Path
}
`$datos | ConvertTo-Json -Depth 5 | Set-Content -Path '$($registroArgs -replace "'","''")' -Encoding UTF8
if ('$Modo' -eq 'dormir') {
    `$psiHijo = [System.Diagnostics.ProcessStartInfo]::new()
    `$psiHijo.FileName = 'pwsh'
    `$psiHijo.ArgumentList.Add('-NoProfile')
    `$psiHijo.ArgumentList.Add('-Command')
    `$psiHijo.ArgumentList.Add('Start-Sleep -Seconds 30')
    `$psiHijo.UseShellExecute = `$false
    `$psiHijo.CreateNoWindow = `$true
    `$psiHijo.RedirectStandardOutput = `$true
    `$psiHijo.RedirectStandardError = `$true
    `$sub = [System.Diagnostics.Process]::Start(`$psiHijo)
    Set-Content -Path '$($pidHijo -replace "'","''")' -Value `$sub.Id -Encoding UTF8
    Start-Sleep -Seconds 30
}
Write-Output '$($SalidaJson -replace "'","''")'
exit $CodigoSalida
"@
    [System.IO.File]::WriteAllText($scriptFalso, $contenido, [System.Text.UTF8Encoding]::new($false))
    return @{
        Script = $scriptFalso
        Registro = $registroArgs
        Marca = $marcaLlamado
        PidHijo = $pidHijo
    }
}

function Ejecutar-LanzarGrok {
    param(
        [string[]]$Argumentos,
        [string]$GrokHome
    )
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "pwsh"
    $psi.ArgumentList.Add("-NoProfile")
    $psi.ArgumentList.Add("-File")
    $psi.ArgumentList.Add($scriptLanzar)
    foreach ($a in $Argumentos) {
        $psi.ArgumentList.Add($a)
    }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $psi.StandardErrorEncoding = [System.Text.UTF8Encoding]::new($false)
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    if ($GrokHome) {
        $psi.EnvironmentVariables["GROK_HOME"] = $GrokHome
    }
    $proc = [System.Diagnostics.Process]::Start($psi)
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    $proc.WaitForExit()
    $null = [System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 1000)
    $stdout = if ($outTask.IsCompletedSuccessfully) { $outTask.Result } else { "" }
    $stderr = if ($errTask.IsCompletedSuccessfully) { $errTask.Result } else { "" }
    return @{
        ExitCode = $proc.ExitCode
        Stdout = $stdout
        Stderr = $stderr
        Output = ($stdout + "`n" + $stderr).Trim()
    }
}

function Preparar-ProyectoYRol {
    param(
        [string]$Dir,
        [string]$Nombre = "saludo",
        [switch]$Odd
    )
    $grokHome = Join-Path $Dir "grok-home"
    $agDir = Join-Path $grokHome "agents"
    New-Item -ItemType Directory -Path $agDir -Force | Out-Null
    Afirmar (Test-Path $plantillaGrok) "Falta plantilla templates/grok/agents/constructor.md"
    Copy-Item -Path $plantillaGrok -Destination (Join-Path $agDir "constructor.md") -Force

    $proy = Join-Path $Dir "proy"
    if ($Odd) {
        $oddDir = Join-Path $proy "docs/odd"
        New-Item -ItemType Directory -Path $oddDir -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $oddDir "$Nombre.md"), "# ODD $Nombre`n", [System.Text.UTF8Encoding]::new($false))
    } else {
        $chgDir = Join-Path $proy "openspec/changes/$Nombre"
        New-Item -ItemType Directory -Path $chgDir -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $chgDir "tasks.md"), "- [ ] 1.1 Tarea`n", [System.Text.UTF8Encoding]::new($false))
    }
    return @{
        GrokHome = $grokHome
        Proyecto = $proy
    }
}

# test-plan: grok-constructor/S04
Probar "S04 Lanzamiento / Rol instalado" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "saludo"
        $falso = Nueva-GrokFalso -Dir $dir -CodigoSalida 7

        $prevAgent = $env:GROK_AGENT
        $prevClaude = $env:GROK_CLAUDE_SKILLS_ENABLED
        $env:GROK_AGENT = "previo"
        $env:GROK_CLAUDE_SKILLS_ENABLED = "true"
        try {
            $res = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @(
                "-Nombre", "saludo",
                "-Proyecto", $env.Proyecto,
                "-Grok", $falso.Script
            )
            Afirmar ($res.ExitCode -eq 7) "Debe devolver el código de salida de grok (esperado 7, obtuvo $($res.ExitCode)): $($res.Output)"
            Afirmar ($env:GROK_AGENT -eq "previo") "No debe cambiar GROK_AGENT del proceso que llama"
            Afirmar ($env:GROK_CLAUDE_SKILLS_ENABLED -eq "true") "No debe cambiar GROK_CLAUDE_SKILLS_ENABLED del proceso que llama"

            Afirmar (Test-Path $falso.Registro) "Debe haberse ejecutado grok falso"
            $reg = Get-Content -Path $falso.Registro -Raw -Encoding UTF8 | ConvertFrom-Json
            Afirmar ($reg.GROK_AGENT -eq "constructor") "GROK_AGENT del hijo debe ser constructor"
            foreach ($k in @("AGENTS", "HOOKS", "MCPS", "RULES", "SKILLS")) {
                $prop = "GROK_CLAUDE_${k}_ENABLED"
                Afirmar ($reg.$prop -eq "false") "$prop debe ser false"
            }
            foreach ($k in @("AGENTS", "HOOKS", "MCPS", "SKILLS")) {
                $prop = "GROK_CURSOR_${k}_ENABLED"
                Afirmar ($reg.$prop -eq "false") "$prop debe ser false"
            }
            Afirmar ($reg.GROK_CURSOR_RULES_ENABLED -ne "false") "GROK_CURSOR_RULES_ENABLED no debe forzarse a false"

            $argsList = @($reg.Args)
            Afirmar ($argsList -contains "-p") "Debe pasar -p"
            $idxP = [Array]::IndexOf($argsList, "-p")
            Afirmar ($idxP -ge 0 -and ($idxP + 1) -lt $argsList.Count) "Debe pasar encargo después de -p"
            $encargo = $argsList[$idxP + 1]
            Afirmar ($encargo -match "saludo" -and $encargo -match "openspec/changes/saludo/") "El encargo debe nombrar el change saludo"
            Afirmar ($argsList -contains "--always-approve") "Debe pasar --always-approve"
            Afirmar ($argsList -contains "--no-subagents") "Debe pasar --no-subagents"
            Afirmar ($argsList -contains "--no-memory") "Debe pasar --no-memory"
            Afirmar ($argsList -contains "--output-format") "Debe pasar --output-format"
            Afirmar ($argsList -contains "json") "Debe pasar json"
            Afirmar (-not ($argsList -contains "--model")) "Sin modelo pedido no debe pasar --model"
        } finally {
            $env:GROK_AGENT = $prevAgent
            $env:GROK_CLAUDE_SKILLS_ENABLED = $prevClaude
        }
    }
}

# test-plan: grok-constructor/S05
Probar "S05 Lanzamiento / Falta el agente o está modificado" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "saludo"
        $falso = Nueva-GrokFalso -Dir $dir

        # Caso 1: falta el agente
        $agPath = Join-Path $env.GrokHome "agents/constructor.md"
        Remove-Item -Path $agPath -Force
        $res1 = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @("-Nombre", "saludo", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script)
        Afirmar ($res1.ExitCode -eq 2) "Si falta el agente debe salir con 2 (obtuvo $($res1.ExitCode))"
        Afirmar ($res1.Output -match "instalar\.ps1") "Debe pedir correr scripts/instalar.ps1"
        Afirmar (-not (Test-Path $falso.Marca)) "No debe lanzar a grok si falta el agente"

        # Caso 2: agente modificado
        [System.IO.File]::WriteAllText($agPath, "modificado`n", [System.Text.UTF8Encoding]::new($false))
        $res2 = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @("-Nombre", "saludo", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script)
        Afirmar ($res2.ExitCode -eq 2) "Si el agente difiere debe salir con 2 (obtuvo $($res2.ExitCode))"
        Afirmar ($res2.Output -match "instalar\.ps1") "Debe pedir correr scripts/instalar.ps1"
        Afirmar (-not (Test-Path $falso.Marca)) "No debe lanzar a grok si el agente difiere"
    }
}

# test-plan: grok-constructor/S06
Probar "S06 Lanzamiento / Agente del proyecto que tapa al instalado" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "saludo"
        $falso = Nueva-GrokFalso -Dir $dir

        $localAgDir = Join-Path $env.Proyecto ".grok/agents"
        New-Item -ItemType Directory -Path $localAgDir -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $localAgDir "constructor.md"), "local`n", [System.Text.UTF8Encoding]::new($false))

        $res = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @("-Nombre", "saludo", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script)
        Afirmar ($res.ExitCode -eq 2) "Debe salir con 2 si el proyecto tiene .grok/agents/constructor.md (obtuvo $($res.ExitCode))"
        Afirmar ($res.Output -match "\.grok[/\\]agents[/\\]constructor\.md") "Debe nombrar .grok/agents/constructor.md"
        Afirmar (-not (Test-Path $falso.Marca)) "No debe lanzar a grok si está tapado"
    }
}

# test-plan: grok-constructor/S07
Probar "S07 Lanzamiento / Modelo, ODD y tareas del usuario" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "mi-odd" -Odd
        $falso = Nueva-GrokFalso -Dir $dir

        $res = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @(
            "-Nombre", "mi-odd",
            "-Odd",
            "-Modelo", "grok-4.7",
            "-Tareas", "1.1, 2.3",
            "-Proyecto", $env.Proyecto,
            "-Grok", $falso.Script
        )
        Afirmar ($res.ExitCode -eq 0) "Debe salir con 0 (obtuvo $($res.ExitCode)): $($res.Output)"
        $reg = Get-Content -Path $falso.Registro -Raw -Encoding UTF8 | ConvertFrom-Json
        $argsList = @($reg.Args)
        $idxM = [Array]::IndexOf($argsList, "--model")
        Afirmar ($idxM -ge 0 -and $argsList[$idxM + 1] -eq "grok-4.7") "Debe pasar --model grok-4.7"
        $idxP = [Array]::IndexOf($argsList, "-p")
        $encargo = $argsList[$idxP + 1]
        Afirmar ($encargo -match "docs/odd/mi-odd\.md" -and $encargo -match "Handoff ODD") "El encargo ODD debe nombrar docs/odd/mi-odd.md y Handoff ODD"
        Afirmar ($encargo -match "1\.1, 2\.3") "El encargo debe incluir los IDs de tareas del usuario"
    }
}

# test-plan: grok-constructor/S08
Probar "S08 Lanzamiento / Corte por tiempo" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "saludo"
        $falso = Nueva-GrokFalso -Dir $dir -Modo "dormir"

        $res = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @(
            "-Nombre", "saludo",
            "-Minutos", "0.05",
            "-Proyecto", $env.Proyecto,
            "-Grok", $falso.Script
        )
        Afirmar ($res.ExitCode -eq 3) "Corte por tiempo debe salir con 3 (obtuvo $($res.ExitCode)): $($res.Output)"
        Afirmar (Test-Path $falso.PidHijo) "Debe haberse guardado el PID del proceso hijo ($($falso.PidHijo))"
        $pidTxt = if (Test-Path $falso.PidHijo) { (Get-Content -Path $falso.PidHijo -Raw).Trim() } else { "" }
        Afirmar ($pidTxt -match "^\d+$") "El archivo de PID del hijo debe tener un PID válido (obtuvo '$pidTxt')"
        if ($pidTxt -match "^\d+$") {
            Start-Sleep -Milliseconds 300
            $vivo = Get-Process -Id ([int]$pidTxt) -ErrorAction SilentlyContinue
            Afirmar ($null -eq $vivo) "El proceso hijo ($pidTxt) también debe haber terminado"
            if ($null -ne $vivo) {
                Stop-Process -Id ([int]$pidTxt) -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

# test-plan: grok-constructor/S09
Probar "S09 Lanzamiento / Error informado con código 0" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "saludo"
        $falso = Nueva-GrokFalso -Dir $dir -CodigoSalida 0 -SalidaJson '{"type":"error","is_error":true,"result":"sin cupo"}'

        $res = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos @(
            "-Nombre", "saludo",
            "-Proyecto", $env.Proyecto,
            "-Grok", $falso.Script
        )
        Afirmar ($res.ExitCode -eq 1) "JSON con error aunque grok salga con 0 debe salir con 1 (obtuvo $($res.ExitCode))"
    }
}

# test-plan: grok-constructor/S10
Probar "S10 Lanzamiento / Dato inválido: nombre o IDs mal escritos" {
    Con-CarpetaTemporal {
        param($dir)
        Afirmar (Test-Path $scriptLanzar) "Debe existir scripts/lanzar-grok.ps1"
        $env = Preparar-ProyectoYRol -Dir $dir -Nombre "saludo"
        $oddDir = Join-Path $env.Proyecto "docs/odd"
        New-Item -ItemType Directory -Path $oddDir -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $oddDir "saludo.md"), "# ODD saludo`n", [System.Text.UTF8Encoding]::new($false))
        $falso = Nueva-GrokFalso -Dir $dir

        $casos = @(
            @("-Nombre", "Saludo", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script),
            @("-Nombre", "Saludo", "-Odd", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script),
            @("-Nombre", "Saludo_Malo", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script),
            @("-Nombre", "inexistente", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script),
            @("-Nombre", "saludo", "-Tareas", "1.1; rm -rf", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script),
            @("-Nombre", "saludo", "-Modelo", "-malo", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script),
            @("-Nombre", "saludo", "-Minutos", "0", "-Proyecto", $env.Proyecto, "-Grok", $falso.Script)
        )
        foreach ($c in $casos) {
            $res = Ejecutar-LanzarGrok -GrokHome $env.GrokHome -Argumentos $c
            Afirmar ($res.ExitCode -eq 2) "Caso inválido ($($c -join ' ')) debe salir con 2 (obtuvo $($res.ExitCode))"
        }
        Afirmar (-not (Test-Path $falso.Marca)) "No debe lanzar a grok ante datos inválidos"
    }
}

if ($script:HayFallas) { exit 1 }
exit 0
