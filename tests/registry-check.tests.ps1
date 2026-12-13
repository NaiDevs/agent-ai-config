# tests/registry-check.tests.ps1
# Pester v5 — valida registry-check.ps1 contra un registry y un disco de prueba
# Uso: Invoke-Pester ./tests/registry-check.tests.ps1 -Output Detailed

BeforeAll {
    . (Join-Path (Split-Path -Parent $PSScriptRoot) 'registry-check.ps1')

    $root = Join-Path $TestDrive 'Proyectos'
    foreach ($d in 'ACME\api', 'ACME\fe', 'ACME\sin-registrar', 'ACME\sin-git', 'ACME\worktree', 'externo') {
        New-Item -ItemType Directory -Force (Join-Path $root $d) | Out-Null
    }
    foreach ($d in 'ACME\api', 'ACME\fe', 'ACME\sin-registrar', 'externo') {
        New-Item -ItemType Directory -Force (Join-Path $root "$d\.git") | Out-Null
    }
    Set-Content (Join-Path $root 'ACME\worktree\.git') 'gitdir: ../api/.git/worktrees/x'

    $registry = Join-Path $TestDrive 'projects-registry.md'
    @"
# Projects Registry

## ACME | $root\ACME

| Alias      | Carpeta      | Stack | Descripción |
|------------|--------------|-------|-------------|
| acme api   | api          | .NET  | API         |
| acme fe    | fe           | TS    | FE          |
| acme ext   | ..\externo   | TS    | Fuera de la base |
| acme viejo | ya-no-existe | TS    | Alias roto  |

## Workspaces

| Workspace | Proyectos                  | Descripción |
|-----------|----------------------------|-------------|
| acme full | acme api, acme fe          | Full stack  |
| acme roto | acme api, acme inexistente | Roto        |
"@ | Set-Content $registry -Encoding UTF8

    $hallazgos = Test-ProjectsRegistry -RegistryPath $registry -SkipRemotes
    function Get-Mensajes($nivel) { @($hallazgos | Where-Object Nivel -eq $nivel | ForEach-Object Mensaje) }
}

Describe "registry-check" {
    It "detecta alias que apunta a carpeta inexistente" {
        (Get-Mensajes 'err') -match "'acme viejo'" | Should -Not -BeNullOrEmpty
    }
    It "resuelve rutas relativas fuera de la base" {
        (Get-Mensajes 'err') -match "'acme ext'" | Should -BeNullOrEmpty
    }
    It "detecta workspace con alias inexistente" {
        (Get-Mensajes 'err') -match "acme roto.*acme inexistente" | Should -Not -BeNullOrEmpty
    }
    It "no marca workspaces válidos" {
        (Get-Mensajes 'err') -match "acme full" | Should -BeNullOrEmpty
    }
    It "detecta repo git sin registrar" {
        (Get-Mensajes 'warn') -match 'sin-registrar' | Should -Not -BeNullOrEmpty
    }
    It "ignora carpetas sin git y worktrees" {
        (Get-Mensajes 'warn') -match 'sin-git|worktree' | Should -BeNullOrEmpty
    }
}
