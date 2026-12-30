# tests/elegir-constructor.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
. "$repoRoot/scripts/comun.ps1"

function Ejecutar-ScriptPwsh {
    param(
        [string]$ScriptPath,
        [string]$Argumentos = ""
    )
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "pwsh"
    $psi.Arguments = "-NoProfile -File `"$ScriptPath`" $Argumentos"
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

# test-plan: elegir-constructor/S01
Probar "S01 Contrato / Partes del contrato" {
    $ruta = Join-Path $repoRoot "templates/fuente/fragmentos/contrato-constructor.md"
    Afirmar (Test-Path $ruta) "Debe existir contrato-constructor.md"
    $txt = Get-Content -Path $ruta -Raw -Encoding UTF8
    Afirmar ($txt -match "(?i)recibe") "Debe incluir parte Recibe"
    Afirmar ($txt -match "(?i)puede tocar") "Debe incluir parte Puede tocar"
    Afirmar ($txt -match "(?i)prohibido") "Debe incluir parte Prohibido"
    Afirmar ($txt -match "(?i)entrega") "Debe incluir parte Entrega"
    Afirmar ($txt -match "(?i)prevalece") "Debe decir que prevalece sobre reglas de arquitecto"
    Afirmar (-not ($txt -match "(?i)\bagy\b|Antigravity|Gemini|Sonnet|Opus")) "No debe nombrar IAs ni modelos"
}

# test-plan: elegir-constructor/S02
Probar "S02 Contrato / Prohibiciones del rol" {
    $ruta = Join-Path $repoRoot "templates/fuente/fragmentos/contrato-constructor.md"
    Afirmar (Test-Path $ruta) "Debe existir contrato-constructor.md"
    $txt = Get-Content -Path $ruta -Raw -Encoding UTF8
    Afirmar ($txt -match "(?i)specs") "Debe prohibir cambiar specs"
    Afirmar ($txt -match "proposal\.md") "Debe prohibir cambiar proposal.md"
    Afirmar ($txt -match "design\.md") "Debe prohibir cambiar design.md"
    Afirmar ($txt -match "(?i)texto de las tareas") "Debe prohibir cambiar el texto de las tareas"
    Afirmar ($txt -match "(?i)verificar") "Debe prohibir verificar"
    Afirmar ($txt -match "(?i)archivar") "Debe prohibir archivar"
    Afirmar ($txt -match "(?i)mergear") "Debe prohibir mergear"
    Afirmar ($txt -match "(?i)lanzar a otro agente") "Debe prohibir lanzar a otro agente"
}

# test-plan: elegir-constructor/S03
Probar "S03 Contrato / Entrega commiteada" {
    $ruta = Join-Path $repoRoot "templates/fuente/fragmentos/contrato-constructor.md"
    Afirmar (Test-Path $ruta) "Debe existir contrato-constructor.md"
    $txt = Get-Content -Path $ruta -Raw -Encoding UTF8
    Afirmar ($txt -match "(?i)commitead") "Debe exigir entrega commiteada"
    Afirmar ($txt -match "openspec/") "Debe mencionar openspec/ en commit aparte"
    Afirmar ($txt -match "Spec-ID") "Debe mencionar trailer Spec-ID"
    Afirmar ($txt -match "(?i)resumen.*evidencia") "Debe exigir resumen con evidencia"
}

# test-plan: elegir-constructor/S04
Probar "S04 Contrato / Tarea fuera del rol" {
    $ruta = Join-Path $repoRoot "templates/fuente/fragmentos/contrato-constructor.md"
    Afirmar (Test-Path $ruta) "Debe existir contrato-constructor.md"
    $txt = Get-Content -Path $ruta -Raw -Encoding UTF8
    Afirmar ($txt -match "\[ \]") "Debe indicar dejar la tarea en [ ]"
    Afirmar ($txt -match "(?i)(informa|resumen)") "Debe indicar informarlo"
}

# test-plan: elegir-constructor/S05
Probar "S05 Agente generado / Mismo cuerpo en los dos agentes" {
    $claudePath = Join-Path $repoRoot ".claude/agents/constructor.md"
    $agyPath = Join-Path $repoRoot "templates/antigravity/agents/constructor.md"
    Afirmar (Test-Path $claudePath) "Debe existir .claude/agents/constructor.md"
    Afirmar (Test-Path $agyPath) "Debe existir templates/antigravity/agents/constructor.md"

    $claudePartes = Separar-FrontmatterYCuerpo (Get-Content -Path $claudePath -Raw -Encoding UTF8)
    $agyPartes = Separar-FrontmatterYCuerpo (Get-Content -Path $agyPath -Raw -Encoding UTF8)
    Afirmar ($claudePartes.Cuerpo -eq $agyPartes.Cuerpo) "Los dos agentes deben tener exactamente el mismo cuerpo"

    $reglas = (Get-Content -Path "$repoRoot/templates/fuente/fragmentos/reglas-ejecucion.md" -Raw -Encoding UTF8).Trim() -replace "`r`n", "`n"
    $odd = (Get-Content -Path "$repoRoot/templates/fuente/fragmentos/handoff-odd.md" -Raw -Encoding UTF8).Trim() -replace "`r`n", "`n"
    $contrato = (Get-Content -Path "$repoRoot/templates/fuente/fragmentos/contrato-constructor.md" -Raw -Encoding UTF8).Trim() -replace "`r`n", "`n"
    Afirmar ($claudePartes.Cuerpo.Contains($contrato)) "Debe contener el contrato"
    Afirmar ($claudePartes.Cuerpo.Contains($reglas)) "Debe contener las 8 reglas"
    Afirmar ($claudePartes.Cuerpo.Contains($odd)) "Debe contener el handoff ODD"
}

# test-plan: elegir-constructor/S06
Probar "S06 Agente generado / Edición a mano detectada" {
    Con-CarpetaTemporal { param($dir)
        Copiar-RepoTemporal $dir
        $claudeAgent = Join-Path $dir ".claude/agents/constructor.md"
        Afirmar (Test-Path $claudeAgent) "Debe existir .claude/agents/constructor.md en la copia"
        Add-Content -Path $claudeAgent -Value "`n# editado a mano" -Encoding UTF8

        $res = Ejecutar-ScriptPwsh -ScriptPath (Join-Path $dir "scripts/generar-plantillas.ps1") -Argumentos "-Comprobar"
        Afirmar ($res.ExitCode -ne 0) "-Comprobar debe fallar si se editó constructor.md. Salida: $($res.Output)"
        Afirmar ($res.Output -match "constructor\.md") "Debe nombrar constructor.md: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S07
Probar "S07 Agente generado / Herramientas de cada agente" {
    $claudePartes = Separar-FrontmatterYCuerpo (Get-Content -Path "$repoRoot/.claude/agents/constructor.md" -Raw -Encoding UTF8)
    $agyPartes = Separar-FrontmatterYCuerpo (Get-Content -Path "$repoRoot/templates/antigravity/agents/constructor.md" -Raw -Encoding UTF8)

    Afirmar ($claudePartes.Frontmatter -match "(?m)^model:\s*sonnet\s*$") "Claude debe usar model: sonnet"
    Afirmar ($claudePartes.Frontmatter -match "(?m)^disallowedTools:\s*Agent\s*$") "Claude debe prohibir Agent"
    Afirmar (-not ($claudePartes.Frontmatter -match "permissionMode")) "Claude no debe fijar permissionMode"

    Afirmar ($agyPartes.Frontmatter -match "read_file") "agy debe declarar read_file"
    Afirmar ($agyPartes.Frontmatter -match "edit_file") "agy debe declarar edit_file"
    Afirmar ($agyPartes.Frontmatter -match "write_file") "agy debe declarar write_file"
    Afirmar ($agyPartes.Frontmatter -match "run_command") "agy debe declarar run_command"
    Afirmar (-not ($agyPartes.Frontmatter -match "invoke_subagent|swarm")) "agy no debe declarar subagentes"
}

# test-plan: elegir-constructor/S08
Probar "S08 Instalación / Máquina con Antigravity" {
    Con-CarpetaTemporal { param($dest)
        New-Item -ItemType Directory -Path (Join-Path $dest ".gemini") -Force | Out-Null
        $res = Ejecutar-ScriptPwsh -ScriptPath "$repoRoot/scripts/instalar.ps1" -Argumentos "-Destino `"$dest`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "instalar.ps1 debe salir con 0. Salida: $($res.Output)"

        $claudeDest = Join-Path $dest ".claude/agents/constructor.md"
        $agyDest = Join-Path $dest ".gemini/config/agents/constructor.md"
        Afirmar (Test-Path $claudeDest) "Debe instalarse .claude/agents/constructor.md"
        Afirmar (Test-Path $agyDest) "Debe instalarse .gemini/config/agents/constructor.md"

        $manifiesto = Get-Content -Path (Join-Path $dest ".claude/.sdd-global-config.json") -Raw -Encoding UTF8
        Afirmar ($manifiesto -match "\.claude/agents/constructor\.md") "Debe figurar en el manifiesto"
        Afirmar ($manifiesto -match "\.gemini/config/agents/constructor\.md") "Debe figurar en el manifiesto"
    }
}

# test-plan: elegir-constructor/S09
Probar "S09 Instalación / Máquina sin Antigravity" {
    Con-CarpetaTemporal { param($dest)
        $res = Ejecutar-ScriptPwsh -ScriptPath "$repoRoot/scripts/instalar.ps1" -Argumentos "-Destino `"$dest`" -SinVault"
        Afirmar ($res.ExitCode -eq 0) "instalar.ps1 debe salir con 0. Salida: $($res.Output)"
        Afirmar (Test-Path (Join-Path $dest ".claude/agents/constructor.md")) "Debe instalarse .claude/agents/constructor.md"
        Afirmar (-not (Test-Path (Join-Path $dest ".gemini"))) "No debe crearse .gemini"
    }
}

# test-plan: elegir-constructor/S10
Probar "S10 Instalación / Agente propio con el mismo nombre" {
    Con-CarpetaTemporal { param($dest)
        New-Item -ItemType Directory -Path (Join-Path $dest ".claude/agents") -Force | Out-Null
        Set-Content -Path (Join-Path $dest ".claude/agents/constructor.md") -Value "agente propio" -Encoding UTF8

        $res = Ejecutar-ScriptPwsh -ScriptPath "$repoRoot/scripts/instalar.ps1" -Argumentos "-Destino `"$dest`" -SinVault"
        Afirmar ($res.ExitCode -ne 0) "Debe frenar con código distinto de 0"
        Afirmar ($res.Output -match "con cambios locales") "Debe listar con cambios locales: $($res.Output)"
        $contenido = (Get-Content -Path (Join-Path $dest ".claude/agents/constructor.md") -Raw -Encoding UTF8).Trim()
        Afirmar ($contenido -eq "agente propio") "No debe sobrescribir sin -Forzar"
    }
}

# test-plan: elegir-constructor/S28
Probar "S28 Huella / Fuentes de la huella" {
    Con-CarpetaTemporal { param($dir)
        Copiar-RepoTemporal $dir
        $huellaBase = Obtener-HuellaInstalacion -RepoRoot $dir

        $claudeAgent = Join-Path $dir ".claude/agents/constructor.md"
        Afirmar (Test-Path $claudeAgent) "Debe existir .claude/agents/constructor.md"
        Add-Content -Path $claudeAgent -Value "`n# cambio1" -Encoding UTF8
        $huellaClaude = Obtener-HuellaInstalacion -RepoRoot $dir
        Afirmar ($huellaClaude -ne $huellaBase) "Cambiar .claude/agents/constructor.md debe cambiar la huella"
    }

    Con-CarpetaTemporal { param($dir)
        Copiar-RepoTemporal $dir
        $huellaBase = Obtener-HuellaInstalacion -RepoRoot $dir

        $agyAgent = Join-Path $dir "templates/antigravity/agents/constructor.md"
        Afirmar (Test-Path $agyAgent) "Debe existir templates/antigravity/agents/constructor.md"
        Add-Content -Path $agyAgent -Value "`n# cambio2" -Encoding UTF8
        $huellaAgy = Obtener-HuellaInstalacion -RepoRoot $dir
        Afirmar ($huellaAgy -ne $huellaBase) "Cambiar templates/antigravity/agents/constructor.md debe cambiar la huella"
    }
}

# test-plan: elegir-constructor/S19
Probar "S19 Elección / agy con otro modelo" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "--con\s+agy\|claude") "Debe documentar --con agy|claude"
    Afirmar ($skill -match "--modelo") "Debe documentar --modelo"
    Afirmar ($skill -match "--agent constructor") "Debe pasar --agent constructor a agy"
    Afirmar ($skill -match "--model") "Debe pasar --model a agy cuando se pide modelo"
}

# test-plan: elegir-constructor/S20
Probar "S20 Elección / Claude como constructor" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "subagent_type.*constructor") "Debe lanzar el subagente constructor"
    Afirmar ($skill -match "(?i)sonnet") "Debe indicar Sonnet por defecto para Claude"
    Afirmar ($skill -match "(?i)segundo plano") "Debe lanzarse en segundo plano"
    Afirmar ($skill -match "(?i)no.*openspec-apply-change") "Debe indicar no pedirle openspec-apply-change al subagente"
}

# test-plan: elegir-constructor/S21
Probar "S21 Elección / Claude con otro modelo" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "haiku" -and $skill -match "opus") "Debe listar modelos válidos de Claude (ej. haiku, sonnet, opus)"
}

# test-plan: elegir-constructor/S22
Probar "S22 Sin reemplazo / Agente constructor sin instalar" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "instalar\.ps1" -and $skill -match "(?i)reiniciar") "Debe pedir correr instalar.ps1 y reiniciar si falta el agente"
    Afirmar ($skill -match "(?i)no.*sin.*agente|nunca.*sin --agent constructor") "No debe lanzar sin el agente constructor"
}

# test-plan: elegir-constructor/S23
Probar "S23 Sin reemplazo / Dato inválido: constructor o modelo desconocido" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "(?i)valores válidos" -and $skill -match "(?i)no.*reemplaz|no lanza") "Debe informar valores válidos y no reemplazar sin pedido"
}

# test-plan: elegir-constructor/S24
Probar "S24 Modo autónomo opcional / Apply con --auto y ODD" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    $oddSkill = Get-Content -Path "$repoRoot/skills/odd-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match 'agy -p "/openspec-apply-change <nombre>".*--agent constructor') "Apply con --auto debe incluir --agent constructor"
    Afirmar ($skill -match 'agy -p "/odd-apply <nombre>".*--agent constructor') "ODD con --auto debe incluir --agent constructor"
    Afirmar ($skill -match "(?i)--model.*solo si") "Debe pasar --model solo si se pidió"
    Afirmar ($oddSkill -match "--con" -and $oddSkill -match "--modelo") "odd-change paso 7 debe mencionar --con y --modelo"
}

# test-plan: elegir-constructor/S25
Probar "S25 Verify después del Agente / Revisión del constructor" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "revisar-constructor\.ps1") "Debe correr revisar-constructor.ps1 al terminar"
    Afirmar ($skill -match "SDD_CONFIG_REPO") "Debe verificar SDD_CONFIG_REPO"
    Afirmar ($skill -match "(?i)frena.*sin.*PR|antes de /branch-pr") "Debe frenar antes de /branch-pr si la revisión falla"
}

# test-plan: elegir-constructor/S26
Probar "S26 Cuándo frena / Subagente cortado y revisión distinta de 0" {
    $skill = Get-Content -Path "$repoRoot/skills/openspec-apply-change/SKILL.md" -Raw -Encoding UTF8
    Afirmar ($skill -match "(?i)subagente falla o se corta") "Debe frenar si el subagente falla o se corta"
    Afirmar ($skill -match "(?i)revisión.*distint[ao] de 0|revisión.*no da.*0") "Debe frenar si la revisión no da 0"
}

# test-plan: elegir-constructor/S27
Probar "S27 Modo autónomo documentado / Reglas y guías" {
    $claude = Get-Content -Path "$repoRoot/.claude/CLAUDE.md" -Raw -Encoding UTF8
    $readme = Get-Content -Path "$repoRoot/README.md" -Raw -Encoding UTF8
    $modoUso = Get-Content -Path "$repoRoot/docs/modo-de-uso.md" -Raw -Encoding UTF8

    foreach ($doc in @($claude, $readme, $modoUso)) {
        Afirmar ($doc -match "--auto") "Debe nombrar --auto"
        Afirmar ($doc -match "--con") "Debe nombrar --con"
        Afirmar ($doc -match "--modelo") "Debe nombrar --modelo"
    }
    Afirmar ($claude -match "(?i)sesión arquitecta") "Regla absoluta debe aclarar que vale para la sesión arquitecta"
    Afirmar ($claude -match "constructor") "Regla absoluta debe mencionar el agente constructor"
}

if ($script:HayFallas) { exit 1 }
