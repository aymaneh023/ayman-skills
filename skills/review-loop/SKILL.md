---
name: review-loop
description: Get an open PR ready for the user - its checks green, every review comment fixed or decided, the PR body up to date - and ping them. Use right after a PR is opened, or when the user asks to handle review comments on a PR.
---

# Review loop

The goal: when the user is pinged, the checks are green, every comment is fixed or decided, and the PR body describes the code as it is now. The user is the last reviewer.

The AI reviews ran before the PR opened (`factory-start`, *Check*). So this skill asks no bot for a review and waits for none. A bot that comments by itself is handled like any comment.

[review-status.sh](review-status.sh) in this folder lists comments, replies, and watches the checks. Run it as `bash ~/.claude/skills/review-loop/review-status.sh <command>` from the repo. Your own work is only the **decision** per comment and the fix.

You never merge, approve, force-push, or push to the base branch. You change only what a comment or a red check is about.

## 1. Start

- `gh pr view [<number>] --json number,url,headRefName,state`: the PR must be open, you must be on its head branch, and the working tree must be clean. Otherwise say so and stop.
- Read the repo's `AGENTS.md` / `CLAUDE.md`, `CODING_STANDARDS.md` if present, and the PR's ticket (linked in the body). The ticket is the scope; the standards are the bar.
- Commit messages for fixes follow the repo's convention (`git log --oneline -30`).

## 2. Checks and comments

1. `review-status.sh checks <pr>` with `run_in_background`. You are woken when the checks settle. Red because of this PR: fix it, commit, push, and watch once more. Still red after two tries: it goes to the user.
2. `review-status.sh threads <pr>` prints the open bot threads and bot review summaries, if there are any. Decide each one (section 3), make the fixes in one go, run the repo's tests and lint until they pass, commit and `git push`.
3. Answer each thread with a reply written to a temp file: `resolve <thread-id> <file>` for **Fix** and **Not valid**, `reply <thread-id> <file>` for **Accept risk** and **Ask** (those stay open for the user).

One pass. What a bot adds after your push goes to the user.

A fix here changes the final code, so the reviews in the PR body become 🟠, unless you run them again (`factory-start`, *Check*: the code review and the recheck).

## 3. The decision per comment

For each comment, first state the **risk** in one sentence: what goes wrong, for whom, and how likely, if the code stays as it is. Then pick one:

| Decision | When | Reply on the thread |
|---|---|---|
| **Fix** | Only one of these, within the ticket: a wrong value (a number, sign, scale or duplicated value) on input we can expect; a crash or stall on input we can expect; a security or data-loss problem; a regression this PR introduced; a break of `CODING_STANDARDS.md`. Fix these even when the fix is not small. | What changed, and the commit SHA. |
| **Accept risk** | Everything else that is real: an edge case we do not expect to happen, a case that is missed but not wrong (the value stays out, it is not changed), an issue in code the PR did not change, a fix outside the ticket, or a fix that costs more than the risk. A cheap fix is not a reason to fix. | The risk, why it is acceptable now, and what would make it matter later. |
| **Not valid** | The comment is wrong, already handled, or conflicts with a repo rule or ADR. | Why, pointing at the code, rule or ADR. |
| **Ask** | It needs a product or design choice that the ticket does not settle. | Nothing yet; it goes to the user. |

**One pattern, one decision.** When several threads raise the same issue in different places (the same missing check on five lines), decide it once, fix every instance in one commit, and answer each thread with the same reply pointing at that commit. One finding repeated is not five risks, and five separate fixes drift apart.

Base each decision on the code you read, not on how the bot words the comment. A security or data-loss risk, or a wrong value on input we can expect, is never **Accept risk** on your own: make it **Fix** or **Ask**.

Accepted risks go into the PR body as one line each under Risk (section 4), so the user sees them before merging.

## Comments from people

Run this part when the user asks you to handle a person's review ("handle Nassim's comments", "process my comments on PR 91"), when `factory-rebuild` gives it as the goal, or when `review-status.sh threads <pr> people` lists open threads. A person's comment carries intent a bot's doesn't, and the reply goes out under the user's name, so two things differ from section 2.

1. **Verify every comment first.** `review-status.sh threads <pr> people` lists the open threads and review summaries. For each, read the code it points at and every file it cites. A reviewer can misread code, as a bot can. Decide with the table in section 3, and for a **Fix**, reproduce the problem with a failing test where the area has tests.
2. **Show the verdicts before you change anything.** One table: comment (author, file), decision, one-line reason, and the reply you would post. The user's yes covers the fixes and the replies. Comments by the user themselves (the PR author) are their decisions: they are **Fix**, unless the code shows the comment rests on a misreading. Then say so in the table; don't skip it.
3. **Fix, then reply.** Fixes go as in section 2: tests and lint green, commit, push. Replies are short and plain and say only what the reviewer needs, written to a temp file:
   - **Fix**: `Fixed in <short sha>: <what changed, in plain words>.` Then `resolve` the thread.
   - **Not valid** or **Accept risk**: the concrete reason. Use `reply`, not `resolve`: the person who asked decides whether the answer settles it.
   - **Ask**: no reply. It goes to the user.

Accepted risks go into the PR body, as in section 4.

## 4. Rewrite the PR body

When you made any Fix, load the `pr-message` skill with the Skill tool and update the existing PR's body, so it describes the final code: the behaviour as it is now, not the review history. Pass it the accepted risks and the Ask items. Accepted risks go under its Risk, as plain facts about the code, without saying a bot raised them. An Ask item makes its verdict "Merge: not yet".

Post the body without waiting for a yes: the user asked for it by starting the flow that opened the PR.

## 5. Hand over

Record the outcome on the ticket, so that repeated mistakes can be seen. Post one Linear comment on the PR's ticket (Linear `PostComment`), headed `## Review outcome`:
- **Mistakes**: one line per finding that was real and got fixed, from the ticket's `## Build notes` (*Fixed in review*) and from this PR: `<kind>: <the mistake in general words> (found by <who>)`. Kinds: wrong value, crash, security or data, regression, missing from the ticket, standards.
- Accepted risks and Ask items.
- The number of Gap and Judgement call entries in the Build notes, when it has them.

No ticket in the PR: skip the comment.

Then look for a **repeated mistake**. Read the `## Review outcome` comments of the last 15 finished tickets of the same repo. The same mistake in 3 or more tickets, this one included, gets one proposal to the user: the mistake, the tickets, and the smallest thing that stops it. A test or lint rule comes first, because it cannot be forgotten; a line in the repo's `CODING_STANDARDS.md` only for what no tool can check. Propose, and build it only after the user's yes, in its own PR. A no goes in the outcome comment as `Rule declined: <mistake>`, and is not proposed again.

Send a push notification (PushNotification tool): `PR #<n> ready for your review: <accepted> risks accepted, <ask> need you.` End your turn with the PR link, the accepted risks, the Ask items and a proposed rule, one line each. In a `factory-start` session, add: "Tell me when it is merged and I close it all out." (`factory-start`, *After the merge*).
