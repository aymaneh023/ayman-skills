# This machine

The skills say what to do; this file says how to do it on this computer. Copy it to
`~/.config/valona-workflows/machine.md`, keep the lines for your system and fill in every `<...>`.
Where this file and a skill differ, this file wins. Your own copy stays out of the repo.

## Folders
- Claude Code runs on: <macOS | Windows>
- Work folder (your project repos): <~/dev>
- Third-party skill clones: `~/dev/vendor`, linked into `~/.claude/skills`
- Temp folder: <Mac: `$TMPDIR` | Windows: `$env:TEMP`>

## Herdr
- Use the desktop app's two commands: `herdr-app` (the window) and `hc` (the terminals and agents in it).
- Where they are: <Mac: `~/.local/bin` | Windows: what `where.exe herdr-app` and `where.exe hc` print>
- Herdr app home: <`~/.config/herdr-app`>
- Never use a command called `herdr`: that is the separate terminal version, which does not see the app's agents.

## Docker and the review server (multi-code-review)
- Start Docker when `docker info` does not answer: <Mac with OrbStack: `orb start` | Docker Desktop: open the app>
- Review server container: `multi-code-review-review-mcp`
- The server reads only the folder in `MCR_ROOT`, in the `.env` of `~/dev/vendor/phassle-multi-code-review`. It must contain your worktrees. After a change, run `docker compose up -d` in that folder.
- Review command: `node ~/dev/vendor/phassle-multi-code-review/scripts/mcr.mjs review "<worktree path>" --base "<base branch>"`
- Extra step before that command: <Mac: none | Windows: the path hook, if yours needs one>

## Other tools
- Open a URL or file: <Mac: `open` | Windows: `start`>
- GitHub: `gh`, logged in as <account>
- Linear: the Linear connector in Claude Code
- Default Linear team: <team key, for example `ABC`>. Used when a repo does not name its own team.
- Memory: <16 GB>. Parallel build agents: `factory.maxParallelAgents` in `~/.claude/guard/limits.json`; 2 when that file is missing.
