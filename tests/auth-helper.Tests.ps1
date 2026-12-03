#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0' }
<#
    Functional tests for scripts/auth-helper.ps1.
    Uses a temporary fake 'gh' executable so no real GitHub calls are made.
#>
BeforeAll {
    $script:helper = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') 'scripts') 'auth-helper.ps1'
    $script:fakeToken = 'gho_FAKEFAKEFAKEFAKEFAKEFAKE1234567890'

    $script:tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("gh-stub-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Path $script:tmp -Force | Out-Null

    # A cross-platform stub named 'gh' that prints the fake token for 'auth token'.
    $stubPs1 = Join-Path $script:tmp 'gh.ps1'
    @"
if (`$args -contains 'token') { Write-Output '$($script:fakeToken)'; exit 0 }
if (`$args -contains '--version') { Write-Output 'gh stub 0.0.0'; exit 0 }
exit 0
"@ | Set-Content -Path $stubPs1 -Encoding UTF8

    # Wrapper .cmd so Get-Command gh resolves on Windows.
    $stubCmd = Join-Path $script:tmp 'gh.cmd'
    "@powershell -NoProfile -ExecutionPolicy Bypass -File ""$stubPs1"" %*" | Set-Content -Path $stubCmd -Encoding ASCII

    $script:oldPath = $env:PATH
    $env:PATH = $script:tmp + [System.IO.Path]::PathSeparator + $env:PATH
}

AfterAll {
    $env:PATH = $script:oldPath
    Remove-Item $script:tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Describe 'auth-helper.ps1' {
    It 'emits the token with -EmitToken' {
        $out = & $script:helper -EmitToken
        $out | Should -Be $script:fakeToken
    }

    It 'does not print the full token in validation mode' {
        $out = (& $script:helper 6>&1 | Out-String)
        $out | Should -Not -Match ([regex]::Escape($script:fakeToken))
        $out | Should -Match 'Token retrieved from keyring'
    }
}
