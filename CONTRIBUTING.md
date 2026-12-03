# Contributing

Thanks for improving `opencode-github-mcp`.

## Ground rules

- **Never commit secrets.** No tokens, `.env` files, or rendered configs with
  real credentials. See `docs/secrets.md`.
- **Keep it read-only.** This kit intentionally avoids write capabilities. Do
  not add toolsets or flags that enable writes without an explicit, reviewed
  design change.
- **Stay scoped.** Do not broaden the allow-list beyond the intended repos.
- **Test your changes.** Config and auth logic must keep their Pester tests
  green.

## Development

```powershell
# Install Pester if needed
Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck

# Run all tests
Invoke-Pester ./tests

# Preflight + verify
./scripts/preflight.ps1
./scripts/verify-tools.ps1
```

## Commit style

Use conventional prefixes:

- `feat:`, `fix:`, `docs:`, `test:`, `chore:`, `refactor:`

Keep each commit focused on one logical change.

## Pull requests

- Describe the change and the security impact.
- Confirm tests pass.
- Do not include secrets in diffs or screenshots.
