# tests/aviso-pr-check-fuera-de-raiz.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$scriptSincronizar = "$repoRoot/scripts/sincronizar-proyecto.ps1"

function Ejecutar-Sincronizar {
    param([string]$Argumentos)
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "pwsh"
    $psi.Arguments = "-NoProfile -File `"$scriptSincronizar`" $Argumentos"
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
        Output = ($stdout + $stderr).Trim()
    }
}

function Iniciar-RepoTemporal {
    param([string]$Dir)
    $null = git -C $Dir init 2>&1
    Afirmar ($LASTEXITCODE -eq 0) "git init falló en $Dir"
}

# test-plan: aviso-pr-check-fuera-de-raiz/S06
Probar "S06 Subcarpeta sin pr-check" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir
        $sub = Join-Path $dir "subcarpeta"
        New-Item -ItemType Directory -Path $sub -Force | Out-Null
        Copy-Item "$repoRoot/templates/comun/AGENTS.md" "$sub/AGENTS.md"

        $res = Ejecutar-Sincronizar "-Proyecto `"$sub`" -Aviso"
        Afirmar ($res.ExitCode -eq 0) "Debe salir con código 0. Salida: $($res.Output)"
        Afirmar (-not ($res.Output -match "pr-check\.yml")) "No debe mencionar pr-check.yml: $($res.Output)"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S07
Probar "S07 Raíz del repo" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir

        $resSync = Ejecutar-Sincronizar "-Proyecto `"$dir`" -PrCheck"
        Afirmar ($resSync.ExitCode -eq 0) "Sincronización con -PrCheck en raíz debe salir con código 0. Salida: $($resSync.Output)"

        $prCheckDest = Join-Path $dir ".github/workflows/pr-check.yml"
        Afirmar (Test-Path $prCheckDest) "Debe crearse .github/workflows/pr-check.yml en la raíz"
        $contenidoDest = (Get-Content -Path $prCheckDest -Raw -Encoding UTF8) -replace "`r`n", "`n"
        $contenidoFuente = (Get-Content -Path "$repoRoot/.github/workflows/pr-check.yml" -Raw -Encoding UTF8) -replace "`r`n", "`n"
        Afirmar ($contenidoDest -eq $contenidoFuente) "pr-check.yml debe ser igual a su plantilla"

        $resAviso = Ejecutar-Sincronizar "-Proyecto `"$dir`" -Aviso"
        Afirmar ($resAviso.ExitCode -eq 0) "-Aviso en raíz debe salir con código 0. Salida: $($resAviso.Output)"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S08
Probar "S08 Carpeta sin git" {
    Con-CarpetaTemporal { param($dir)
        $resSync = Ejecutar-Sincronizar "-Proyecto `"$dir`" -PrCheck"
        Afirmar ($resSync.ExitCode -eq 0) "Sincronización con -PrCheck sin git debe salir con código 0. Salida: $($resSync.Output)"

        $prCheckDest = Join-Path $dir ".github/workflows/pr-check.yml"
        Afirmar (Test-Path $prCheckDest) "Debe crearse .github/workflows/pr-check.yml en carpeta sin git"
        $contenidoDest = (Get-Content -Path $prCheckDest -Raw -Encoding UTF8) -replace "`r`n", "`n"
        $contenidoFuente = (Get-Content -Path "$repoRoot/.github/workflows/pr-check.yml" -Raw -Encoding UTF8) -replace "`r`n", "`n"
        Afirmar ($contenidoDest -eq $contenidoFuente) "pr-check.yml debe ser igual a su plantilla"

        $resAviso = Ejecutar-Sincronizar "-Proyecto `"$dir`" -Aviso"
        Afirmar ($resAviso.ExitCode -eq 0) "-Aviso en carpeta sin git debe salir con código 0. Salida: $($resAviso.Output)"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S01
Probar "S01 Aviso con pr-check en una subcarpeta" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir
        $sub = Join-Path $dir "subcarpeta"
        New-Item -ItemType Directory -Path "$sub/.github/workflows" -Force | Out-Null
        Copy-Item "$repoRoot/templates/comun/AGENTS.md" "$sub/AGENTS.md"
        Copy-Item "$repoRoot/.github/workflows/pr-check.yml" "$sub/.github/workflows/pr-check.yml"

        $hashAgentsAntes = (Get-FileHash "$sub/AGENTS.md").Hash
        $hashPrCheckAntes = (Get-FileHash "$sub/.github/workflows/pr-check.yml").Hash

        $res = Ejecutar-Sincronizar "-Proyecto `"$sub`" -Aviso"
        Afirmar ($res.ExitCode -ne 0) "Debe salir con código distinto de 0. Salida: $($res.Output)"
        $lineas = @($res.Output -split "`r?`n" | Where-Object { $_.Trim() -ne "" })
        Afirmar ($lineas.Count -eq 1) "La salida debe ser una sola línea. Salida: $($res.Output)"
        Afirmar ($res.Output -match "GitHub no lo ejecuta") "Debe decir que GitHub no lo ejecuta: $($res.Output)"
        Afirmar ($res.Output -match [regex]::Escape("../.github/workflows/pr-check.yml")) "Debe nombrar ../.github/workflows/pr-check.yml: $($res.Output)"
        Afirmar (-not ($res.Output -match "desactualizadas")) "No debe decir desactualizadas: $($res.Output)"
        Afirmar (-not ($res.Output -match "([A-Za-z]:\\|/(?:Users|home|tmp|var)/)")) "No debe contener rutas absolutas: $($res.Output)"

        Afirmar ((Get-FileHash "$sub/AGENTS.md").Hash -eq $hashAgentsAntes) "AGENTS.md no debió cambiar"
        Afirmar ((Get-FileHash "$sub/.github/workflows/pr-check.yml").Hash -eq $hashPrCheckAntes) "pr-check.yml no debió cambiar"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S02
Probar "S02 Aviso con pr-check editado en una subcarpeta y otro archivo atrasado" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir
        $sub = Join-Path $dir "nivel1/nivel2"
        New-Item -ItemType Directory -Path "$sub/.github/workflows" -Force | Out-Null

        $versionVieja = git -C $repoRoot show "998c010:templates/copilot/copilot-instructions.md"
        Afirmar ($null -ne $versionVieja -and $versionVieja.Count -gt 0) "No se pudo obtener versión vieja de git"
        Set-Content -Path "$sub/.github/copilot-instructions.md" -Value ($versionVieja -join "`n") -Encoding UTF8
        Set-Content -Path "$sub/.github/workflows/pr-check.yml" -Value "name: editado a mano" -Encoding UTF8

        $res = Ejecutar-Sincronizar "-Proyecto `"$sub`" -Aviso"
        Afirmar ($res.ExitCode -ne 0) "Debe salir con código distinto de 0"
        $lineas = @($res.Output -split "`r?`n" | Where-Object { $_.Trim() -ne "" })
        Afirmar ($lineas.Count -eq 1) "La salida debe ser una sola línea. Salida: $($res.Output)"
        Afirmar ($res.Output -match "Atrasados:.*\.github/copilot-instructions\.md") "Debe listar copilot-instructions.md como atrasado: $($res.Output)"
        Afirmar ($res.Output -match [regex]::Escape("../../.github/workflows/pr-check.yml")) "Debe nombrar ../../.github/workflows/pr-check.yml: $($res.Output)"
        Afirmar (-not ($res.Output -match "editado a mano")) "No debe decir que pr-check.yml está editado a mano: $($res.Output)"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S03
Probar "S03 Sincronización sobre una subcarpeta" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir
        $sub = Join-Path $dir "subcarpeta"
        New-Item -ItemType Directory -Path "$sub/.github/workflows" -Force | Out-Null
        Set-Content -Path "$sub/.github/workflows/pr-check.yml" -Value "name: editado a mano" -Encoding UTF8

        $res = Ejecutar-Sincronizar "-Proyecto `"$sub`" -Forzar"
        Afirmar ($res.ExitCode -ne 0) "Debe salir con código distinto de 0. Salida: $($res.Output)"
        Afirmar ($res.Output -match [regex]::Escape("../.github/workflows/pr-check.yml")) "Debe nombrar ../.github/workflows/pr-check.yml: $($res.Output)"
        Afirmar (Test-Path "$sub/AGENTS.md") "Debe crearse AGENTS.md"
        $agentsDest = (Get-Content -Path "$sub/AGENTS.md" -Raw -Encoding UTF8) -replace "`r`n", "`n"
        $agentsFuente = (Get-Content -Path "$repoRoot/templates/comun/AGENTS.md" -Raw -Encoding UTF8) -replace "`r`n", "`n"
        Afirmar ($agentsDest -eq $agentsFuente) "AGENTS.md debe ser igual a su plantilla"
        $prCheckDest = (Get-Content -Path "$sub/.github/workflows/pr-check.yml" -Raw -Encoding UTF8).Trim()
        Afirmar ($prCheckDest -eq "name: editado a mano") "pr-check.yml no debe cambiar"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S04
Probar "S04 PrCheck pedido en una subcarpeta" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir
        $sub = Join-Path $dir "subcarpeta"
        New-Item -ItemType Directory -Path $sub -Force | Out-Null

        $res = Ejecutar-Sincronizar "-Proyecto `"$sub`" -PrCheck"
        Afirmar ($res.ExitCode -ne 0) "Debe salir con código distinto de 0. Salida: $($res.Output)"
        Afirmar ($res.Output -match [regex]::Escape("../.github/workflows/pr-check.yml")) "Debe nombrar ../.github/workflows/pr-check.yml: $($res.Output)"
        Afirmar (-not (Test-Path "$sub/.github/workflows/pr-check.yml")) "No debe crearse pr-check.yml en la subcarpeta"
        Afirmar (-not (Test-Path "$dir/.github/workflows/pr-check.yml")) "No debe crearse pr-check.yml en la raíz"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S05
Probar "S05 Comprobar sobre una subcarpeta" {
    Con-CarpetaTemporal { param($dir)
        Iniciar-RepoTemporal $dir
        $sub = Join-Path $dir "subcarpeta"
        New-Item -ItemType Directory -Path "$sub/.github/workflows" -Force | Out-Null
        Copy-Item "$repoRoot/templates/comun/AGENTS.md" "$sub/AGENTS.md"
        Copy-Item "$repoRoot/.github/workflows/pr-check.yml" "$sub/.github/workflows/pr-check.yml"

        $hashAgentsAntes = (Get-FileHash "$sub/AGENTS.md").Hash
        $hashPrCheckAntes = (Get-FileHash "$sub/.github/workflows/pr-check.yml").Hash

        $res = Ejecutar-Sincronizar "-Proyecto `"$sub`" -Comprobar"
        Afirmar ($res.ExitCode -ne 0) "Debe salir con código distinto de 0. Salida: $($res.Output)"
        Afirmar ($res.Output -match [regex]::Escape("../.github/workflows/pr-check.yml")) "Debe nombrar ../.github/workflows/pr-check.yml: $($res.Output)"

        Afirmar ((Get-FileHash "$sub/AGENTS.md").Hash -eq $hashAgentsAntes) "AGENTS.md no debió cambiar"
        Afirmar ((Get-FileHash "$sub/.github/workflows/pr-check.yml").Hash -eq $hashPrCheckAntes) "pr-check.yml no debió cambiar"
    }
}

# test-plan: aviso-pr-check-fuera-de-raiz/S09
Probar "S09 Documentación de la ubicación" {
    $readme = Get-Content -Path "$repoRoot/README.md" -Raw -Encoding UTF8
    $modoUso = Get-Content -Path "$repoRoot/docs/modo-de-uso.md" -Raw -Encoding UTF8

    Afirmar ($readme -match "pr-check\.yml.*ra[ií]z" -and $readme -match "subcarpeta") "README.md debe explicar que pr-check.yml va en la raíz del repo git y no en una subcarpeta"
    Afirmar ($modoUso -match "pr-check\.yml.*ra[ií]z" -and $modoUso -match "subcarpeta") "docs/modo-de-uso.md debe explicar que pr-check.yml va en la raíz del repo git y no en una subcarpeta"
}
