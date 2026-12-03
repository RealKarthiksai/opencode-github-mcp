# Secret handling and rotation

## Where the token lives

The GitHub token is stored in the **OS keyring**, managed by the GitHub CLI.
This kit reads it at runtime with `gh auth token`. It is never written into any
tracked file, log, or rendered config.

```powershell
# Store / refresh the token in the keyring (browser OAuth)
gh auth login

# Confirm without revealing the secret
gh auth status
```

## What is safe to commit

- Config profiles with the `${GITHUB_PERSONAL_ACCESS_TOKEN}` placeholder.
- The allow-list of repository names.
- Docs and scripts.

## What must never be committed

- Any `.env` file.
- Any rendered config that contains a real token.
- `.mcp.json` files that embed credentials.
- Screenshots or logs that include a token.

`.gitignore` already excludes `.env*`, `*.token`, `*.secret`, `config/mcp.local.json`,
and `config/rendered/`.

## Rotating a leaked credential

If a plaintext credential has ever been committed or shared (for example in a
`.mcp.json` for another service):

1. **Revoke it immediately** at the provider's dashboard. Treat it as public.
2. **Issue a replacement** — prefer a fine-grained token with minimal scopes.
3. **Move the replacement into a secret store**, not into the file. Options:
   - OS keyring / Windows Credential Manager
   - 1Password CLI / Bitwarden CLI
   - Environment variable injected by your shell profile (not committed)
4. **Scrub history if needed** (the secret remains in git history even after a
   new commit): `git filter-repo` or the provider's secret-scanning remediation.
5. **Add a pre-commit guard** so it cannot happen again:

```powershell
# .git/hooks/pre-commit (example)
$staged = git diff --cached -U0
if ($staged -match 'gho_[A-Za-z0-9]{20,}' -or $staged -match 'github_pat_[A-Za-z0-9_]{20,}') {
    Write-Error 'Refusing commit: a GitHub token is staged.'
    exit 1
}
```

## Runtime injection

`scripts/start-mcp.ps1` does this, in order:

1. `auth-helper.ps1 -EmitToken` reads the token from the keyring.
2. The value is assigned to `$env:GITHUB_PERSONAL_ACCESS_TOKEN` in the process.
3. Docker receives it via `-e GITHUB_PERSONAL_ACCESS_TOKEN` (inherited from the
   process environment).

At no point is the token serialized to disk.
