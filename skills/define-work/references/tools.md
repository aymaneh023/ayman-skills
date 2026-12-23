# Tool differences

`define-work` can run in Claude Code or Codex. The factory skills need Claude Code. When a model name changes, change it here and in `factory-start` (*Model*), `spin-up-worktree` (*Inputs*), `factory-create` (step 4) and [ticket-brief.md](ticket-brief.md).

## Level → model

| Level | Claude Code |
|---|---|
| `light` | Haiku |
| `standard` | Sonnet |
| `heavy` | Opus, only with a reason on the `Level:` line, else Sonnet |

## Asking the user

| Tool | Question tool |
|---|---|
| Claude Code | `AskUserQuestion` |
| Codex | `request_user_input` |

If the tool has none, ask in the chat.

## Linear

Both use the Linear MCP server. Tool names differ per host. Use whatever Linear tools the host shows, such as `RetrieveEntities` and `UpdateIssue`.
