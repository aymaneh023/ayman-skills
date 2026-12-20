# ayman-skills

My Claude Code setup: my own skills for one way of working, the list of Matt Pocock and Per Hassle skills I use with them, and the harness around them (global `CLAUDE.md`, settings, hooks, status line and Herdr settings). One clone and one install script set up a Mac or a Windows machine the same way.

## Way of working

1. **Plan.** `/define-work <Linear project or ticket>`: grill, spec, scenarios, split into tickets, refine. Writes only to Linear.
2. **Build.** `/factory-create <project or ticket>` makes a worktree and herdr pane (`spin-up-worktree`) and starts `factory-start` there. Each ticket gets a builder agent with `/tdd`, then lint, multi-code-review and the Done check, and a `## Build notes` comment on the ticket.
3. **PR.** `pr-message` writes the PR: a "Merge: yes / not yet" verdict, a status table, why, a problem-to-fix table with a diagram, real before/after examples, risk, spec gaps, scope and where to review.
4. **Bot review.** `review-loop` gets the PR through Copilot and Codex, fixes or accepts each comment, has `pr-message` rewrite the body and pings me.
5. **Me.** I review last and merge. `/retro` after a build.

## Skills

| Skill | What |
|---|---|
| `define-work` | Plan a Linear project or ticket until its tickets are ready for an agent |
| `factory-create` | Start the build of one project or parent ticket in a new worktree |
| `factory-start` | Build every ready ticket, check and merge each one |
| `spin-up-worktree` | Worktree + herdr pane + fresh Claude Code session with a prompt |
| `pr-message` | PR title and body in my voice |
| `review-loop` | Copilot/Codex review round after a PR opens |
| `ayman-pr-review` | Review comments on someone else's PR, in my voice |
| `ayman-pr-file-comment` | Per-file comments on my own PR |
| `durable-docs` | Check durable docs for content that won't last |
| `factory-rebuild` | Put an agent back on a PR whose build session was closed |
| `clear-english` | Clear English for explanations, docs and tickets |

`ayman-tone` is not here: it comes with the claude.ai account.

## Harness

| File | What | Installed as |
|---|---|---|
| `harness/claude/CLAUDE.md` | Global instructions: which writing skill, where issues live | `~/.claude/CLAUDE.md` |
| `harness/claude/settings.json` | Model, effort, auto mode, skills turned off, plugins turned off, no claude.ai skill sync, no AI attribution | merged into `~/.claude/settings.json` |
| `harness/claude/hooks.json` | Which hooks run, and on which OS | merged into the same settings |
| `harness/claude/hooks/mcr-stack.sh` | Mac only: starts the multi-code-review stack when a review needs it | `~/.claude/hooks/` |
| `harness/claude/hooks/rekenhub-live-limit.sh` | Stops paid live-suite runs of Rekenhub after 50 a day | `~/.claude/hooks/` |
| `harness/claude/statusline-command.sh` | Status line: model, folder, context use | `~/.claude/` |
| `harness/herdr/` | Herdr app settings and keys (Mac key names) | not installed; copy to `~/.config/herdr-app/` by hand |

The settings are merged, not replaced (rules in `harness/merge-settings.jq`): my values win, and keys the harness does not name stay as the machine has them. A hook is added only when no hook with the same command exists. The old settings file is kept as `settings.json.bak-before-install`. Settings are only placeholders here: the installer fills in the path of `~/.claude`.

Not in this repo, because it is public:
- The Valona team flows (`valona-workflows`): the Claude plugins hookbook, guard, overview, session-meter, browser-lanes and test-queue, the Herdr mods and the `team-main` layout. Install them from the team repo or zip. The Claude plugins load through `CLAUDE_CODE_PLUGIN_DIRS` in the settings, which the merge keeps.
- The auto-mode description of each project (`autoMode` in the settings). Claude Code writes it per machine.
- The Herdr hook `herdr-agent-state.sh`: Herdr installs it with its Claude Code integration.

In the Herdr app I use the `team-main` layout with the side panels hidden.

## Install on the Mac

```bash
git clone https://github.com/aymaneh023/ayman-skills.git ~/dev/ayman-skills
~/dev/ayman-skills/install.sh
```

It links my skills into Claude Code, Codex and Copilot CLI, clones `mattpocock/skills`, `phassle/skills` and `phassle/multi-code-review` into `~/dev/vendor`, and links the vendor skills listed in `vendor-links.txt`. Run it again after a pull; it skips links that exist. Update the vendor clones by hand with `git pull` in each.

Also needed:
- herdr, with its Claude Code integration (it installs its own SessionStart hook).
- The Linear MCP in Claude Code.
- Docker running, then once: `cd ~/dev/vendor/phassle-multi-code-review && ./setup.sh`. The Windows-only `mcr-winpath` hook and the local gateway patch are not needed on macOS.
- Repos live under `~/dev`, and `~/dev` is a trusted folder in Claude Code (`spin-up-worktree` starts sessions there).

On the Mac the harness files are links into this repo, so an edit here is live at once. `install.sh` replaces a real file only when it holds the same text; otherwise it says so and leaves it.

## Install on Windows

```powershell
winget install jqlang.jq
git clone https://github.com/aymaneh023/ayman-skills.git $HOME\dev\ayman-skills
& $HOME\dev\ayman-skills\install.ps1
```

It links my skills (junctions), copies the harness files into `~/.claude` and merges the settings. A file that differs is first kept as `<name>.bak-before-install`. Claude Code runs the hooks with Git Bash, which also needs `jq`. Run it again after a pull.

After the script, by hand:
- The vendor skills: `install.ps1` does not clone `~/dev/vendor` or link the skills in `vendor-links.txt`. Clone the three vendor repos and make a junction for each line, as `install.sh` does on the Mac.
- The Valona team flows: install them from the team repo or zip. Check that `CLAUDE_CODE_PLUGIN_DIRS` in `~/.claude/settings.json` points at the Windows plugin folders.
- Herdr: `harness/herdr/keys.json` uses Mac key names (`cmd-…`). Do not copy it to Windows as it is; change `cmd` to `ctrl` first, or keep the Windows defaults. `settings.json` there is fine to copy.
- multi-code-review: Docker running, `setup.sh` in its vendor folder once, and the Windows `mcr-winpath` hook. The merge keeps that hook when it is already in the settings.
- Check the result: open Claude Code, look at the status line and run `/hooks` to see the hooks.

## Bringing changes over

Edit skills and harness files in this repo, commit and push with the personal account (`gh auth switch -u aymaneh023`, then back to `aymaneh023-val`). On the other machine: `git pull`, then run the install script again. A settings change made in Claude Code itself (for example `/config`) goes to `~/.claude/settings.json` only: copy it into `harness/claude/settings.json` to keep it.
