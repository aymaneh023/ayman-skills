# Tool differences

The skills work in Claude Code, Codex and Copilot CLI. Only the parts below differ. Change model names here when models change.

## Level → model

| Level | Claude Code | Codex | Copilot CLI |
|---|---|---|---|
| `light` | Haiku | to check | `claude-haiku-4.5` |
| `standard` | Sonnet | to check | `claude-sonnet-5.5` |
| `heavy` | Opus | to check | `claude-opus-5.5` |

## Asking the user

| Tool | Question tool |
|---|---|
| Claude Code | `AskUserQuestion` |
| Codex | `request_user_input` |
| Copilot CLI | `ask_user` |

If the tool has none, ask in the chat.

## Loading skills

| Tool | Skill-loading tool | Notes |
|---|---|---|
| Claude Code | Skill tool | Skills with `disable-model-invocation: true` cannot be loaded. |
| Copilot CLI | `skill` | Same rule: such skills are not in the catalog. Read their `SKILL.md` and linked files from `~/.copilot/skills/<name>/`. |

## Subagents

| Tool | Subagent tool |
|---|---|
| Claude Code | Agent tool (`subagent_type`, `model`, `isolation: worktree`) |
| Copilot CLI | `task` (`agent_type: general-purpose`, optional `model`). No worktree option: have the agent create one with `spin-up-worktree` or git. |

## Linear

All three use the Linear MCP server. Tool names differ per host (Claude Code: `mcp__linear__save_issue`; Copilot CLI: `save_issue` under the Linear connector server). Use whatever Linear tools the host shows.
