# Prerequisites

## Required

| Tool            | Minimum | Why                                              |
|-----------------|---------|--------------------------------------------------|
| Git             | 2.40+   | Cloning, credential management                   |
| GitHub CLI      | 2.40+   | Secure OAuth login + token retrieval from keyring|
| Docker          | 24+     | Runs the official GitHub MCP Server container    |
| PowerShell      | 7+      | Runs the helper scripts in `scripts/`            |

## Verify your environment

```powershell
git --version
gh --version
docker --version
$PSVersionTable.PSVersion
```

## GitHub authentication

This kit relies on the **existing `gh` login**. Authenticate once, securely:

```powershell
gh auth login          # browser OAuth, stores token in the OS keyring
gh auth status         # confirm account + scopes
```

Required token scopes for **read-only** operation:

- `repo` — read private repositories (if any allowed repos are private)
- `read:org` — read organization metadata
- `workflow` — read GitHub Actions runs and logs

If your allowed repositories are **public only**, `public_repo` and
`read:org` are sufficient.

## Docker daemon

The MCP server runs as a container. Ensure the Docker daemon is running:

```powershell
docker info
```

If `docker` is not on `PATH`, set `DOCKER_BIN` to its full path before running
the scripts (see `docs/troubleshooting.md`).

## Notes on least privilege

Do **not** create a broad classic PAT. If a token is ever required outside the
`gh` keyring flow, use a **fine-grained** token restricted to the allowed
repositories and read-only permissions. See `docs/secrets.md`.
