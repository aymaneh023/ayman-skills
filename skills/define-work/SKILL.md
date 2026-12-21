---
name: define-work
description: Plan and refine a Linear project or ticket until its tickets are ready for an agent to build alone in a worktree. Runs grill → spec → scenarios → split into tickets → refine, live in the current session, and writes only to Linear, never code. Use when the user wants to plan, scope, refine, break down or "define" a Linear project or ticket, turn an idea into agent-ready tickets, or refine a parked ticket further, even if they don't name this skill.
---

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

# Define work

Turn a Linear project (or one ticket) into tickets that an agent can build **from start to finish without asking anything**. That is the whole point: the worktree agent has nobody to ask, so every question must be answered here.

```
/define-work <linear-project-url>     # project mode
/define-work <ticket-id-or-url>       # ticket mode: refine one (parked) ticket into sub-tickets
```

This runs in the session that calls it. It makes no worktree and writes no code.

## Before you start

- The repo must be set up for Matt Pocock's skills: an "Agent skills" block in `CLAUDE.md` or `AGENTS.md` and files in `docs/agents/` (tracker = Linear, triage label names). If it is not, tell the user to run `/setup-matt-pocock-skills` first.
- The stages below use Matt Pocock's skills and Per Hassle's `spec-to-scenarios`, linked into `~/.claude/skills/` from local clones (machine.md says where). Load them like this, at the start of each stage, because the skills change between versions and memory of them goes stale:
  - **Grill**: load `grilling` and `domain-modeling` with the Skill tool.
  - **Spec, scenarios, split, refine**: `to-spec`, `spec-to-scenarios`, `to-tickets` and `triage` only start when a user types them, so the Skill tool cannot load them. Read `~/.claude/skills/<name>/SKILL.md` in full, and every file it links (for `triage`: `AGENT-BRIEF.md` and `OUT-OF-SCOPE.md`). When it names another skill that the Skill tool can load (`grilling`, `domain-modeling`), load that one with the Skill tool. Then follow it step by step, as if the user had typed it, with the changes this skill gives for that stage.
  - Not found: tell the user which skill is missing from `~/.claude/skills/`, and stop.
- Labels are real Linear labels, set with Linear `UpdateIssue`, never a `**Label:**` line in the description. A label that does not exist yet: create it first, as `docs/agents/issue-tracker.md` says.
- Tool differences (question tool, model names) are in [references/tools.md](references/tools.md).

## The stages

Find out where the project is now (existing spec? existing tickets? labels?), tell the user, and start at that stage.

1. **Grill.** `grill-with-docs` only loads two other skills, so load those two with the Skill tool (see *Before you start*; do not only read the files), and follow them, with two changes. Ask **one question per turn**, through `AskUserQuestion`, with enough context that it stands on its own and your recommended answer first: the user answers one decision at a time more clearly than a batch. Find facts yourself in this session (docs, ADRs, code), not through a sub-agent: the facts shape the next question, and a sub-agent's summary drops the detail you need. Update the glossary and ADRs as you go. Go on until the frontier is empty and the user confirms. Before the first question, give an overview: every step from request to result that is not defined yet, and every interface the work consumes or produces (a data contract, an API shape, a table shape) with the ticket or ADR where the user decided it. Each interface without such a decision becomes one of the first questions: does it stay as it is? **Pause:** "Grill done. Go on to spec and scenarios?"
2. **Spec.** Run `to-spec` and publish it to the project in Linear. No pause.
3. **Scenarios.** Run `spec-to-scenarios` on the spec, with these changes:
   - **Destination** is the spec itself: the Linear document from stage 2 (project mode), or the parent ticket (ticket mode). Save the Gherkin there under `## Scenarios`. Do not ask for another ticket.
   - **No brief file.** Skip its `specs/<id>-brief.md` and the planner request: this skill writes only to Linear. Keep its readiness verdict.
   - **No UI** (no web app in the repo, such as a pipeline or an API): skip the browser parts and the Environment step. Each scenario then describes the observable result of a run (a row in a table, a file, a returned value) and becomes a test obligation at that level.
   - Its criteria questions only cover what the grill left open; skip decisions the grill already settled.

   **Pause:** show the scenarios per criterion and the verdict. "Scenarios done. Go on to tickets?"
4. **Split.** Run `to-tickets`. Rules for each ticket:
   - The description ends with `Covers: AS-1, AS-3` (the scenario IDs it makes pass, or `Covers: none`). Every scenario is covered by at least one ticket; say so before the pause, or name the uncovered ones.
   - Project mode: the ticket is under the project (`project`). Ticket mode: it is a sub-ticket of the ticket (`parent`).
   - Every real "waits for" goes in as a native Linear `blockedBy` link (`isBlockedBy` in `CreateIssue` and `UpdateIssue`). When unsure if two tickets touch the same files or data, add the link.
   - Title: `Type: clear technical title`, with the types the repo's `docs/agents/issue-tracker.md` names. No order numbers: the order is in `blockedBy`.
   - No cycle or sprint.
   - Label `needs-triage`.
   - Size each ticket for a `standard` build (Sonnet): one behaviour, behind seams that tests can reach, in a part of the code that already has a pattern to follow. A piece that only fits as `heavy` is usually two or more tickets, or a decision that belongs to the user first. Builders on smaller models cost less, and small tickets are easier for the user to review.

   **Pause:** show the list (title, waits for, one line of what it delivers) and ask which tickets to refine **now**. The others stay `needs-triage`; the user refines them later with `/define-work <ticket>`.
5. **Refine.** For each chosen ticket, in `blockedBy` order, run `triage` on it. The brief it writes must follow [references/ticket-brief.md](references/ticket-brief.md): derive the **test seams** and the **done check** from the scenarios the ticket covers and agree them with the user here, and set the **level** and (if there is a reason) the **tool**. Aim for a brief Sonnet can build. Before setting the level, list what the builder would still have to judge on its own: each point becomes a question for the user, a sentence in the brief, or a reason to split the ticket. Ask the critical questions here, one at a time; it is cheaper than a builder guessing. `heavy` stays only when that list still holds real judgement after this. One ticket at a time.
   - A ticket that is too big to build in one session: do not force it. Leave it `needs-triage` and say "refine this one with `/define-work <ticket>`".
   - Outcome `ready-for-agent`, `ready-for-human`, `needs-info` or `wontfix`: as `triage` says. Set it as the real Linear label and remove `needs-triage`, with one `add` and one `remove` entry in the `labels` of `UpdateIssue`. Then read the ticket's labels back to check. Tell the user about every ticket that does not end `ready-for-agent`.
   - A ticket that ends `needs-info`, `ready-for-human` or `wontfix` holds up only the tickets that wait for it, directly or through another ticket (`blockedBy`). Go on refining the others: the build reads only `blockedBy`, so they can still be built.

## Report

End with a table: ticket, label, waits for, level, tool. Then say how to start the build:
- Project mode: "Start it with `/factory-create <project-url>`."
- Ticket mode: "Start it with `/factory-create <parent-ticket>`."

Do not start anything yourself: the build starts in its own worktree session, which `/factory-create` makes.
