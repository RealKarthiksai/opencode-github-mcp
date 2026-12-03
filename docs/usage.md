# Usage

## 1. Authenticate

```powershell
gh auth login        # browser OAuth; token goes to the OS keyring
gh auth status       # verify account + scopes
```

## 2. Preflight

```powershell
./scripts/preflight.ps1
```

This checks git, gh, Docker, PowerShell 7+, auth, the daemon, and the allow-list.

## 3. Render a profile

```powershell
./scripts/render-config.ps1 -Profile scoped
```

Profiles:

| Profile    | Effect                                                         |
|------------|----------------------------------------------------------------|
| `base`     | Minimal server, no read-only flag                              |
| `readonly` | Read-only flag + read-only toolsets                            |
| `scoped`   | Read-only + repository allow-list (recommended)                |
| `example`  | Secret-free example with inline comments                       |

Output goes to `config/rendered/mcp.json` (git-ignored). The token stays a
placeholder — it is **not** written there.

## 4. Wire into OpenCode

OpenCode reads MCP servers from its config (`opencode.json`, project or user
scope). Point it at the rendered config or copy the `mcp.github` block in.

Because OpenCode spawns the server itself, the token must be present in the
environment OpenCode launches with. Two supported options:

### Option A — wrapper command (recommended)

Set the MCP server command to the launcher, which pulls the token from the
keyring at spawn time:

```json
{
  "mcp": {
    "github": {
      "type": "local",
      "command": [
        "powershell", "-NoProfile", "-File",
        "C:/Users/itz_k/opencode-github-mcp/scripts/start-mcp.ps1"
      ],
      "enabled": true
    }
  }
}
```

### Option B — export in the launching shell

```powershell
$env:GITHUB_PERSONAL_ACCESS_TOKEN = ./scripts/auth-helper.ps1 -EmitToken
opencode
```

## 5. Verify discovery

```powershell
./scripts/verify-tools.ps1
```

Performs a real MCP handshake (`initialize` → `tools/list`) and reports which
toolsets are exposed. Expect tools such as `search_repositories`,
`get_file_contents`, `list_issues`, `list_pull_requests`, `list_workflow_runs`.

## 6. Use it

Once discovered, ask OpenCode to, for example:

- "Search the allowed repos for references to `foo`."
- "List open issues in `RealKarthiksai/2D-3D`."
- "Show recent workflow runs for `RealKarthiksai/roomscan-recon`."

All operations are read-only and limited to the allow-list.

## Claude Code (optional)

For a client that reads `.mcp.json`, use the same wrapper command and **never**
embed a token:

```json
{
  "mcpServers": {
    "github": {
      "command": "powershell",
      "args": ["-NoProfile", "-File", "C:/Users/itz_k/opencode-github-mcp/scripts/start-mcp.ps1"]
    }
  }
}
```
