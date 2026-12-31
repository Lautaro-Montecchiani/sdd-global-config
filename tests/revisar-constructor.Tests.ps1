# tests/revisar-constructor.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$scriptRevisar = "$repoRoot/scripts/revisar-constructor.ps1"

function Ejecutar-Revisar {
    param([string]$Argumentos)
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = "pwsh"
    $psi.Arguments = "-NoProfile -File `"$scriptRevisar`" $Argumentos"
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

function Iniciar-RepoChange {
    param(
        [string]$Dir,
        [string]$Nombre = "demo",
        [string]$TasksContenido = "# Tasks`n`n- [ ] 1.1 Hacer algo`n- [ ] 1.2 Otra cosa`n"
    )
    $null = git -C $Dir init -b master 2>&1
    $null = git -C $Dir config user.email "test@example.com" 2>&1
    $null = git -C $Dir config user.name "Test" 2>&1
    $null = git -C $Dir checkout -b "change/$Nombre" 2>&1

    $changeDir = Join-Path $Dir "openspec/changes/$Nombre/specs/$Nombre"
    New-Item -ItemType Directory -Path $changeDir -Force | Out-Null
    $utf8 = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText((Join-Path $Dir "openspec/changes/$Nombre/proposal.md"), "# Proposal`n", $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "openspec/changes/$Nombre/design.md"), "# Design`n", $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "openspec/changes/$Nombre/tasks.md"), $TasksContenido, $utf8)
    [System.IO.File]::WriteAllText((Join-Path $changeDir "spec.md"), "# Spec`n", $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "openspec/config.yaml"), "schema: spec-driven`n", $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "app.ps1"), "Write-Host 'v1'`n", $utf8)

    $null = git -C $Dir add -A 2>&1
    $null = git -C $Dir commit -m "docs: propose $Nombre" 2>&1
    return (git -C $Dir rev-parse HEAD).Trim()
}

function Iniciar-RepoOdd {
    param(
        [string]$Dir,
        [string]$Nombre = "mi-odd"
    )
    $null = git -C $Dir init -b master 2>&1
    $null = git -C $Dir config user.email "test@example.com" 2>&1
    $null = git -C $Dir config user.name "Test" 2>&1
    $null = git -C $Dir checkout -b "odd/$Nombre" 2>&1

    New-Item -ItemType Directory -Path (Join-Path $Dir "docs/odd") -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $Dir "openspec") -Force | Out-Null
    $utf8 = [System.Text.UTF8Encoding]::new($false)
    $oddDoc = @"
---
estado: aprobado
---

# ODD $Nombre

## Alcance
Archivo app.ps1

## Tareas
- [ ] 1.1 Arreglar algo

## Progreso

## Evidencia
"@
    [System.IO.File]::WriteAllText((Join-Path $Dir "docs/odd/$Nombre.md"), $oddDoc, $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "docs/odd/otro.md"), "# Otro`n", $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "openspec/config.yaml"), "schema: spec-driven`n", $utf8)
    [System.IO.File]::WriteAllText((Join-Path $Dir "app.ps1"), "Write-Host 'v1'`n", $utf8)

    $null = git -C $Dir add -A 2>&1
    $null = git -C $Dir commit -m "docs: odd $Nombre" 2>&1
    return (git -C $Dir rev-parse HEAD).Trim()
}

# test-plan: elegir-constructor/S11
Probar "S11 Revisión / Trabajo dentro del rol" {
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'v2'`n", $utf8)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/tasks.md"), "# Tasks`n`n- [x] 1.1 Hacer algo`n- [ ] 1.2 Otra cosa`n", $utf8)
        $null = git -C $dir add app.ps1 2>&1
        $null = git -C $dir commit -m "feat: v2" 2>&1
        $null = git -C $dir add openspec/changes/demo/tasks.md 2>&1
        $null = git -C $dir commit -m "docs: marcar 1.1" 2>&1

        $headAntes = (git -C $dir rev-parse HEAD).Trim()
        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 0) "Debe terminar con código 0. Salida: $($res.Output)"
        $headDespues = (git -C $dir rev-parse HEAD).Trim()
        $statusDespues = (git -C $dir status --porcelain | Out-String).Trim()
        Afirmar ($headAntes -eq $headDespues) "No debe modificar HEAD"
        Afirmar ($statusDespues -eq "") "No debe dejar cambios en el árbol"
    }
}

# test-plan: elegir-constructor/S12
Probar "S12 Revisión / Cambió una spec o el diseño" {
    # 1. Cambiar spec
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/specs/demo/spec.md"), "# Spec cambiada`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: cambiar spec" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Cambiar spec debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "spec\.md") "Debe nombrar spec.md: $($res.Output)"
    }

    # 2. Agregar archivo en openspec/
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/extra.md"), "# Extra`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: agregar extra" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Agregar archivo en openspec debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "extra\.md") "Debe nombrar extra.md: $($res.Output)"
    }

    # 3. Borrar design.md
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        Remove-Item (Join-Path $dir "openspec/changes/demo/design.md")
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: borrar design" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Borrar design.md debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "design\.md") "Debe nombrar design.md: $($res.Output)"
    }

    # 4. Renombrar design.md
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $null = git -C $dir mv "openspec/changes/demo/design.md" "openspec/changes/demo/design2.md" 2>&1
        $null = git -C $dir commit -m "docs: renombrar design" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Renombrar design.md debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "design") "Debe nombrar el archivo renombrado: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S13
Probar "S13 Revisión / Cambió el texto de una tarea" {
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/tasks.md"), "# Tasks`n`n- [x] 1.1 Hacer algo modificado`n- [ ] 1.2 Otra cosa`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: editar tarea" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Cambiar texto de tarea debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "tasks\.md") "Debe nombrar tasks.md: $($res.Output)"
    }

    # Solo cambian las mayúsculas del texto de una tarea
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/tasks.md"), "# Tasks`n`n- [x] 1.1 HACER ALGO`n- [ ] 1.2 Otra cosa`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: cambiar mayusculas" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Cambiar mayúsculas de tarea debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "tasks\.md") "Debe nombrar tasks.md: $($res.Output)"
    }

    # Una tarea pasa de [x] a [ ]
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir -TasksContenido "# Tasks`n`n- [x] 1.1 Hacer algo`n- [ ] 1.2 Otra cosa`n"
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/tasks.md"), "# Tasks`n`n- [ ] 1.1 Hacer algo`n- [ ] 1.2 Otra cosa`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: desmarcar tarea" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Pasar tarea de [x] a [ ] debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "tasks\.md") "Debe nombrar tasks.md: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S14
Probar "S14 Revisión / Config pedida por una tarea" {
    # Nombrada en tasks.md previo
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir -TasksContenido "# Tasks`n`n- [ ] 1.1 Actualizar openspec/config.yaml`n"
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/config.yaml"), "schema: spec-driven`nactualizado: true`n", $utf8)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/changes/demo/tasks.md"), "# Tasks`n`n- [x] 1.1 Actualizar openspec/config.yaml`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "chore: config y tarea" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 0) "Si tasks.md nombra openspec/config.yaml debe dar código 0. Salida: $($res.Output)"
    }

    # No nombrada en tasks.md previo
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/config.yaml"), "schema: spec-driven`nactualizado: true`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "chore: config no pedida" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Si tasks.md no nombra openspec/config.yaml debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "config\.yaml") "Debe nombrar openspec/config.yaml: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S15
Probar "S15 Revisión / Sin commits o con cambios sueltos" {
    # Sin commits nuevos
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Sin commits nuevos debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "(?i)commit") "Debe informar falta de commits: $($res.Output)"
    }

    # Con cambios sueltos
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'v2'`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "feat: v2" 2>&1
        [System.IO.File]::WriteAllText((Join-Path $dir "suelto.txt"), "sin commitear`n", $utf8)

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Con cambios sin commitear debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "(?i)sin commitear") "Debe informar cambios sin commitear: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S16
Probar "S16 Revisión / Historia reescrita u otra rama" {
    # Historia reescrita (no ancestro)
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'amend'`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit --amend -m "docs: amend" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Historia reescrita debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "(?i)ancestro|historia") "Debe informar que no es ancestro: $($res.Output)"
    }

    # Otra rama
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir
        $null = git -C $dir checkout -b "otra-rama" 2>&1
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'v2'`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "feat: v2" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre demo -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Otra rama debe dar código 1. Salida: $($res.Output)"
        Afirmar ($res.Output -match "change/demo") "Debe informar la rama esperada: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S17
Probar "S17 Revisión / Documento ODD" {
    # 1. Cambio válido en ODD
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoOdd $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        $oddEdit = @"
---
estado: listo-para-verify
---

# ODD mi-odd

## Alcance
Archivo app.ps1

## Tareas
- [x] 1.1 Arreglar algo

## Progreso
Todo bien.

## Evidencia
Tests OK.
"@
        [System.IO.File]::WriteAllText((Join-Path $dir "docs/odd/mi-odd.md"), $oddEdit, $utf8)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'v2'`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "feat: odd mi-odd" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre mi-odd -Odd -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 0) "Cambio válido en ODD debe dar código 0. Salida: $($res.Output)"
    }

    # 2. Cambia otra sección del ODD
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoOdd $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        $oddEdit = @"
---
estado: listo-para-verify
---

# ODD mi-odd

## Alcance
Archivo app.ps1 y otro.ps1

## Tareas
- [x] 1.1 Arreglar algo

## Progreso

## Evidencia
"@
        [System.IO.File]::WriteAllText((Join-Path $dir "docs/odd/mi-odd.md"), $oddEdit, $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: ampliar alcance" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre mi-odd -Odd -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Cambiar otra sección del ODD debe dar código 1. Salida: $($res.Output)"
    }

    # 3. Cambia otro documento de docs/odd/
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoOdd $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "docs/odd/otro.md"), "# Otro editado`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: otro odd" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre mi-odd -Odd -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Cambiar otro ODD debe dar código 1. Salida: $($res.Output)"
    }

    # 4. Cambia openspec/ en ODD
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoOdd $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText((Join-Path $dir "openspec/config.yaml"), "cambiado: true`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "docs: tocar openspec" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre mi-odd -Odd -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Tocar openspec en ODD debe dar código 1. Salida: $($res.Output)"
    }

    # 5. Evidencia con bloque de código que tiene línea empezando con '## ' (válido -> 0)
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoOdd $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        $oddEdit = @"
---
estado: listo-para-verify
---

# ODD mi-odd

## Alcance
Archivo app.ps1

## Tareas
- [x] 1.1 Arreglar algo

## Progreso
Todo bien.

## Evidencia
``````text
## odd/mi-odd
 M app.ps1
``````
"@
        [System.IO.File]::WriteAllText((Join-Path $dir "docs/odd/mi-odd.md"), $oddEdit, $utf8)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'v2'`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "feat: odd con bloque" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre mi-odd -Odd -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 0) "Evidencia con ## dentro de bloque de código debe dar código 0. Salida: $($res.Output)"
    }

    # 6. Igual pero además cambia ## Alcance (inválido -> 1)
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoOdd $dir
        $utf8 = [System.Text.UTF8Encoding]::new($false)
        $oddEdit = @"
---
estado: listo-para-verify
---

# ODD mi-odd

## Alcance
Archivo app.ps1 y extra.ps1

## Tareas
- [x] 1.1 Arreglar algo

## Progreso
Todo bien.

## Evidencia
``````text
## odd/mi-odd
 M app.ps1
``````
"@
        [System.IO.File]::WriteAllText((Join-Path $dir "docs/odd/mi-odd.md"), $oddEdit, $utf8)
        [System.IO.File]::WriteAllText((Join-Path $dir "app.ps1"), "Write-Host 'v2'`n", $utf8)
        $null = git -C $dir add -A 2>&1
        $null = git -C $dir commit -m "feat: odd con bloque y alcance" 2>&1

        $res = Ejecutar-Revisar "-Desde $desde -Nombre mi-odd -Odd -Proyecto `"$dir`""
        Afirmar ($res.ExitCode -eq 1) "Cambiar ## Alcance con bloque en Evidencia debe dar código 1. Salida: $($res.Output)"
    }
}

# test-plan: elegir-constructor/S18
Probar "S18 Revisión / Dato inválido: commit o nombre inexistente" {
    Con-CarpetaTemporal { param($dir)
        $desde = Iniciar-RepoChange $dir

        $resCommit = Ejecutar-Revisar "-Desde deadbeef1234 -Nombre demo -Proyecto `"$dir`""
        Afirmar ($resCommit.ExitCode -eq 2) "Commit inexistente debe dar código 2. Salida: $($resCommit.Output)"

        $resNombre = Ejecutar-Revisar "-Desde $desde -Nombre Mi_Nombre -Proyecto `"$dir`""
        Afirmar ($resNombre.ExitCode -eq 2) "Nombre no kebab-case debe dar código 2. Salida: $($resNombre.Output)"

        $resNombreMayus = Ejecutar-Revisar "-Desde $desde -Nombre Demo -Proyecto `"$dir`""
        Afirmar ($resNombreMayus.ExitCode -eq 2) "Nombre con mayúsculas debe dar código 2. Salida: $($resNombreMayus.Output)"
        Afirmar ($resNombreMayus.Output -match "kebab-case") "Nombre con mayúsculas debe rechazarse por kebab-case. Salida: $($resNombreMayus.Output)"

        $resNoExiste = Ejecutar-Revisar "-Desde $desde -Nombre inexistente -Proyecto `"$dir`""
        Afirmar ($resNoExiste.ExitCode -eq 2) "Change sin tasks.md en commit debe dar código 2. Salida: $($resNoExiste.Output)"
    }
}

if ($script:HayFallas) { exit 1 }
