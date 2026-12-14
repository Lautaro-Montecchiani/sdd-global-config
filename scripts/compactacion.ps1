# scripts/compactacion.ps1
# Funciones para la gestión e instalación de la compactación automática de cada CLI

$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$UmbralCompactacion = 40

function Leer-VariableUsuario {
    param(
        [string]$Nombre
    )

    if (-not [string]::IsNullOrWhiteSpace($env:SDD_ENTORNO_USUARIO_ARCHIVO)) {
        $ruta = $env:SDD_ENTORNO_USUARIO_ARCHIVO
        if (-not (Test-Path $ruta)) {
            return $null
        }
        $raw = Get-Content -LiteralPath $ruta -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($raw)) {
            return $null
        }
        try {
            $data = $raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
            if ($data -is [System.Collections.IDictionary] -and $data.Contains($Nombre)) {
                return [string]$data[$Nombre]
            }
        } catch {
            return $null
        }
        return $null
    }

    return [Environment]::GetEnvironmentVariable($Nombre, "User")
}

function Escribir-VariableUsuario {
    param(
        [string]$Nombre,
        [string]$Valor
    )

    [Environment]::SetEnvironmentVariable($Nombre, $Valor, "Process")

    if (-not [string]::IsNullOrWhiteSpace($env:SDD_ENTORNO_USUARIO_ARCHIVO)) {
        $ruta = $env:SDD_ENTORNO_USUARIO_ARCHIVO
        $data = [ordered]@{}
        if (Test-Path $ruta) {
            $raw = Get-Content -LiteralPath $ruta -Raw -Encoding UTF8
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                try {
                    $parsed = $raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
                    if ($parsed -is [System.Collections.IDictionary]) {
                        foreach ($k in $parsed.Keys) {
                            $data[$k] = $parsed[$k]
                        }
                    }
                } catch {
                    $data = [ordered]@{}
                }
            }
        }
        $data[$Nombre] = $Valor
        $jsonTxt = $data | ConvertTo-Json -Depth 5
        Escribir-ArchivoUtf8SinBom -Ruta $ruta -Texto $jsonTxt
        return
    }

    [Environment]::SetEnvironmentVariable($Nombre, $Valor, "User")
}

function Obtener-CompactacionesEsperadas {
    param(
        [string]$Destino
    )

    $lista = [System.Collections.Generic.List[hashtable]]::new()

    # 1. Claude Code (siempre)
    $lista.Add(@{
        CLI = "claude"
        Nombre = "compactación Claude"
        FilaTabla = "settings: compactación Claude"
        RutaRelativa = ".claude/settings.json"
        Ruta = Join-Path $Destino ".claude/settings.json"
        ClaveEnv = "CLAUDE_AUTOCOMPACT_PCT_OVERRIDE"
        ValorPct = "$UmbralCompactacion"
        ValorEnabled = $true
    })

    # 2. Antigravity CLI (solo si existe <Destino>/.gemini/antigravity-cli)
    $agyDir = Join-Path $Destino ".gemini/antigravity-cli"
    if (Test-Path $agyDir) {
        $lista.Add(@{
            CLI = "agy"
            Nombre = "compactación agy"
            FilaTabla = "entorno: compactación agy"
            RutaRelativa = "AGY_CLI_AUTO_COMPACT_OVERRIDE"
            Variable = "AGY_CLI_AUTO_COMPACT_OVERRIDE"
            Valor = "$UmbralCompactacion%"
        })
    }

    return $lista
}

function Clasificar-Compactacion {
    param(
        [hashtable]$Compactacion
    )

    if ($Compactacion.CLI -eq "claude") {
        $ruta = $Compactacion.Ruta
        if (-not (Test-Path $ruta)) {
            return "falta"
        }

        $raw = Get-Content -LiteralPath $ruta -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($raw)) {
            return "falta"
        }

        $data = $null
        try {
            $data = $raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
        } catch {
            return "json inválido"
        }

        if ($null -eq $data -or -not ($data -is [System.Collections.IDictionary])) {
            return "json inválido"
        }

        $tieneEnabled = $data.Contains("autoCompactEnabled") -and $null -ne $data["autoCompactEnabled"]
        $tienePct = $data.Contains("env") -and ($data["env"] -is [System.Collections.IDictionary]) -and $data["env"].Contains($Compactacion.ClaveEnv) -and ($null -ne $data["env"][$Compactacion.ClaveEnv])

        if ($tieneEnabled) {
            $enabledOk = ($data["autoCompactEnabled"] -is [bool]) -and ($data["autoCompactEnabled"] -eq $Compactacion.ValorEnabled)
            if (-not $enabledOk) {
                return "distinta"
            }
        }

        if ($tienePct) {
            $pctOk = ([string]$data["env"][$Compactacion.ClaveEnv] -eq $Compactacion.ValorPct)
            if (-not $pctOk) {
                return "distinta"
            }
        }

        if (-not $tieneEnabled -or -not $tienePct) {
            return "falta"
        }

        return "igual"
    }

    if ($Compactacion.CLI -eq "agy") {
        if (-not $IsWindows -and [string]::IsNullOrWhiteSpace($env:SDD_ENTORNO_USUARIO_ARCHIVO)) {
            return "no soportado"
        }

        $actual = Leer-VariableUsuario -Nombre $Compactacion.Variable
        if ([string]::IsNullOrEmpty($actual)) {
            return "falta"
        }

        if ($actual -eq $Compactacion.Valor) {
            return "igual"
        }
        return "distinta"
    }

    return "falta"
}

function Escribir-Compactacion {
    param(
        [hashtable]$Compactacion
    )

    if ($Compactacion.CLI -eq "claude") {
        $ruta = $Compactacion.Ruta
        $data = [ordered]@{}

        if (Test-Path $ruta) {
            $raw = Get-Content -LiteralPath $ruta -Raw -Encoding UTF8
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                try {
                    $parsed = $raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
                    if ($parsed -is [System.Collections.IDictionary]) {
                        foreach ($key in $parsed.Keys) {
                            $data[$key] = $parsed[$key]
                        }
                    } else {
                        return $false
                    }
                } catch {
                    return $false
                }
            }
        }

        $data["autoCompactEnabled"] = $Compactacion.ValorEnabled

        $envObj = [ordered]@{}
        if ($data.Contains("env") -and ($data["env"] -is [System.Collections.IDictionary])) {
            foreach ($k in $data["env"].Keys) {
                $envObj[$k] = $data["env"][$k]
            }
        }
        $envObj[$Compactacion.ClaveEnv] = $Compactacion.ValorPct
        $data["env"] = $envObj

        $jsonTxt = $data | ConvertTo-Json -Depth 32
        Escribir-ArchivoUtf8SinBom -Ruta $ruta -Texto $jsonTxt
        return $true
    }

    if ($Compactacion.CLI -eq "agy") {
        if (-not $IsWindows -and [string]::IsNullOrWhiteSpace($env:SDD_ENTORNO_USUARIO_ARCHIVO)) {
            return $false
        }
        Escribir-VariableUsuario -Nombre $Compactacion.Variable -Valor $Compactacion.Valor
        return $true
    }

    return $false
}
