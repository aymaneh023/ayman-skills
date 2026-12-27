# Tool differences

`define-work` can run in Claude Code or Codex. The factory skills need Claude Code; there, Codex reviews (`fresh-review`). When a model name changes, change it here, in [ticket-brief.md](ticket-brief.md), and in `define-work`, `factory-start`, `factory-create` and `spin-up-worktree`.

## Level → model

| Level | Claude Code | Codex |
|---|---|---|
| `light` | Haiku | Luna |
| `standard` | Sonnet | Terra |
| `heavy`, with a reason on the `Level:` line | Opus | Sol |
| `heavy`, without a reason | Sonnet | Terra |

## Reviewer

The tool that did not build a change reviews it (`fresh-review`).

| Level | Built by Claude: Codex reviews (`<model> <effort>`) | Built by Codex: Claude reviews |
|---|---|---|
| `light` | `gpt-6-luna low` | Haiku |
| `standard` | `gpt-6.2-sol medium` | Sonnet |
| `heavy` | `gpt-6.2-sol high` | Opus |

`codex debug models` lists the names this machine has. Sol and not Terra for `standard`: on a change with a known serious bug, Sol found it and Terra did not.

## Asking the user

In the chat, in every tool. The scenarios are the exception: they go on a page (`define-work`, stage 3). Don't use a question dialog (`AskUserQuestion`, `request_user_input`): it hides the explanation above it.

## Linear

Both use the Linear MCP server. Tool names differ per host. Use whatever Linear tools the host shows, such as `RetrieveEntities` and `UpdateIssue`.
