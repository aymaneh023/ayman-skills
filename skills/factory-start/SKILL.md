---
name: factory-start
description: Build every ready ticket of one Linear project, or every sub-ticket of one parent ticket, with a background agent per ticket, and check each result. Runs in the worktree session that factory-create starts, never inside a subagent.
---

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

# Start assembly line

Build the tickets that `define-work` made ready. Each ticket gets one background agent. You are the one who starts them, checks their work and merges it.

Run this in a main session (the space `factory-create` made), not in a subagent: the user follows the build and answers its questions there, and the builders report back to it.

## Inputs

- `linear_project_url` **or** `linear_parent_issue`. Exactly one, always named by the caller: a branch or path can match more than one target. Missing, or both given: ask.
- `base_branch`: default `git branch --show-current`.
- `base_ref`: the branch the work goes into. Default `main`.
- `base_worktree_path`: default `git rev-parse --show-toplevel`.
- `push_approved`: `yes` or `no`, default `no`. `yes` only when the starting prompt says the user approved it. It covers pushing this run's branches and opening their PRs, never merging or paid runs.
- `max_concurrency`: project mode only. Default and cap: `factory.maxParallelAgents` in `~/.claude/guard/limits.json` (the Performance page in Herdr sets it), 2 when the file or key is missing. Each agent adds a Claude process plus its own tests, type check and linter, and more than two at once has frozen a 16 GB machine. Read the file when the run starts. A caller who asks for more gets the cap, and you say so.

## The guard

When the `guard` mod is switched on, it refuses tests, builds, type checks, linters and dev servers when memory is low, and stops them when it runs out. Its message says it acts "to protect the machine". Retrying or working around it (another command, a lower worker count, skipping the check) brings back the freeze it prevents. So when a builder's or your own command is refused or stopped by the guard: set that ticket to `parked` with the guard's reason, start no new tickets, and tell the user. They free memory or change a limit on the Performance page, then tell you to go on.

## Before you start

- Read the triage label names from the repo's `AGENTS.md` (or its `docs/agents/`); when it names none, use the defaults in the global `CLAUDE.md`. Below, `ready-for-agent` means the repo's name for that label. A ticket counts as ready when it has the label, or when its description has a `**Label:** ready-for-agent` line.
- The brief is in the ticket description or in the `triage` comment. Read both, for every ticket, and save them word for word to `<state folder>/<base_branch>/<ID>-ticket.md` when its build starts (*Before you push* compares with it). Get each one with Linear `RetrieveEntities`, selecting `description` and `comments`, even when the description already looks like a brief. `triage` writes its brief, with `Level:` and `Tool:` at the end, as a comment.
- Read the repo's lint, type and test commands from `AGENTS.md`, `CLAUDE.md` or `docs/agents/`. They win over the defaults under *Check*.
- Paths have spaces. Quote every path.
- Check the code review can run, before any builder starts. A review that fails only at the end of a ticket parks work that was already built.
  1. Docker answers: `docker info`. It doesn't: start Docker the way machine.md says, and check again.
  2. The review server can read the worktree: `docker inspect <review container> --format '{{range .Mounts}}{{.Source}} {{end}}'` lists a folder that contains `base_worktree_path`. machine.md names the container.

  Either fails: stop, and tell the user exactly which, with the fix (start Docker, or widen the folder the review server reads, as machine.md says). No review server container at all: say so once, and go on under the exit 2 rule in *Check*.
- Check the fresh review can run: `codex login status`. It fails: tell the user now, so they can log in while the build runs, and go on.

## The brief

Each ready ticket has a brief, in the form of `define-work`'s [ticket-brief.md](../define-work/references/ticket-brief.md). It is in the description or in the `triage` comment (Linear `RetrieveEntities`, selecting `comments`). You use:

- **Test seams** and **Done check**: given to the builder; you run the Done check yourself.
- **Level**: picks the model.
- **Tool**: anything but empty or `claude` (e.g. `codex`): do not build it here. Park it and put it in the report.
- **For the user**: collect it for the report. These steps cost money or touch real services, so the user runs them.

## Model

Pass an explicit `model` to every agent you start: without one, it runs on the default subagent model, whatever the ticket's Level says. Pick it from the Level, as [tools.md](../define-work/references/tools.md) says:

| Level | `model` |
|---|---|
| `light` | `haiku` |
| `standard` (default) | `sonnet` |
| `heavy` | `opus` |

- Where the Level comes from: the last `Level:` line in the `triage` comment (headed `## Agent Brief`). No such comment: the description. Both have one: the comment wins, because triage wrote it later. Save `level_source` (`comment` or `description`) in the state file next to `level`.
- `heavy` without a reason on its line (`Level: heavy, because …`): build it with `sonnet` without waiting for an answer, and name it in the first progress message, so the user can step in. Opus is for the rare ticket that needs it; it drains the user's usage limits fastest.
- No Level in either place: `sonnet`, with `level_source: none`. Start without waiting for an answer, and name those tickets in the first progress message, so the user can step in.
- Pick once, at the start, so the state file, the Build notes and the report agree.
- A fix for the check can use `haiku` only when it is clearly mechanical (an unused import).
- Run at most one `heavy` ticket at a time: it uses the most expensive model.

## Order

Only `blockedBy` decides order. Read it with Linear `RetrieveEntities`, selecting `relations`.

A ticket is ready to start when every ticket in its `blockedBy` (inside this scope) is `done` in the state file: merged into the base branch. Linear shows those as `In Review` until the PR merges, so read readiness from the state file, not from Linear.

## Ticket mode

All work happens in `base_worktree_path`, one sub-ticket after another. Each sub-ticket gets **its own branch and later its own PR**, stacked on the one before, so the user can review each sub-ticket on its own. No pool, no extra worktrees, no merges. Everything else still applies.

Branches and Linear follow from that:
- A sub-ticket's branch is `<its identifier>-<short title>` in lowercase kebab-case, without the type word of the title, max ~60 characters. Never put the parent's id in a branch name, a PR title or a commit, and never write "closes/fixes/resolves <parent>": Linear links the PR to the parent and closes it on merge. "Part of <parent>" is fine.
- A built sub-ticket stays `In Progress` until its PR is open, then goes to `In Review`. It goes to `Done` only when its PR merges. The parent stays open until the user closes it.

1. Get the parent and its sub-tickets (Linear `RetrieveEntities`, selecting `subIssues`), and each one's relations and brief (description and comments, see *The brief*). Leave out and report sub-tickets that are not `ready-for-agent`. Move the parent to `In Progress`.
2. Sort by `blockedBy`. When there is a choice, take the lower ticket number. `factory-create` made the worktree on the first one's branch.
3. For each sub-ticket, one at a time:
   - Check its label again. Changed: park it and everything that waits for it.
   - Not the first: `git -C "<base_worktree_path>" switch -c <its branch>` from the current HEAD, so it stacks on the sub-ticket before. Save `branch` and `pr_base` (the branch before it; the first one's is `<base_ref>`) in the state file.
   - `start=$(git -C "<base_worktree_path>" rev-parse HEAD)`. Move it to `In Progress`.
   - Start one builder (*Builder prompt*), in `base_worktree_path`. Wait for it. Never two at once: they share the folder.
   - Save its report to its report file, as step 4 of project mode says.
   - Check it (*Check*), with `--base <pr_base>` for the review. Touched files: `git -C "<base_worktree_path>" diff --name-only --diff-filter=ACMR $start..HEAD`. Fails: `SendMessage` the same builder to fix exactly those errors. Check again. Go on to the next sub-ticket only when the check passes: the next branch starts from this one, so a failure left here is inherited by every later PR.
   - Post its Build notes (*Build notes*). Leave it `In Progress`.
4. Final check (step 6 of project mode), on the last branch.
5. Report. With the user's yes (or `push_approved: yes`), do *Before you push* for every sub-ticket. Then, for each sub-ticket, oldest first: `git switch` to its branch, load `pr-message` with its `pr_base` as the base, then run `review-loop`. When `review-loop` commits a fix, merge that branch into each later branch of the stack, in order, before you open the next PR. Then move the sub-ticket to `In Review`. Pushing makes Linear move it back to `In Progress`, so check its status after each push and set it again.

## Project mode

### 1. Make the state file

Get the project (Linear `RetrieveEntities`) and its tickets (Linear `ListIssues` with a `Project` view). For each: label, relations, and the brief from both the description and the comments (Linear `RetrieveEntities`, selecting `comments`). Tickets that are not `ready-for-agent`: leave out and report. They do not block the others.

Write the state to `$(git -C "<base_worktree_path>" rev-parse --git-common-dir)/factory/<base_branch>.json`. It is inside `.git`, so it is never committed:

```json
{
  "target": "<project url>",
  "base_branch": "<base_branch>",
  "issues": {
    "CPE-161": {
      "title": "Feature: add the data model",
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

- Fails: `SendMessage` the same builder (`agent_id`) to fix exactly those errors, tests green. `state: check_failed`. The slot stays taken. Back to step 3.
- Passes: merge, from `base_worktree_path`. Finish it fully before the next notification:
  ```bash
  git -C "<base_worktree_path>" merge --no-ff "<base_branch>-<id>" -m "<ID>: <title>"
  ```
  A conflict: `git merge --abort`. Start a fixer in the ticket's worktree to rebase on the current `base_branch`. Check and merge again. The rebase keeps what both sides need; dropping one side loses a ticket's work.
- Merged: post its Build notes (*Build notes*), then move it to `In Review` in Linear: it goes to `Done` only when the PR into `<base_ref>` merges (*After the merge*). `state: done`. Keep the worktree and branch until the end.

Then back to step 2: start what is now ready, before you wait again.

### 5. Stuck

Nothing `running`, nothing ready, but not all `done` or `parked`: stop. Report which tickets are stuck and why (a label change, a `blockedBy` loop, a parked dependency).

### 6. Final check

When all are `done` or `parked`: check the whole branch. Touched files: `git -C "<base_worktree_path>" diff --name-only --diff-filter=ACMR "origin/<base_ref>...<base_branch>"`. Run every merged ticket's Done check again. This finds two clean tickets that break together. Fails: start a fixer in `base_worktree_path` (model rule applies). Repeat until clean.

### 7. Clean up

Remove every worktree and branch this run made:
```bash
git -C "<base_worktree_path>" worktree remove "<base_worktree_path>-<id>"
git -C "<base_worktree_path>" branch -d "<base_branch>-<id>"
```
Delete with `-d` and without `--force`: a refusal means unmerged or uncommitted work, and whether to discard it is the user's call. Leave the one that refuses and report it.

## Builder prompt

The builder is alone. It cannot ask anything. Give it all of this:

> You build Linear ticket `<ID>` (`<title>`) alone, in the worktree `<worktree path>` on branch `<branch>`. First run `git -C "<worktree path>" branch --show-current`. It must print `<branch>`; if not, stop and report. Run every git, file and shell command inside that worktree. Run each git command as its own call with `git -C "<worktree path>"`, never as `cd ... && git ...`: the permission check refuses the combined form. Work only in this worktree and on this branch: other builders and the user's own checkout use sibling worktrees of the same repository, and a change there is lost or collides.
>
> Use the `tdd` skill, against the test seams in the brief. Commit on `<branch>` in small commits that start with `<ID>:`. Commit each test while it is red, before the code that turns it green: the check reads the commit order. A change that alters no behaviour (a rename, docs, config, tests for behaviour that already exists) needs no red test; keep it in its own commit and say so in the message. Do not push, open a PR or change Linear. Do not run what is under "For the user" (paid calls, evals, deploys). Only prepare it.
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
> Write "None" for a type only when it is truly empty.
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

Then the code review (Per Hassle's multi-code-review). It reviews the diff of the worktree against the branch it came from. It runs the repo's own eslint from the root's `node_modules`, and reads `lcov.info` files for coverage, so first run the repo's coverage command in every package the ticket touched (the repo's docs name it). A review that notes "eslint skipped" or no coverage report read: say so in the Build notes.

```bash
node <review server clone>/scripts/mcr.mjs review "<worktree path>" --base "<base_branch>"
```

machine.md gives the exact command for this machine.

- Exit 0: passed.
- Exit 1: blocking findings. They count as a failed check: send them to the builder to fix. A finding the builder thinks is wrong goes to the user under Build notes, so the user decides.
- Exit 2: read stderr. Only `mcr: the gateway does not answer` means Docker is off: go on without the review and say so in the Report. Any other exit 2 is a broken review, not a skipped one: set the ticket to `parked` (not `Done` in Linear), and give the exact stderr with the parked tickets in the Report. A ticket is never `done` without a review that ran or a gateway that was off.

Two things to read in the review output, whatever the exit code:
- **Many findings from one rule** usually mean the analyzer is misconfigured for this repo, not that the code has many bugs (for example, an unused-code analyzer with no entry points reports every test file as unused). Check one finding against the code. If it is wrong, the builder gets nothing to fix: it is not a failed check. Put it under "For the user" in the Build notes, with the analyzer config that would fix it.
- **A partial review**: a note says the model reviewers skipped files (over the prompt budget) or did not finish (out of time). Read the diff of those files yourself for correctness and tests, and write "review partial: <files>" in the Build notes.

For the whole-branch check, use `--base <base_ref>` on `base_worktree_path`.

Then **test first**: every change in behaviour must have a test seen red before it. A change that alters no behaviour (a rename, docs, config, tests for behaviour that already exists) needs no red test: check in the diff that it really alters none, and that the existing tests pass. For the rest, read the ticket's commits oldest first (`git -C "<worktree path>" log --reverse --name-only <start>..HEAD`, where `<start>` is `<base_branch>` in project mode and the saved `start` in ticket mode). Each commit that changes behaviour must change a test file itself, or come after a commit that does. A behaviour change with no test before it fails the check: `SendMessage` the builder to add the missing test, red first. The order of the commits is the proof; the builder saw each test red while it built.

Then **standards**: when the repo has a `CODING_STANDARDS.md`, read it and check the ticket's diff against every rule in it. A broken rule fails the check: `SendMessage` the builder to fix it, as for a failed Done check.

Then **look at it**: when the diff changes something a person sees (a page, a drawing, a picture, a slide), make it from saved example data, take a screenshot (a headless browser is fine) and look at the image yourself. Check every state the ticket changed. Nothing shown, overlapping or cut off fails the check, also when the tests are green. No way to show it without a paid call: say "not looked at" in the Build notes and the report.

Then a **fresh review**, when everything else passes: load the `fresh-review` skill and follow it, with `<start>` the same as for **test first**, the ticket file `<ID>-ticket.md`, the ticket's Level, and Claude as the builder. A change of only docs needs none. The report goes to `<state folder>/<base_branch>/<ID>-review.md`. One fresh review per ticket.

- A real finding fails the check: send it to the builder. When all its fixes are committed, run the tests of the touched packages, the code review above once more, and the recheck of `fresh-review`, so that every result is about the final code.
- Not run: go on without it, and write the reason in the Build notes. The user decides about it in the PR.
- Something real is still open after the recheck: the ticket can be `done`, and the Build notes say what is open, so the PR says "Merge: not yet".

Then **measure the size**: the added lines without tests, docs, lockfiles and generated files.

```bash
git -C "<worktree path>" diff --numstat <start>...HEAD -- . ':(exclude,glob)**/tests/**' ':(exclude,glob)**/test_*' ':(exclude,glob)**/*.test.*' ':(exclude,glob)**/*.spec.*' ':(exclude)*.md' ':(exclude)*.lock' ':(exclude)*lock.json' ':(exclude)*lock.yaml' | awk '{n+=$1} END {print n+0}'
```

A size over 400 does not fail the check. It goes in the Build notes next to the brief's estimate, with why the ticket got bigger.

And always: run the brief's Done check yourself, because the builder's report says what it believes and the check says what holds. Lint only the touched files, so problems in code the ticket did not touch don't block it. Leave paid checks to the user.

## Build notes

When a ticket passes its check (before you move it on in Linear), post one Linear comment on it (Linear `PostComment`), headed `## Build notes`:
- The builder's **Decisions**, from its report file (`report_path`). The file is missing: say so in the comment. Decisions rebuilt from memory would be your guesses, not the builder's.
- What you saw yourself: touched files the brief did not point to, and anything the diff shows that the builder did not mention. Add it as a **Beyond scope** entry or a **Left out** entry.
- **Reviews**: one line each for the code review and the fresh review, with the last commit it looked at, the reviewer and model, and what is still open; or `not run` with the reason. Name what was not covered (a skipped analyzer, a partial review), and the risks you accepted.
- **Fixed in review**: one line per real finding, in general words that fit another ticket too ("an unexpected answer of an outside service was not handled"), with who found it.
- **Size**: the measured lines and the estimate.
- Fixes after another failed check, and how you resolved any merge conflict (what each side wanted, what was kept).
- The "For the user" steps with exact commands.

This comment is the source for the PR's Risk, Gaps and Scope sections, so it must survive this session. Fixes made in the final check go as a comment on the parent ticket (ticket mode) or the ticket whose code they touch.

## Before you push

Tickets can change while they are being built. For each ticket, get its description and comments from Linear again and compare them with its saved `<ID>-ticket.md`. Ignore this run's own `## Build notes`. Compare the text: the status or the update time says nothing, because this run changes those too.

- The same: go on.
- Changed: do not push this ticket, or any branch stacked on it. Show the user what changed and what it means for the code, and ask what to do. `push_approved: yes` does not cover this.

## Report

End with:
- A table: ticket, state (`done` or `parked`), model, merged.
- The final check result.
- Every "For the user" step, with exact commands. A paid live check (a call to a real model or a real service) comes first, with its expected cost and what it proves that the tests do not. Offer to run it in this session, once the user has logged in (`! gcloud auth login` or the repo's equivalent). With `push_approved: no` the PR waits for its result. With `yes` the PR can open, as "Merge: not yet". Until that check has passed, never call the work or the PR ready, also not in a notification.
- Parked or stuck tickets and why, and tickets with another Tool.
- Next, with `push_approved: yes`: say that you are pushing now, and go on. Otherwise: "Say yes and I push it, open a PR into `<base_ref>`, and wait for its checks. I ping you when it is ready for you." Ticket mode: "Say yes and I push each sub-ticket's branch and open one stacked PR per sub-ticket, …"

Never push or open a PR without the user's yes, given here or as `push_approved: yes`. If auto mode still blocks the push, stop and ask the user to approve it in this space; do not look for another way. On a yes, do *Before you push*, write the PR with the `pr-message` skill (load it with the Skill tool), then run `review-loop`. `pr-message` reads the Build notes comments for its status table and its Risk, Gaps and Scope.

## After the merge

The user says the PR is merged: close the run out, in this order. Check first with `gh pr view <pr> --json state,mergedAt`: anything but `MERGED` → say so and stop.

Ticket mode closes out one PR at a time. Do steps 3 and 6 (worktree and space) only after the last PR of the stack merges; until then the worktree holds the later branches.

1. **Threads.** The merge accepts the risks. Resolve every open thread from `review-loop`: `bash ~/.claude/skills/review-loop/review-status.sh threads <pr>`, then the same script with `resolve <thread-id> <file>` with a one-line reply: "Accepted at merge, see Risk in the PR body." Ask items still open: list them, leave them open.
2. **Base.** In the repo's main checkout (`git rev-parse --path-format=absolute --git-common-dir` without `/.git`): `git fetch origin --prune`, then `git merge --ff-only origin/<base_ref>` when it is on `<base_ref>` with a clean tree. Otherwise say why you skipped it.
3. **Worktree and branch.** From the main checkout: `git worktree remove "<base_worktree_path>"`, then `git branch -d <base_branch>`. Ticket mode: do the same for every sub-ticket's `branch` in the state file. `-d` needs the branch in `<base_ref>`, so do step 2 first. Use no `-D` or `--force`: a refusal means unmerged work the user decides on. Leave the one that refuses and report it. Delete the state file and its report folder.
4. **Linear.** Every `done` ticket of the merged PR goes from `In Review` to `Done`. Ticket mode: only the sub-ticket of the merged PR goes to `Done`; never touch the parent. Check that the next PR in the stack now points at `<base_ref>` (GitHub does this when the merged branch is deleted; otherwise `gh pr edit <next> --base <base_ref>`).
5. **Report** in one short list: what you resolved, removed and updated, and what you left and why.
6. **Space.** Last, because it ends this session: close this session's Herdr space. Use the `ha` function from `spin-up-worktree` (*Always talk to the user's own window*). In `ha ls`, find the space whose name starts with a ticket id of this run (`factory-create` names it `<ID> <Short Title>`). Not exactly one: list them and leave the space to the user. One: run `ha do space.close '{"id":"<space id>","confirmed":true}'`.