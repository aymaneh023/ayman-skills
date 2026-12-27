---
name: define-work
description: Plan a Linear project or ticket, live with the user, until its tickets are ready for an agent to build alone (grill, spec, scenarios, split, refine). Writes to Linear, and the glossary and ADRs on a docs branch; never code. Use when the user wants to plan, scope, refine, split or "define" work, or turn an idea into tickets.
---

> Before you start, read `~/.config/valona-workflows/machine.md` if it exists. It answers this machine's folders, tools and commands; where it differs from this file, it wins.

# Define work

Turn a Linear project (or one ticket) into tickets that an agent can build **from start to finish without asking anything**. That is the whole point: the worktree agent has nobody to ask, so every question must be answered here.

```
/define-work <linear-project-url>     # project mode
/define-work <ticket-id-or-url>       # ticket mode: refine one (parked) ticket into sub-tickets
```

This runs in the session that calls it. It writes no code. In the repo it changes only the glossary and ADRs, and only on a docs branch (*Glossary and ADRs*).

## Before you start

- The repo's `AGENTS.md` (or its `docs/agents/`) says which tracker and triage labels it uses. When it says nothing, use the defaults in the global `CLAUDE.md`.
- The stages below use Matt Pocock's skills and Per Hassle's `spec-to-scenarios`, linked into `~/.claude/skills/` from local clones (machine.md says where). Load them like this, at the start of each stage, because the skills change between versions and memory of them goes stale:
  - **Grill**: load `grilling` and `domain-modeling` with the Skill tool.
  - **Spec, scenarios, split, refine**: `to-spec`, `spec-to-scenarios`, `to-tickets` and `triage` only start when a user types them, so the Skill tool cannot load them. Read `~/.claude/skills/<name>/SKILL.md` in full, and every file it links (for `triage`: `AGENT-BRIEF.md` and `OUT-OF-SCOPE.md`; for `spec-to-scenarios`: only the route file it chooses). When it names another skill that the Skill tool can load (`grilling`, `domain-modeling`), load that one with the Skill tool. Then follow it step by step, as if the user had typed it, with the changes this skill gives for that stage.
  - Not found: tell the user which skill is missing from `~/.claude/skills/`, and stop.
- Labels are real Linear labels, set with Linear `UpdateIssue`, never a `**Label:**` line in the description. A label that does not exist yet: create it first.
- Tool differences (model names, how to ask) are in [references/tools.md](references/tools.md).

## The stages

Find out where the project is now (existing spec? existing tickets? labels?), tell the user, and start at that stage.

**Check what blocks it first**, before you grill or refine. Read the `blockedBy` relations of the ticket, or of the project's tickets, and the state of each blocker. A blocker is still undefined (`needs-triage` or `needs-info`, no brief, or an open design question)? Say which one and what this work needs from it, and recommend defining that one first. Go on with the blocked ticket only when the user chooses to. A blocker that is defined but not built yet is no problem: the build waits for it.

1. **Grill.** `grill-with-docs` only loads two other skills, so load those two with the Skill tool (see *Before you start*; do not only read the files), and follow them, with two changes. Load `clear-english` too, before the first question. Ask **one question per turn**, in the chat and not through a question dialog, which hides the explanation above it. Each question has: where we are in the design, why this matters now, one concrete example with real values, and your recommended answer. When the user asks something back, that is not an answer: stay on this point until they decide, then go on. Find facts yourself in this session (docs, ADRs, code), not through a sub-agent: the facts shape the next question, and a sub-agent's summary drops the detail you need. Update the glossary and ADRs as you go, on the docs branch. Go on until the frontier is empty and the user confirms. Before the first question, give an overview: every step from request to result that is not defined yet, and every interface the work consumes or produces (a data contract, an API shape, a table shape) with the ticket or ADR where the user decided it. Each interface without such a decision becomes one of the first questions: does it stay as it is? **Pause:** "Grill done. Go on to spec and scenarios?"
2. **Spec.** Run `to-spec`. Publish the spec as a Linear document in the project (project mode) or in the description of the parent ticket (ticket mode), without a triage label: a labelled issue could be picked up and built. No pause.
3. **Scenarios.** Run `spec-to-scenarios` on the spec, with these changes:
   - **Destination** is the spec itself: the Linear document from stage 2 (project mode), or the parent ticket (ticket mode). Save the Gherkin there under `## Scenarios`. Do not ask for another ticket.
   - **No brief file.** Skip its `specs/<id>-brief.md` and the handover request: this skill puts no brief in the repo. Keep its readiness verdict.
   - **No UI** (no web app in the repo, such as a pipeline or an API): do not choose a route or ask "web or desktop", read no route file, and skip the UI parts and the Environment step. The verdict is then `Blocked` or `Ready for implementation`. Each scenario then describes the observable result of a run (a row in a table, a file, a returned value) and becomes a test obligation at that level.
   - Its criteria questions only cover what the grill left open; skip decisions the grill already settled.

   **Pause: the scenario page.** The user judges every scenario on a page, because a long text gets a yes without being read. The formats are in [scenario-page/README.md](scenario-page/README.md).
   1. Write `questions.json` in `~/.local/state/scenario-page/<ticket id or project slug>/`, in the user's language. Every scenario is one item. `scenario` is one or two plain sentences with the concrete values: the situation, then what must happen. The Gherkin goes in `gherkin`.
   2. The 2 or 3 riskiest are `open`, and come first: a wrong one costs the most, or you had to guess. The options are real choices that differ in result, in neutral words, so they do not show which one the scenario has. The others are `check`.
   3. Say in the chat how many there are, and run `python3 ~/.claude/skills/define-work/scenario-page/serve.py <questions.json> <answers.json>` in the background. It opens the browser and ends when the user presses Done.
   4. Read `answers.json`. Every `disagree`, every feedback, every own answer that differs from its scenario, and everything under `missing` changes a scenario, adds one, or becomes one question in the chat. Save the changed Gherkin.
   5. Changed or new scenarios go on a second page with only those, in a new answers file. The scenarios are agreed when nothing is left to change.

   The page cannot open or the user prefers the chat: ask the open ones in the chat, one at a time, and show the others as a list of plain sentences. Then give the verdict: "Scenarios done. Go on to tickets?"
4. **Split.** Run `to-tickets`. Rules for each ticket:
   - The description ends with `Covers: AS-1, AS-3` (the scenario IDs it makes pass, or `Covers: none`). Every scenario is covered by at least one ticket; say so before the pause, or name the uncovered ones.
   - Project mode: the ticket is under the project (`project`). Ticket mode: it is a sub-ticket of the ticket (`parent`).
   - Every real "waits for" goes in as a native Linear `blockedBy` link (`isBlockedBy` in `CreateIssue` and `UpdateIssue`). When unsure if two tickets touch the same files or data, add the link.
   - Title: `Type: clear technical title`, with the types the repo's `AGENTS.md` names. No order numbers: the order is in `blockedBy`.
   - No cycle or sprint.
   - Label `needs-triage`.
   - Estimate the added lines without tests, docs and generated files, from code in the repo that does something like it. Above about 400, propose a split along behaviour that works on its own (first scenes, then instruments), never into layers (first the data, then the logic). It cannot be split well: say why, and let the user decide. One ticket is one PR for the user to read.
   - Size each ticket for a `standard` build (Sonnet): one behaviour, behind seams that tests can reach, in a part of the code that already has a pattern to follow. A piece that only fits as `heavy` is usually two or more tickets, or a decision that belongs to the user first. Builders on smaller models cost less, and small tickets are easier for the user to review.

   **Pause:** show the list (title, waits for, estimated lines, one line of what it delivers) and ask which tickets to refine **now**. The others stay `needs-triage`; the user refines them later with `/define-work <ticket>`.
5. **Refine.** For each chosen ticket, in `blockedBy` order, run `triage` on it. The brief it writes must follow [references/ticket-brief.md](references/ticket-brief.md): derive the **test seams** and the **done check** from the scenarios the ticket covers and agree them with the user here, and set the **level** and (if there is a reason) the **tool**. Aim for a brief Sonnet can build. Before setting the level, list what the builder would still have to judge on its own: each point becomes a question for the user, a sentence in the brief, or a reason to split the ticket. Ask the critical questions here, one at a time; it is cheaper than a builder guessing. `heavy` stays only when that list still holds real judgement after this. One ticket at a time.
   - A ticket that is too big to build in one session: do not force it. Leave it `needs-triage` and say "refine this one with `/define-work <ticket>`".
   - Outcome `ready-for-agent`, `ready-for-human`, `needs-info` or `wontfix`: as `triage` says. Set it as the real Linear label and remove `needs-triage`, with one `add` and one `remove` entry in the `labels` of `UpdateIssue`. Then read the ticket's labels back to check. Tell the user about every ticket that does not end `ready-for-agent`.
   - A ticket that ends `needs-info`, `ready-for-human` or `wontfix` holds up only the tickets that wait for it, directly or through another ticket (`blockedBy`). Go on refining the others: the build reads only `blockedBy`, so they can still be built.

## Glossary and ADRs

Never edit them in the user's checkout or on `main`: a loose edit there gets lost or ends up in another branch. At the first change, make one docs worktree for this session, and make every glossary and ADR change there:

```bash
git -C "<main checkout>" fetch origin main --quiet
git -C "<main checkout>" worktree add --no-track -b "docs-<slug>" "<main checkout>.worktrees/docs-<slug>" origin/main
```

`<slug>` is the ticket id or project name in kebab-case. Commit there after each settled decision. At the end, show the user the changed files and ask one yes to push and open a docs-only PR. Never merge it without their request. After the merge, remove the worktree and the branch, without `--force` or `-D`.

## Report

End with a table: ticket, label, waits for, level, tool. An open docs PR: give the link, and say it must merge before the build starts, because a build starts from `origin/main` and would miss the new terms and decisions. Then say how to start the build:
- Project mode: "Start it with `/factory-create <project-url>`."
- Ticket mode: "Start it with `/factory-create <parent-ticket>`."

Do not start anything yourself: the build starts in its own worktree session, which `/factory-create` makes.
