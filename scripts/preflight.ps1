<#
.SYNOPSIS
    Preflight checks for the opencode-github-mcp integration.

.DESCRIPTION
    Verifies required tools, GitHub authentication, Docker daemon availability,
    and that the configured allow-list is present. Exits non-zero on failure.

.NOTES
    Never prints token values. Only reports presence/absence and scopes.
#>
[CmdletBinding()]
param(
    [string]$ConfigRoot = (Join-Path (Join-Path $PSScriptRoot '..') 'config')
)

$ErrorActionPreference = 'Stop'
$script:failures = 0

function Write-Check {
    param([string]$Name, [bool]$Ok, [string]$Detail = '')
    $status = if ($Ok) { 'PASS' } else { 'FAIL' }
    $color  = if ($Ok) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1}{2}" -f $status, $Name, ($(if ($Detail) { " - $Detail" } else { '' }))) -ForegroundColor $color
    if (-not $Ok) { $script:failures++ }
}

function Test-Tool {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

Write-Host '=== Tool versions ===' -ForegroundColor Cyan
$git = Test-Tool git
Write-Check 'git on PATH' ([bool]$git) $(if ($git) { (git --version) } else { 'not found' })

$gh = Test-Tool gh
Write-Check 'gh on PATH' ([bool]$gh) $(if ($gh) { (gh --version | Select-Object -First 1) } else { 'not found' })

$docker = if ($env:DOCKER_BIN) { $env:DOCKER_BIN } else { Test-Tool docker }
Write-Check 'docker available' ([bool]$docker) $(if ($docker) { $docker } else { 'not found; set DOCKER_BIN' })

Write-Check 'PowerShell 7+' ($PSVersionTable.PSVersion.Major -ge 7) ("v" + $PSVersionTable.PSVersion)

Write-Host "`n=== GitHub auth ===" -ForegroundColor Cyan
if ($gh) {
    $auth = (& gh auth status 2>&1 | Out-String)
    $authed = $LASTEXITCODE -eq 0
    Write-Check 'gh authenticated' $authed
    if ($authed) {
        # Show account + scopes lines only; never the token
        $auth -split "`n" | Where-Object { $_ -match 'account|scopes|protocol' } |
            ForEach-Object { Write-Host ("    " + $_.Trim()) -ForegroundColor DarkGray }
    }
}

Write-Host "`n=== Docker daemon ===" -ForegroundColor Cyan
if ($docker) {
    try {
        & $docker info *> $null
        Write-Check 'docker daemon reachable' ($LASTEXITCODE -eq 0)
    } catch {
        Write-Check 'docker daemon reachable' $false $_.Exception.Message
    }
}

Write-Host "`n=== Allow-list ===" -ForegroundColor Cyan
$allowFile = Join-Path $ConfigRoot 'allowed-repositories.json'
if (Test-Path $allowFile) {
    $allow = Get-Content $allowFile -Raw | ConvertFrom-Json
    $repos = @($allow.repositories)
    Write-Check 'allow-list present' ($repos.Count -gt 0) ("{0} repo(s), mode={1}" -f $repos.Count, $allow.mode)
    $repos | ForEach-Object { Write-Host ("    - " + $_) -ForegroundColor DarkGray }
} else {
    Write-Check 'allow-list present' $false $allowFile
}

Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("Preflight failed: {0} check(s) failed." -f $script:failures) -ForegroundColor Red
    exit 1
}
Write-Host 'Preflight passed.' -ForegroundColor Green
exit 0
