# auto-update.ps1 - Verifica si el repo tiene cambios remotos y actualiza
# Uso: .\auto-update.ps1 [-Tool claude|codex|both|auto]
param(
    [ValidateSet("auto","claude","codex","both")]
    [string]$Tool = "auto",
    [switch]$Silent
)

$repo    = "$env:USERPROFILE\OneDrive\Documentos\Proyectos\Nai\agent-ai-config"
$logFile = "$repo\.last-update.log"

if (-not (Test-Path "$repo\.git")) {
    if (-not $Silent) { Write-Host "[agent-ai-config] Repo no encontrado en $repo" -ForegroundColor Yellow }
    exit 0
}

# Throttle: no verificar mas de una vez cada 30 minutos en sesion
$lastCheck = if (Test-Path $logFile) { (Get-Item $logFile).LastWriteTime } else { [DateTime]::MinValue }
if (([DateTime]::Now - $lastCheck).TotalMinutes -lt 30 -and -not $env:FORCE_UPDATE) { exit 0 }

[DateTime]::Now.ToString() | Set-Content $logFile -Encoding utf8

# Actualizar agent-config
git -C $repo fetch origin master --quiet 2>$null
$behind = (git -C $repo rev-list "HEAD..origin/master" --count 2>$null).Trim()

if ([int]$behind -gt 0) {
    git -C $repo pull origin master --quiet
}

# Primero subir lo vivo (registry, memoria) para que el setup no lo pise
& "$repo\sync.ps1" -Silent

# Redesplegar cuando cambiaron archivos que el setup instala, vengan del remoto o de
# commits hechos en esta máquina. Antes solo se desplegaba al bajar commits remotos,
# y Codex se quedaba meses atrás.
$paramsFile = Join-Path $repo ".setup-params.json"
$deployPaths = @("commands", "skills", "hooks", "mcp-servers", "CLAUDE.md", "AGENTS.md", "expressions.md", "setup.ps1", "settings-hook.json")
$head = (git -C $repo rev-parse HEAD 2>$null).Trim()

$candidatas = if ($Tool -eq "auto" -or $Tool -eq "both") {
    @("claude", "codex") | Where-Object { Test-Path (Join-Path $env:USERPROFILE ".$_") }
} else { @($Tool) }

$pendientes = @()
foreach ($t in $candidatas) {
    $marca = Join-Path $repo ".last-setup-$t"
    $ultimo = if (Test-Path $marca) { (Get-Content $marca -Raw).Trim() } else { "" }
    if ($ultimo -eq $head) { continue }
    $cambios = if ($ultimo) { git -C $repo diff --name-only $ultimo $head -- $deployPaths 2>$null } else { "primera vez" }
    if ($cambios) { $pendientes += $t } else { $head | Set-Content $marca -Encoding ascii }
}

if ($pendientes.Count -gt 0 -and (Test-Path $paramsFile)) {
    $p = Get-Content $paramsFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $toolArg = if ($pendientes.Count -gt 1) { "both" } else { $pendientes[0] }
    # Start-Process en PS 5.1 no pone comillas a los argumentos con espacios
    $argumentos = @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", "`"$repo\setup.ps1`"",
        "-Tool", $toolArg, "-SkipRegistryOverwrite")
    foreach ($prop in $p.PSObject.Properties) {
        if ($prop.Value) { $argumentos += @("-$($prop.Name)", "`"$($prop.Value)`"") }
    }
    # En segundo plano y con salida a log: en un hook SessionStart lo que se imprime entra al contexto
    Start-Process powershell.exe -ArgumentList $argumentos -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $repo ".last-setup.log") `
        -RedirectStandardError (Join-Path $repo ".last-setup.err.log")
    if (-not $Silent) { Write-Host "[agent-ai-config] Redesplegando $toolArg en segundo plano (.last-setup.log)" -ForegroundColor Cyan }
} elseif ($pendientes.Count -gt 0) {
    if (-not $Silent) { Write-Host "[agent-ai-config] Hay cambios sin desplegar: corre setup.ps1 una vez a mano" -ForegroundColor Yellow }
} elseif (-not $Silent) {
    Write-Host "[agent-ai-config] Al dia" -ForegroundColor DarkGray
}

# Actualizar YALO-SKILLS y redesplegar skills
$deployScript = Join-Path $repo "yalo-skills-deploy.ps1"
if (Test-Path $deployScript) {
    # Intentar leer ProjectsRoot desde settings de Claude Code; si no, usar default
    $settingsFile  = "$env:USERPROFILE\.claude\settings.json"
    $projectsRoot  = ""
    if (Test-Path $settingsFile) {
        try {
            $s = Get-Content $settingsFile -Raw | ConvertFrom-Json
            $fsArgs = $s.mcpServers.filesystem.args
            if ($fsArgs -and $fsArgs.Count -gt 2) { $projectsRoot = $fsArgs[2] -replace '/', '\' }
        } catch {}
    }
    if ($Silent) {
        if ($projectsRoot) { & $deployScript -Silent -ProjectsRoot $projectsRoot } else { & $deployScript -Silent }
    } else {
        if ($projectsRoot) { & $deployScript -ProjectsRoot $projectsRoot } else { & $deployScript }
    }
}
