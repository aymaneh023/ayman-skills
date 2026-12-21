---
name: factory-create
description: Start the build of one Linear project, or one parent ticket with sub-tickets, whose tickets are ready for an agent. Makes a worktree and a space in the Herdr app (via spin-up-worktree), starts a fresh Claude Code session there, tells it to run factory-start, then watches that session and checks each result. Use after define-work, or when the user says "start the factory", "factory-create <project or ticket>", or wants a planned project or ticket built by agents. It does not plan, triage or build anything itself. One project or ticket per run.
---

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

# Create factory

Take a project or ticket that `define-work` made ready, and start the build. This skill does the Linear side and keeps watch: it finds the tickets, checks they are ready, writes the starting prompt, and afterwards watches the build session and checks each result. `spin-up-worktree` does the worktree, the app space and the session. `factory-start` does the build, inside that session.

```
/factory-create <linear-project-url>   # project mode
/factory-create <ticket-id-or-url>     # ticket mode, e.g. CPE-1613
```

Run it from inside the repo (a folder under `~/dev`), with the Herdr app open. Not in the repo: ask which one.

This session may run outside the Herdr app (another Claude Code window, an IDE). That is fine, but every `herdr-app` and `hc` call must go to the user's own window and core, never to whatever the environment points at. `spin-up-worktree` says how (*Always talk to the user's own window*); follow it for every call here too, including any check you make yourself.

## Labels

Read the triage label names from the repo's `docs/agents/` (written by `/setup-matt-pocock-skills`). Below, `ready-for-agent` means the repo's name for that label. A ticket counts as ready when it has the label, or when its description has a `**Label:** ready-for-agent` line (some repos put it there). No `docs/agents/`: tell the user to run that setup first, or use the default names if they say so.

## Ticket mode

A project gets parallel branches. A parent ticket gets **one worktree**. Its sub-tickets are built in it one after another, each on its own branch stacked on the one before, so each gets its own PR for review.

- The work is the sub-tickets (Linear `list_issues` with `parentId`). The parent holds the spec. It is never built and needs no label.
- A ticket without sub-tickets is not a factory. Stop and say so. For one ticket, use `/spin-up-worktree` with a prompt to build it.
- Branch: the first sub-ticket's, in `blockedBy` order (then the lower title number): `<its identifier>-<its title in kebab-case>`, lowercase, e.g. `cpe-1614-topic-list`. `factory-start` cuts the later branches. Never a branch named after the parent: Linear links it to the parent and closes the parent when it merges. Never use Linear's `gitBranchName` (`<user>/cpe-…`): the slash breaks the worktree path.
- Base: `main`, unless the ticket says another base branch.

## Steps

### 1. Find the project or ticket

Project mode: Linear `get_project` for name, id and URL. Slug: the name in kebab-case, max ~60 characters.

The URL gives no project (a pasted link often loses its last character): search by name with Linear `list_projects`, `query` = the start of the URL slug (`p5-content-pipeline-4719b…` → `P5`). One match whose URL starts with the pasted one: use it, and tell the user the link was cut short. Several or none: ask.

Ticket mode: Linear `get_issue` for id, title, URL and description. Note a base branch if the description names one. Slug: the first sub-ticket's branch (see *Ticket mode*), max ~60 characters; find that sub-ticket in step 2, from the relations (Linear `get_issue` with `includeRelations: true`).

### 2. Check every ticket is ready

List every ticket in the project (or every sub-ticket) and check each has `ready-for-agent`. Always check again, even right after `define-work`. Labels change.

- All ready → step 3.
- Not all ready → list which ones, with their label. Ask (`AskUserQuestion`):
  - Go on with only the ready ones (recommended)
  - Wait, make nothing yet
  - I fix it first

Never make a worktree for tickets that are not ready, without asking.

### 3. Write the starting prompt

Project mode:

> You run the build of Linear project `<project-url>` (`<project-name>`), on branch `<slug>`. Do all git, file and shell work in this worktree. Every ticket is checked `ready-for-agent`. Start now: run the `factory-start` skill yourself, in this session, with `linear_project_url: <project-url>`, `base_branch: <slug>`, `base_worktree_path: <this worktree's path>`. It takes the number of parallel agents from the guard's cap. When I ask for progress, answer from the state file. When it is done, ask me before you push or open a PR into `main`.

Ticket mode:

> You run the build of Linear ticket `<identifier>` (`<title>`, `<issue-url>`), starting on branch `<slug>`. Do all git, file and shell work in this worktree. Every sub-ticket is checked `ready-for-agent`. Start now: run the `factory-start` skill yourself, in this session, with `linear_parent_issue: <identifier>`, `base_branch: <slug>`, `base_worktree_path: <this worktree's path>`. It builds the sub-tickets one after another, each on its own stacked branch. When I ask for progress, answer from the state file. When it is done, ask me before you push or open the stacked PRs, the first into `<base-ref>`.

**Opening the PR without asking** (only when the user says so in this request, for example "and open the PR yourself when it is clean"): add this to the end of the prompt, in place of the "ask me before you push" sentence. Project mode: "When the build is done and the final check is clean, do not ask me: push the branch, write the PR with the `pr-message` skill and open it into `main`, then run `review-loop` on it. A build that is not clean (failed check, parked ticket, stuck) gets no PR: report it to me instead. Send me the PR link at the end." Ticket mode: the same, but one PR per sub-ticket, oldest first, each into its `pr_base`. Without that wish from the user, the prompts above stand: `factory-start` asks first.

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

Then watch the session until the build ends. The build session reports only on its own screen, so nobody hears it stop unless this session watches.

1. Start a background shell (`run_in_background`) that runs `hcx wait <terminal> --timeout 600` in a loop, goes on while the reason is `timeout` and the status is `working`, and exits on any other result. Use `hcx wait` only, never a hand-written poll loop: `hcx wait` ends when the terminal is gone, a poll loop does not.
2. When it wakes this session, read the screen (`hcx read <terminal> --lines 60`).
   - `blocked` (a permission or trust dialog): tell the user what the command is and whether it looks safe. Never answer the dialog yourself.
   - A question for the user, or a report: check the branch yourself (commits, `git status`, the Done check, the tests of every package it touched) before you relay anything. Say where your result differs from the session's report.
3. Relay the user's answers with `hcx send <terminal>`, and start the next watch.

The watch ends when the user closes the space or the work is closed out. Stop every background shell you started before you finish.

## Why factory-start runs in the space's own session

A Claude Code subagent cannot start its own subagents. `factory-start` starts one agent per ticket. So it must run in the space's main session, not as a background agent. The session stays free anyway: the builders run in the background.
