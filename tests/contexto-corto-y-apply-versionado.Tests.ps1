# tests/contexto-corto-y-apply-versionado.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$claudePath = Join-Path $repoRoot ".claude/CLAUDE.md"
$readmePath = Join-Path $repoRoot "README.md"
$modoUsoPath = Join-Path $repoRoot "docs/modo-de-uso.md"
$workflowPath = Join-Path $repoRoot "docs/workflow.md"
$reglasFuentePath = Join-Path $repoRoot "templates/fuente/fragmentos/reglas-ejecucion.md"
$proposeSkillPath = Join-Path $repoRoot "skills/openspec-propose/SKILL.md"
$verifySkillPath = Join-Path $repoRoot "skills/openspec-verify-change/SKILL.md"
$archiveSkillPath = Join-Path $repoRoot "skills/openspec-archive-change/SKILL.md"
$oddSkillPath = Join-Path $repoRoot "skills/odd-change/SKILL.md"

function Leer-Normalizado {
    param([string]$Ruta)
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "\r\n", "`n")
}

function Extraer-Seccion {
    param(
        [string]$Texto,
        [string]$Encabezado,
        [string]$Nivel = "##"
    )
    $esc = [regex]::Escape($Encabezado)
    $patron = "(?ms)^$esc\n(.*?)(?=^$Nivel |\z)"
    $m = [regex]::Match($Texto, $patron)
    if ($m.Success) {
        return $m.Groups[1].Value
    }
    return ""
}

# test-plan: contexto-corto-y-apply-versionado/S01
Probar "S01 Una sola entrada al contexto / Inicio de sesión" {
    $claude = Leer-Normalizado $claudePath

    $secInicio = Extraer-Seccion -Texto $claude -Encabezado "## Al iniciar cada sesión" -Nivel "##"
    Afirmar ($secInicio.Length -gt 0) "Debe existir '## Al iniciar cada sesión' en CLAUDE.md"
    Afirmar ($secInicio.Contains("context.md")) "'## Al iniciar cada sesión' debe pedir context.md"
    Afirmar ($secInicio.Contains("arquitectura.md")) "'## Al iniciar cada sesión' debe pedir arquitectura.md"
    Afirmar ($secInicio -match "solo si.*context\.md.*enlaza") "'## Al iniciar cada sesión' debe indicar que las notas se abren solo si context.md las enlaza"
    Afirmar (-not $secInicio.Contains("_index.md")) "'## Al iniciar cada sesión' no debe pedir leer _index.md"
    Afirmar (-not $secInicio.Contains("últimas 3 notas")) "'## Al iniciar cada sesión' no debe pedir leer las últimas 3 notas"

    $secTabla = Extraer-Seccion -Texto $claude -Encabezado "### Cuándo actuar" -Nivel "###"
    $lineaInicio = ($secTabla -split "`n" | Where-Object { $_ -match "^\| Inicio de sesión \|" }) -join "`n"
    Afirmar ($lineaInicio.Length -gt 0) "Debe existir la fila 'Inicio de sesión' en '### Cuándo actuar'"
    Afirmar ($lineaInicio.Contains("context.md")) "La fila 'Inicio de sesión' debe pedir context.md"
    Afirmar ($lineaInicio.Contains("arquitectura.md")) "La fila 'Inicio de sesión' debe pedir arquitectura.md"
    Afirmar (-not $lineaInicio.Contains("últimas 3 notas")) "La fila 'Inicio de sesión' no debe pedir últimas 3 notas"
}

# test-plan: contexto-corto-y-apply-versionado/S02
Probar "S02 Una sola entrada al contexto / Otra máquina" {
    $readme = Leer-Normalizado $readmePath
    Afirmar ($readme -match "context\.md.*vive en el vault.*no en el repo") "README.md debe explicar que context.md vive en el vault y no en el repo"
    Afirmar ($readme -match "No confundirlo con.*context:.*openspec/config\.yaml") "README.md debe aclarar no confundirlo con context: de openspec/config.yaml"
    Afirmar ($readme -match "otra máquina.*vault clonado.*git pull") "README.md debe indicar que otra máquina lo lee con el vault clonado y git pull"
}

# test-plan: contexto-corto-y-apply-versionado/S03
Probar "S03 Tamaño de context.md / Cierre número cuatro" {
    $claude = Leer-Normalizado $claudePath
    $sec = Extraer-Seccion -Texto $claude -Encabezado "### Formato de context.md" -Nivel "###"
    Afirmar ($sec.Length -gt 0) "Debe existir '### Formato de context.md' en CLAUDE.md"
    Afirmar ($sec.Contains("80 líneas")) "Debe indicar límite de 80 líneas"
    Afirmar ($sec.Contains("8 KB")) "Debe indicar límite de 8 KB"
    Afirmar ($sec -match "sin.*Antes:") "Debe indicar que ## Estado actual no encadena 'Antes:'"
    Afirmar ($sec -match "últimos 3 cierres") "Debe indicar últimos 3 cierres en ## Decisiones recientes"
    Afirmar ($sec -match "más viejo|_index\.md") "Debe indicar qué pasa al agregar el cuarto cierre (quitar el más viejo, sigue en archive/ y _index.md)"
}

# test-plan: contexto-corto-y-apply-versionado/S04
Probar "S04 Tamaño de context.md / Skills que escriben el contexto" {
    $skills = @(
        @{ Nombre = "openspec-propose"; Ruta = $proposeSkillPath },
        @{ Nombre = "openspec-verify-change"; Ruta = $verifySkillPath },
        @{ Nombre = "openspec-archive-change"; Ruta = $archiveSkillPath },
        @{ Nombre = "odd-change"; Ruta = $oddSkillPath }
    )
    foreach ($s in $skills) {
        $txt = Leer-Normalizado $s.Ruta
        Afirmar ($txt -match "Formato de context\.md|límite.*CLAUDE\.md") "$($s.Nombre) debe remitir al formato y límite de CLAUDE.md"
        Afirmar (-not ($txt -match "Keep the last 2-3|últimas 2-3 decisiones")) "$($s.Nombre) no debe repetir la regla vieja de 2-3 decisiones"
    }
}

# test-plan: contexto-corto-y-apply-versionado/S05
Probar "S05 Acortar sin perder información / Contexto de 220 KB" {
    $claude = Leer-Normalizado $claudePath
    $sec = Extraer-Seccion -Texto $claude -Encabezado "### Formato de context.md" -Nivel "###"
    Afirmar ($sec.Contains("AAAA-MM-DD-contexto-anterior.md")) "Debe indicar copiar a archive\AAAA-MM-DD-contexto-anterior.md si supera el límite"
    Afirmar ($sec.Contains("_index.md")) "Debe indicar enlazar la copia en _index.md"
    Afirmar ($sec -match "pendientes.*vigentes") "Debe indicar conservar los pendientes y avisos vigentes"
}

# test-plan: contexto-corto-y-apply-versionado/S06
Probar "S06 Acortar sin perder información / Copia del mismo día" {
    $claude = Leer-Normalizado $claudePath
    $sec = Extraer-Seccion -Texto $claude -Encabezado "### Formato de context.md" -Nivel "###"
    Afirmar ($sec -match "si ya existe.*agregar al final") "Debe indicar que si la copia del día ya existe, se agrega al final sin sobrescribirla"
}

# test-plan: contexto-corto-y-apply-versionado/S07
Probar "S07 Notas de apply versionadas / Nota limpia" {
    $verify = Leer-Normalizado $verifySkillPath
    $matchesAdd = [regex]::Matches($verify, "git -C \`$vault add -f")
    Afirmar ($matchesAdd.Count -ge 2) "openspec-verify-change debe incluir 'git -C `$vault add -f' en ambos métodos (encontrados: $($matchesAdd.Count))"

    Con-CarpetaTemporal {
        param($dir)
        git -C $dir init -q | Out-Null
        "projects/*/apply/" | Out-File -FilePath (Join-Path $dir ".gitignore") -Encoding ascii
        $applyDir = Join-Path $dir "projects/demo/apply"
        New-Item -ItemType Directory -Path $applyDir -Force | Out-Null
        "resumen a" | Out-File -FilePath (Join-Path $applyDir "2026-12-30-a.md") -Encoding utf8
        "resumen b" | Out-File -FilePath (Join-Path $applyDir "2026-12-30-b.md") -Encoding utf8

        git -C $dir add -f "projects/demo/apply/2026-12-30-a.md" 2>&1 | Out-Null
        $staged = @(git -C $dir diff --cached --name-only)
        Afirmar ($staged.Count -eq 1) "Solo debe quedar 1 archivo en stage, encontrados: $($staged.Count)"
        Afirmar ($staged[0] -eq "projects/demo/apply/2026-12-30-a.md") "Debe agregarse solo la nota indicada: $($staged[0])"
    }
}

# test-plan: contexto-corto-y-apply-versionado/S08
Probar "S08 Notas de apply versionadas / Nota con un dato sensible" {
    $verify = Leer-Normalizado $verifySkillPath
    $matchesOmit = [regex]::Matches($verify, "<DATO OMITIDO>")
    Afirmar ($matchesOmit.Count -ge 2) "openspec-verify-change debe indicar reemplazar por <DATO OMITIDO> en ambos métodos"
    Afirmar ($verify -match "no.*sub|no la sube|do NOT stage") "openspec-verify-change debe indicar que no se sube la nota si tiene un dato sensible"

    $regla7 = Leer-Normalizado $reglasFuentePath
    Afirmar ($regla7.Contains("Claude lo revisa y lo sube en el verify")) "La regla 7 en reglas-ejecucion.md debe decir que Claude lo revisa y lo sube en el verify"
    Afirmar (-not $regla7.Contains("la carpeta está en el ``.gitignore`` del vault")) "La regla 7 ya no debe decir el motivo viejo entre paréntesis"
}

# test-plan: contexto-corto-y-apply-versionado/S09
Probar "S09 El vault documenta la carpeta de resúmenes del apply / Carpeta documentada y Estructura del vault en el CLAUDE.md" {
    foreach ($ruta in @($readmePath, $modoUsoPath, $workflowPath)) {
        $txt = Leer-Normalizado $ruta
        Afirmar ($txt -match "projects/(<proyecto>|\*)/apply/") "$ruta debe mencionar projects/<proyecto>/apply/ o projects/*/apply/"
        Afirmar ($txt -match "verify.*sube") "$ruta debe explicar que el verify sube solo la nota revisada"
    }

    $claude = Leer-Normalizado $claudePath
    $secEst = Extraer-Seccion -Texto $claude -Encabezado "### Estructura del vault" -Nivel "###"
    Afirmar ($secEst.Contains("apply\")) "### Estructura del vault debe incluir apply\"
    Afirmar ($secEst.Contains("local hasta que el verify sube la nota")) "### Estructura del vault debe marcar apply\ como local hasta que el verify sube la nota"
}

# test-plan: contexto-corto-y-apply-versionado/S10
Probar "S10 Cierre en el vault de Obsidian / El inicio de sesión lee la nota" {
    $odd = Leer-Normalizado $oddSkillPath
    Afirmar ($odd -match "Decisiones recientes.*enlace|Formato de context\.md") "odd-change debe actualizar ## Decisiones recientes con el enlace según Formato de context.md"
    $claude = Leer-Normalizado $claudePath
    $secInicio = Extraer-Seccion -Texto $claude -Encabezado "## Al iniciar cada sesión" -Nivel "##"
    Afirmar ($secInicio.Contains("context.md")) "El inicio de sesión lee context.md"
}

if ($script:HayFallas) { exit 1 } else { exit 0 }
