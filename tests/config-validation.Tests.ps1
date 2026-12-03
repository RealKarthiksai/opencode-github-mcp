#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0' }
<#
    Pester tests for the MCP configuration profiles.
    Run: Invoke-Pester ./tests/config-validation.Tests.ps1
#>
Describe 'MCP configuration files' {
    BeforeAll {
        $configRoot = Join-Path (Join-Path $PSScriptRoot '..') 'config'
        $profiles = @('mcp.base.json', 'mcp.readonly.json', 'mcp.scoped.json', 'mcp.example.json')
    }

    It '<_> parses as valid JSON' -ForEach @('mcp.base.json', 'mcp.readonly.json', 'mcp.scoped.json', 'mcp.example.json') {
        $path = Join-Path $configRoot $_
        { Get-Content $path -Raw | ConvertFrom-Json } | Should -Not -Throw
    }

    It '<_> defines a github MCP server' -ForEach @('mcp.base.json', 'mcp.readonly.json', 'mcp.scoped.json', 'mcp.example.json') {
        $cfg = Get-Content (Join-Path $configRoot $_) -Raw | ConvertFrom-Json
        $cfg.mcp.github | Should -Not -BeNullOrEmpty
        $cfg.mcp.github.type | Should -Be 'local'
    }

    It 'readonly profile enables read-only mode' {
        $cfg = Get-Content (Join-Path $configRoot 'mcp.readonly.json') -Raw | ConvertFrom-Json
        $cmd = $cfg.mcp.github.command -join ' '
        $cmd | Should -Match '--read-only'
        $cmd | Should -Match 'GITHUB_READ_ONLY=1'
    }

    It 'scoped profile wires the allow-list env var' {
        $cfg = Get-Content (Join-Path $configRoot 'mcp.scoped.json') -Raw | ConvertFrom-Json
        $cfg.mcp.github.environment.GITHUB_ALLOWED_REPOS | Should -Not -BeNullOrEmpty
    }

    It '<_> contains no hardcoded token' -ForEach @('mcp.base.json', 'mcp.readonly.json', 'mcp.scoped.json', 'mcp.example.json') {
        $raw = Get-Content (Join-Path $configRoot $_) -Raw
        $raw | Should -Not -Match 'gho_[A-Za-z0-9]{20,}'
        $raw | Should -Not -Match 'github_pat_[A-Za-z0-9_]{20,}'
    }
}

Describe 'Allow-list' {
    BeforeAll {
        $configRoot = Join-Path (Join-Path $PSScriptRoot '..') 'config'
    }

    It 'lists exactly the two authorized repositories' {
        $allow = Get-Content (Join-Path $configRoot 'allowed-repositories.json') -Raw | ConvertFrom-Json
        $allow.repositories.Count | Should -Be 2
        $allow.repositories | Should -Contain 'RealKarthiksai/2D-3D'
        $allow.repositories | Should -Contain 'RealKarthiksai/roomscan-recon'
        $allow.mode | Should -Be 'read-only'
    }
}
