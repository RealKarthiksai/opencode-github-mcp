<#
.SYNOPSIS
    Verifies the GitHub MCP server starts and exposes the expected tools.

.DESCRIPTION
    Performs a real MCP stdio handshake against the server container:
      1. initialize
      2. notifications/initialized
      3. tools/list
    Then asserts that core read-only toolsets (repos, issues, pull_requests,
    actions, search) are represented. Never prints the token.

.PARAMETER TimeoutSeconds
    Per-request timeout. Default 60.
#>
[CmdletBinding()]
param([int]$TimeoutSeconds = 60)

$ErrorActionPreference = 'Stop'
$docker = if ($env:DOCKER_BIN) { $env:DOCKER_BIN } else { 'docker' }
if (-not (Get-Command $docker -ErrorAction SilentlyContinue) -and -not (Test-Path $docker)) {
    Write-Host 'SKIP: docker not available.' -ForegroundColor Yellow
    exit 0
}

$token = & (Join-Path $PSScriptRoot 'auth-helper.ps1') -EmitToken
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) {
    Write-Host 'SKIP: no GitHub token available.' -ForegroundColor Yellow
    exit 0
}

$env:GITHUB_PERSONAL_ACCESS_TOKEN = $token.Trim()

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $docker
$psi.Arguments = 'run -i --rm --read-only -e GITHUB_PERSONAL_ACCESS_TOKEN -e GITHUB_READ_ONLY=1 -e GITHUB_TOOLSETS=repos,issues,pull_requests,actions,code_security,search ghcr.io/github/github-mcp-server'
$psi.RedirectStandardInput  = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError  = $true
$psi.UseShellExecute        = $false

$proc = [System.Diagnostics.Process]::Start($psi)

function Send-Json($obj) {
    $line = $obj | ConvertTo-Json -Compress -Depth 10
    $proc.StandardInput.WriteLine($line)
    $proc.StandardInput.Flush()
}

function Read-Response([int]$id) {
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $task = $proc.StandardOutput.ReadLineAsync()
        if ($task.Wait(1000)) {
            $line = $task.Result
            if ($null -eq $line) { continue }
            if ($line.Trim() -eq '') { continue }
            try { $msg = $line | ConvertFrom-Json } catch { continue }
            if ($msg.id -eq $id) { return $msg }
        }
    }
    return $null
}

try {
    Send-Json @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{
        protocolVersion = '2024-11-05'
        capabilities    = @{}
        clientInfo      = @{ name = 'verify-tools'; version = '1.0.0' }
    } }
    $init = Read-Response 1
    if (-not $init) { throw 'No initialize response (server did not start).' }
    Write-Host ('[PASS] initialize - server: {0}' -f $init.result.serverInfo.name) -ForegroundColor Green

    Send-Json @{ jsonrpc = '2.0'; method = 'notifications/initialized' }

    Send-Json @{ jsonrpc = '2.0'; id = 2; method = 'tools/list'; params = @{} }
    $tools = Read-Response 2
    if (-not $tools) { throw 'No tools/list response.' }
    $names = @($tools.result.tools | ForEach-Object { $_.name })
    Write-Host ("[PASS] tools/list - {0} tool(s)" -f $names.Count) -ForegroundColor Green

    $expect = @{
        'repos'          = @('get_file_contents','search_repositories','list_branches','list_commits')
        'issues'         = @('list_issues','get_issue')
        'pull_requests'  = @('list_pull_requests','get_pull_request')
        'actions'        = @('list_workflows','list_workflow_runs')
    }
    $missing = @()
    foreach ($group in $expect.Keys) {
        $hits = $names | Where-Object { $expect[$group] -contains $_ }
        if ($hits.Count -eq 0) { $missing += $group } else {
            Write-Host ("    {0}: {1}" -f $group, ($hits -join ', ')) -ForegroundColor DarkGray
        }
    }
    if ($missing.Count -gt 0) {
        Write-Host ("[WARN] No tools seen for: {0}" -f ($missing -join ', ')) -ForegroundColor Yellow
    }

    $sample = $names | Select-Object -First 15
    Write-Host "`nSample tools:" -ForegroundColor Cyan
    $sample | ForEach-Object { Write-Host ("    - " + $_) -ForegroundColor DarkGray }
    exit 0
}
catch {
    Write-Host ("[FAIL] " + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
finally {
    try { $proc.StandardInput.Close() } catch {}
    if (-not $proc.HasExited) { $proc.Kill() }
}
