# Troubleshooting

## `docker: command not found` / not on PATH

`docker --version` may work while `Get-Command docker` fails (e.g. a shell alias
or non-PATH install). Point the scripts at the binary explicitly:

```powershell
$env:DOCKER_BIN = 'C:\Program Files\Docker\Docker\resources\bin\docker.exe'
./scripts/preflight.ps1
```

## Docker daemon not reachable

Symptom: `failed to connect to the docker API at npipe://...`.

- Start Docker Desktop and wait for the engine to be ready.
- Confirm with `docker info`.
- On Windows, ensure the WSL2 backend is enabled if required.

## `No token available for github.com`

- Run `gh auth login` and complete the browser flow.
- Confirm with `gh auth status`.
- If using a non-default host: `gh auth login --hostname <host>` and pass
  `-Hostname <host>` to `auth-helper.ps1`.

## Token present but 401/403 from the server

- The token may lack `repo` (private repos) or `workflow` (Actions).
- Refresh scopes: `gh auth refresh -s repo,read:org,workflow`.
- For fine-grained tokens, ensure the repository and read permissions are set.

## Server starts but no tools appear

- Run `./scripts/verify-tools.ps1` to see the handshake result.
- Ensure `GITHUB_TOOLSETS` is set to the intended list. An empty/typo value can
  yield zero toolsets.
- Pull the latest image: `docker pull ghcr.io/github/github-mcp-server`.

## `Refusing to write: a real token was detected`

`render-config.ps1` detected a token pattern in the rendered output and deleted
it. This is a safety guard — investigate why a real token was in the profile.
Profiles must contain only the `${GITHUB_PERSONAL_ACCESS_TOKEN}` placeholder.

## OpenCode does not see the server

- Validate the JSON (`Get-Content config/rendered/mcp.json -Raw | ConvertFrom-Json`).
- Confirm the `mcp.github` block matches your OpenCode version's schema.
- Use the wrapper command (Option A in `docs/usage.md`) so the token is present
  at spawn time.
- Restart OpenCode after changing MCP config.

## Pester not installed

```powershell
Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck
Invoke-Pester ./tests
```

## Still stuck

Run preflight and verify with maximum detail:

```powershell
./scripts/preflight.ps1
./scripts/verify-tools.ps1
```

Include the output (never the token) when reporting an issue.
