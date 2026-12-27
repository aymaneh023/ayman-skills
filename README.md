# ayman-skills

My Claude Code and Codex setup: my own skills for one way of working, the list of Matt Pocock, Per Hassle and Ponytail skills I use with them, and the harness around them (global `CLAUDE.md`, settings, hooks, status line and Herdr settings). One clone and one install script set up a Mac or a Windows machine the same way.

## What you need

| Tool | What it does here |
|---|---|
| [Claude Code](https://claude.com/claude-code) | Plans and builds. The hooks and settings here are for this tool |
| [Codex](https://github.com/openai/codex) | Reviews what Claude built, and can use the same skills. Log in with `codex login`; without it the fresh review does not run, and the PR says so |
| [Herdr](https://herdr.dev), the desktop app | Shows every agent in its own space and tab. The skills use its commands `herdr-app` and `hc`, not the separate terminal version called `herdr` |
| Linear | Holds the projects and tickets, through the Linear connector in Claude Code |
| GitHub, with `gh` | Holds the PRs |
| Docker | Runs the multi-code-review server |

## Way of working

1. **Plan.** `/define-work <Linear project or ticket>`: grill, spec, scenarios, split into tickets, refine. I judge the scenarios on a small local page. Writes to Linear, and the glossary and ADRs on a docs branch.
2. **Build.** `/factory-create <project or ticket>` makes a worktree and Herdr space (`spin-up-worktree`) and starts `factory-start` there. Each ticket gets a builder agent with `/tdd`, then lint, multi-code-review, the Done check and a fresh review by Codex, and a `## Build notes` comment on the ticket.
3. **PR.** `pr-message` writes the PR: a "Merge: yes / not yet" verdict, a status table, why, a problem-to-fix table with a diagram, real before/after examples, risk and where to review. It is written last, after every review and fix.
4. **Checks and comments.** `review-loop` waits for the PR's checks, fixes or accepts each comment, has `pr-message` rewrite the body, proposes a rule for a mistake that keeps coming back, and pings me.
5. **Me.** I review last and merge.

## Make it yours

**The computer.** The skills do not depend on one computer. What differs per machine, such as how to start Docker or where Herdr is, goes in `~/.config/valona-workflows/machine.md`. `define-work`, `factory-start`, `factory-rebuild` and `spin-up-worktree` read it first. Start from the example, which covers Mac and Windows:

```bash
mkdir -p ~/.config/valona-workflows
cp -n ~/dev/ayman-skills/harness/machine.example.md ~/.config/valona-workflows/machine.md
```

**My own choices.** Change or skip these:

| What | Where | For you |
|---|---|---|
| Linear team | Your own `machine.md` | The team for new tickets when a repo does not name one |
| Triage labels | `harness/claude/CLAUDE.md` | Your own labels |
| How Claude talks to me | `harness/claude/CLAUDE.md` | Your own preferences |
| Model, effort and skills turned off | `harness/claude/settings.json` | Check before you install |
| Rekenhub limit | `rekenhub-live-limit.sh` and its entry in `harness/claude/hooks.json` | Remove both; it is for one project of mine |
| `ayman-tone` | `skills/ayman-tone` | My voice for emails and chat. Rewrite it for yours; `pr-message` uses it too |
| Valona team add-ons | A private team repo | Skip; without them the factory runs at most 2 agents at the same time by default |

## Skills

| Skill | What |
|---|---|
| `define-work` | Plan a Linear project or ticket until its tickets are ready for an agent |
| `factory-create` | Start the build of one project or parent ticket in a new worktree |
| `factory-start` | Build every ready ticket, check and merge each one |
| `spin-up-worktree` | Worktree + Herdr space + fresh Claude Code session with a prompt |
| `pr-message` | PR title and body in my voice |
| `fresh-review` | The tool that did not build a change reviews it against the ticket: Codex for Claude, Claude for Codex |
| `review-loop` | Checks, review comments and repeated mistakes after a PR opens |
| `factory-rebuild` | Put an agent back on a PR whose build session was closed |
| `clear-english` | Clear English for explanations, docs and tickets |
| `ayman-tone` | Emails and chat messages in my own voice, in English or Dutch |
| `code-review` | Review of a branch on Standards, Spec and Lean. My own version of Matt Pocock's skill |

## Harness

| File | What | Installed as |
|---|---|---|
| `harness/claude/CLAUDE.md` | Global instructions: which writing skill, where issues live | `~/.claude/CLAUDE.md`, and on the Mac also `~/.codex/AGENTS.md` |
| `harness/claude/settings.json` | Model, effort, auto mode, skills turned off, plugins turned off, no claude.ai skill sync, no AI attribution | merged into `~/.claude/settings.json` |
| `harness/claude/hooks.json` | Which hooks run, and on which OS | merged into the same settings |
| `harness/claude/hooks/mcr-stack.sh` | Mac only: starts the multi-code-review stack when a review needs it | `~/.claude/hooks/` |
| `harness/claude/hooks/rekenhub-live-limit.sh` | Stops paid live-suite runs of Rekenhub after 50 a day | `~/.claude/hooks/` |
| `harness/claude/statusline-command.sh` | Status line: model, folder, context use | `~/.claude/` |
| `harness/machine.example.md` | Example of the file that describes one computer | not installed; copy it by hand (*Make it yours*) |
| `harness/herdr/` | Herdr app settings and keys (Mac key names) | not installed; copy to `~/.config/herdr-app/` by hand. The shortcuts for `redline` and `team-asks` need those Herdr add-ons, which are not in this repo |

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

It links my skills into Claude Code (`~/.claude/skills`), Codex (`~/.agents/skills`) and Copilot CLI, clones `mattpocock/skills`, `phassle/skills`, `phassle/multi-code-review` and `DietrichGebert/ponytail` into `~/dev/vendor`, and links the vendor skills listed in `vendor-links.txt` into Claude Code. The ones named in `codex-skills.txt` go to Codex too. The hooks and settings are for Claude Code only. Run it again after a pull; it skips links that exist. Update the vendor clones by hand with `git pull` in each. The Ponytail skills load in Claude Code only when I type them, for example `/ponytail-review`.

Also needed:
- The tools in *What you need*, and your own `machine.md`.
- Herdr's Claude Code integration (it installs its own SessionStart hook).
- Docker running, then once: `cd ~/dev/vendor/phassle-multi-code-review && ./setup.sh`. The Windows-only `mcr-winpath` hook and the local gateway patch are not needed on macOS.
- Repos live under `~/dev`, and `~/dev` is a trusted folder in Claude Code (`spin-up-worktree` starts sessions there).

On the Mac the harness files are links into this repo, so an edit here is live at once. `install.sh` replaces a real file only when it holds the same text; otherwise it says so and leaves it.

## Install on Windows

```powershell
winget install jqlang.jq
git clone https://github.com/aymaneh023/ayman-skills.git $HOME\dev\ayman-skills
& $HOME\dev\ayman-skills\install.ps1
```

It links my skills (junctions), clones the vendor repos into `~/dev/vendor` and links the vendor skills in `vendor-links.txt`, copies the harness files into `~/.claude` and merges the settings. A file that differs is first kept as `<name>.bak-before-install`. Claude Code runs the hooks with Git Bash, which also needs `jq`. Run it again after a pull.

After the script, by hand:
- Your own `machine.md` (*Make it yours*).
- Codex: the script links my own skills, but not the vendor skills or the global instructions. For those, copy `harness/claude/CLAUDE.md` to `~/.codex/AGENTS.md`.
- The Valona team flows: install them from the team repo or zip. Check that `CLAUDE_CODE_PLUGIN_DIRS` in `~/.claude/settings.json` points at the Windows plugin folders.
- Herdr: `harness/herdr/keys.json` uses Mac key names (`cmd-…`). Do not copy it to Windows as it is; change `cmd` to `ctrl` first, or keep the Windows defaults. `settings.json` there is fine to copy.
- multi-code-review: Docker running, `setup.sh` in its vendor folder once, and the Windows `mcr-winpath` hook. The merge keeps that hook when it is already in the settings.
- Check the result: open Claude Code, look at the status line and run `/hooks` to see the hooks.

## Bringing changes over

Edit skills and harness files in this repo, commit and push with the personal GitHub account, `aymaneh023`. On the other machine: `git pull`, then run the install script again. A settings change made in Claude Code itself (for example `/config`) goes to `~/.claude/settings.json` only: copy it into `harness/claude/settings.json` to keep it.
