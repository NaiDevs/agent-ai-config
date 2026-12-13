# registry-check.ps1 — Valida projects-registry.md contra el disco
# Uso: .\registry-check.ps1                       (imprime hallazgos)
# Uso: . .\registry-check.ps1; Test-ProjectsRegistry -RegistryPath <ruta>   (devuelve objetos)
# Devuelve objetos { Nivel = ok|warn|err; Mensaje } para que doctor.ps1 y los tests los consuman.

function Get-RegistryRows([string[]]$Lines, [int]$Start) {
    $rows = New-Object System.Collections.Generic.List[object]
    $encabezado = $true
    for ($i = $Start + 1; $i -lt $Lines.Count; $i++) {
        $l = $Lines[$i].Trim()
        if ($l -match '^## ') { break }
        if ($l -notmatch '^\|') { continue }
        if ($l -match '^\|[\s\-|]+\|$') { continue }
        if ($encabezado) { $encabezado = $false; continue }
        $rows.Add([string[]]($l.Trim('|').Split('|') | ForEach-Object { $_.Trim() }))
    }
    # La coma evita que PowerShell desenrolle una tabla de una sola fila en sus celdas
    return , $rows.ToArray()
}

function Get-RegistryProjects([string[]]$Lines) {
    $lista = New-Object System.Collections.Generic.List[object]
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        if ($Lines[$i] -notmatch '^##\s+(.+?)\s*\|\s*(.+?)\s*$') { continue }
        $cliente = $Matches[1]; $base = $Matches[2]
        foreach ($r in (Get-RegistryRows $Lines $i)) {
            if ($r.Count -lt 2 -or -not $r[0]) { continue }
            $lista.Add([pscustomobject]@{
                Cliente = $cliente
                Base    = $base
                Alias   = $r[0].ToLowerInvariant()
                Ruta    = [System.IO.Path]::GetFullPath((Join-Path $base ($r[1] -replace '/', '\')))
            })
        }
    }
    return , $lista.ToArray()
}

function ConvertTo-RemoteKey([string]$Url) {
    if (-not $Url) { return $null }
    return $Url.Trim().ToLowerInvariant().TrimEnd('/') -replace '\.git$', ''
}

function Test-ProjectsRegistry {
    param(
        [Parameter(Mandatory)] [string]$RegistryPath,
        [switch]$SkipRemotes
    )

    $hallazgos = New-Object System.Collections.Generic.List[object]
    function add($nivel, $msg) { $hallazgos.Add([pscustomobject]@{ Nivel = $nivel; Mensaje = $msg }) }

    if (-not (Test-Path $RegistryPath)) {
        add 'err' "projects-registry.md no encontrado en $RegistryPath"
        return $hallazgos
    }

    $lines = Get-Content $RegistryPath -Encoding UTF8

    # ── Proyectos: secciones "## CLIENTE | base_path" ──
    $proyectos = @{}
    $bases = New-Object System.Collections.Generic.List[string]
    foreach ($p in (Get-RegistryProjects $lines)) {
        if (-not $bases.Contains($p.Base)) { $bases.Add($p.Base) }
        $proyectos[$p.Alias] = $p.Ruta
    }

    $rotos = @($proyectos.GetEnumerator() | Where-Object { -not (Test-Path $_.Value) } | Sort-Object Name)
    if ($rotos.Count -eq 0) { add 'ok' "$($proyectos.Count) aliases apuntan a carpetas existentes" }
    foreach ($p in $rotos) { add 'err' "Alias '$($p.Name)' apunta a carpeta inexistente: $($p.Value)" }

    # ── Workspaces: cada alias listado debe existir ──
    $wsIdx = [array]::FindIndex([string[]]$lines, [Predicate[string]] { param($l) $l -match '^##\s+Workspaces\s*$' })
    if ($wsIdx -ge 0) {
        $wsRotos = 0
        foreach ($r in (Get-RegistryRows $lines $wsIdx)) {
            foreach ($a in ($r[1] -split ',')) {
                $a = $a.Trim().ToLowerInvariant()
                if ($a -and -not $proyectos.ContainsKey($a)) {
                    add 'err' "Workspace '$($r[0])' usa alias inexistente: '$a'"
                    $wsRotos++
                }
            }
        }
        if ($wsRotos -eq 0) { add 'ok' "Workspaces sin aliases rotos" }
    }

    # ── Repos git en disco que no están registrados ──
    $registrados = @{}
    foreach ($v in $proyectos.Values) { $registrados[$v.ToLowerInvariant()] = $true }
    $huerfanos = @()
    foreach ($b in $bases) {
        if (-not (Test-Path $b)) { add 'err' "Base path inexistente: $b"; continue }
        foreach ($d in (Get-ChildItem $b -Directory -ErrorAction SilentlyContinue)) {
            # Solo .git como carpeta: si es archivo es un worktree, que es temporal y no se registra
            if ((Test-Path (Join-Path $d.FullName '.git') -PathType Container) -and -not $registrados.ContainsKey($d.FullName.ToLowerInvariant())) {
                $huerfanos += $d.FullName
            }
        }
    }
    $huerfanos = @($huerfanos | Sort-Object -Unique)
    if ($huerfanos.Count -eq 0) { add 'ok' "Sin repos git fuera del registry" }
    foreach ($h in $huerfanos) { add 'warn' "Repo sin registrar: $h" }

    # ── Repos que comparten remoto (clones duplicados) ──
    if (-not $SkipRemotes) {
        $porRemoto = @{}
        foreach ($ruta in (@($proyectos.Values) + $huerfanos | Sort-Object -Unique)) {
            if (-not (Test-Path (Join-Path $ruta '.git'))) { continue }
            $key = ConvertTo-RemoteKey (git -C $ruta remote get-url origin 2>$null)
            if (-not $key) { continue }
            if (-not $porRemoto.ContainsKey($key)) { $porRemoto[$key] = @() }
            $porRemoto[$key] += $ruta
        }
        $dupes = @($porRemoto.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 })
        if ($dupes.Count -eq 0) { add 'ok' "Sin clones duplicados del mismo remoto" }
        foreach ($g in $dupes) {
            $nombres = ($g.Value | ForEach-Object { Split-Path $_ -Leaf }) -join ', '
            add 'warn' "Mismo remoto en varias carpetas ($nombres): $($g.Name)"
        }
    }

    return $hallazgos
}

if ($MyInvocation.InvocationName -ne '.') {
    $reg = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'projects-registry.md'
    foreach ($h in (Test-ProjectsRegistry -RegistryPath $reg)) {
        $color = @{ ok = 'Green'; warn = 'Yellow'; err = 'Red' }[$h.Nivel]
        Write-Host ("  [{0,-5}] {1}" -f $h.Nivel.ToUpper(), $h.Mensaje) -ForegroundColor $color
    }
}
