---
name: fresh-review
description: Have the other tool review a ticket's change against the ticket, with a fresh view - Codex for what Claude built, Claude for what Codex built. Use when factory-start checks a ticket, or when the user asks for a fresh or second-tool review of a branch, PR or ticket.
---

# Fresh review

A reviewer with a **fresh view** did not build the change and sees only the ticket and the code. It is also the **other tool**, because a model tends to miss what the same model missed while building.

What the reviewer is told is in [review.md](review.md), and for a second look in [recheck.md](recheck.md). Every reviewer gets that text, so change it there.

## Inputs

- **Worktree** and **start**: the commit the change begins at.
- **Ticket file**: the ticket's description and brief, word for word. Leave out the `## Build notes` and any report of the builder: they hand the reviewer the builder's view.
- **Level** of the ticket: picks the reviewer's model and effort, from *Reviewer* in [tools.md](../define-work/references/tools.md). No Level: `standard`.
- **Builder**: the tool that wrote the change.

The change must be committed. The script refuses a worktree with uncommitted changes, so that the review is about one exact commit.

## 1. Review

**Built by Claude: Codex reviews.** Run it in the background, because it can take 15 minutes:

```bash
bash ~/.claude/skills/fresh-review/fresh-review.sh "<worktree>" <start> "<ticket file>" <model> <effort> "<report file>"
```

- Exit 0: the review ran. The report file starts with the commit it reviewed.
- Exit 2: the call was wrong, so no review started (uncommitted changes, no changes since `<start>`, a missing ticket file or argument). Fix what it says and call it again.
- Exit 3: **not run**. The last line says why.

Inside the Herdr app it opens a tab "Codex review" in the same space, where the user follows Codex live. The tab only shows the log, and the Agents list shows it as Codex: working, done, or needs you when the review did not run.

**Built by Codex: Claude reviews.** From a Claude Code session, start one new agent (Agent tool, `subagent_type: general-purpose`, the model from *Reviewer*) with the text of `review.md`, its four placeholders filled in. Codex cannot start Claude by itself: in a Codex session the review is **not run**.

**Not run stays not run.** The builder's own tool never takes over, and one failed run is not tried again. Give the caller the reason; the PR shows it and the user decides.

## 2. Judge the findings

Check each finding against the code, because a reviewer can misread it.

- **Real**: it breaks a rule or scenario of the ticket, or gives a wrong value, a crash, a security problem or lost data on input we can expect. The builder fixes it, with a red test first when behaviour changes.
- **Accepted risk**: true, but only on input we do not expect, or a fix that costs more than the risk. Note the risk in one line; it goes under Risk in the PR.
- **Wrong**: note the finding and why it is wrong.
- **A choice the ticket leaves open**: it goes to the user.

## 3. Recheck the fixes

Only when something was fixed. When all fixes are committed, run one recheck. It looks only at the fixes:

```bash
bash ~/.claude/skills/fresh-review/fresh-review.sh --recheck "<worktree>" <reviewed commit> "<ticket file>" <model> <effort> "<recheck file>" "<report file>"
```

Claude as reviewer: a new agent with `recheck.md`.

There is one recheck. What it still finds and is real goes to the user as open; the change is then not ready to merge.

## Result

Give the caller: the reviewer and its model, the last commit it looked at, the findings with your verdict and the fix commit, what is open, or **not run** with the reason.
