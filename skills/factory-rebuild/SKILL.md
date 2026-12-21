---
name: factory-rebuild
description: Put an agent back on a PR (or branch, or ticket) whose build session was closed. Finds the branch, its worktree and its Linear ticket, asks the user what the new session must do (a review comment, a CI failure, the user's picks for a paid try-out), and opens a fresh Claude Code session on that worktree in the Herdr app via spin-up-worktree, with that goal. The session works the branch test-first, runs the repo's checks, and asks before it pushes. Use when the user says "factory-rebuild <pr>", "put an agent back on PR 91", or a PR needs work after its factory session was closed. One target per run.
metadata:
  author: Maurits Erkendiep (valona-workflows); adapted by Ayman El Hattache
---

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

# Rebuild factory

A build session can be closed while its worktree, branch and PR live on. Then a review comment, a CI failure or a choice from the user has nobody to act on it. This skill finds that work again, gets the goal from the user, and starts a fresh session on it. `spin-up-worktree` does the worktree, the Herdr space and the session; this skill only finds the target and writes the goal.

```
/factory-rebuild <pr-url-or-number | branch | ticket-id>
```

One target per run. Run it from inside the repo, with the Herdr app open.

## 1. Find the branch and the ticket

- **A PR** (number or URL): `gh pr view <pr> --json number,url,title,headRefName,baseRefName,state`. The branch is `headRefName`, the base is `baseRefName`. State `MERGED` or `CLOSED`: say so and stop.
- **A branch**: use it. Find its PR with `gh pr view <branch> --json number,url,title,baseRefName` (there may be none).
- **A ticket**: the branch is `<identifier>-<title in kebab-case>`, lowercase, as `factory-create` and the one-PR-per-sub-ticket rule name it. Check it exists (`git show-ref`, `git ls-remote --heads origin`).

The ticket is the Linear id in the branch name, else in the PR title. Get it with Linear `get_issue`. More than one branch or ticket fits: ask, never pick one.

The worktree is the one `git worktree list --porcelain` shows for the branch, else `<repo>.worktrees/<branch>`. `spin-up-worktree` reopens or recreates it.

## 2. Ask for the goal

Ask one free-text question, with the PR title and URL, the branch and the ticket in it: "What must the new session do? For example a review comment to fix, a CI failure, your picks from a try-out, or new scope."

When the PR has open review threads (`bash ~/.claude/skills/review-loop/review-status.sh humans <pr>` and `... threads <pr>`), say in the question how many, and by whom, and offer "run `review-loop` on the PR" as the first option. The user still picks. As the goal, that option reads: "run the `review-loop` skill on PR <number>: section 6 for the comments from people (show me the table and wait for my yes before you post or push), sections 2 to 5 for open bot threads. Send me the PR link when it is done."

Never guess the goal from the branch, the commits or the PR title. The old session's context is gone; guessing solves the wrong problem.

## 3. Write the starting prompt

> You resume work on branch `<branch>` in the worktree `<worktree path>`<, the head of PR <pr-url> ("<pr-title>"), into `<base>`>. Its earlier session was closed. Before you change anything, read `git log --oneline <base>..HEAD`, `git diff --stat <base>...HEAD` and the ticket `<ID>` with its comments (Linear `get_issue`, `list_comments`; the `## Build notes` comment holds the earlier decisions).
>
> The goal, from the user: "<answer from step 2>"
>
> Work in this worktree only. Use the `tdd` skill for every code change: a red test first, committed before the code. Commit in small commits that start with `<ID>:`. Never amend or force-push.
>
> Done when the goal is met and the repo's checks pass on the touched packages: the lint, type and test commands from `AGENTS.md` (and `CODING_STANDARDS.md` when the repo has one). Do not run paid calls, evals or deploys; list them with exact commands.
>
> Then report: what you changed and why, the check output, and the steps for the user. Ask me before you push. After my yes: push, comment `@codex review` on the PR, reply in the threads you fixed with the commit, and update the PR body with the `pr-message` skill if what the PR does changed. Move `<ID>` back to `In Review` in Linear: pushing moves it to In Progress.

Leave out the PR parts when there is no PR; then ask before opening one.

## 4. Run `spin-up-worktree`

Do its steps in place (not as a background agent), with:

- `branch: <branch>`
- `label: <ID> <2–3 word title>`
- `base_ref: <base>`: only used when the branch must be recreated
- `starting_prompt: <the prompt from step 3>`
- `install_deps: yes`
- `model`: from the ticket's `Level:`, as `spin-up-worktree` says

It fails or finds something unclear (two live spaces, a missing branch): tell the user exactly what it said. Do not retry.

## 5. Move the ticket

Once `spin-up-worktree` confirms the prompt landed, move the ticket to `In Progress` (Linear `save_issue`), so a failed spin-up leaves it as it was. Leave its labels alone, and move only the ticket this branch builds, never its parent.

## 6. Report, then watch

Tell the user: branch, worktree, PR, ticket (now In Progress), the space name and terminal, and the goal. Then watch the session as `factory-create` step 5 says: a background `hcx wait` loop, read the screen when it stops, check the branch yourself before you relay a report, and relay the user's answers with `hcx send`.

## Rules

- The goal always comes from the user.
- One target per run.
- Never touch Herdr or git worktrees here: that is `spin-up-worktree`'s job.
- A sub-ticket with its own PR ends in `In Review`, never `Done`, until its PR merges. Never close or move the parent ticket.
