[CmdletBinding()]
param(
    [string]$EnvFile = (Join-Path (Split-Path -Parent $PSScriptRoot) '.env.agents')
)

# Exports every KEY=VALUE line in .env.agents as a real environment variable
# in THIS PowerShell session. container-use's `env://NAME` secret references
# read from the process environment of whoever starts an environment/MCP
# server - a .env file sitting on disk is not enough, dot-source this first:
#
#   . .\scripts\load-env.ps1
#
# (must be dot-sourced with a leading ". " - running it normally would set
# the variables in a child process that exits immediately, and nothing
# would persist in your shell.)

if (-not (Test-Path -LiteralPath $EnvFile)) {
    Write-Warning "Env file not found: $EnvFile (copy .env.agents.example to .env.agents first)"
    return
}

$count = 0
foreach ($line in Get-Content -LiteralPath $EnvFile) {
    $trimmed = $line.Trim()
    if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }
    $idx = $trimmed.IndexOf('=')
    if ($idx -lt 1) { continue }
    $key = $trimmed.Substring(0, $idx).Trim()
    $value = $trimmed.Substring($idx + 1).Trim()
    if (-not $value) { continue }
    Set-Item -Path "Env:$key" -Value $value
    $count++
}

Write-Host "Loaded $count environment variable(s) from $EnvFile into this session."
