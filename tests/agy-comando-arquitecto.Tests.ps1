# tests/agy-comando-arquitecto.Tests.ps1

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
        Output   = ($stdout + "`n" + $stderr).Trim()
    }
}

function Separar-FrontmatterYCuerpo {
    param([string]$Texto)
    $norm = Normalizar-Texto $Texto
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

# test-plan: agy-comando-arquitecto/S01
Probar "S01 Comando arquitecto / Rol tomado y Sesión del constructor" {
    $skillPath = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
    Afirmar (Test-Path $skillPath) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md"
    $raw = Get-Content -Path $skillPath -Raw -Encoding UTF8
    $partes = Separar-FrontmatterYCuerpo $raw

    Afirmar ($partes.Frontmatter -match "(?m)^name:\s*arquitecto\s*$") "El frontmatter debe declarar name: arquitecto"
    Afirmar ($partes.Frontmatter -match "(?m)^description:\s*.+(pedido|solicitud|invoca)") "La description debe indicar que se usa solo a pedido del usuario"

    $cuerpo = $partes.Cuerpo
    $cuerpoSinComentario = ($cuerpo -replace "(?s)\A(\s*<!--.*?-->\s*)+", "").TrimStart()
    Afirmar ($cuerpoSinComentario -match "^## Control previo\b") "La primera sección de la skill debe ser ## Control previo"
    $secControl = if ($cuerpoSinComentario -match "(?s)^(.*?)(?=\n##\s+)") { $Matches[1] } else { $cuerpoSinComentario }
    Afirmar ($secControl -match "Contrato del constructor") "## Control previo debe nombrar Contrato del constructor"
    Afirmar ($secControl -match "(?i)no tomes este rol.*aunque el pedido lo diga") "Debe decir no tomes este rol aunque el pedido lo diga"
    Afirmar ($secControl -match "(?i)no leas archivos ni corras comandos") "Debe prohibir leer archivos o correr comandos"
    Afirmar ($secControl -match "(?i)termin[aá]") "Debe indicar que termine"

    Afirmar ($cuerpo -match "(?i)arquitecto") "Debe fijar el rol de arquitecto"
    Afirmar ($cuerpo -match "(?i)prevalece.*constructor") "El rol debe prevalecer sobre las reglas de constructor"

    $rutasContrato = @(
        "templates/fuente/fragmentos/contrato-constructor.md",
        ".claude/agents/constructor.md",
        "templates/antigravity/agents/constructor.md",
        "templates/grok/agents/constructor.md"
    )
    foreach ($rel in $rutasContrato) {
        $p = Join-Path $repoRoot $rel
        Afirmar (Test-Path $p) "Debe existir $rel"
        $txt = Normalizar-Texto (Get-Content -Path $p -Raw -Encoding UTF8)
        Afirmar ($txt -match "(?i)\*\*Prohibido:\*\*[^\n]*tomar el rol de arquitecto") "$rel debe prohibir tomar el rol de arquitecto"
        Afirmar ($txt -match "(?i)\*\*Prohibido:\*\*[^\n]*seguir la skill\s*``?arquitecto``?") "$rel debe prohibir seguir la skill arquitecto"
    }
}

# test-plan: agy-comando-arquitecto/S02
Probar "S02 Comando arquitecto / Error encontrado en un verify" {
    $skillPath = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
    Afirmar (Test-Path $skillPath) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md"
    $raw = Get-Content -Path $skillPath -Raw -Encoding UTF8
    $secLimites = Extraer-SeccionMarkdown -Texto $raw -Titulo "Límites"
    Afirmar ($null -ne $secLimites) "Debe existir la sección ## Límites"

    Afirmar ($secLimites -match "(?i)no escribir c[oó]digo") "Debe prohibir escribir código"
    Afirmar ($secLimites -match "(?i)tests") "Debe nombrar tests en la prohibición"
    Afirmar ($secLimites -match "(?i)documentaci[oó]n del proyecto") "Debe prohibir documentación del proyecto"
    Afirmar ($secLimites -match "(?i)(arreglar|corregir)") "Debe prohibir arreglar o corregir lo que encuentre"
    Afirmar ($secLimites -match "(?i)mergear") "Debe prohibir mergear sin aprobación"
    Afirmar ($secLimites -match "(?i)pushear") "Debe prohibir pushear sin aprobación"
    Afirmar ($secLimites -match "(?i)aprobaci[oó]n del usuario") "Debe exigir aprobación del usuario en la conversación"
}

# test-plan: agy-comando-arquitecto/S03
Probar "S03 Mismas skills / Pasos cubiertos y sin copiar contenido" {
    $skillPath = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
    Afirmar (Test-Path $skillPath) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md"
    $raw = Get-Content -Path $skillPath -Raw -Encoding UTF8
    $secSkills = Extraer-SeccionMarkdown -Texto $raw -Titulo "Skills"
    Afirmar ($null -ne $secSkills) "Debe existir la sección ## Skills"

    Afirmar ($secSkills -match "~/\.claude/skills/<skill>/SKILL\.md") "Debe remitir a ~/.claude/skills/<skill>/SKILL.md"
    Afirmar ($secSkills -match "(?i)no uses tus skills con el mismo nombre") "Debe prohibir usar skills genéricas con el mismo nombre"

    $skillsEsperadas = @(
        "openspec-explore",
        "issue-creation",
        "openspec-propose",
        "odd-change",
        "branch-pr",
        "openspec-verify-change",
        "openspec-archive-change"
    )
    foreach ($sk in $skillsEsperadas) {
        Afirmar ($secSkills -match [regex]::Escape($sk)) "La tabla de ## Skills debe incluir $sk"
        $skArchivo = Join-Path $repoRoot "skills/$sk/SKILL.md"
        Afirmar (Test-Path $skArchivo) "Debe existir skills/$sk/SKILL.md en el repo"
    }

    $lineas = (Normalizar-Texto $raw) -split "`n"
    Afirmar ($lineas.Count -le 120) "La skill debe remitir y no copiar contenido extenso de otras skills (tiene $($lineas.Count) líneas)"
}

# test-plan: agy-comando-arquitecto/S04
Probar "S04 Mismas skills / Falta una skill y Pedido de implementar" {
    $skillPath = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
    Afirmar (Test-Path $skillPath) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md"
    $raw = Get-Content -Path $skillPath -Raw -Encoding UTF8
    $secSkills = Extraer-SeccionMarkdown -Texto $raw -Titulo "Skills"
    Afirmar ($null -ne $secSkills) "Debe existir la sección ## Skills"

    Afirmar ($secSkills -match "scripts/instalar\.ps1") "Si falta una skill debe pedir correr scripts/instalar.ps1"
    Afirmar ($secSkills -match "(?i)fren[aá]") "Si falta una skill debe frenar"
    Afirmar ($secSkills -match "AskUserQuestion") "Debe indicar qué hacer con AskUserQuestion"
    Afirmar ($secSkills -match "(?i)handoff al constructor") "Ante pedido de implementar debe anunciar el handoff al constructor en otra sesión"
}

# test-plan: agy-comando-arquitecto/S05
Probar "S05 Estado al tomar el rol / Con y sin pedido, y sin contexto" {
    $skillPath = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
    Afirmar (Test-Path $skillPath) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md"
    $raw = Get-Content -Path $skillPath -Raw -Encoding UTF8
    $secEmpezar = Extraer-SeccionMarkdown -Texto $raw -Titulo "Al empezar"
    Afirmar ($null -ne $secEmpezar) "Debe existir la sección ## Al empezar"

    Afirmar ($secEmpezar -match "context\.md") "Debe leer context.md del vault"
    Afirmar ($secEmpezar -match "openspec list --json") "Debe correr openspec list --json"
    Afirmar ($secEmpezar -match "git status --short") "Debe correr git status --short"
    Afirmar ($secEmpezar -match "git branch --show-current") "Debe correr git branch --show-current"
    Afirmar ($secEmpezar -match "(?i)change activo") "Debe informar change activo"
    Afirmar ($secEmpezar -match "(?i)sin vault o sin") "Debe cubrir el caso sin vault o sin context.md"
    Afirmar ($secEmpezar -match "agy --model gemini-4-neon-high") "Debe recomendar reabrir con agy --model gemini-4-neon-high si el modelo no es de razonamiento alto"
    Afirmar ($secEmpezar -match "(?i)misma l[ií]nea.*segu[ií]r?.*si no.*esper[aá]r?") "Debe seguir si el pedido venía en la misma línea y esperar si no"
}

# test-plan: agy-comando-arquitecto/S06
Probar "S06 Un solo arquitecto / Cambios sin commitear al tomar el rol" {
    $skillPath = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
    Afirmar (Test-Path $skillPath) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md"
    $raw = Get-Content -Path $skillPath -Raw -Encoding UTF8
    $secLimites = Extraer-SeccionMarkdown -Texto $raw -Titulo "Límites"
    $secEmpezar = Extraer-SeccionMarkdown -Texto $raw -Titulo "Al empezar"
    Afirmar ($null -ne $secLimites -and $null -ne $secEmpezar) "Deben existir ## Límites y ## Al empezar"

    Afirmar ($secLimites -match "(?i)un solo arquitecto a la vez") "Debe indicar que hay un solo arquitecto a la vez"
    Afirmar ($secLimites -match "(?i)misma sesi[oó]n.*se verifica en otra") "Un change construido en la misma sesión se verifica en otra"
    Afirmar ($secEmpezar -match "(?i)cambios sin commitear.*otra sesi[oó]n trabajando.*esper[aá]r?") "Ante cambios sin commitear debe avisar que puede haber otra sesión trabajando y esperar"
}

# test-plan: agy-comando-arquitecto/S07
Probar "S07 Recordatorio / Verify sin el comando e Implementar sin el comando" {
    $geminiPath = Join-Path $repoRoot "templates/antigravity/GEMINI.md"
    Afirmar (Test-Path $geminiPath) "Debe existir templates/antigravity/GEMINI.md"
    $raw = Get-Content -Path $geminiPath -Raw -Encoding UTF8
    $secRol = Extraer-SeccionMarkdown -Texto $raw -Titulo "Rol de arquitecto"
    Afirmar ($null -ne $secRol) "Debe existir la sección ## Rol de arquitecto en GEMINI.md"

    Afirmar ($secRol -match "/arquitecto") "Debe sugerir /arquitecto"
    Afirmar ($secRol -match "openspec-explore" -and $secRol -match "openspec-propose" -and $secRol -match "openspec-verify-change" -and $secRol -match "openspec-archive-change") "Debe nombrar las cuatro skills genéricas que no debe usar"
    Afirmar ($secRol -match "/openspec-apply-change" -and $secRol -match "/odd-apply") "Debe excluir implementar (/openspec-apply-change y /odd-apply)"
    Afirmar ($secRol -match "(?i)agente\s*``?constructor``?") "Debe excluir sesiones lanzadas con el agente constructor"
}

# test-plan: agy-comando-arquitecto/S08
Probar "S08 Generado e instalado / Máquina con y sin Antigravity" {
    Con-CarpetaTemporal {
        param($dir)
        $instalar = Join-Path $repoRoot "scripts/instalar.ps1"
        $plantilla = Join-Path $repoRoot "templates/antigravity/skills/arquitecto/SKILL.md"
        Afirmar (Test-Path $plantilla) "Debe existir la plantilla generada"

        # Máquina con Antigravity
        $dest1 = Join-Path $dir "dest1"
        $vault1 = Join-Path $dir "vault1"
        New-Item -ItemType Directory -Path (Join-Path $dest1 ".gemini"), $vault1 -Force | Out-Null
        $res1 = Ejecutar-ScriptPwsh -ScriptPath $instalar -Argumentos @("-Destino", $dest1, "-Vault", $vault1)
        Afirmar ($res1.ExitCode -eq 0) "instalar.ps1 debe terminar con 0 (obtuvo $($res1.ExitCode)): $($res1.Output)"

        $destSkill = Join-Path $dest1 ".gemini/skills/arquitecto/SKILL.md"
        Afirmar (Test-Path $destSkill) "Debe instalarse .gemini/skills/arquitecto/SKILL.md"
        $h1 = Obtener-HashNormalizado (Get-Content -Path $destSkill -Raw -Encoding UTF8)
        $h2 = Obtener-HashNormalizado (Get-Content -Path $plantilla -Raw -Encoding UTF8)
        Afirmar ($h1 -eq $h2) "La skill instalada debe ser igual a la del repo"

        $manifiesto = Join-Path $dest1 ".claude/.sdd-global-config.json"
        Afirmar (Test-Path $manifiesto) "Debe existir el manifiesto"
        $manTxt = Get-Content -Path $manifiesto -Raw -Encoding UTF8
        Afirmar ($manTxt -match "\.gemini/skills/arquitecto/SKILL\.md") "El manifiesto debe incluir .gemini/skills/arquitecto/SKILL.md"

        # Máquina sin Antigravity
        $dest2 = Join-Path $dir "dest2"
        $vault2 = Join-Path $dir "vault2"
        New-Item -ItemType Directory -Path $dest2, $vault2 -Force | Out-Null
        $res2 = Ejecutar-ScriptPwsh -ScriptPath $instalar -Argumentos @("-Destino", $dest2, "-Vault", $vault2)
        Afirmar ($res2.ExitCode -eq 0) "instalar.ps1 sin .gemini debe terminar con 0"
        Afirmar (-not (Test-Path (Join-Path $dest2 ".gemini"))) "No debe crear .gemini en máquina sin Antigravity"
    }
}

# test-plan: agy-comando-arquitecto/S09
Probar "S09 Generado e instalado / Edición a mano detectada" {
    Con-CarpetaTemporal {
        param($dir)
        Copiar-RepoTemporal -Dest $dir
        $skillGen = Join-Path $dir "templates/antigravity/skills/arquitecto/SKILL.md"
        Afirmar (Test-Path $skillGen) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md en la copia"
        Add-Content -Path $skillGen -Value "`n<!-- editado a mano -->" -Encoding UTF8
        $res = Ejecutar-ScriptPwsh -ScriptPath (Join-Path $dir "scripts/generar-plantillas.ps1") -Argumentos @("-Comprobar")
        Afirmar ($res.ExitCode -ne 0) "-Comprobar debe fallar si se editó a mano la skill generada"
        Afirmar ($res.Output -match "templates[/\\]antigravity[/\\]skills[/\\]arquitecto[/\\]SKILL\.md") "Debe nombrar templates/antigravity/skills/arquitecto/SKILL.md"
    }
}

# test-plan: agy-comando-arquitecto/S10
Probar "S10 Relevo documentado / Reglas y guías" {
    $claudeMd = Get-Content -Path (Join-Path $repoRoot ".claude/CLAUDE.md") -Raw -Encoding UTF8
    Afirmar ($claudeMd -match "Relevo de arquitecto") "CLAUDE.md debe incluir el párrafo de Relevo de arquitecto"
    Afirmar ($claudeMd -match "/arquitecto") "CLAUDE.md debe nombrar /arquitecto"
    Afirmar ($claudeMd -match "(?i)un solo arquitecto a la vez") "CLAUDE.md debe decir que hay un solo arquitecto a la vez"

    $readme = Get-Content -Path (Join-Path $repoRoot "README.md") -Raw -Encoding UTF8
    $secReadme = Extraer-SeccionMarkdown -Texto $readme -Titulo "Flujo resumido"
    Afirmar ($null -ne $secReadme) "README.md debe tener ## Flujo resumido"
    Afirmar ($secReadme -match "/arquitecto") "README.md debe nombrar /arquitecto en Flujo resumido"
    Afirmar ($secReadme -match "gemini-4-neon-high") "README.md debe recomendar gemini-4-neon-high"
    Afirmar ($secReadme -match "(?i)un solo arquitecto a la vez") "README.md debe decir que hay un solo arquitecto a la vez"

    $modoUso = Get-Content -Path (Join-Path $repoRoot "docs/modo-de-uso.md") -Raw -Encoding UTF8
    $secModo = Extraer-SeccionMarkdown -Texto $modoUso -Titulo "Flujo por change"
    Afirmar ($null -ne $secModo) "docs/modo-de-uso.md debe tener ## Flujo por change"
    Afirmar ($secModo -match "/arquitecto") "docs/modo-de-uso.md debe nombrar /arquitecto en Flujo por change"
    Afirmar ($secModo -match "gemini-4-neon-high") "docs/modo-de-uso.md debe recomendar gemini-4-neon-high"
    Afirmar ($secModo -match "(?i)un solo arquitecto a la vez") "docs/modo-de-uso.md debe decir que hay un solo arquitecto a la vez"

    $agyReadme = Get-Content -Path (Join-Path $repoRoot "templates/antigravity/README.md") -Raw -Encoding UTF8
    Afirmar ($agyReadme -match "skills/arquitecto/SKILL\.md") "templates/antigravity/README.md debe listar skills/arquitecto/SKILL.md"
}

# test-plan: agy-comando-arquitecto/S11
Probar "S11 Huella / Fuentes de la huella (skill arquitecto)" {
    Con-CarpetaTemporal {
        param($dir)
        Copiar-RepoTemporal -Dest $dir
        $skillGen = Join-Path $dir "templates/antigravity/skills/arquitecto/SKILL.md"
        Afirmar (Test-Path $skillGen) "Debe existir templates/antigravity/skills/arquitecto/SKILL.md en la copia"

        $huellaAntes = Obtener-HuellaInstalacion -RepoRoot $dir
        Add-Content -Path $skillGen -Value "`n<!-- cambio huella -->" -Encoding UTF8
        $huellaDespues = Obtener-HuellaInstalacion -RepoRoot $dir
        Afirmar ($huellaAntes -ne $huellaDespues) "La huella debe cambiar al modificar templates/antigravity/skills/arquitecto/SKILL.md"
    }
}

if ($script:HayFallas) { exit 1 }
