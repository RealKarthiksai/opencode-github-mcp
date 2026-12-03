# opencode-github-mcp

A portable, **read-only**, least-privilege integration kit that wires the official
[GitHub MCP Server](https://github.com/github/github-mcp-server) into OpenCode
(and any MCP-capable client such as Claude Code).

## Goals

- **Read-only by default.** Inspection, search, issues, pull requests, branches,
  commits, GitHub Actions, code search, and releases — but no writes.
- **Repository-scoped.** Access is limited to an explicit allow-list of repos.
- **No secrets in files.** The GitHub token is read from the OS keyring at
  runtime via `gh auth token`, never committed or hardcoded.
- **Modular.** Config profiles compose: base → read-only → repo-scoped.
- **Verifiable.** Scripts and tests confirm auth, startup, and tool discovery.

## What this repo contains

| Path            | Purpose                                              |
|-----------------|------------------------------------------------------|
| `config/`       | Modular MCP configuration profiles (secret-free)     |
| `scripts/`      | Preflight, auth, render, launch, and verify helpers  |
| `tests/`        | PowerShell tests for config and auth logic           |
| `docs/`         | Prerequisites, security, secrets, usage, troubleshooting |

## Quick start

```powershell
# 1. Verify your environment
./scripts/preflight.ps1

# 2. Render a runtime config (token injected from keyring, never stored)
./scripts/render-config.ps1 -Profile readonly-scoped

# 3. Start the MCP server
./scripts/start-mcp.ps1

# 4. Verify OpenCode can discover the tools
./scripts/verify-tools.ps1
```

See [`docs/usage.md`](docs/usage.md) for the full walkthrough.

## License

MIT — see [`LICENSE`](LICENSE).
