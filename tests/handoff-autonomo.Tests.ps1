# tests/handoff-autonomo.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$applySkillPath = Join-Path $repoRoot "skills/openspec-apply-change/SKILL.md"
$oddSkillPath = Join-Path $repoRoot "skills/odd-change/SKILL.md"
$claudeMdPath = Join-Path $repoRoot ".claude/CLAUDE.md"
$readmePath = Join-Path $repoRoot "README.md"
$modoDeUsoPath = Join-Path $repoRoot "docs/modo-de-uso.md"
$adrPath = Join-Path $repoRoot "docs/adr/0012-handoff-autonomo-con-agy.md"
$visionPath = Join-Path $repoRoot "docs/arquitectura/vision.md"

function Leer-Normalizado {
    param([string]$Ruta)
    if (-not (Test-Path $Ruta)) { return "" }
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "\r\n", "`n")
}

function Extraer-ModoAutonomo {
    $txt = Leer-Normalizado $applySkillPath
    $m = [regex]::Match($txt, "(?ms)^## Modo autónomo\n(.*?)(?=^(?:## |\*\*Guardrails\*\*|\*\*Fluid Workflow)|\Z)")
    if ($m.Success) { return $m.Groups[1].Value }
    return ""
}

function Extraer-Paso6Apply {
    $txt = Leer-Normalizado $applySkillPath
    $m = [regex]::Match($txt, "(?ms)^6\. \*\*Announce handoff.*?\n(.*?)(?=^7\. |\Z)")
    if ($m.Success) { return $m.Groups[1].Value }
    return ""
}

function Extraer-Paso7Odd {
    $txt = Leer-Normalizado $oddSkillPath
    $m = [regex]::Match($txt, "(?ms)^7\. \*\*Anuncio de handoff:\*\*\n(.*?)(?=^8\. |\Z)")
    if ($m.Success) { return $m.Groups[1].Value }
    return ""
}

# test-plan: handoff-autonomo/S01
Probar "S01 Modo autónomo opcional / Apply con --auto" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec -ne "") "Debe existir la sección '## Modo autónomo' en skills/openspec-apply-change/SKILL.md"
    Afirmar ($sec.Contains("--auto")) "Modo autónomo debe mencionar '--auto'"
    Afirmar ($sec.Contains('agy -p "/openspec-apply-change <nombre>" --mode accept-edits')) "Modo autónomo debe incluir comando SDD con agy -p y --mode accept-edits"
    Afirmar ($sec.Contains("segundo plano") -and $sec.Contains("carpeta del repo")) "Modo autónomo debe indicar segundo plano y carpeta del repo"
}

# test-plan: handoff-autonomo/S02
Probar "S02 Modo autónomo opcional / Apply sin --auto" {
    $paso6 = Extraer-Paso6Apply
    Afirmar ($paso6.Contains('/openspec-apply-change <change-name>')) "Paso 6 debe anunciar '/openspec-apply-change <change-name>'"
    Afirmar ($paso6.Contains('/opsx-apply <change-name>')) "Paso 6 debe anunciar '/opsx-apply <change-name>'"
    Afirmar ($paso6.Contains("STOP — no hacer cambios de código")) "Paso 6 debe conservar el STOP manual"
}

# test-plan: handoff-autonomo/S03
Probar "S03 Modo autónomo opcional / ODD en modo autónomo" {
    $paso7 = Extraer-Paso7Odd
    Afirmar ($paso7.Contains("modo autónomo")) "Paso 7 de odd-change debe mencionar 'modo autónomo'"
    Afirmar ($paso7.Contains("## Modo autónomo") -and $paso7.Contains("openspec-apply-change")) "Paso 7 de odd-change debe remitir a '## Modo autónomo' de openspec-apply-change"
    Afirmar ($paso7.Contains('/odd-apply <nombre>')) "Paso 7 de odd-change debe indicar '/odd-apply <nombre>'"

    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains('agy -p "/odd-apply <nombre>" --mode accept-edits')) "Modo autónomo debe incluir comando ODD con agy -p"
}

# test-plan: handoff-autonomo/S04
Probar "S04 Controles antes de lanzar al Agente / Sin agy en la máquina" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("agy --version")) "Modo autónomo debe comprobar 'agy --version'"
    Afirmar ($sec.Contains("handoff manual con el motivo")) "Modo autónomo debe indicar handoff manual con el motivo si falla un control"
}

# test-plan: handoff-autonomo/S05
Probar "S05 Controles antes de lanzar al Agente / Cambios sin commitear" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("git status --porcelain")) "Modo autónomo debe comprobar 'git status --porcelain'"
    Afirmar ($sec.Contains("change/<nombre>") -and $sec.Contains("odd/<nombre>")) "Modo autónomo debe comprobar la rama change/<nombre> u odd/<nombre>"
    Afirmar ($sec.Contains("no cambia de rama ni edita el repo")) "Modo autónomo debe prohibir editar o cambiar de rama mientras corre el Agente"
}

# test-plan: handoff-autonomo/S06
Probar "S06 Verify después del Agente / El Agente termina bien" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("/branch-pr")) "Modo autónomo debe incluir '/branch-pr'"
    Afirmar ($sec.Contains("/opsx:verify <nombre>") -and $sec.Contains("/odd:verify <nombre>")) "Modo autónomo debe incluir '/opsx:verify <nombre>' y '/odd:verify <nombre>'"
}

# test-plan: handoff-autonomo/S07
Probar "S07 Verify después del Agente / El Agente dice que terminó sin dejar evidencia" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("código de salida") -and $sec.Contains("commits nuevos")) "Modo autónomo debe verificar código de salida y commits nuevos"
    Afirmar ($sec.Contains("tasks.md") -and $sec.Contains('apply\')) "Modo autónomo debe verificar tasks.md y nota de apply\\"
    Afirmar ($sec.Contains("Lo que diga el mensaje no alcanza")) "Modo autónomo debe advertir que el mensaje solo no alcanza"
}

# test-plan: handoff-autonomo/S08
Probar "S08 Reintentos con tope / Desvío corregible" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("## Corrección del verify <n>")) "Modo autónomo debe indicar '## Corrección del verify <n>'"
    Afirmar ($sec.Contains("## Checklist")) "Modo autónomo debe indicar '## Checklist' para ODD"
    Afirmar ($sec.Contains("commitear solo esos artefactos")) "Modo autónomo debe indicar commitear solo esos artefactos"
}

# test-plan: handoff-autonomo/S09
Probar "S09 Cuándo frena el modo autónomo / Tarea del usuario pendiente" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("(lo corre el usuario)")) "Modo autónomo debe frenar ante '(lo corre el usuario)'"
}

# test-plan: handoff-autonomo/S10
Probar "S10 Cuándo frena el modo autónomo / agy cortado por tiempo" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("--print-timeout 60m")) "Modo autónomo debe usar '--print-timeout 60m'"
    Afirmar ($sec.Contains("código distinto de 0") -and $sec.Contains("corte por tiempo")) "Modo autónomo debe frenar ante código distinto de 0 (3 corte por tiempo)"
}

# test-plan: handoff-autonomo/S11
Probar "S11 Reintentos con tope / Tope alcanzado" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("Máximo 2 reintentos")) "Modo autónomo debe fijar 'Máximo 2 reintentos'"
    Afirmar ($sec.Contains("2 reintentos")) "Lista de frenos debe incluir los 2 reintentos"
}

# test-plan: handoff-autonomo/S12
Probar "S12 Modo autónomo documentado / Reglas y guías" {
    $claude = Leer-Normalizado $claudeMdPath
    Afirmar ($claude.Contains("modo autónomo")) ".claude/CLAUDE.md debe nombrar 'modo autónomo'"
    Afirmar ($claude.Contains("--auto")) ".claude/CLAUDE.md debe nombrar '--auto'"
    Afirmar ($claude.Contains("agy -p")) ".claude/CLAUDE.md debe nombrar 'agy -p'"
    Afirmar ($claude.Contains("2 reintentos")) ".claude/CLAUDE.md debe nombrar '2 reintentos'"
    Afirmar ($claude.Contains("openspec-apply-change")) ".claude/CLAUDE.md debe remitir a 'openspec-apply-change'"

    foreach ($ruta in @($readmePath, $modoDeUsoPath)) {
        $txt = Leer-Normalizado $ruta
        $nombre = Split-Path $ruta -Leaf
        $tieneModo = $txt.IndexOf("modo autónomo", [System.StringComparison]::OrdinalIgnoreCase) -ge 0
        Afirmar ($tieneModo -and $txt.Contains("--auto")) "$nombre debe nombrar 'modo autónomo' y '--auto'"
    }

    Afirmar (Test-Path $adrPath) "Debe existir docs/adr/0012-handoff-autonomo-con-agy.md"
    $vision = Leer-Normalizado $visionPath
    Afirmar ($vision.Contains("0012") -and $vision.Contains("Antigravity CLI (agy -p, modo autónomo)")) "vision.md debe incluir ADR 0012 y Antigravity CLI (agy -p, modo autónomo)"
}

# test-plan: handoff-autonomo/S13
Probar "S13 Cuándo frena el modo autónomo (lista de motivos completa)" {
    $sec = Extraer-ModoAutonomo
    $motivos = @(
        "código distinto de 0",
        "pregunta algo o informa un bloqueo",
        "no hay commits o falta la evidencia",
        "(lo corre el usuario)",
        "cambiar el alcance o una spec",
        "se usaron los 2 reintentos"
    )
    foreach ($motivo in $motivos) {
        Afirmar ($sec.Contains($motivo)) "Lista de frenos debe incluir '$motivo'"
    }
}

# test-plan: handoff-autonomo/S14
Probar "S14 Cuándo frena el modo autónomo / Verify aprobado" {
    $sec = Extraer-ModoAutonomo
    Afirmar ($sec.Contains("nunca sin la aprobación explícita del usuario")) "Modo autónomo debe exigir aprobación explícita para el merge"
}

# test-plan: handoff-autonomo/S15
Probar "S15 Rol de Claude en apply / El handoff nombra el comando de cada agente" {
    $claude = Leer-Normalizado $claudeMdPath
    $m = [regex]::Match($claude, "(?m)^8\. .*$")
    Afirmar $m.Success "Debe existir la regla 8 en .claude/CLAUDE.md"
    $regla8 = $m.Value
    Afirmar ($regla8.Contains('/openspec-apply-change {nombre}')) "Regla 8 debe nombrar '/openspec-apply-change {nombre}'"
    Afirmar ($regla8.Contains('/opsx-apply {nombre}')) "Regla 8 debe nombrar '/opsx-apply {nombre}'"
}

# test-plan: handoff-autonomo/S16
Probar "S16 Rol de Claude en apply / apply anuncia el handoff y paso 6 remite al modo autónomo" {
    $paso6 = Extraer-Paso6Apply
    Afirmar ($paso6.Contains("Modo autónomo") -or $paso6.Contains("modo autónomo")) "Paso 6 debe remitir a la sección Modo autónomo"
}

if ($script:HayFallas) { exit 1 }
