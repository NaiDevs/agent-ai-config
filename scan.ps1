# scan.ps1 — Barrido multi-repo del registry con salida compacta
# Uso: .\scan.ps1 hoy [autor] | semana | pendientes | atras
#      .\scan.ps1 autor "Nombre"
#      .\scan.ps1 alias "yalo bo api"
# Reemplaza los subagentes que usaba /scan: un solo proceso recorre los repos e imprime solo los que tienen algo.

param(
    [Parameter(Mandatory)] [ValidateSet('hoy', 'semana', 'autor', 'alias', 'pendientes', 'atras')] [string]$Modo,
    [string]$Valor = '',
    [string]$RegistryPath = "$env:USERPROFILE\.claude\projects-registry.md",
    [int]$MaxCommits = 10
)

. (Join-Path $PSScriptRoot 'registry-check.ps1')

$todos = Get-RegistryProjects (Get-Content $RegistryPath -Encoding UTF8)
$proyectos = @($todos | Where-Object { Test-Path (Join-Path $_.Ruta '.git') })

if ($Modo -eq 'alias') {
    $proyectos = @($proyectos | Where-Object { $_.Alias -eq $Valor.ToLowerInvariant() })
    if (-not $proyectos) { Write-Output "Alias '$Valor' no encontrado o sin git."; exit 1 }
}

function Invoke-FetchParalelo($lista) {
    $procs = foreach ($p in $lista) {
        Start-Process git -ArgumentList '-C', "`"$($p.Ruta)`"", 'fetch', '--quiet' -WindowStyle Hidden -PassThru
    }
    $procs | Wait-Process -Timeout 90 -ErrorAction SilentlyContinue
    $procs | Where-Object { -not $_.HasExited } | Stop-Process -Force -ErrorAction SilentlyContinue
}

if ($Modo -in 'atras', 'alias') { Invoke-FetchParalelo $proyectos }

$formato = '--format=%h %ad %an: %s'
$hallazgos = foreach ($p in $proyectos) {
    $r = $p.Ruta
    $lineas = switch ($Modo) {
        'hoy'        { if ($Valor) { git -C $r log --all -i --author="$Valor" --since=midnight $formato --date=short 2>$null } else { git -C $r log --all --since=midnight $formato --date=short 2>$null } }
        'semana'     { git -C $r log --all --since='7 days ago' $formato --date=short 2>$null }
        'autor'      { git -C $r log --all -i --author="$Valor" --since='30 days ago' $formato --date=short 2>$null }
        'pendientes' {
            @(git -C $r status --short 2>$null | ForEach-Object { "sin commitear: $_" }) +
            @(git -C $r log '@{u}..HEAD' --oneline 2>$null | ForEach-Object { "sin pushear: $_" })
        }
        'atras'      { git -C $r log 'HEAD..@{u}' --oneline 2>$null }
        'alias'      {
            @("rama: $(git -C $r branch --show-current 2>$null)") +
            @(git -C $r log -n $MaxCommits $formato --date=short 2>$null) +
            @(git -C $r log 'HEAD..@{u}' --oneline 2>$null | ForEach-Object { "por bajar: $_" })
        }
    }
    $lineas = @($lineas | Where-Object { $_ } | Select-Object -Unique)
    if ($lineas.Count) { [pscustomobject]@{ Cliente = $p.Cliente; Alias = $p.Alias; Lineas = $lineas } }
}

Write-Output "=== scan $Modo $Valor - $(Get-Date -Format 'yyyy-MM-dd HH:mm') ==="
$hallazgos = @($hallazgos)
foreach ($g in ($hallazgos | Group-Object Cliente)) {
    Write-Output ""
    Write-Output "$($g.Name) ($($g.Count) repos)"
    foreach ($h in $g.Group) {
        Write-Output "  $($h.Alias)"
        $h.Lineas | Select-Object -First $MaxCommits | ForEach-Object { Write-Output "    $_" }
        if ($h.Lineas.Count -gt $MaxCommits) { Write-Output "    +$($h.Lineas.Count - $MaxCommits) mas" }
    }
}
$conAlgo = @($hallazgos | ForEach-Object Cliente | Select-Object -Unique)
$sinNada = @($proyectos | ForEach-Object Cliente | Select-Object -Unique | Where-Object { $_ -notin $conAlgo })
if ($sinNada) { Write-Output ""; Write-Output "Sin resultados: $($sinNada -join ', ')" }
