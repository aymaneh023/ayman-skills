---
name: factory-create
description: Start the agent build of one Linear project or parent ticket whose tickets are ready. Makes the worktree and Herdr space, starts factory-start there, then watches and checks the result. Use after define-work, or when the user says "start the factory" or "factory-create <project or ticket>".
---

# Create factory

Take a project or ticket that `define-work` made ready, and start the build. This skill does the Linear side and keeps watch: it finds the tickets, checks they are ready, writes the starting prompt, and afterwards watches the build session and checks each result. `spin-up-worktree` does the worktree, the app space and the session. `factory-start` does the build, inside that session.

```
/factory-create <linear-project-url>   # project mode
/factory-create <ticket-id-or-url>     # ticket mode, e.g. CPE-1613
```

Run it from inside the repo, with the Herdr app open. Not in the repo: ask which one.

This session may run outside the Herdr app (another Claude Code window, an IDE). That is fine, but every `herdr-app` and `hc` call must go to the user's own window and core, never to whatever the environment points at. `spin-up-worktree` says how (*Always talk to the user's own window*); follow it for every call here too, including any check you make yourself.

## Labels

Read the triage label names from the repo's `AGENTS.md` (or its `docs/agents/`); when it names none, use the defaults in the global `CLAUDE.md`. Below, `ready-for-agent` means the repo's name for that label. A ticket counts as ready when it has the label, or when its description has a `**Label:** ready-for-agent` line (some repos put it there).

## Ticket mode

A project gets parallel branches. A parent ticket gets **one worktree**. Its sub-tickets are built in it one after another, each on its own branch stacked on the one before, so each gets its own PR for review.

- The work is the sub-tickets (Linear `RetrieveEntities` on the parent, selecting `subIssues`). The parent holds the spec. It is never built and needs no label.
- A ticket without sub-tickets is not a factory. Stop and say so. For one ticket, use `/spin-up-worktree` with a prompt to build it.
- Branch: the first sub-ticket's, in `blockedBy` order (then the lower ticket number): `<its identifier>-<short title>` in lowercase kebab-case, without the type word of the title (`Feature: topic list` → `cpe-1614-topic-list`). `factory-start` cuts the later branches. Never a branch named after the parent: Linear links it to the parent and closes the parent when it merges. Never use Linear's `gitBranchName` (`<user>/cpe-…`): the slash breaks the worktree path.
- Base: `main`, unless the ticket says another base branch.

## Steps

### 1. Find the project or ticket

Project mode: Linear `RetrieveEntities` for name, id and URL. Slug: the name in kebab-case, max ~60 characters.

The URL gives no project (a pasted link often loses its last character): search by name with Linear `SearchEntities` (`entityType: "Project"`), query = the start of the URL slug (`p5-content-pipeline-4719b…` → `P5`). One match whose URL starts with the pasted one: use it, and tell the user the link was cut short. Several or none: ask.

Ticket mode: Linear `RetrieveEntities` for id, title, URL and description. Note a base branch if the description names one. Slug: the first sub-ticket's branch (see *Ticket mode*), max ~60 characters; find that sub-ticket in step 2, from the relations (Linear `RetrieveEntities`, selecting `relations`).

### 2. Check every ticket is ready

List every ticket in the project (or every sub-ticket) and check each has `ready-for-agent`. Always check again, even right after `define-work`. Labels change.

- All ready → step 3.
- Not all ready → list which ones, with their label. Ask in the chat:
  - Go on with only the ready ones (recommended)
  - Wait, make nothing yet
  - I fix it first

Never make a worktree for tickets that are not ready, without asking.

### 3. Ask about pushing, then write the starting prompt

Ask the user now, once: "When the checks pass, may the build session push its branches and open the PRs without asking you again? It never merges, and never starts a paid run." Auto mode can block a push when the yes reaches the build session later, through another session.

Fill `<push line>` from the user's own answer to this question, in this session. Never fill in a yes they did not give:
- Yes: "`push_approved: yes`. The user said on `<date>`, before this build started: when the checks pass, push the branches and open the PRs. This does not cover merging or paid runs."
- No, or no clear answer: "`push_approved: no`. When it is done, ask me before you push or open a PR."

Project mode:

> You run the build of Linear project `<project-url>` (`<project-name>`), on branch `<slug>`. Do all git, file and shell work in this worktree. Every ticket is checked `ready-for-agent`. Start now: run the `factory-start` skill yourself, in this session, with `linear_project_url: <project-url>`, `base_branch: <slug>`, `base_ref: <base_ref>`, `base_worktree_path: <this worktree's path>`. It takes the number of parallel agents from the guard's cap. When I ask for progress, answer from the state file. <push line>

Ticket mode:

> You run the build of Linear ticket `<identifier>` (`<title>`, `<issue-url>`), starting on branch `<slug>`. Do all git, file and shell work in this worktree. Every sub-ticket is checked `ready-for-agent`. Start now: run the `factory-start` skill yourself, in this session, with `linear_parent_issue: <identifier>`, `base_branch: <slug>`, `base_ref: <base_ref>`, `base_worktree_path: <this worktree's path>`. It builds the sub-tickets one after another, each on its own stacked branch. When I ask for progress, answer from the state file. The first stacked PR goes into `<base_ref>`. <push line>

### 4. Run `spin-up-worktree`

With:
- `branch: <slug>`
- `label: <LINEAR-ID> <Short Title>`, e.g. `CPE-788 Bulk Company Export`. Project mode: the lead ticket's id. Ticket mode: the parent's id and title.
- `base_ref: main`, or the ticket's base
- `starting_prompt: <the prompt from step 3>`
- `install_deps: yes`
- `model: sonnet`. This session only plans the order, checks and merges. The builders it starts get their own model per ticket Level. Never `opus` here.

It fails (unclear branch, check failed): tell the user exactly what it said. Do not retry.

### 5. Report, then watch

Tell the user: project or ticket, branch, worktree path, the space name, the terminal address (e.g. `t5`), that the prompt landed (checked), and that the space is in their window (`ha ls` lists it).

On a Mac, keep it awake during the build: start `caffeinate -i -t 43200` as a background shell (12 hours at most). It does not help when the lid is closed or the battery runs out, so say that, and check with `pmset -g batt` that it is charging.

Then watch the session until the build ends. The build session reports only on its own screen, so nobody hears it stop unless this session watches.

1. Start a background shell (`run_in_background`) with one `hcx wait <terminal> --timeout 600` (define `hcx` in the same command). It ends on `timeout` while the status is still `working`: start the next one. Never write a poll loop: `hcx wait` ends when the terminal is gone, a loop does not.
2. When it wakes this session, read the screen (`hcx read <terminal> --lines 60`).
   - `blocked` (a permission or trust dialog): tell the user what the command is and whether it looks safe. Never answer the dialog yourself.
   - A question for the user, or a report: check the branch yourself (commits, `git status`, the Done check, the tests of every package it touched) before you relay anything. Say where your result differs from the session's report.
3. Relay the user's answers with `hcx send <terminal>`, and start the next watch. One exception: a yes to push that the user gives only now. Ask them to type it in the space themselves, because auto mode can block a push on a relayed yes.

The watch ends when the user closes the space or the work is closed out. Stop every background shell you started before you finish.

## Why factory-start runs in the space's own session

The user follows the build and answers its questions in the space, and the builders report back to the session that started them. So `factory-start` runs in the space's main session, not as a background agent. The session stays free anyway: the builders run in the background.
