<#
.SYNOPSIS
    Retrieves the GitHub token from the OS keyring via 'gh auth token'.

.DESCRIPTION
    Centralizes secure token access. By default it only validates that a token
    is retrievable. Pass -EmitToken to write the token to stdout for use by a
    caller that pipes it directly into a process environment.

    The token is NEVER written to disk, logged, or echoed as part of messages.

.PARAMETER EmitToken
    Emit the raw token to stdout. Use only in a pipeline that assigns it to a
    process environment variable, e.g.:
        $env:GITHUB_PERSONAL_ACCESS_TOKEN = ./scripts/auth-helper.ps1 -EmitToken

.PARAMETER Hostname
    GitHub hostname to query. Defaults to github.com.
#>
[CmdletBinding()]
param(
    [switch]$EmitToken,
    [string]$Hostname = 'github.com'
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Error 'gh (GitHub CLI) is not on PATH.'
    exit 2
}

$token = (& gh auth token --hostname $Hostname 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) {
    Write-Error "No token available for $Hostname. Run 'gh auth login' first."
    exit 3
}

$token = $token.Trim()

if ($EmitToken) {
    # Raw value to stdout only; callers must not log it.
    Write-Output $token
    exit 0
}

# Validation mode: report shape without revealing the secret.
$prefix = if ($token.Length -ge 4) { $token.Substring(0, 3) } else { '???' }
Write-Host ("Token retrieved from keyring for {0} (prefix '{1}...', length {2})." -f $Hostname, $prefix, $token.Length) -ForegroundColor Green
exit 0
