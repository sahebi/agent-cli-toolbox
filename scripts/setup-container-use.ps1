[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [string]$ImageTag = 'agent-cli-toolbox:latest',
    [switch]$SkipBuild,
    [switch]$SkipMcp,
    [switch]$Pull,
    [string]$RemoteImage = 'ghcr.io/sahebi/agent-cli-toolbox:latest'
)

# Wires up container-use (https://container-use.com) for one target project:
#   1. builds (or pulls, with -Pull) the shared multi-agent toolbox image
#   2. points that project's container-use config at the image
#   3. registers every API key present in .env.agents as a container-use secret
#   4. registers container-use as an MCP server for Claude Code in that project
#
# -Pull skips the local docker build entirely and pulls the image GitHub
# Actions already built and pushed to GHCR (see .github/workflows/build-image.yml)
# - useful when Docker Desktop is running but you don't want to build 8 CLIs locally.
#
# Not run/tested yet - verify each step manually (see ORCHESTRATION.md).

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$DockerfilePath = Join-Path $RepoRoot 'docker/agent-toolbox.Dockerfile'
$DockerContext = Join-Path $RepoRoot 'docker'
$EnvFile = Join-Path $RepoRoot '.env.agents'

function Assert-Command {
    param([string]$Name, [string]$Hint)
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "'$Name' not found in PATH. $Hint"
    }
}

function Install-ContainerUseIfMissing {
    if (Get-Command container-use -ErrorAction SilentlyContinue) {
        Write-Host "container-use already installed: $(container-use version)"
        return
    }
    Write-Host 'container-use not found. Attempting install via the official shell script (needs Git Bash)...'
    Assert-Command -Name 'bash' -Hint 'Install Git for Windows (provides Git Bash) or install container-use manually: https://container-use.com/quickstart'
    & bash -lc 'curl -fsSL https://raw.githubusercontent.com/dagger/container-use/main/install.sh | bash'
    if ($LASTEXITCODE -ne 0) {
        throw 'container-use install script failed. Install manually: https://container-use.com/quickstart'
    }
    if (-not (Get-Command container-use -ErrorAction SilentlyContinue)) {
        throw 'container-use installed but not on PATH yet. Open a new shell (PATH refresh) and re-run this script.'
    }
}

function Read-EnvAgents {
    $result = @{}
    if (-not (Test-Path -LiteralPath $EnvFile)) {
        Write-Warning "$EnvFile not found - copy .env.agents.example to .env.agents and fill in keys first. Continuing with zero secrets."
        return $result
    }
    foreach ($line in Get-Content -LiteralPath $EnvFile) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }
        $idx = $trimmed.IndexOf('=')
        if ($idx -lt 1) { continue }
        $key = $trimmed.Substring(0, $idx).Trim()
        $value = $trimmed.Substring($idx + 1).Trim()
        if ($value) { $result[$key] = $value }
    }
    return $result
}

Assert-Command -Name 'docker' -Hint 'Install Docker Desktop first.'
Assert-Command -Name 'git' -Hint 'Install Git first.'

if (-not (Test-Path -LiteralPath $ProjectPath)) {
    throw "ProjectPath does not exist: $ProjectPath"
}
$ProjectPath = (Resolve-Path -LiteralPath $ProjectPath).Path

Install-ContainerUseIfMissing

if ($Pull) {
    Write-Host "Pulling pre-built image $RemoteImage ..."
    & docker pull $RemoteImage
    if ($LASTEXITCODE -ne 0) { throw 'docker pull failed.' }
    $ImageTag = $RemoteImage
}
elseif (-not $SkipBuild) {
    Write-Host "Building toolbox image $ImageTag ..."
    & docker build -t $ImageTag -f $DockerfilePath $DockerContext
    if ($LASTEXITCODE -ne 0) { throw 'docker build failed.' }
}
else {
    Write-Host 'Skipping image build (-SkipBuild).'
}

Push-Location $ProjectPath
try {
    if (-not (Test-Path -LiteralPath (Join-Path $ProjectPath '.git'))) {
        Write-Host "No .git found in $ProjectPath - running git init (container-use requires a git repo)."
        & git init
    }

    Write-Host "Setting base image for this project to $ImageTag ..."
    & container-use config base-image set $ImageTag
    if ($LASTEXITCODE -ne 0) { throw 'container-use config base-image set failed.' }

    $secrets = Read-EnvAgents
    if ($secrets.Count -eq 0) {
        Write-Warning 'No non-empty keys found in .env.agents - no secrets registered. Agents will only be able to use providers that need no key (e.g. local Ollama).'
    }
    foreach ($name in $secrets.Keys) {
        Write-Host "Registering secret $name (env://$name) ..."
        & container-use config secret set $name "env://$name"
        if ($LASTEXITCODE -ne 0) { Write-Warning "Failed to register secret $name - continuing." }
    }

    if (-not $SkipMcp) {
        if (Get-Command claude -ErrorAction SilentlyContinue) {
            Write-Host 'Registering container-use as an MCP server for Claude Code in this project...'
            & claude mcp add container-use -- container-use stdio
        }
        else {
            Write-Warning "'claude' CLI not found - skipping MCP registration. Run manually: claude mcp add container-use -- container-use stdio"
        }
    }
}
finally {
    Pop-Location
}

Write-Host ''
Write-Host "Done. Remember: container-use resolves env://NAME secrets from THIS shell's actual environment variables at the moment an environment starts - .env.agents alone is not enough."
Write-Host "Run scripts/load-env.ps1 first (or export the keys yourself) in every shell session where Claude Code / container-use will run."
Write-Host "Next: cd $ProjectPath, open Claude Code there, and give it a task. See ORCHESTRATION.md for the command cheat-sheet and the manual test checklist."
