# tests/seguridad-sesiones-e-infra.Tests.ps1

. "$PSScriptRoot/apoyo.ps1"

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
$claudePath = Join-Path $repoRoot ".claude/CLAUDE.md"

function Leer-Normalizado {
    param([string]$Ruta)
    return ((Get-Content -Path $Ruta -Raw -Encoding UTF8) -replace "\r\n", "`n")
}

function Obtener-Bloque {
    param(
        [string]$Contenido,
        [string]$Encabezado,
        [string]$FinRegex = "`n###? "
    )
    $inicio = $Contenido.IndexOf($Encabezado)
    if ($inicio -lt 0) { return "" }
    $resto = $Contenido.Substring($inicio)
    if ($resto -match "(?s)^.+?(?=$FinRegex|\z)") {
        return $Matches[0]
    }
    return $resto
}

# test-plan: seguridad-sesiones-e-infra/C01
Probar "C01 Controles existentes de la matriz sin cambios (sin JWT)" {
    $claude = Leer-Normalizado $claudePath

    $frontend = Obtener-Bloque $claude "### ``frontend``"
    Afirmar ($frontend.Contains("CSP: Content-Security-Policy header configurado")) "frontend debe conservar CSP"
    Afirmar ($frontend.Contains("XSS: sanitizar todo input del usuario antes de renderizar en el DOM")) "frontend debe conservar XSS"
    Afirmar ($frontend.Contains("CSRF: token anti-CSRF en formularios con estado")) "frontend debe conservar CSRF"

    $backend = Obtener-Bloque $claude "### ``backend-api``"
    Afirmar ($backend.Contains("Rate limiting: respuesta 429 con Retry-After header")) "backend-api debe conservar Rate limiting"
    Afirmar ($backend.Contains("Auth/Authz: 401 para no autenticados, 403 para no autorizados")) "backend-api debe conservar Auth/Authz"
    Afirmar ($backend.Contains("Validación de inputs: jsonschema o equivalente en todos los endpoints")) "backend-api debe conservar Validación de inputs"
    Afirmar ($backend.Contains("CORS: lista blanca de dominios, nunca ``*`` en producción")) "backend-api debe conservar CORS"

    $etl = Obtener-Bloque $claude "### ``etl`` / ``scripts``"
    Afirmar ($etl.Contains("Secrets: NUNCA hardcodeados")) "etl / scripts debe conservar Secrets"
    Afirmar ($etl.Contains("Logging: no loguear PII, documentos ni credenciales")) "etl / scripts debe conservar Logging"
    Afirmar ($etl.Contains("Error handling: capturar todas las excepciones, exit code != 0 en fallos")) "etl / scripts debe conservar Error handling"
    Afirmar ($etl.Contains("Inputs externos: validar formato antes de procesar")) "etl / scripts debe conservar Inputs externos"

    $datos = Obtener-Bloque $claude "### Datos personales (cualquier tipo de proyecto)"
    Afirmar ($datos.Contains("No loguear datos personales")) "Datos personales debe conservar regla de logging"
    Afirmar ($datos.Contains("Pedir y guardar solo los campos necesarios.")) "Datos personales debe conservar regla de campos necesarios"
    Afirmar ($datos.Contains("Enmascararlos en reportes, capturas y salidas no productivas")) "Datos personales debe conservar regla de enmascarado"
    Afirmar ($datos.Contains("No usar datos reales en tests ni fixtures")) "Datos personales debe conservar regla de fixtures"
    Afirmar ($datos.Contains("No exponerlos en URLs ni en parámetros de consulta.")) "Datos personales debe conservar regla de URLs"
}

# test-plan: seguridad-sesiones-e-infra/S01
Probar "S01 Matriz presente en el CLAUDE.md global" {
    $claude = Leer-Normalizado $claudePath
    Afirmar ($claude.Contains("## Capa de Seguridad por Tipo de Proyecto")) "Debe existir la sección ## Capa de Seguridad por Tipo de Proyecto"
    Afirmar ($claude.Contains("### ``frontend``")) "Debe existir bloque frontend"
    Afirmar ($claude.Contains("### ``backend-api``")) "Debe existir bloque backend-api"
    Afirmar ($claude.Contains("### ``etl`` / ``scripts``")) "Debe existir bloque etl / scripts"
    Afirmar ($claude.Contains("### ``fullstack``")) "Debe existir bloque fullstack"
}

# test-plan: seguridad-sesiones-e-infra/S02
Probar "S02 Proyecto con sesiones en la base (Sesiones / Tokens)" {
    $claude = Leer-Normalizado $claudePath
    $frontend = Obtener-Bloque $claude "### ``frontend``"
    $backend = Obtener-Bloque $claude "### ``backend-api``"

    Afirmar ($frontend.Contains("Sesiones / Tokens: cookie ``HttpOnly``, ``Secure`` y ``SameSite`` (nunca localStorage), con expiración definida")) "frontend debe tener el ítem Sesiones / Tokens"
    Afirmar (-not $frontend.Contains("JWT:")) "frontend no debe exigir JWT"
    Afirmar (-not $frontend.Contains("refresh token")) "frontend no debe exigir refresh token"

    Afirmar ($backend.Contains("Sesiones / Tokens: validar en el servidor en cada endpoint protegido, con expiración y revocación o rotación. Vale para tokens firmados (JWT) y para sesiones guardadas en la base")) "backend-api debe tener el ítem Sesiones / Tokens"
    Afirmar (-not $backend.Contains("JWT: middleware")) "backend-api no debe tener el ítem viejo de JWT"
}

# test-plan: seguridad-sesiones-e-infra/S03
Probar "S03 Controles de infraestructura / Base publicada a la red" {
    $claude = Leer-Normalizado $claudePath
    $idxTooling = $claude.IndexOf("### ``tooling`` / ``config``")
    $idxInfra = $claude.IndexOf("### Infraestructura y contenedores (cualquier tipo de proyecto)")
    $idxDatos = $claude.IndexOf("### Datos personales (cualquier tipo de proyecto)")

    Afirmar ($idxInfra -gt $idxTooling -and $idxInfra -lt $idxDatos) "El bloque de infraestructura debe estar entre tooling / config y Datos personales"

    $infra = Obtener-Bloque $claude "### Infraestructura y contenedores (cualquier tipo de proyecto)"
    Afirmar ($infra.Contains("sin ``ports:`` públicos")) "Infra debe prohibir ports: públicos en servicios internos"
    Afirmar ($infra.Contains("127.0.0.1")) "Infra debe restringir acceso local a 127.0.0.1"
    Afirmar ($infra.Contains("ufw")) "Infra debe advertir que Docker saltea ufw"
}

# test-plan: seguridad-sesiones-e-infra/S04
Probar "S04 Controles de infraestructura / Contraseña por defecto" {
    $claude = Leer-Normalizado $claudePath
    $infra = Obtener-Bloque $claude "### Infraestructura y contenedores (cualquier tipo de proyecto)"

    Afirmar ($infra.Contains('${VAR:?mensaje}')) 'Infra debe exigir ${VAR:?mensaje}'
    Afirmar ($infra.Contains('${VAR:-valor}')) 'Infra debe desaconsejar ${VAR:-valor}'
    Afirmar ($infra.Contains("USER") -and $infra.Contains("Dockerfile")) "Infra debe pedir usuario no root (USER en el Dockerfile)"
    Afirmar ($infra.Contains(".env") -and $infra.Contains("entornos compartidos")) "Infra debe separar .env local de entornos compartidos o remotos"
}

# test-plan: seguridad-sesiones-e-infra/S05
Probar "S05 Controles de infraestructura / Condición de aplicación (change sin infraestructura)" {
    $claude = Leer-Normalizado $claudePath
    $infra = Obtener-Bloque $claude "### Infraestructura y contenedores (cualquier tipo de proyecto)"

    Afirmar ($infra.Contains("Se aplica cuando el change toca un ``Dockerfile``, un ``compose*.yml``, ``docker/``, un proxy o la configuración de deploy.")) "Infra debe declarar la condición de aplicación"
}

if ($script:HayFallas) { exit 1 }
