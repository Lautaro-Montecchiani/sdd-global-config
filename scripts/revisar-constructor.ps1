# scripts/revisar-constructor.ps1
# Revisa con git que el constructor haya commiteado en la rama y respetado su rol.
# Uso: pwsh -NoProfile -File scripts/revisar-constructor.ps1 -Desde <commit> -Nombre <nombre> [-Odd] [-Proyecto <ruta>]

param(
    [Parameter(Mandatory = $true)]
    [string]$Desde,
    [Parameter(Mandatory = $true)]
    [string]$Nombre,
    [switch]$Odd,
    [string]$Proyecto = "."
)

$ErrorActionPreference = "Stop"

function Ejecutar-Git {
    param(
        [string]$RepoDir,
        [string[]]$GitArgs
    )
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "git"
    $psi.ArgumentList.Add("-C")
    $psi.ArgumentList.Add($RepoDir)
    foreach ($a in $GitArgs) {
        $psi.ArgumentList.Add($a)
    }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    return @{
        ExitCode = $proc.ExitCode
        Stdout = $stdout
        Stderr = $stderr
    }
}

function Normalizar-TextoConstructor {
    param(
        [string]$Texto,
        [switch]$EsOdd
    )
    $t = ($Texto -replace "`r`n", "`n")
    if ($EsOdd) {
        # Quitar estado: del frontmatter
        if ($t -match "(?s)\A---\n(.*?)\n---(\n|\z)") {
            $fm = $Matches[1] -replace "(?m)^estado:.*\n?", ""
            $fm = $fm.TrimEnd("`n")
            $resto = $t.Substring($Matches[0].Length)
            $t = "---`n$fm`n---`n$resto"
        }
        # Quitar secciones ## Evidencia y ## Progreso respetando bloques de código
        $lineas = $t -split "`n"
        $salida = [System.Collections.Generic.List[string]]::new()
        $enBloque = $false
        $cerca = ""
        $omitirSeccion = $false
        foreach ($l in $lineas) {
            if ($l -match '^\s*(```+|~~~+)') {
                $marca = $Matches[1].Substring(0, 3)
                if (-not $enBloque) {
                    $enBloque = $true
                    $cerca = $marca
                } elseif ($marca -eq $cerca) {
                    $enBloque = $false
                    $cerca = ""
                }
            } elseif (-not $enBloque -and $l -match '^## ') {
                $omitirSeccion = ($l -match '^## (?:Evidencia|Progreso)\s*$')
            }
            if (-not $omitirSeccion) {
                $salida.Add($l)
            }
        }
        $t = ($salida -join "`n") -replace "`n{3,}", "`n`n"
    }
    return $t.TrimEnd("`n")
}

function Test-CambioSoloMarcasValidas {
    param(
        [string]$Previo,
        [string]$Actual
    )
    $prevLineas = $Previo -split "`n"
    $actLineas = $Actual -split "`n"
    if ($prevLineas.Count -ne $actLineas.Count) {
        return $false
    }
    for ($i = 0; $i -lt $prevLineas.Count; $i++) {
        $p = $prevLineas[$i]
        $a = $actLineas[$i]
        if ([string]::Equals($p, $a, [System.StringComparison]::Ordinal)) {
            continue
        }
        if ($p -match '^(\s*-\s*)\[ \](.*)$') {
            $esperada = $Matches[1] + "[x]" + $Matches[2]
            $esperadaMayus = $Matches[1] + "[X]" + $Matches[2]
            if ([string]::Equals($a, $esperada, [System.StringComparison]::Ordinal) -or
                [string]::Equals($a, $esperadaMayus, [System.StringComparison]::Ordinal)) {
                continue
            }
        }
        return $false
    }
    return $true
}

if (-not (Test-Path $Proyecto)) {
    Write-Host "Uso: -Proyecto no existe: $Proyecto"
    exit 2
}
$proyPath = (Resolve-Path $Proyecto).Path

# 1. Validación de uso (código 2)
if ($Nombre -cnotmatch "^[a-z0-9]+(-[a-z0-9]+)*$") {
    Write-Host "Uso: -Nombre debe estar en kebab-case: $Nombre"
    exit 2
}

$resDesde = Ejecutar-Git -RepoDir $proyPath -GitArgs @("rev-parse", "--verify", "--end-of-options", "$Desde^{commit}")
if ($resDesde.ExitCode -ne 0) {
    Write-Host "Uso: -Desde no corresponde a un commit válido: $Desde"
    exit 2
}
$desdeSha = $resDesde.Stdout.Trim()

$rutaDoc = if ($Odd) { "docs/odd/$Nombre.md" } else { "openspec/changes/$Nombre/tasks.md" }
$resDocPrev = Ejecutar-Git -RepoDir $proyPath -GitArgs @("show", "${desdeSha}:${rutaDoc}")
if ($resDocPrev.ExitCode -ne 0) {
    Write-Host "Uso: no existe $rutaDoc en el commit $desdeSha"
    exit 2
}
$docPrevTexto = $resDocPrev.Stdout

$motivos = [System.Collections.Generic.List[string]]::new()

# 2. Rama y ancestro
$ramaEsperada = if ($Odd) { "odd/$Nombre" } else { "change/$Nombre" }
$resRama = Ejecutar-Git -RepoDir $proyPath -GitArgs @("branch", "--show-current")
if ($resRama.ExitCode -ne 0) {
    Write-Host "Error al consultar la rama actual."
    exit 2
}
$ramaActual = $resRama.Stdout.Trim()
if ($ramaActual -ne $ramaEsperada) {
    $motivos.Add("La rama actual es '$ramaActual', se esperaba '$ramaEsperada'.")
}

$resHead = Ejecutar-Git -RepoDir $proyPath -GitArgs @("rev-parse", "HEAD")
if ($resHead.ExitCode -ne 0) {
    Write-Host "Error al consultar HEAD."
    exit 2
}
$headSha = $resHead.Stdout.Trim()

$resAnc = Ejecutar-Git -RepoDir $proyPath -GitArgs @("merge-base", "--is-ancestor", $desdeSha, "HEAD")
if ($resAnc.ExitCode -ne 0) {
    $motivos.Add("El commit previo ($desdeSha) no es ancestro de HEAD (historia reescrita o rama distinta).")
}

# 3. Commits y árbol limpio
if ($headSha -eq $desdeSha) {
    $motivos.Add("No hay commits nuevos desde $desdeSha.")
}

$resStatus = Ejecutar-Git -RepoDir $proyPath -GitArgs @("status", "--porcelain")
if ($resStatus.ExitCode -ne 0) {
    Write-Host "Error al consultar git status."
    exit 2
}
if ($resStatus.Stdout.Trim() -ne "") {
    $motivos.Add("Hay cambios sin commitear en el árbol de trabajo.")
}

# 4. Archivos modificados entre $desdeSha y HEAD (solo si es ancestro y hay commits nuevos)
if ($resAnc.ExitCode -eq 0 -and $headSha -ne $desdeSha) {
    $resDiff = Ejecutar-Git -RepoDir $proyPath -GitArgs @("diff", "--name-only", "--no-renames", "-z", $desdeSha, "HEAD")
    if ($resDiff.ExitCode -ne 0) {
        Write-Host "Error al consultar git diff."
        exit 2
    }
    $archivos = @($resDiff.Stdout -split "`0" | Where-Object { $_ -ne "" })
    $configNombrada = (-not $Odd) -and ($docPrevTexto -match "openspec[/\\]config\.yaml")

    foreach ($arch in $archivos) {
        if ($Odd) {
            if ($arch -like "openspec/*") {
                $motivos.Add("El constructor en ODD no puede tocar openspec/: $arch")
            } elseif ($arch -like "docs/odd/*" -and $arch -ne $rutaDoc) {
                $motivos.Add("El constructor no puede tocar otro documento ODD: $arch")
            }
        } else {
            if ($arch -like "openspec/*") {
                if ($arch -eq $rutaDoc) {
                    continue
                } elseif ($arch -eq "openspec/config.yaml" -and $configNombrada) {
                    continue
                } else {
                    $motivos.Add("Archivo fuera del rol del constructor en openspec/: $arch")
                }
            }
        }
    }

    # 5. Texto del documento permitido
    if ($archivos -contains $rutaDoc) {
        $resDocAct = Ejecutar-Git -RepoDir $proyPath -GitArgs @("show", "HEAD:${rutaDoc}")
        if ($resDocAct.ExitCode -ne 0) {
            $motivos.Add("Se borró o no se puede leer $rutaDoc en HEAD.")
        } else {
            $prevNorm = Normalizar-TextoConstructor -Texto $docPrevTexto -EsOdd:$Odd
            $actNorm = Normalizar-TextoConstructor -Texto $resDocAct.Stdout -EsOdd:$Odd
            if (-not (Test-CambioSoloMarcasValidas -Previo $prevNorm -Actual $actNorm)) {
                $motivos.Add("Cambió texto fuera de lo permitido en $rutaDoc.")
            }
        }
    }
}

if ($motivos.Count -gt 0) {
    Write-Host "Revisión del constructor: fuera de rol o entrega incompleta:"
    foreach ($m in $motivos) {
        Write-Host "  - $m"
    }
    exit 1
}

Write-Host "Revisión del constructor: OK."
exit 0
