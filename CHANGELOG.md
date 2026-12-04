# Changelog

All notable changes to this project are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [0.1.0] - 2026-12-03

### Added

- Initial repository scaffold with `.gitignore` guarding secrets and rendered
  configs.
- README with goals, structure, and quick start.
- Prerequisites documentation covering Git, GitHub CLI, Docker, PowerShell,
  required scopes, and least-privilege guidance.
- Modular MCP configuration profiles:
  - `config/mcp.base.json` — base Docker-based server definition.
  - `config/mcp.readonly.json` — read-only flag and read-only toolsets.
  - `config/mcp.scoped.json` — read-only plus repository allow-list.
  - `config/mcp.example.json` — secret-free example with inline comments.
- `config/allowed-repositories.json` — explicit two-repository allow-list.
- Helper scripts:
  - `scripts/preflight.ps1` — tool, auth, daemon, and allow-list checks.
  - `scripts/auth-helper.ps1` — keyring-backed token access (never prints).
  - `scripts/render-config.ps1` — profile merge that never writes the token.
  - `scripts/start-mcp.ps1` — launcher injecting the token in-process only.
  - `scripts/verify-tools.ps1` — real MCP stdio handshake and tool discovery.
- Pester tests for config validation and the auth helper.
- Security model, secret handling/rotation, usage, and troubleshooting docs.
- Contributing guide and MIT license.

### Security

- Read-only by default; no write toolsets enabled.
- Repository-scoped via allow-list and token scope.
- Token sourced from the OS keyring and injected only into the child process.
- Renderer refuses to write output containing a real token.

## Integration summary

| Item            | Value                                                    |
|-----------------|----------------------------------------------------------|
| Server          | Official `ghcr.io/github/github-mcp-server` (Docker)     |
| Mode            | Read-only (`--read-only`, `GITHUB_READ_ONLY=1`)          |
| Toolsets        | repos, issues, pull_requests, actions, code_security, search |
| Repositories    | `RealKarthiksai/2D-3D`, `RealKarthiksai/roomscan-recon`  |
| Auth            | OS keyring via `gh auth token` (no PAT in files)         |
| Secrets on disk | None                                                     |

### Known limitations

- The MCP server itself does not enforce a repo allow-list; scoping is enforced
  by the token's repository permissions and by the preflight/verify scripts.
- Docker must be running; the scripts do not start the daemon.
- Write operations (creating issues/PRs, pushing, branch changes) are
  intentionally unsupported by this kit.
