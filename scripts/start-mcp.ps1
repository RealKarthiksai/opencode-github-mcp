<#
.SYNOPSIS
    Launches the official GitHub MCP Server with a keyring-sourced token.

.DESCRIPTION
    Reads the GitHub token from the OS keyring (via auth-helper.ps1), places it
    only in the child process environment, and starts the read-only GitHub MCP
    server container. The token never touches disk and is never printed.

    Use this to run the server directly, or as the command OpenCode invokes
    (see docs/usage.md for wiring it into OpenCode).

.PARAMETER ReadOnly
    Force read-only mode. Default: $true.

.PARAMETER Toolsets
    Comma-separated GitHub toolsets. Default: repos,issues,pull_requests,actions,code_security,search
#>
[CmdletBinding()]
param(
    [bool]$ReadOnly = $true,
    [string]$Toolsets = 'repos,issues,pull_requests,actions,code_security,search'
)

$ErrorActionPreference = 'Stop'

$docker = if ($env:DOCKER_BIN) { $env:DOCKER_BIN } else { 'docker' }
if (-not (Get-Command $docker -ErrorAction SilentlyContinue) -and -not (Test-Path $docker)) {
    Write-Error 'docker not found. Set DOCKER_BIN to the docker executable path.'
    exit 2
}

# Token: keyring -> process env only.
$token = & (Join-Path $PSScriptRoot 'auth-helper.ps1') -EmitToken
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) {
    Write-Error 'Could not obtain a GitHub token from the keyring.'
    exit 3
}
$env:GITHUB_PERSONAL_ACCESS_TOKEN = $token.Trim()

# Allow-list (non-secret).
$allowFile = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') 'config') 'allowed-repositories.json'
$allowed = ''
if (Test-Path $allowFile) {
    $allowed = ((Get-Content $allowFile -Raw | ConvertFrom-Json).repositories -join ',')
}

$argsList = @(
    'run', '-i', '--rm'
)
if ($ReadOnly) { $argsList += '--read-only' }
$argsList += @(
    '-e', 'GITHUB_PERSONAL_ACCESS_TOKEN',
    '-e', "GITHUB_READ_ONLY=$([int]$ReadOnly)",
    '-e', "GITHUB_TOOLSETS=$Toolsets"
)
if ($allowed) { $argsList += @('-e', "GITHUB_ALLOWED_REPOS=$allowed") }
$argsList += 'ghcr.io/github/github-mcp-server'

Write-Host ("Launching GitHub MCP Server (read-only={0}, toolsets={1})" -f $ReadOnly, $Toolsets) -ForegroundColor Cyan
Write-Host 'Token injected via process environment; never written to disk.' -ForegroundColor DarkGray

& $docker @argsList
exit $LASTEXITCODE
