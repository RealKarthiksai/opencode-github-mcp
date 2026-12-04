# Testing

## Requirements

- **Pester 5.0 or newer.** The test files use Pester 5+ features (`-ForEach`,
  and Pester 5/6 runtime scoping). Pester 3.x is **not** supported.

```powershell
# Install/upgrade Pester (current user)
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.5 -Force
Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser -Force -SkipPublisherCheck
```

## Run

```powershell
Import-Module Pester -MinimumVersion 5.0 -Force
Invoke-Pester ./tests -Output Detailed
```

## What is covered

| File                              | Covers                                              |
|-----------------------------------|-----------------------------------------------------|
| `tests/config-validation.Tests.ps1` | JSON validity, github server shape, read-only flag, allow-list wiring, no hardcoded tokens |
| `tests/auth-helper.Tests.ps1`      | Token emission (`-EmitToken`) and that validation mode never prints the full token (uses a stubbed `gh`) |

## Latest verification

Run on 2026-12-04 with Pester 6.2.0:

```
Tests Passed: 17, Failed: 0, Skipped: 0
```

## Notes

- The auth tests stub `gh` on `PATH`; they make no real GitHub calls.
- If `Invoke-Pester` resolves to an older Pester, pass `-MinimumVersion 5.0`
  to `Import-Module` first, as shown above.
