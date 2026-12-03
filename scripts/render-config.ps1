<#
.SYNOPSIS
    Renders a runtime MCP config by merging a profile over the base config.

.DESCRIPTION
    Produces config/rendered/mcp.json (git-ignored) for the chosen profile.
    The GitHub token is intentionally left as the ${GITHUB_PERSONAL_ACCESS_TOKEN}
    placeholder: this script NEVER writes the secret to disk. The token is
    supplied at launch time by scripts/start-mcp.ps1 from the OS keyring.

.PARAMETER Profile
    One of: base, readonly, scoped, example. Defaults to scoped.

.PARAMETER OutPath
    Output path. Defaults to config/rendered/mcp.json.
#>
[CmdletBinding()]
param(
    [ValidateSet('base', 'readonly', 'scoped', 'example')]
    [string]$Profile = 'scoped',
    [string]$OutPath
)

$ErrorActionPreference = 'Stop'
$configRoot = Join-Path (Join-Path $PSScriptRoot '..') 'config'
if (-not $OutPath) {
    $OutPath = Join-Path (Join-Path $configRoot 'rendered') 'mcp.json'
}

function Read-Json([string]$path) {
    if (-not (Test-Path $path)) { throw "Config not found: $path" }
    Get-Content $path -Raw | ConvertFrom-Json
}

function Merge-Deep($Base, $Overlay) {
    # Recursively merge overlay onto base (hashtables). Arrays are replaced.
    $result = @{}
    foreach ($k in $Base.Keys) { $result[$k] = $Base[$k] }
    foreach ($k in $Overlay.Keys) {
        if ($result.ContainsKey($k) -and
            $result[$k] -is [System.Collections.IDictionary] -and
            $Overlay[$k] -is [System.Collections.IDictionary]) {
            $result[$k] = Merge-Deep $result[$k] $Overlay[$k]
        } else {
            $result[$k] = $Overlay[$k]
        }
    }
    return $result
}

function ConvertTo-Hashtable($obj) {
    if ($null -eq $obj) { return $null }
    if ($obj -is [System.Collections.IDictionary]) {
        $h = @{}
        foreach ($k in $obj.Keys) { $h[$k] = ConvertTo-Hashtable $obj[$k] }
        return $h
    }
    if ($obj -is [System.Management.Automation.PSCustomObject]) {
        $h = @{}
        foreach ($p in $obj.PSObject.Properties) { $h[$p.Name] = ConvertTo-Hashtable $p.Value }
        return $h
    }
    if ($obj -is [System.Collections.IEnumerable] -and $obj -isnot [string]) {
        return @($obj | ForEach-Object { ConvertTo-Hashtable $_ })
    }
    return $obj
}

$base = ConvertTo-Hashtable (Read-Json (Join-Path $configRoot 'mcp.base.json'))

switch ($Profile) {
    'base'     { $merged = $base }
    'readonly' { $merged = Merge-Deep $base (ConvertTo-Hashtable (Read-Json (Join-Path $configRoot 'mcp.readonly.json'))) }
    'scoped'   { $merged = Merge-Deep $base (ConvertTo-Hashtable (Read-Json (Join-Path $configRoot 'mcp.scoped.json'))) }
    'example'  { $merged = ConvertTo-Hashtable (Read-Json (Join-Path $configRoot 'mcp.example.json')) }
}

# Non-secret: inject the allow-list so the launcher can enforce it.
$allowFile = Join-Path $configRoot 'allowed-repositories.json'
if (Test-Path $allowFile) {
    $allow = Read-Json $allowFile
    $repos = ($allow.repositories -join ',')
    if ($merged.ContainsKey('mcp') -and $merged['mcp'].ContainsKey('github')) {
        $env = $merged['mcp']['github']['environment']
        if ($env -is [System.Collections.IDictionary]) {
            $env['GITHUB_ALLOWED_REPOS'] = $repos
        }
    }
}

$outDir = Split-Path $OutPath -Parent
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

$json = $merged | ConvertTo-Json -Depth 20
Set-Content -Path $OutPath -Value $json -Encoding UTF8

# Guard: assert no token leaked into the rendered file.
if ($json -match 'gho_[A-Za-z0-9]{20,}' -or $json -match 'github_pat_[A-Za-z0-9_]{20,}') {
    Remove-Item $OutPath -Force
    throw 'Refusing to write: a real token was detected in the rendered config.'
}

Write-Host ("Rendered profile '{0}' -> {1}" -f $Profile, $OutPath) -ForegroundColor Green
Write-Host 'Token remains a placeholder; supply it at launch via start-mcp.ps1.' -ForegroundColor DarkGray
