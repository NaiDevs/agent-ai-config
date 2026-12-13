# Hook PostToolUse: detecta git commit y lo registra en changes-log
# Lee el commit con git log en vez de parsear la salida: `git commit -q` no imprime "[rama hash]".
param()

try {
    $json = $input | Out-String
    if (-not $json) { exit 0 }

    $data = $json | ConvertFrom-Json -ErrorAction Stop
    $cmd  = if ($data.tool_input -is [string]) { [string]$data.tool_input } else { [string]$data.tool_input.command }

    $dir = [string]$data.cwd
    if ($cmd -match '-C\s+"([^"]+)"') { $dir = $matches[1] }
    elseif ($cmd -match "-C\s+'([^']+)'") { $dir = $matches[1] }
    elseif ($cmd -match '\bcd\s+"([^"]+)"') { $dir = $matches[1] }
    elseif ($cmd -match "\bcd\s+'([^']+)'") { $dir = $matches[1] }
    if (-not $dir -or -not (Test-Path $dir)) { exit 0 }

    $info = git -C $dir log -1 --format="%ct|%s" 2>$null
    if (-not $info) { exit 0 }
    $epoch, $msg = $info -split '\|', 2

    # Si el último commit no es de hace instantes, el commit falló o no hubo nada que commitear
    $edad = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - [long]$epoch
    if ($edad -gt 120) { exit 0 }

    $branch = git -C $dir branch --show-current 2>$null
    $top    = git -C $dir rev-parse --show-toplevel 2>$null
    $proj   = if ($top) { Split-Path $top -Leaf } else { Split-Path $dir -Leaf }

    $today      = Get-Date -Format "yyyy-MM-dd"
    $changesLog = "$env:USERPROFILE\.claude\projects\C--Users-naide\memory\changes-log.md"
    if (Test-Path $changesLog) {
        $entrada = "- $today | $proj | commit | $msg ($branch)"
        $ultima  = Get-Content $changesLog -Tail 1 -Encoding utf8
        if ($ultima -ne $entrada) { $entrada | Add-Content $changesLog -Encoding utf8 }
    }

} catch {
    exit 0
}

exit 0
