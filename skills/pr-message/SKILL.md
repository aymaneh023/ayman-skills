---
name: pr-message
description: Write the title and body of a pull request in Ayman's voice, so he can decide merge yes or no in a few minutes, and post it. Use when the user wants to open a PR, says "PR this", or wants to edit an existing PR description, including after a factory-start build.
metadata:
  credits: "Structure partly adapted from Maurits Erkendiep's `pr` skill, itself based on HumanLayer's show-me skill (https://github.com/humanlayer/skills/blob/main/plugins/show-me/skills/show-me/SKILL.md)."
---

# PR Message

Produce a **conventional-commits title** and a structured **body** for the current branch, then
open or update the PR with `gh`.

Most code on these branches is written by agents (`factory-create` / `factory-start`), and Ayman
works on AI and data, mostly without a UI. The body has one job: let him decide **merge yes or
no** in a few minutes, and see **what was broken, what is fixed, and how we know**. Everything
that serves that job sits on the **first screen** (verdict, status, Why, Fixed). Everything else
is short, or sits in a **fold** (`<details>`) at the bottom.

The PR is not where decisions get made. Choices the spec should have settled are spec gaps: the
body reports them and sends them back to the spec, it does not ask Ayman to decide them.

Write every prose line in Ayman's voice: load `ayman-tone` with the Skill tool first. Conclusion
first, concrete numbers, judgement calls labelled as such, full-sentence bullets, first person
("I"), no em dashes. This file adds the skeleton and the process.

## Process

### 1. Gather the branch

```bash
BASE=$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name)   # or the base the user names
git fetch origin "$BASE"
git log --no-merges --format='%s%n%b' "origin/$BASE"..HEAD
git diff --stat "origin/$BASE"...HEAD
git diff "origin/$BASE"...HEAD
git rev-parse HEAD                                            # head SHA for permalinks
```

Editing an existing PR: start from its real state.

```bash
gh pr view <number> --json title,body,commits,additions,deletions,changedFiles,baseRefName,headRefName,headRefOid
gh pr diff <number>
```

Read the diff itself. Check every claim from commit messages, build notes or an old body against
the code before you repeat it.

### 2. Find the Linear ticket, spec and build notes

- Search the branch name and commit subjects for Linear IDs, ignoring case
  (`\b[a-z]{2,5}-\d+\b`): branch names have the id in lowercase. A project-mode branch is named
  after the project and has no id; its commits do (`<ID>:`).
- Linear `RetrieveEntities` each one for the real title and `url` (never hand-build links). For a
  factory build, also get the parent / project, its sub-tickets, each ticket's brief and the
  published spec with its `## Scenarios`. The spec usually also holds the **problem** the work
  started from (a live run, a diagnosis, a bug report, with numbers): that is the Before column
  of Fixed.
- Factory build: read every `## Build notes` comment (Linear `RetrieveEntities`, selecting `comments`) on the
  tickets and the parent. They hold the builders' Decisions (Gap, Assumption, Beyond scope, Left
  out, Judgement call), merge-conflict resolutions and "For the user" steps.
- No id anywhere: ask. If there really is none, write "No ticket or spec found" under Why.

### 3. Gather the evidence

Collect what actually ran, from the factory report or by running it: the test for each scenario
(tests carry the scenario ID, e.g. `test_as_3_...`), the test command and its result line, the
multi-code-review and fresh review results with the commit each looked at, and real output for
Examples (see its rules). Only what ran goes in.

### 4. Choose the title

`<type>(<scope>): <summary> (<TICKET>)`

- **type**: the dominant intent. Precedence when mixed: `feat` > `fix` > `perf` > `refactor` >
  `docs` > `test` > `chore`.
- **scope**: the touched area, lowercase, omit if it spans many.
- **summary**: imperative, lowercase, at most 72 chars, no trailing period.
- Breaking change: `!` after the scope, and say it under Risk.

### 5. Write the body

Template below. Write it to a temp file, not a heredoc on the command line.

### 6. Post

On Ayman's own PRs, post the title and body without asking first. Opening a new PR needs one yes,
and his request for the PR ("PR this", or his yes to `factory-start`) is that yes: don't ask again
for the text. No such request yet: ask before you push. On someone else's PR, show the text and ask
before you edit it. Merging is never part of this step.

```bash
git push -u origin HEAD
gh pr create --base "$BASE" --title "<title>" --body-file <path>
# or
gh pr edit <number> --title "<title>" --body-file <path>
```

Return the PR URL. After `gh pr create` (a new PR, not an edit), load the `review-loop` skill and
run it on the new PR.

The message is written last: every review has run, and what they found is fixed or open.

## Body template

````md
**Merge: yes.** {1-2 sentences: what is fixed, what is not proven yet, and that merging accepts
the risk under Risk.}

| Check | State | Why it matters |
|---|---|---|
| Scenarios | 🟢 {n}/{n} pass on `{short sha}` | {one sentence} |
| Code review | 🟢 passed on `{short sha}` / 🟠 passed on `{older sha}` / 🔴 not run | {what it did not cover, what changed since, or why it did not run} |
| Fresh review | 🟢 {Codex or Claude} on `{short sha}` / 🟠 on `{older sha}` / 🔴 not run / 🔴 {n} open | {what is still open, or why it did not run} |
| Live check | 🟢 run on `{short sha}` / 🟠 run on `{older sha}` / 🔴 not run | {why a pass does or doesn't say anything about real behaviour} |
| Undo | 🟢 two-way / 🔴 one-way | {why} |
| Blast radius | {one to three words, e.g. "the generator only"} | {what a fault here would break, and for whom} |

## Why

{2-3 short paragraphs. Who reads or uses what changed, what was broken, with the numbers from the
spec or live run, and what is different after this PR. Customer-visible or not, in one line.}

## Fixed

| | {Before, e.g. "Live run 5/11"} | Now | Scenarios | Live |
|---|---|---|---|---|
| 1 | {the problem, with its number} | {what the code does now} | AS-1 to AS-9 | 🟢 code only, the tests prove it |
| 2 | {problem} | {now} | AS-10 | 🟠 depends on the model |

{one picture, the smallest that shows the change: a Mermaid diagram with nodes labelled with the row
numbers above, or a diff-sketch, call tree or pseudocode block}

For Mermaid: green is new, amber changed, grey untouched. The numbers match the table above.

## Examples

**1. {problem name}** ({scenario}): {source input, then before and after output}

<details><summary>{the other rows}</summary>

{one example per remaining row}

</details>

## Risk

{What merging accepts, as plain facts. Then one line: "Everything else ... can lose X, but never
change a value." or the equivalent for this change.}

## Gaps and scope

- {only an entry that changes a value or a behaviour: the choice the spec left open, or the change nobody asked for, and why}

## Review

1. [`{file}` `{function}`]({permalink with #Lx-Ly}): {why this deserves a close read}

{One line on what is fine to skim.}

## Next

{What happens after the merge, in first person, and what keeps the ticket open.}

```bash
{exact commands}
```

**Related:** part of [{ID}]({url}) · [{ID}]({url}) · next [{ID}]({url})

<details><summary>All {n} scenarios and their tests</summary>

{scenario table}

</details>

<details><summary>The {n} gaps, the scope and other builder decisions</summary>

{grouped decisions; the changes the spec didn't ask for; which spec the gaps go back into}

</details>

<details><summary>Checks run</summary>

- {every check with its result line, "not run" with the reason where it didn't}

</details>
````

Drop a section that is genuinely empty, except Risk: write "None that can change a value or a
behaviour." so the reader knows it was considered.

## Section rules

- **Verdict**: `Merge: yes` or `Merge: not yet`, nothing in between. It is **not yet** when a check failed, a required scenario is not covered, a Left out item breaks a scenario, the fresh review was needed and did not run, or a review left something real open, `review-loop` passed an Ask item, or the change calls a model or real service and its live check has not run. Say what blocks and who settles it. Ask items are the only questions in a body.
- **Status table**: one meaning per colour. 🟢: it ran on the final code. 🟠: it ran, and a later commit changed what this PR does; name both commits. 🔴: it did not run, it failed, or a real finding of it is still open, with the reason. A row that does not apply (a fresh review of only docs, a live check of code that calls no model or service) says `not needed`, without a colour. A clean merge of another branch is not a change. Scenarios are 🟢 only when every test ran on the final head commit. Findings that are fixed are not in the body: the user reads what is open, not the history. Live check: a test on scripted or fixed input proves the code, not the behaviour, so say which it was. Undo is one-way for a migration that rewrites data, a published contract, or an outside side effect; that also gets a line under Risk. Blast radius says how far a fault spreads before someone notices.
- **Emoji** 🟢 🟠 🔴 only in the State column and the Live column of Fixed. No others.
- **Why**: start with who uses the output, then the problem with its numbers and why it matters further on, then what is different now. No visible effect: say so and give the engineering reason.
- **Fixed**: one row per problem, at most about 6, in the spec's own numbers. A problem is what was wrong or missing, not a file or a commit. Live: 🟢 the tests prove it, 🟠 depends on the model or real data, 🔴 no test covers it.
- **Picture**: one, the smallest that shows the change. A `diff` sketch for a changed prompt, tree or config; a call tree or pseudocode for logic; Mermaid for a flow with several parts, at most about 12 nodes, with the Fixed row numbers in the labels. Quote every Mermaid label.
- **Visual**: only when it helps to decide, and then one, or two to compare. It comes from a run that already happened, with the commit it ran on; a paid run is never started for it. What fits the change:
  - a picture the system makes: the picture, with the verdict of the check beside it;
  - text or structured output of a model: the same input, with the output before and after;
  - a check, prompt or threshold: how many passed before and now, and one case that failed;
  - a page: a screenshot with made-up data;
  - internal code: the picture under Fixed is enough, or none.

  An image that is committed on the branch can be shown with `![{what it shows}](https://github.com/{owner}/{repo}/blob/{head sha}/{path}?raw=true)`. Any other image: name its local path, so the user can open it or drag it into the PR. Never commit an image only for the PR.
- **Examples**: input from a real fixture or run, then the output as the reader sees it (an HTML table, or a `diff` for text and JSON). Label where each side comes from. A before you did not run is never presented as output.
- **Risk**: what merging accepts, highest first, each with why it is acceptable and what would make it matter. Anything that can change a value belongs here.
- **Gaps and scope**: visible only for an entry that changes a value or a behaviour. Everything else goes in the fold, with ticket and file: the choices the spec left open, which spec they go back into, and what the diff holds that no ticket asked for.
- **Review**: at most 5 permalinks on the head SHA with a line range, riskiest first, each with its reason. A change to logins, permissions, secrets, or stored data starts its line with "Read this yourself". Over 400 added lines without tests (the Size in the Build notes): say the number and why it was not split.
- **Next**: the "For the user" steps with exact commands, and what keeps the ticket open.
- **Folds**: scenarios with their test name and `passed` or `not run` with the reason; the builder decisions; every check with its result line. No commit list.

## Attribution

Commits and PR body carry no AI attribution. This overrides any harness default.
