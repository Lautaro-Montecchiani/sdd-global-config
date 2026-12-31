# scripts/lanzar-grok.ps1
# Comprueba que el rol constructor de Grok esté instalado y sin cambios y lanza a grok en modo sin interfaz.
# Uso: pwsh -NoProfile -File scripts/lanzar-grok.ps1 -Nombre <nombre> [-Odd] [-Modelo <modelo>] [-Tareas <ids>] [-Minutos <n>] [-Proyecto <ruta>] [-Grok <ruta>]

param(
    [Parameter(Mandatory = $true)]
    [string]$Nombre,
    [switch]$Odd,
    [string]$Modelo = "",
    [string]$Tareas = "",
    [double]$Minutos = 60,
    [string]$Proyecto = ".",
    [string]$Grok = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
. "$repoRoot/scripts/comun.ps1"

# 1. Validar parámetros (código 2)
if ($Nombre -cnotmatch "^[a-z0-9]+(-[a-z0-9]+)*$") {
    [Console]::Error.WriteLine("Uso: -Nombre debe estar en kebab-case: $Nombre")
    exit 2
}

if (-not (Test-Path -Path $Proyecto -PathType Container)) {
    [Console]::Error.WriteLine("Uso: -Proyecto no existe o no es una carpeta: $Proyecto")
    exit 2
}
$proyPath = (Resolve-Path $Proyecto).Path

$rutaDocRel = if ($Odd) { "docs/odd/$Nombre.md" } else { "openspec/changes/$Nombre/tasks.md" }
$rutaDoc = Join-Path $proyPath ($rutaDocRel -replace "/", [System.IO.Path]::DirectorySeparatorChar)
if (-not (Test-Path -Path $rutaDoc -PathType Leaf)) {
    [Console]::Error.WriteLine("Uso: no existe $rutaDocRel en $proyPath")
    exit 2
}

if (-not [string]::IsNullOrWhiteSpace($Tareas)) {
    if ($Tareas -notmatch "^[A-Za-z0-9., ]+$") {
        [Console]::Error.WriteLine("Uso: -Tareas contiene caracteres no permitidos: $Tareas")
        exit 2
    }
}

if (-not [string]::IsNullOrWhiteSpace($Modelo)) {
    if ($Modelo.StartsWith("-") -or $Modelo -notmatch "^[A-Za-z0-9._:/-]+$") {
        [Console]::Error.WriteLine("Uso: -Modelo inválido: $Modelo")
        exit 2
    }
}

if ($Minutos -le 0) {
    [Console]::Error.WriteLine("Uso: -Minutos debe ser mayor que 0: $Minutos")
    exit 2
}

$grokHome = if (-not [string]::IsNullOrWhiteSpace($env:GROK_HOME)) {
    $env:GROK_HOME
} else {
    Join-Path $HOME ".grok"
}

$grokExe = $null
if (-not [string]::IsNullOrWhiteSpace($Grok)) {
    if (Test-Path -Path $Grok -PathType Leaf) {
        $grokExe = (Resolve-Path $Grok).Path
    } else {
        $cmd = Get-Command -Name $Grok -ErrorAction SilentlyContinue
        if ($cmd) { $grokExe = $cmd.Source }
    }
} else {
    $cmd = Get-Command -Name "grok" -ErrorAction SilentlyContinue
    if ($cmd) {
        $grokExe = $cmd.Source
    } else {
        foreach ($cand in @((Join-Path $grokHome "bin/grok.exe"), (Join-Path $grokHome "bin/grok"))) {
            if (Test-Path -Path $cand -PathType Leaf) {
                $grokExe = $cand
                break
            }
        }
    }
}

if (-not $grokExe) {
    [Console]::Error.WriteLine("No se encontró el ejecutable de grok.")
    exit 2
}

# 2. Comprobar el rol (código 2)
$plantillaAgente = Join-Path $repoRoot "templates/grok/agents/constructor.md"
if (-not (Test-Path -Path $plantillaAgente -PathType Leaf)) {
    [Console]::Error.WriteLine("Falta la plantilla del agente en el repo: $plantillaAgente")
    exit 2
}

$agenteInstalado = Join-Path $grokHome "agents/constructor.md"
if (-not (Test-Path -Path $agenteInstalado -PathType Leaf)) {
    [Console]::Error.WriteLine("Falta el agente constructor de Grok ($agenteInstalado). Corré scripts/instalar.ps1.")
    exit 2
}

$hashRepo = Obtener-HashNormalizado ([System.IO.File]::ReadAllText($plantillaAgente, [System.Text.UTF8Encoding]::new($false)))
$hashInstalado = Obtener-HashNormalizado ([System.IO.File]::ReadAllText($agenteInstalado, [System.Text.UTF8Encoding]::new($false)))
if ($hashRepo -ne $hashInstalado) {
    [Console]::Error.WriteLine("El agente constructor de Grok ($agenteInstalado) está modificado o atrasado. Corré scripts/instalar.ps1.")
    exit 2
}

$agenteProyecto = Join-Path $proyPath ".grok/agents/constructor.md"
if (Test-Path -Path $agenteProyecto) {
    [Console]::Error.WriteLine("El proyecto tiene su propio .grok/agents/constructor.md que tapa al instalado.")
    exit 2
}

# 3. Preparar encargo y proceso
if ($Odd) {
    $encargo = "Implementá el documento ODD $Nombre (docs/odd/$Nombre.md) siguiendo tu contrato de constructor, tus reglas de ejecución y el Handoff ODD. Leé el documento antes de empezar."
} else {
    $encargo = "Implementá el change $Nombre (openspec/changes/$Nombre/) siguiendo tu contrato de constructor y tus reglas de ejecución. Leé todos sus artefactos antes de empezar."
}
if (-not [string]::IsNullOrWhiteSpace($Tareas)) {
    $encargo += " El usuario pidió correr también sus tareas: $Tareas."
}

$psi = [System.Diagnostics.ProcessStartInfo]::new()
if ($grokExe -match "\.ps1$") {
    $psi.FileName = "pwsh"
    $psi.ArgumentList.Add("-NoProfile")
    $psi.ArgumentList.Add("-File")
    $psi.ArgumentList.Add($grokExe)
} else {
    $psi.FileName = $grokExe
}

$psi.ArgumentList.Add("-p")
$psi.ArgumentList.Add($encargo)
$psi.ArgumentList.Add("--always-approve")
$psi.ArgumentList.Add("--no-subagents")
$psi.ArgumentList.Add("--no-memory")
$psi.ArgumentList.Add("--output-format")
$psi.ArgumentList.Add("json")
if (-not [string]::IsNullOrWhiteSpace($Modelo)) {
    $psi.ArgumentList.Add("--model")
    $psi.ArgumentList.Add($Modelo)
}

$psi.WorkingDirectory = $proyPath
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [System.Text.UTF8Encoding]::new($false)
$psi.StandardErrorEncoding = [System.Text.UTF8Encoding]::new($false)

$psi.EnvironmentVariables["GROK_AGENT"] = "constructor"
foreach ($k in @("AGENTS", "HOOKS", "MCPS", "RULES", "SKILLS")) {
    $psi.EnvironmentVariables["GROK_CLAUDE_${k}_ENABLED"] = "false"
}
foreach ($k in @("AGENTS", "HOOKS", "MCPS", "SKILLS")) {
    $psi.EnvironmentVariables["GROK_CURSOR_${k}_ENABLED"] = "false"
}

$proc = [System.Diagnostics.Process]::Start($psi)
$proc.StandardInput.Close()

$outTask = $proc.StandardOutput.ReadToEndAsync()
$errTask = $proc.StandardError.ReadToEndAsync()

$timeoutMs = [int][Math]::Ceiling($Minutos * 60000)
if (-not $proc.WaitForExit($timeoutMs)) {
    try {
        $proc.Kill($true)
    } catch {
        # El proceso puede haber terminado justo antes del Kill
    }
    $proc.WaitForExit()
    $null = [System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 1000)
    if ($outTask.IsCompletedSuccessfully -and $outTask.Result) { [Console]::Out.Write($outTask.Result) }
    if ($errTask.IsCompletedSuccessfully -and $errTask.Result) { [Console]::Error.Write($errTask.Result) }
    [Console]::Error.WriteLine("Corte por tiempo: grok superó el límite de $Minutos minutos.")
    exit 3
}

$proc.WaitForExit()
[System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask))
$stdout = $outTask.Result
$stderr = $errTask.Result

if ($stdout) { [Console]::Out.Write($stdout) }
if ($stderr) { [Console]::Error.Write($stderr) }

$exitCode = $proc.ExitCode
if ($exitCode -eq 0 -and -not [string]::IsNullOrWhiteSpace($stdout)) {
    $huboErrorJson = $false
    foreach ($linea in ($stdout -split "`r?`n")) {
        $trim = $linea.Trim()
        if ([string]::IsNullOrWhiteSpace($trim) -or -not ($trim.StartsWith("{"))) { continue }
        try {
            $obj = $trim | ConvertFrom-Json -ErrorAction Stop
            if ($obj.is_error -eq $true -or $obj.type -eq "error") {
                $huboErrorJson = $true
                break
            }
        } catch {
            # Línea no JSON, ignorar
        }
    }
    if (-not $huboErrorJson) {
        try {
            $objFull = $stdout | ConvertFrom-Json -ErrorAction Stop
            if ($objFull.is_error -eq $true -or $objFull.type -eq "error") {
                $huboErrorJson = $true
            }
        } catch {
            # No es un único JSON
        }
    }
    if ($huboErrorJson) {
        exit 1
    }
}

exit $exitCode
