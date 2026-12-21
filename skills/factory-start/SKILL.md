---
name: factory-start
description: Build every ready ticket of one Linear project (or, in ticket mode, every sub-ticket of one parent ticket, one after another on one branch). Each ticket gets a background Claude Code agent that builds it with /tdd. Project mode runs a small pool in separate worktrees, ordered by `blockedBy`, checks each result and merges it into the base branch one at a time, then cleans up. Runs in the session factory-create starts in a worktree pane. Never inside a subagent.
---

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

# Start assembly line

Build the tickets that `define-work` made ready. Each ticket gets one background agent. You are the one who starts them, checks their work and merges it.

Run this in a main session (the pane `factory-create` made). Not in a subagent: a subagent cannot start its own subagents.

## Inputs

- `linear_project_url` **or** `linear_parent_issue`. Exactly one, always named by the caller: a branch or path can match more than one target. Missing, or both given: ask.
- `base_branch`: default `git branch --show-current`.
- `base_worktree_path`: default `git rev-parse --show-toplevel`.
- `max_concurrency`: project mode only. Default and cap: `factory.maxParallelAgents` in `~/.claude/guard/limits.json` (the Performance page in Herdr sets it), 2 when the file or key is missing. Each agent adds a Claude process plus its own tests, type check and linter, and more than two at once has frozen a 16 GB machine. Read the file when the run starts. A caller who asks for more gets the cap, and you say so. For 2 tickets, a pool is not needed. On this machine there is no `~/.claude/guard` folder (machine.md: the Performance page is off), so the cap is 2.

## The guard

A test run, build or check that was killed or failed because the machine ran out of memory is never retried automatically, with or without the guard mod: park that ticket with the reason, start no new builders, and report it.

When the `guard` mod is installed (machine.md says; not on this machine so far), it refuses tests, builds, type checks, linters and dev servers when memory is low, and stops them when it runs out. Its message says it acts "to protect the machine". Retrying or working around it (another command, a lower worker count, skipping the check) brings back the freeze it prevents. So when a builder's or your own command is refused or stopped by the guard: set that ticket to `parked` with the guard's reason, start no new tickets, and tell the user. They free memory or change a limit on the Performance page, then tell you to go on.

## Before you start

- Read the triage label names from the repo's `docs/agents/`. Below, `ready-for-agent` means the repo's name for that label. A ticket counts as ready when it has the label, or when its description has a `**Label:** ready-for-agent` line.
- The brief is in the ticket description or in the `triage` comment. Read both, for every ticket: call the Linear tool `list_comments` on each one, even when the description already looks like a brief. `triage` writes its brief, with `Level:` and `Tool:` at the end, as a comment. The `## Acceptance tests` comment is for you only, at check time (*Acceptance tests*): never put it in a builder prompt.
- Read the repo's lint, type and test commands from `AGENTS.md`, `CLAUDE.md` or `docs/agents/`. They win over the defaults under *Check*.
- Paths have spaces. Quote every path.
- Check the code review can run, before any builder starts. A review that fails only at the end of a ticket parks work that was already built.
  1. Docker answers: `docker info`. It doesn't: stop and tell the user. On this machine Docker Desktop is started by hand, and after a reboot `.\setup.ps1` must run in `~/dev/vendor/phassle-multi-code-review` (PowerShell). Check again after they say it is up.
  2. The review server can read the worktree: `docker inspect <review container> --format '{{range .Mounts}}{{.Source}} {{end}}'` lists a folder that contains `base_worktree_path`. machine.md does not name the container on this machine: read its name from `docker ps` (the one that runs the multi-code-review server; several or unclear: ask). On Windows the mount source may be shown in a form you cannot compare with `base_worktree_path` (for example a `/run/desktop/...` path). Then do not stop: say so once, and let the review's own answer in *Check* decide, because the gateway maps `C:\` paths to its mount itself.

  Step 1 fails, or step 2 shows a folder that clearly does not contain the worktree: stop, and tell the user exactly which, with the fix (start Docker, or widen the folder the review server reads). No review server container at all: say so once, and go on under the exit 2 rule in *Check*.

## The brief

Each ready ticket has a brief, in the form of `define-work`'s [ticket-brief.md](../define-work/references/ticket-brief.md). It is in the description or in the `triage` comment (Linear `list_comments`). You use:

- **Test seams** and **Done check**: given to the builder; you run the Done check yourself.
- **Level**: picks the model.
- **Tool**: anything but empty or `claude` (e.g. `codex`): do not build it here. Park it and put it in the report.
- **For the user**: collect it for the report. These steps cost money or touch real services, so the user runs them.

## Model

Pass an explicit `model` to every agent you start: without one, it takes this session's model, which may be the most expensive. Pick it from the Level, as [tools.md](../define-work/references/tools.md) says:

| Level | `model` |
|---|---|
| `light` | `haiku` |
| `standard` (default) | `sonnet` |
| `heavy` | `opus` |

- Where the Level comes from: the last `Level:` line in the `triage` comment (headed `## Agent Brief`). No such comment: the description. Both have one: the comment wins, because triage wrote it later. Save `level_source` (`comment` or `description`) in the state file next to `level`.
- `heavy` without a reason on its line (`Level: heavy, because …`): build it with `sonnet`, and name it in the first progress message, so the user can confirm Opus before it starts. Opus is for the rare ticket that needs it; it drains the user's usage limits fastest.
- No Level in either place: `sonnet`, with `level_source: none`. Name those tickets in the first progress message, so the user can correct it before they start.
- Pick once, at the start, so the state file, the Build notes and the report agree.
- A fix for the check can use `haiku` only when it is clearly mechanical (an unused import).
- Run at most one `heavy` ticket at a time: it uses the most expensive model.

## Order

Only `blockedBy` decides order. Read it with Linear `get_issue` and `includeRelations: true`. The `01 - ` in a title is a hint for people, not a dependency.

A ticket is ready to start when every ticket in its `blockedBy` (inside this scope) is `done` in the state file: merged into the base branch. Linear shows those as `In Review` until the PR merges, so read readiness from the state file, not from Linear.

## Ticket mode

All work happens in `base_worktree_path`, one sub-ticket after another. Each sub-ticket gets **its own branch and later its own PR**, stacked on the one before, so the user can review each sub-ticket on its own. No pool, no extra worktrees, no merges. Everything else still applies.

Branches and Linear follow from that:
- A sub-ticket's branch is `<its identifier>-<its title in kebab-case>`, lowercase, max ~60 characters. Never put the parent's id in a branch name, a PR title or a commit, and never write "closes/fixes/resolves <parent>": Linear links the PR to the parent and closes it on merge. "Part of <parent>" is fine.
- A built sub-ticket stays `In Progress` until its PR is open, then goes to `In Review`. It goes to `Done` only when its PR merges. The parent stays open until the user closes it.

1. Get the parent (Linear `get_issue`), its sub-tickets (Linear `list_issues` with `parentId`), and each one's relations and brief (description and comments, see *The brief*). Leave out and report sub-tickets that are not `ready-for-agent`. Move the parent to `In Progress`.
2. Sort by `blockedBy`. When there is a choice, take the lower title number. `factory-create` made the worktree on the first one's branch.
3. For each sub-ticket, one at a time:
   - Check its label again. Changed: park it and everything that waits for it.
   - Not the first: `git -C "<base_worktree_path>" switch -c <its branch>` from the current HEAD, so it stacks on the sub-ticket before. Save `branch` and `pr_base` (the branch before it; the first one's is `<base-ref>`) in the state file.
   - `start=$(git -C "<base_worktree_path>" rev-parse HEAD)`. Move it to `In Progress`.
   - Start one builder (*Builder prompt*), in `base_worktree_path`. Wait for it. Never two at once: they share the folder.
   - Save its report to its report file, as step 4 of project mode says.
   - Check it (*Check*), with `--base <pr_base>` for the review. Touched files: `git -C "<base_worktree_path>" diff --name-only --diff-filter=ACMR $start..HEAD`. Fails: `SendMessage` the same builder to fix exactly those errors. Check again. Go on to the next sub-ticket only when the check passes: the next branch starts from this one, so a failure left here is inherited by every later PR. After 2 failed rounds, park it (*Fix rounds*).
   - Post its Build notes (*Build notes*). Leave it `In Progress`.
4. Final check (step 6 of project mode), on the last branch.
5. Retro (*Retro*).
6. Report. On the user's yes (or on the starting prompt's instruction, see *Report*), open one PR per sub-ticket, oldest first, each into its `pr_base`. Each PR gets the `pr-message` skill, `review-loop` and an `@codex review` comment. Then move each sub-ticket to `In Review`. Pushing makes Linear move it back to `In Progress`, so check its status after each push and set it again.

## Project mode

### 1. Make the state file

Get the project (Linear `get_project`) and its tickets (Linear `list_issues`). For each: label, relations, and the brief from both the description and the comments (Linear `list_comments`). Tickets that are not `ready-for-agent`: leave out and report. They do not block the others.

Write the state to `$(git -C "<base_worktree_path>" rev-parse --git-common-dir)/factory/<base_branch>.json`. It is inside `.git`, so it is never committed:

```json
{
  "target": "<project url>",
  "base_branch": "<base_branch>",
  "issues": {
    "CPE-161": {
      "title": "01 - Add data model",
      "blocked_by": [],
      "level": "standard",
      "level_source": "comment",
      "model": "sonnet",
      "branch": null,
      "worktree_path": null,
      "agent_id": null,
      "state": "pending"
    }
  }
}
```

`state`: `pending`, `running`, `check_failed`, `done` or `parked`. Update it at every change. Answer progress questions from it.

### 2. Fill the pool

Free slots = `max_concurrency` minus tickets in `running` or `check_failed`. Ready = `pending` tickets whose `blocked_by` are all `done`.

For each ready ticket, up to the free slots, with `<id>` = its lowercase Linear id:

- Check its label again. Changed: `parked`, report it, go on.
- Make a plain worktree (git only, no herdr):
  ```bash
  sub_path="<base_worktree_path>-<id>"
  git -C "<base_worktree_path>" worktree add -b "<base_branch>-<id>" "$sub_path" "<base_branch>"
  ```
  Install dependencies there if tests need them, with the commands `spin-up-worktree` step 4 picks.
- Move it to `In Progress` in Linear. Leave the label alone.
- Start a background builder: Agent tool, `subagent_type: general-purpose`, `model` from the Level, `description: build <ID>`, with the *Builder prompt* for `$sub_path`.
- Save `branch`, `worktree_path`, `agent_id`, `model`, `state: running`.

### 3. Wait

Wait for the next notification; it arrives on its own. Handle one at a time, in the order they come. That keeps merges one at a time.

### 4. Check, then merge

First save the builder's report, word for word, to `<state folder>/<base_branch>/<ID>-report.md` (the state folder is where the state file lives, inside `.git`). Save `report_path` in the state file. Until the Build notes are posted, this file is the only copy of the builder's Decisions that survives a crash, a `/clear` or a moved session. A resumed run reads it from there. After a fix round, add the new report below the old one.

Check the ticket in its own worktree (*Check*). Touched files: `git -C "$sub_path" diff --name-only --diff-filter=ACMR "<base_branch>...HEAD"`.

- Fails: `SendMessage` the same builder (`agent_id`) to fix exactly those errors, tests green. `state: check_failed`. The slot stays taken. Back to step 3. After 2 failed rounds: `parked` (*Fix rounds*), and the slot is free.
- Passes: merge, from `base_worktree_path`. Finish it fully before the next notification:
  ```bash
  git -C "<base_worktree_path>" merge --no-ff "<base_branch>-<id>" -m "<ID>: <title>"
  ```
  A conflict: `git merge --abort`. Start a fixer in the ticket's worktree to rebase on the current `base_branch`. Check and merge again. The rebase keeps what both sides need; never solve a conflict by dropping one side.
- Merged: post its Build notes (*Build notes*), then move it to `In Review` in Linear: it goes to `Done` only when the PR into `main` merges (*After the merge*). `state: done`. Keep the worktree and branch until the end.

Then back to step 2: start what is now ready, before you wait again.

### 5. Stuck

Nothing `running`, nothing ready, but not all `done` or `parked`: stop. Report which tickets are stuck and why (a label change, a `blockedBy` loop, a parked dependency). Never spin.

### 6. Final check

When all are `done` or `parked`: check the whole branch. Touched files: `git -C "<base_worktree_path>" diff --name-only --diff-filter=ACMR main...<base_branch>`. Run every merged ticket's Done check again, and all of `tests/acceptance/`. This finds two clean tickets that break together. Fails: start a fixer in `base_worktree_path` (model rule applies; the fixer may read the committed acceptance tests now). Repeat until clean, at most 2 rounds (*Fix rounds*); then the build is not clean.

### 7. Clean up

Remove every worktree and branch this run made:
```bash
git -C "<base_worktree_path>" worktree remove "<base_worktree_path>-<id>"
git -C "<base_worktree_path>" branch -d "<base_branch>-<id>"
```
Delete with `-d` and without `--force`: a refusal means unmerged or uncommitted work, and whether to discard it is the user's call. Leave the one that refuses and report it.

### 8. Retro

Run *Retro*. Then the Report.

## Builder prompt

The builder is alone. It cannot ask anything. Give it all of this:

> You build Linear ticket `<ID>` (`<title>`) alone, in the worktree `<worktree path>` on branch `<branch>`. First run `git -C "<worktree path>" branch --show-current`. It must print `<branch>`; if not, stop and report. Run every git, file and shell command inside that worktree. Run each git command as its own call with `git -C "<worktree path>"`, never as `cd ... && git ...`: the permission check refuses the combined form. Work only in this worktree and on this branch: other builders and the user's own checkout use sibling worktrees of the same repository, and a change there is lost or collides.
>
> Use the `tdd` skill, against the test seams in the brief. Build each seam with exactly the interface the brief gives: hidden acceptance tests call it, and they run after you report done. Do not read the ticket or its comments in Linear: everything you need is in this prompt. Do not create files in `tests/acceptance/`. Commit on `<branch>` in small commits that start with `<ID>:`. Commit each test while it is red, before the code that turns it green: the check reads the commit order. Do not push, open a PR or change Linear. Do not run what is under "For the user" (paid calls, evals, deploys). Only prepare it.
>
> You are done when the brief's Done check passes. Report: the files you changed, the Done check output, the "For the user" steps with exact commands, and **Decisions**.
>
> **Decisions** is for the human who reviews the PR without reading every line. Keep a running list while you build, not from memory at the end. One entry per item, each with the file it lands in:
> - **Gap**: the brief or description did not say; what you chose, what you rejected and why.
> - **Assumption**: something about existing code, data or an API you took as true without checking it. Say how sure you are.
> - **Beyond scope**: code you added or changed that the ticket did not ask for (a refactor, a helper, a touched shared file), and why it was needed.
> - **Left out**: anything the brief asked for that you skipped, stubbed, mocked or hard-coded, and test seams you did not cover.
> - **Judgement call**: a threshold, limit, default, prompt wording, model or parameter you picked.
>
> Write "None" for a type only when it is truly empty. A list that says the brief was clear on everything is almost always wrong.
>
> Ticket description:
> `<description>`
>
> Brief:
> `<full brief>`

## Check

Only the files the ticket touched. A full-project type check counts only errors in those files. The repo's own commands win. Otherwise:

| Repo | Lint | Types |
|---|---|---|
| Python (`pyproject.toml`) | `uv run ruff check <files>` and `uv run ruff format --check <files>` | `uv run mypy <files>` or `uv run pyright <files>` if set up, else skip |
| JS/TS (`pnpm-lock.yaml`) | `pnpm eslint <files>` | `pnpm typecheck` |

Then the deterministic review (Per Hassle's multi-code-review: offline analyzers, seconds, no tokens). It reviews the diff of the worktree against the branch it came from. It runs the repo's own eslint from the root's `node_modules`, and reads `lcov.info` files for coverage, so first run the tests with coverage in every package the ticket touched: without a coverage report it skips the changed lines. The repo's own coverage command (its docs name it) wins. Otherwise: Python `uv run pytest -q --cov --cov-report=lcov`, JS/TS the repo's test script with lcov output. No coverage tool installed: go on, and say "no coverage" in the Build notes. A review that notes "eslint skipped" or no coverage report read: say so in the Build notes too.

```bash
node ~/dev/vendor/phassle-multi-code-review/scripts/mcr.mjs review "<worktree path>" --base "<base_branch>"
```

This is the command for this machine. The gateway maps `C:\` paths to its container mount itself, so no path hook is needed. Connection refused: Docker Desktop is not running (it is started by hand), or after a reboot `.\setup.ps1` has not run in `~/dev/vendor/phassle-multi-code-review` (PowerShell). That is the same case as the preflight: tell the user.

- Exit 0: passed.
- Exit 1: blocking findings. They count as a failed check: send them to the builder to fix. A finding the builder thinks is wrong goes to the user under Build notes, so the user decides; never silence it.
- Exit 2: read stderr. Only `mcr: the gateway does not answer` means Docker is off: go on without the review and say so in the Report. Any other exit 2 is a broken review, not a skipped one: set the ticket to `parked` (not `Done` in Linear), and give the exact stderr with the parked tickets in the Report. A ticket is never `done` without a review that ran or a gateway that was off.

Two things to read in the review output, whatever the exit code:
- **Many findings from one rule** usually mean the analyzer is misconfigured for this repo, not that the code has many bugs (for example, an unused-code analyzer with no entry points reports every test file as unused). Check one finding against the code. If it is wrong, the builder gets nothing to fix: it is not a failed check. Put it under "For the user" in the Build notes, with the analyzer config that would fix it.
- **A partial review**: a note says the model reviewers skipped files (over the prompt budget) or did not finish (out of time). Read the diff of those files yourself for correctness and tests, and write "review partial: <files>" in the Build notes.

For the whole-branch check, use `--base main` on `base_worktree_path`.

Then **test first**: every code change must have a test seen red before it. Read the ticket's commits oldest first (`git -C "<worktree path>" log --reverse --name-only <start>..HEAD`, where `<start>` is `<base_branch>` in project mode and the saved `start` in ticket mode). Each commit that changes a source file must change a test file itself, or come after a commit that does. A source commit with no test before it fails the check: `SendMessage` the builder to add the missing test, red first. The order of the commits is the proof; the builder saw each test red while it built.

Then **standards**: when the repo has a `CODING_STANDARDS.md`, read it and check the ticket's diff against every rule in it. A broken rule fails the check: `SendMessage` the builder to fix it, as for a failed Done check.

And always: run the brief's Done check yourself, because the builder's report says what it believes and the check says what holds. Lint only the touched files, so problems in code the ticket did not touch don't block it. Never lint the whole repo as the check. Leave paid checks to the user.

### Acceptance tests

Last, the hidden acceptance tests, from the ticket's `## Acceptance tests` comment (see `define-work`'s [acceptance-tests.md](../define-work/references/acceptance-tests.md)). The builder must never see their code.

1. The builder made files in `tests/acceptance/`: a failed check. It must remove them.
2. Write each file from the comment into the worktree at its path. Run only those files, with short output (pytest: `-q --tb=line`).
3. Pass: commit them on the ticket's branch (`<ID>: acceptance tests`). The check passed. (Do this after the test-first check above, which reads the builder's commits only.)
4. Fail: delete the files again (they are not committed). Send the builder only, per failed test, its name and the assertion message (expected and actual). Never the test code or a traceback that shows it.

A ticket without that comment: say "no acceptance tests" in its Build notes and the Report, and go on.

### Fix rounds

Every failed check (lint, review, test-first, standards, Done check or acceptance tests) is one fix round. After **2** failed rounds on the same ticket: stop. Set it `parked`, put the last failure in its Build notes, and leave it `In Progress` in Linear. In ticket mode, also park every sub-ticket that waits for it. The same limit applies to fixers in the final check: after 2 rounds, the build is not clean.

## Build notes

When a ticket passes its check (before you move it on in Linear), post one Linear comment on it (Linear `save_comment`), headed `## Build notes`:
- The builder's **Decisions**, from its report file (`report_path`). The file is missing: say so in the comment. Decisions rebuilt from memory would be your guesses, not the builder's.
- What you saw yourself: touched files the brief did not point to, and anything the diff shows that the builder did not mention. Add it as a **Beyond scope** entry or a **Left out** entry.
- Fixes after a failed check, and how you resolved any merge conflict (what each side wanted, what was kept).
- Review caveats: "no coverage", "eslint skipped", "review partial: <files>", "no acceptance tests".
- The "For the user" steps with exact commands.

This comment is the source for the PR's Risk, Gaps and Scope sections, so it must survive this session. Fixes made in the final check go as a comment on the parent ticket (ticket mode) or the ticket whose code they touch.

## Retro

The build is the evidence for how to make the next build better. You collect it and propose changes. The user decides. You change nothing yourself.

Run it at the end of every run, also when tickets are parked or stuck: those runs teach the most.

`retro` only starts when a user types it, so the Skill tool cannot load it. Read `~/.claude/skills/retro/SKILL.md` in full and follow it, with these changes:

- **Source.** Not the session logs. Read the `## Build notes` comment of every ticket in this run, the final-check comment, the builders' report files, and the state file (which tickets failed a check, how often, and why they were parked).
- **Two more categories**, before its own:
  - **Brief quality**: every **Gap** in a builder's Decisions is a question the builder had to answer alone, so `define-work` should have asked it. The fix is a grill question, a brief part or a rule in `~/.claude/skills/define-work/`.
  - **Test quality**: a fault that passed a ticket's tests and was found later (by the final check, the review or a fix). The fix is in the test seams or scenarios that `define-work` writes, or in how the builder tests.
- **Evidence count.** Each proposal says in how many tickets of this run it happened, and quotes them. One ticket only: mark it `seen once`. It is not a pattern yet.
- **Output.** For each proposal: the problem in one line, the evidence, and the exact change (file and text). Most severe first. No proposals: say so in one line.
- **Change nothing.** Do not edit a skill, check, standard or doc. The user picks the proposals to apply, later.

Post the result in Linear, headed `## Retro`: as a comment on the parent ticket (ticket mode, Linear `save_comment`), or as a project document titled `Retro <base_branch>` (project mode, Linear `save_document`). Put its link in the Report.

## Report

End with:
- A table: ticket, state (`done` or `parked`), model, merged.
- The final check result.
- Every "For the user" step, with exact commands. A paid live check (a call to a real model or a real service) comes first, with its expected cost and what it proves that the tests do not. Offer to run it in this session before the PR, once the user has logged in (`! gcloud auth login` or the repo's equivalent): the PR waits for its result.
- Parked or stuck tickets and why, and tickets with another Tool.
- The link to the Retro, and its number of proposals.
- Next: "Say yes and I push it, open a PR into `main`, and get it through the Copilot and Codex reviews. I ping you when it is ready for you." Ticket mode: "Say yes and I push each sub-ticket's branch and open one stacked PR per sub-ticket, …"

Never push or open a PR without the user's yes, unless the starting prompt (from `factory-create`) tells you to open it when the build is clean. Then do it without asking, only when the final check is clean and nothing is parked or stuck, and leave out the "Say yes" line of the Report. In ticket mode that means one PR per sub-ticket, as above. On a yes, or on that instruction, write the PR with the `pr-message` skill (load it with the Skill tool), then run `review-loop`. `pr-message` reads the Build notes comments for its Risk, Gaps and Scope sections.

## After the merge

The user says the PR is merged: close the run out, in this order. Check first with `gh pr view <pr> --json state,mergedAt`: anything but `MERGED` → say so and stop.

1. **Threads.** The merge accepts the risks. Resolve every open thread from `review-loop`: `review-status.sh threads <pr>`, then `review-status.sh resolve <thread-id> <file>` with a one-line reply: "Accepted at merge, see Risk in the PR body." Ask items still open: list them, leave them open.
2. **Main.** In the repo's main checkout (`git rev-parse --path-format=absolute --git-common-dir` without `/.git`): `git fetch origin --prune`, then `git merge --ff-only origin/main` when it is on `main` with a clean tree. Otherwise say why you skipped it.
3. **Worktree and branch.** From the main checkout: `git worktree remove "<base_worktree_path>"`, then `git branch -d <base_branch>`. `-d` needs the branch in `main`, so update `main` first. Use no `-D` or `--force`: a refusal means unmerged work the user decides on. Leave the one that refuses and report it. Delete the state file and its report folder.
4. **Linear.** Every `done` ticket of the merged PR goes from `In Review` to `Done`. Ticket mode: only the sub-ticket of the merged PR goes to `Done`; never touch the parent. Check that the next PR in the stack now points at `<base-ref>` (GitHub does this when the merged branch is deleted; otherwise `gh pr edit <next> --base <base-ref>`).

Ticket mode closes out one PR at a time. Do steps 3 and 6 (worktree and space) only after the last PR of the stack merges; until then the worktree holds the later branches.
5. **Report** in one short list: what you resolved, removed and updated, and what you left and why.
6. **Space.** Last, because it ends this session: close this session's Herdr space. Use the `ha` function from `spin-up-worktree` (*Always talk to the user's own window*). In `ha ls`, find the space whose name starts with a ticket id of this run (`factory-create` names it `<ID> <Short Title>`). Not exactly one: list them and leave the space to the user. One: run `ha do space.close '{"id":"<space id>","confirmed":true}'`.