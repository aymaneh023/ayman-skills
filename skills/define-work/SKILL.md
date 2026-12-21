---
name: define-work
description: Plan and refine a Linear project or ticket until its tickets are ready for an agent to build alone in a worktree. Runs grill → spec → scenarios → split into tickets → refine, live in the current session, and writes only to Linear, never code. Use when the user wants to plan, scope, refine, break down or "define" a Linear project or ticket, turn an idea into agent-ready tickets, or refine a parked ticket further, even if they don't name this skill.
---

# Define work

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

Turn a Linear project (or one ticket) into tickets that an agent can build **from start to finish without asking anything**. That is the whole point: the worktree agent has nobody to ask, so every question must be answered here.

```
/define-work <linear-project-url>     # project mode
/define-work <ticket-id-or-url>       # ticket mode: refine one (parked) ticket into sub-tickets
```

This runs in the session that calls it. It makes no worktree and writes no code.

## Before you start

- The repo must be set up for Matt Pocock's skills: an "Agent skills" block in `CLAUDE.md` or `AGENTS.md` and files in `docs/agents/` (tracker = Linear, triage label names). If it is not, tell the user to run `/setup-matt-pocock-skills` first.
- The stages below use Matt Pocock's skills and Per Hassle's `spec-to-scenarios`, linked into `~/.claude/skills/` and `~/.copilot/skills/` from the clones in `~/dev/vendor/`. Load them like this, at the start of each stage, never from memory:
  - **Grill**: load `grilling` and `domain-modeling` with the host's skill-loading tool (see [references/tools.md](references/tools.md)).
  - **Spec, scenarios, split, refine**: `to-spec`, `spec-to-scenarios`, `to-tickets` and `triage` only start when a user types them, so the skill-loading tool may not list them. Read `<name>/SKILL.md` from the host's skills folder (`~/.claude/skills/` or `~/.copilot/skills/`) in full, and every file it links (for `triage`: `AGENT-BRIEF.md` and `OUT-OF-SCOPE.md`). When it names another skill that the skill-loading tool can load (`grilling`, `domain-modeling`), load that one with the host's skill-loading tool (see [references/tools.md](references/tools.md)). Then follow it step by step, as if the user had typed it, with the changes this skill gives for that stage.
  - Not found: tell the user which skill is missing from the host's skills folder, and stop.
- Labels are real Linear labels, set with the Linear save-issue tool, never a `**Label:**` line in the description. A label that does not exist yet: create it first, as `docs/agents/issue-tracker.md` says.
- Tool differences (question tool, model names) are in [references/tools.md](references/tools.md).

## The stages

Find out where the project is now (existing spec? existing tickets? labels?), tell the user, and start at that stage.

1. **Grill.** `grill-with-docs` only loads two other skills, so load those two with the skill-loading tool (see *Before you start*; do not only read the files), and follow them, with two changes. Ask **one question per turn**, through the host's question tool, with enough context that it stands on its own and your recommended answer first: the user answers one decision at a time more clearly than a batch. Find facts yourself in this session (docs, ADRs, code), not through a sub-agent: the facts shape the next question, and a sub-agent's summary drops the detail you need. Update the glossary and ADRs as you go. Go on until the frontier is empty and the user confirms.
   - **The goal comes first.** Ask the user for the goal in one sentence, in their own words, and confirm it before any other question. A goal found in an older comment, ticket or meeting note is context, not the goal: ask. Put the confirmed goal at the top of the parent ticket (ticket mode) or the project.
   - Then give an overview: every step from request to result that is not defined yet, and every interface the work consumes or produces (a data contract, an API shape, a table shape) with the ticket or ADR where the user decided it. Each interface without such a decision becomes one of the first questions: does it stay as it is?
   - In the same overview, list the **hard constraints** (privacy, deployment, the contract with callers) and confirm each one with the user. Write requirements only around constraints the user confirmed.
   - Also list every external system the work depends on (a model, an API, a service) whose behaviour nobody has seen in a real call. Each one gets a **spike** before stage 4: a short test with real calls (often 20 minutes) that the user or a separate session runs. The tickets are written on what the spike found, never on what the docs promise.

   **Pause:** "Grill done. Go on to spec and scenarios?"
2. **Spec.** Run `to-spec` and publish it to the project in Linear. No pause.
3. **Scenarios.** Run `spec-to-scenarios` on the spec, with these changes:
   - **Destination** is the spec itself: the Linear document from stage 2 (project mode), or the parent ticket (ticket mode). Save the Gherkin there under `## Scenarios`. Do not ask for another ticket.
   - **No brief file.** Skip its `specs/<id>-brief.md` and the route's Handover request: this skill writes only to Linear. Keep its readiness verdict.
   - **Route.** It picks a web route (Playwright) or a desktop route (Windows UI Automation) from the repo, and reads only that route file. Let it.
   - **No UI** (neither route fits: a pipeline, an API, a CLI): do not ask the user to pick a route. Skip the route file, the Environment step and the handover. Each scenario then describes the observable result of a run (a row in a table, a file, a returned value) instead of a result "visible in the UI", and becomes a test obligation at that level.
   - **Not a draft.** Save for real; its draft-only mode is only for when the user asks for a dry run.
   - Its criteria questions only cover what the grill left open; skip decisions the grill already settled.

   **Pause:** show the scenarios per criterion and the verdict. "Scenarios done. Go on to tickets?"
4. **Split.** Run `to-tickets`. Rules for each ticket:
   - The description ends with `Covers: AS-1, AS-3` (the scenario IDs it makes pass, or `Covers: none`). Every scenario is covered by at least one ticket; say so before the pause, or name the uncovered ones.
   - Project mode: the ticket is under the project (`projectId`). Ticket mode: it is a sub-ticket of the ticket (`parentId`).
   - Every real "waits for" goes in as a native Linear `blockedBy` link. When unsure if two tickets touch the same files or data, add the link.
   - Title starts with an order hint: `01 - ...`. It is a hint for people; agents only read `blockedBy`.
   - No cycle or sprint.
   - Label `needs-triage`.
   - **One ticket = one PR.** Work that makes no PR (a decision, a spike, the user's own review) is not a ticket: it belongs in the grill or in the parent.
   - Size each ticket for a `standard` build (Sonnet): one behaviour, behind seams that tests can reach, in a part of the code that already has a pattern to follow. Aim for about 150 to 300 lines of product code, with one good test per behaviour. A piece that only fits as `heavy` is usually two or more tickets, or a decision that belongs to the user first. Builders on smaller models cost less, and small tickets are easier for the user to review.

   **Pause:** show the list (title, waits for, one line of what it delivers) and ask which tickets to refine **now**. The others stay `needs-triage`; the user refines them later with `/define-work <ticket>`.
5. **Refine.** For each chosen ticket, in `blockedBy` order, run `triage` on it. The brief it writes must follow [references/ticket-brief.md](references/ticket-brief.md): derive the **test seams** and the **done check** from the scenarios the ticket covers and agree them with the user here, and set the **level** and (if there is a reason) the **tool**. Aim for a brief Sonnet can build. Before setting the level, list what the builder would still have to judge on its own: each point becomes a question for the user, a sentence in the brief, or a reason to split the ticket. Ask the critical questions here, one at a time; it is cheaper than a builder guessing. `heavy` stays only when that list still holds real judgement after this. One ticket at a time.
   - Then the **acceptance tests**, as [references/acceptance-tests.md](references/acceptance-tests.md) says: a QA agent writes them in its own worktree, proves they fail on the current code and on wrong implementations, and you review its report with the user. Save them as a separate comment. Only then set the outcome. The builder never sees them.
   - A ticket that is too big to build in one session: do not force it. Leave it `needs-triage` and say "refine this one with `/define-work <ticket>`".
   - Outcome `ready-for-agent`, `ready-for-human`, `needs-info` or `wontfix`: as `triage` says. Set it as the real Linear label and remove `needs-triage`, with `addLabels` and `removeLabels` (the `labels` field replaces the whole set and would drop the ticket's other labels). Read the labels in the `save_issue` result. Tell the user about every ticket that does not end `ready-for-agent`.
   - A ticket that ends `needs-info`, `ready-for-human` or `wontfix` holds up only the tickets that wait for it, directly or through another ticket (`blockedBy`). Go on refining the others: the build reads only `blockedBy`, so they can still be built.

## When the plan changes

A spike or the user can replace the plan after tickets exist. Then update the parent first: the goal, the flow, the list of sub-tickets and the decisions with their reasons. Move the old spec into a Linear document linked from the parent. Cancel each ticket that no longer fits, with one line why, and take it out of the parent (keep a "related" link). Only then write or refine the new tickets.

## Report

End with a table: ticket, label, waits for, level, tool, acceptance tests (number, or `none`). Then say how to start the build:
- Project mode: "Start it with `/factory-create <project-url>`."
- Ticket mode: "Start it with `/factory-create <parent-ticket>`."

Do not start anything yourself: the build starts in its own worktree session, which `/factory-create` makes.
