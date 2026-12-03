# Security model

This integration is designed around **least privilege** and **defense in depth**.

## Principles

1. **Read-only by default.** The server runs with `--read-only` and
   `GITHUB_READ_ONLY=1`. Write-capable toolsets (issue/PR creation, pushes,
   branch deletion) are not enabled.
2. **Repository-scoped.** Only the repositories in
   `config/allowed-repositories.json` are intended for use. The token itself
   should additionally be scoped to those repositories.
3. **No secrets in files.** The token lives in the OS keyring and is injected
   only into the child process environment at launch.
4. **No direct pushes to protected branches.** Because the integration is
   read-only, it cannot push at all. If write access is ever added, keep it on
   non-protected branches and require explicit confirmation.
5. **Confirmation for destructive actions.** Deleting repositories, branches,
   releases, or other resources is out of scope and must never be automated
   without a human confirming each action.
6. **No unrelated repositories.** Do not point the token or allow-list at
   repositories outside the two authorized ones.

## Token scopes

| Scope        | Needed for                         |
|--------------|------------------------------------|
| `repo`       | Reading private repositories       |
| `read:org`   | Reading organization metadata      |
| `workflow`   | Reading Actions runs and logs      |

Do **not** grant organization administration, `admin:org`, or `delete_repo`.

## Threat model

| Threat                        | Mitigation                                   |
|-------------------------------|----------------------------------------------|
| Token committed to git        | `.gitignore` + renderer refuses token files  |
| Token leaked in logs          | Helpers never echo full token                |
| Over-broad access             | Read-only flag + repo allow-list + token scope |
| Accidental writes             | Server started read-only; no write toolsets  |
| Supply-chain (Docker image)   | Use the official `ghcr.io/github/github-mcp-server` image |

## Audit checklist

- [ ] `gh auth status` shows only the expected scopes.
- [ ] Token is fine-grained and limited to the two repos (if not using `gh`).
- [ ] `config/allowed-repositories.json` lists only authorized repos.
- [ ] No `.env`, token, or rendered secret files are tracked by git.
- [ ] The MCP server is launched with `--read-only`.
