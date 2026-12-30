# tests/pr-check-controles-mecanicos.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$prCheckWorkflow = "$repoRoot/.github/workflows/pr-check.yml"
$reglasFuente = "$repoRoot/templates/fuente/fragmentos/reglas-ejecucion.md"
$claudeMd = "$repoRoot/.claude/CLAUDE.md"
$plantillas = @(
    "$repoRoot/templates/comun/AGENTS.md",
    "$repoRoot/templates/copilot/copilot-instructions.md",
    "$repoRoot/templates/cursor/sdd-workflow.mdc",
    "$repoRoot/templates/antigravity/GEMINI.md"
)

function Obtener-ScriptPaso {
    $lineas = Get-Content -Path $prCheckWorkflow
    $enPaso = $false
    $enRun = $false
    $indentRun = 0
    $indentScript = -1
    $scriptLineas = [System.Collections.Generic.List[string]]::new()

    foreach ($linea in $lineas) {
        if (-not $enPaso) {
            if ($linea -match '^\s*-\s+name:\s*Check commits and content\s*$') {
                $enPaso = $true
            }
            continue
        }

        if (-not $enRun) {
            if ($linea -match '^(\s*)-\s+name:') {
                break
            }
            if ($linea -match '^(\s*)run:\s*\|\s*$') {
                $enRun = $true
                $indentRun = $Matches[1].Length
            }
            continue
        }

        if ($linea.Trim() -eq '') {
            $scriptLineas.Add('')
            continue
        }

        if ($linea -match '^(\s*)') {
            $indent = $Matches[1].Length
            if ($indent -le $indentRun) {
                break
            }
            if ($indentScript -lt 0) {
                $indentScript = $indent
            }
            if ($linea.Length -ge $indentScript) {
                $scriptLineas.Add($linea.Substring($indentScript))
            } else {
                $scriptLineas.Add($linea.TrimStart())
            }
        }
    }

    if (-not $enPaso -or -not $enRun -or $scriptLineas.Count -eq 0) {
        throw "Falta el paso 'Check commits and content' con bloque 'run: |' en pr-check.yml"
    }

    return ($scriptLineas -join "`n")
}

function Ejecutar-Git {
    param(
        [string]$Dir,
        [string[]]$GitArgs
    )
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "git"
    $allArgs = @("-C", $Dir, "-c", "user.name=Test", "-c", "user.email=test@example.com", "-c", "commit.gpgsign=false") + $GitArgs
    foreach ($a in $allArgs) {
        $psi.ArgumentList.Add($a)
    }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0) {
        throw "git $($GitArgs -join ' ') falló ($($proc.ExitCode)): $stdout $stderr"
    }
    return $stdout.Trim()
}

function Escribir-ArchivoBytes {
    param(
        [string]$Ruta,
        [byte[]]$Bytes
    )
    $carpeta = Split-Path -Parent $Ruta
    if ($carpeta -and -not (Test-Path $carpeta)) {
        New-Item -ItemType Directory -Path $carpeta -Force | Out-Null
    }
    [System.IO.File]::WriteAllBytes($Ruta, $Bytes)
}

function Escribir-ArchivoUtf8 {
    param(
        [string]$Ruta,
        [string]$Contenido,
        [switch]$ConBom
    )
    $encoding = [System.Text.UTF8Encoding]::new($false)
    $bytes = $encoding.GetBytes($Contenido)
    if ($ConBom.IsPresent) {
        $bytes = [byte[]](0xEF, 0xBB, 0xBF) + $bytes
    }
    Escribir-ArchivoBytes -Ruta $Ruta -Bytes $bytes
}

function Ejecutar-ControlPrCheck {
    param(
        [string]$RepoDir,
        [string]$BaseSha,
        [string]$HeadSha
    )
    $script = Obtener-ScriptPaso
    $scriptPath = Join-Path $RepoDir ".tmp-pr-check.ps1"
    [System.IO.File]::WriteAllText($scriptPath, $script, [System.Text.UTF8Encoding]::new($false))
    try {
        $psi = [System.Diagnostics.ProcessStartInfo]::new()
        $psi.FileName = "pwsh"
        $psi.ArgumentList.Add("-NoProfile")
        $psi.ArgumentList.Add("-File")
        $psi.ArgumentList.Add($scriptPath)
        $psi.WorkingDirectory = $RepoDir
        $psi.Environment["BASE_SHA"] = $BaseSha
        $psi.Environment["HEAD_SHA"] = $HeadSha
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
            Output   = $stdout + $stderr
            Stdout   = $stdout
            Stderr   = $stderr
        }
    } finally {
        Remove-Item -Path $scriptPath -Force -ErrorAction SilentlyContinue
    }
}

function Iniciar-RepoPrueba {
    param([string]$Dir)
    Ejecutar-Git -Dir $Dir -GitArgs @("init", "-b", "main") | Out-Null
    Escribir-ArchivoUtf8 -Ruta "$Dir/README.md" -Contenido "# Repo de prueba`n"
    Ejecutar-Git -Dir $Dir -GitArgs @("add", "README.md") | Out-Null
    Ejecutar-Git -Dir $Dir -GitArgs @("commit", "-m", "chore: inicio", "-m", "Spec-ID: base") | Out-Null
    return (Ejecutar-Git -Dir $Dir -GitArgs @("rev-parse", "HEAD"))
}

# test-plan: pr-check-controles-mecanicos/S01
Probar "S01 Archivo nuevo con BOM falla y nombra el archivo" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/bom-nuevo") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/src/nuevo.ps1" -Contenido "Write-Host 'hola'`n" -ConBom
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/nuevo.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: archivo nuevo", "-m", "Spec-ID: bom-nuevo") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -ne 0) "Debe fallar cuando se agrega un archivo con BOM"
        Afirmar ($res.Output.Contains("src/nuevo.ps1")) "Debe nombrar src/nuevo.ps1: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S02
Probar "S02 BOM que ya estaba en la base y .csv con BOM no fallan" {
    Con-CarpetaTemporal { param($dir)
        Ejecutar-Git -Dir $dir -GitArgs @("init", "-b", "main") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/tests/apoyo.ps1" -Contenido "# apoyo`n" -ConBom
        Ejecutar-Git -Dir $dir -GitArgs @("add", "tests/apoyo.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "chore: inicio", "-m", "Spec-ID: base") | Out-Null
        $base = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/bom-previo") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/tests/apoyo.ps1" -Contenido "# apoyo modificado`n" -ConBom
        Escribir-ArchivoUtf8 -Ruta "$dir/datos.csv" -Contenido "a,b`n1,2`n" -ConBom
        Ejecutar-Git -Dir $dir -GitArgs @("add", "tests/apoyo.ps1", "datos.csv") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "test: actualiza apoyo y csv", "-m", "Spec-ID: bom-previo") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -eq 0) "No debe fallar por BOM preexistente ni por .csv: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S03
Probar "S03 BOM agregado a un archivo existente falla" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Escribir-ArchivoUtf8 -Ruta "$dir/src/app.ps1" -Contenido "# app`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/app.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "chore: app sin bom", "-m", "Spec-ID: base") | Out-Null
        $base = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/bom-agregado") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/src/app.ps1" -Contenido "# app con bom`n" -ConBom
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/app.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "fix: agrega bom", "-m", "Spec-ID: bom-agregado") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -ne 0) "Debe fallar cuando se agrega BOM a un archivo existente"
        Afirmar ($res.Output.Contains("src/app.ps1")) "Debe nombrar src/app.ps1: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S04
Probar "S04 Commit que mezcla spec y código falla y nombra el commit" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/mezcla") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/openspec/changes/x/tasks.md" -Contenido "- [x] 1`n"
        Escribir-ArchivoUtf8 -Ruta "$dir/src/app.ts" -Contenido "export const x = 1;`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "openspec/changes/x/tasks.md", "src/app.ts") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: mezcla spec y codigo", "-m", "Spec-ID: mezcla") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")
        $corto = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "--short", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -ne 0) "Debe fallar cuando un commit mezcla openspec/ y código"
        Afirmar ($res.Output.Contains($corto)) "Debe nombrar el hash corto $corto`: $($res.Output)"
        Afirmar ($res.Output.Contains("feat: mezcla spec y codigo")) "Debe nombrar el título del commit: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S05
Probar "S05 Commit de spec con documentación no falla" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/spec-docs") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/openspec/config.yaml" -Contenido "schema: spec-driven`n"
        Escribir-ArchivoUtf8 -Ruta "$dir/docs/srs.md" -Contenido "# SRS`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "openspec/config.yaml", "docs/srs.md") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "docs: actualiza spec y srs", "-m", "Spec-ID: spec-docs") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -eq 0) "No debe fallar cuando openspec/ se commitea solo con docs/: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S06
Probar "S06 Commit sin Spec-ID falla y nombra el commit" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/sin-spec-id") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/src/app.ps1" -Contenido "Write-Host 'hola'`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/app.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: cambio sin trailer") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")
        $corto = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "--short", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -ne 0) "Debe fallar cuando un commit no tiene Spec-ID"
        Afirmar ($res.Output.Contains($corto)) "Debe nombrar el hash corto $corto`: $($res.Output)"
        Afirmar ($res.Output.Contains("feat: cambio sin trailer")) "Debe nombrar el título del commit: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S07
Probar "S07 Merge de la rama principal sin Spec-ID no falla" {
    Con-CarpetaTemporal { param($dir)
        $base0 = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/con-merge") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/src/feature.ps1" -Contenido "Write-Host 'feature'`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/feature.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: agrega feature", "-m", "Spec-ID: con-merge") | Out-Null

        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "main") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/otro.md" -Contenido "# otro`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "otro.md") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "chore: avance en main sin spec-id") | Out-Null
        $base = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "change/con-merge") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("merge", "--no-ff", "main", "-m", "Merge branch 'main' into change/con-merge") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -eq 0) "No debe fallar por el commit de merge sin Spec-ID: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S08
Probar "S08 Token o clave privada en el código falla y no muestra el valor" {
    $casos = @(
        @{ Tipo = "Clave privada"; Valor = ("-----BEGIN " + "RSA PRIVATE KEY-----") },
        @{ Tipo = "AWS"; Valor = ("AKIA" + "IOSFODNN7EXAMPLE") },
        @{ Tipo = "GitHub"; Valor = ("ghp_" + ("a" * 36)) },
        @{ Tipo = "GitHub PAT"; Valor = ("github_pat_" + ("b" * 50)) },
        @{ Tipo = "Slack"; Valor = ("xoxb-" + "1234567890-abcdef") },
        @{ Tipo = "Google"; Valor = ("AIza" + ("C" * 35)) },
        @{ Tipo = "sk-"; Valor = ("sk-" + ("d" * 20)) }
    )

    foreach ($caso in $casos) {
        Con-CarpetaTemporal { param($dir)
            $base = Iniciar-RepoPrueba -Dir $dir
            Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/cred") | Out-Null
            $contenido = "linea1 = 1`nlinea2 = 2`ncred = `"$($caso.Valor)`"`n"
            Escribir-ArchivoUtf8 -Ruta "$dir/src/cliente.py" -Contenido $contenido
            Ejecutar-Git -Dir $dir -GitArgs @("add", "src/cliente.py") | Out-Null
            Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: cliente", "-m", "Spec-ID: cred") | Out-Null
            $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

            $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
            Afirmar ($res.ExitCode -ne 0) "Debe fallar para tipo $($caso.Tipo)"
            Afirmar ($res.Output.Contains("src/cliente.py")) "Debe nombrar src/cliente.py para $($caso.Tipo): $($res.Output)"
            Afirmar ($res.Output -match "\b3\b") "Debe nombrar la línea 3 para $($caso.Tipo): $($res.Output)"
            Afirmar (-not $res.Output.Contains($caso.Valor)) "No debe mostrar el valor de la credencial para $($caso.Tipo)"
        }
    }

    $ghToken = "ghp_" + ("c" * 36)
    $casosMas = @(
        @{ Nombre = "++ <token>"; Contenido = "linea1 = 1`nlinea2 = 2`n++ $ghToken`n" },
        @{ Nombre = "++ b/otro.py <token>"; Contenido = "linea1 = 1`nlinea2 = 2`n++ b/otro.py $ghToken`n" },
        @{ Nombre = "línea siguiente a ++"; Contenido = "linea1 = 1`n++ b/otro.py`ncred = `"$ghToken`"`n" }
    )
    foreach ($cm in $casosMas) {
        Con-CarpetaTemporal { param($dir)
            $base = Iniciar-RepoPrueba -Dir $dir
            Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/cred-mas") | Out-Null
            Escribir-ArchivoUtf8 -Ruta "$dir/src/cliente.py" -Contenido $cm.Contenido
            Ejecutar-Git -Dir $dir -GitArgs @("add", "src/cliente.py") | Out-Null
            Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: cliente", "-m", "Spec-ID: cred-mas") | Out-Null
            $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

            $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
            Afirmar ($res.ExitCode -ne 0) "Debe fallar para $($cm.Nombre)"
            Afirmar ($res.Output.Contains("src/cliente.py")) "Debe nombrar src/cliente.py para $($cm.Nombre): $($res.Output)"
            Afirmar ($res.Output -match "\b3\b") "Debe nombrar la línea 3 para $($cm.Nombre): $($res.Output)"
            Afirmar (-not $res.Output.Contains($ghToken)) "No debe mostrar el valor de la credencial para $($cm.Nombre)"
        }
    }
}

# test-plan: pr-check-controles-mecanicos/S09
Probar "S09 Asignación sospechosa avisa sin fallar ni mostrar el valor" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/sospecha") | Out-Null
        $valor = "clave-inventada-1"
        Escribir-ArchivoUtf8 -Ruta "$dir/src/config.py" -Contenido "host = `"localhost`"`npassword = `"$valor`"`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/config.py") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: config", "-m", "Spec-ID: sospecha") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -eq 0) "La asignación sospechosa debe avisar sin fallar: $($res.Output)"
        Afirmar ($res.Output.Contains("src/config.py")) "Debe nombrar src/config.py en el aviso: $($res.Output)"
        Afirmar ($res.Output -match "\b2\b") "Debe nombrar la línea 2 en el aviso: $($res.Output)"
        Afirmar (-not $res.Output.Contains($valor)) "No debe mostrar el valor asignado"
    }
}

# test-plan: pr-check-controles-mecanicos/S10
Probar "S10 Credencial quitada en el PR no falla" {
    Con-CarpetaTemporal { param($dir)
        $token = "ghp_" + ("z" * 36)
        Ejecutar-Git -Dir $dir -GitArgs @("init", "-b", "main") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/src/cliente.py" -Contenido "token = `"$token`"`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/cliente.py") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "chore: inicio", "-m", "Spec-ID: base") | Out-Null
        $base = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/quita-cred") | Out-Null
        Escribir-ArchivoUtf8 -Ruta "$dir/src/cliente.py" -Contenido "token = None`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/cliente.py") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "fix: quita credencial", "-m", "Spec-ID: quita-cred") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -eq 0) "No debe fallar al quitar una credencial: $($res.Output)"
    }
}

# test-plan: pr-check-controles-mecanicos/S11
Probar "S11 PR sin problemas con acentos y espacios termina en 0" {
    Con-CarpetaTemporal { param($dir)
        $base = Iniciar-RepoPrueba -Dir $dir
        Ejecutar-Git -Dir $dir -GitArgs @("checkout", "-b", "change/limpio") | Out-Null
        $rutaAcentos = "$dir/docs/notas rápidas/guía de uso.md"
        Escribir-ArchivoUtf8 -Ruta $rutaAcentos -Contenido "# Guía`nTodo limpio.`n"
        Escribir-ArchivoUtf8 -Ruta "$dir/src/modulo.ps1" -Contenido "Write-Host 'ok'`n"
        Ejecutar-Git -Dir $dir -GitArgs @("add", "docs/notas rápidas/guía de uso.md") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "docs: agrega guia", "-m", "Spec-ID: limpio") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("add", "src/modulo.ps1") | Out-Null
        Ejecutar-Git -Dir $dir -GitArgs @("commit", "-m", "feat: agrega modulo", "-m", "Spec-ID: limpio") | Out-Null
        $head = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "HEAD")

        $res = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($res.ExitCode -eq 0) "Un PR válido con acentos y espacios debe salir en 0: $($res.Output)"

        $blobSha = Ejecutar-Git -Dir $dir -GitArgs @("rev-parse", "${head}:src/modulo.ps1")
        $objPath = Join-Path $dir ".git/objects/$($blobSha.Substring(0, 2))/$($blobSha.Substring(2))"
        Remove-Item -Path $objPath -Force
        $resFalla = Ejecutar-ControlPrCheck -RepoDir $dir -BaseSha $base -HeadSha $head
        Afirmar ($resFalla.ExitCode -ne 0) "Debe fallar con código distinto de 0 si un comando de git falla después de merge-base"
    }
}

# test-plan: pr-check-controles-mecanicos/S12
Probar "S12 Paso seguro en pr-check.yml" {
    $contenido = Get-Content -Path $prCheckWorkflow -Raw
    Afirmar ($contenido -match "uses:\s*actions/checkout@v4") "Debe usar actions/checkout@v4"
    Afirmar ($contenido -match "persist-credentials:\s*false") "El checkout debe tener persist-credentials: false"
    $script = Obtener-ScriptPaso
    Afirmar (-not $script.Contains('${{')) 'El script del paso no debe contener interpolación ${{.'
    Afirmar ($contenido -match "(?m)^permissions:\s*\r?\n\s+contents:\s*read\s*\r?\n\s+pull-requests:\s*read") "permissions debe mantener solo permisos read"
    Afirmar (-not ($contenido -match "(?m)^\s+[a-z-]+:\s*write\b")) "permissions no debe tener permisos write"
}

# test-plan: pr-check-controles-mecanicos/S13
Probar "S13 Mensaje para ramas de Dependabot en Check branch name" {
    $contenido = Get-Content -Path $prCheckWorkflow -Raw
    Afirmar ($contenido -match "(?s)-\s+name:\s*Check branch name\b(.*?)(?=\r?\n\s*-\s+name:|\z)") "No se encontró el paso Check branch name"
    $paso = $Matches[1]
    Afirmar ($paso.Contains("dependabot/")) "Check branch name debe contemplar dependabot/"
    Afirmar ($paso -match "(?s)dependabot/.*(odd/.*change/|change/.*odd/)") "El mensaje de dependabot/ debe mencionar odd/ y change/"
}

# test-plan: pr-check-controles-mecanicos/S14
Probar "S14 Reglas actualizadas en fuente, plantillas y CLAUDE.md" {
    $archivos = @($reglasFuente) + $plantillas + @($claudeMd)
    foreach ($archivo in $archivos) {
        $texto = Get-Content -Path $archivo -Raw
        Afirmar ($texto.Contains("UTF-8 sin BOM")) "Falta 'UTF-8 sin BOM' en $archivo"
        Afirmar (-not $texto.Contains("primeros 3 bytes")) "No debe decir 'primeros 3 bytes' en $archivo"
    }

    $claudeTexto = Get-Content -Path $claudeMd -Raw
    Afirmar ($claudeTexto -match "(?ms)^## Reglas globales[^\r\n]*\r?\n(.*?)(?=^## |\z)") "Falta '## Reglas globales' en CLAUDE.md"
    $seccionReglas = $Matches[1]
    Afirmar ($seccionReglas -match "(?m)^7\.\s+(.+)$") "Falta la regla 7 en '## Reglas globales' de CLAUDE.md"
    $regla7 = $Matches[1]
    Afirmar ($regla7.Contains("BOM")) "Regla 7 de CLAUDE.md debe nombrar BOM"
    Afirmar ($regla7.Contains("cada commit")) "Regla 7 de CLAUDE.md debe nombrar Spec-ID en cada commit"
    Afirmar ($regla7.Contains("no mezclen")) "Regla 7 de CLAUDE.md debe nombrar commits separados"
    Afirmar ($regla7.Contains("contenido")) "Regla 7 de CLAUDE.md debe nombrar credenciales en el contenido"
}

if ($script:HayFallas) { exit 1 }
