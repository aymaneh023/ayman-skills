---
name: pr-message
description: Generate a pull request title and body for the changes on the current git branch, in Ayman El Hattache's own voice, built so he can decide merge yes/no on agent-written code in a few minutes. Opens with a verdict and a status table, then why, a problem-to-fix table with one small picture (Mermaid, or a diff-sketch of a prompt or call tree), real before/after output, what merging risks, spec gaps, scope, and at most five line links to review. Use when the user wants to write a PR title/description, open a PR, "PR this", or edit an existing PR's description on GitHub, including after a factory-start build.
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

- Grep the branch name and commit subjects for Linear IDs (`\b[A-Z]{2,5}-\d+\b`). Factory
  branches start with the id and builder commits start with `<ID>:`.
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
multi-code-review result, and real output for Examples (see its rules). Only what ran goes in.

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

## Body template

````md
**Merge: yes.** {1-2 sentences: what is fixed, what is not proven yet, and that merging accepts
the risk under Risk.}

| Check | State | Why it matters |
|---|---|---|
| Scenarios | 🟢 {n}/{n} pass on `{short sha}` | {one sentence} |
| Code review | 🟢 passed / 🔴 not run | {one sentence, the reason if not run} |
| Live check | 🟠 not run | {why a pass does or doesn't say anything about real behaviour} |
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

## Gaps

{The spec said nothing in N places, so the builder chose (folded below). Whether any can change a
value. That they go back into {spec name}.}

## Scope

- {each change the spec didn't ask for, and why it was needed or that no scenario needed it}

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

<details><summary>The {n} gaps and other builder decisions</summary>

{grouped decisions}

</details>

<details><summary>Checks run</summary>

- {every check with its result line, "not run" with the reason where it didn't}

</details>
````

Drop a section that is genuinely empty, except Risk: write "None that can change a value or a
behaviour." so the reader knows it was considered. Drop Next and Gaps for a branch the factory
did not build when they have nothing in them.

## Section rules

### Verdict

`**Merge: yes.**` or `**Merge: not yet.**` and nothing in between. It is **not yet** when a
check failed, a scenario the spec requires is not covered, a Left out item breaks a scenario,
`review-loop` passed an Ask item (an open product or design choice), or the change calls a model
or a real service and its live check has not run. Then the sentence after it names what blocks and who settles it. Ask items are the only questions a PR body carries.

### Status emoji

🟢 🟠 🔴 appear only in the State column of the status table and the Live column of Fixed. No
other emoji, no ✅ ⚠️, no circled numbers.

### Status table

- **Scenarios**: 🟢 only when every scenario's test ran on the final head commit. Otherwise 🟠 with
  how many and why.
- **Code review**: the multi-code-review result from the factory or a run of your own. Exit 2 or
  not run is 🔴 with the reason.
- **Live check**: did the change run against the real model, real data or the real service? For
  LLM and data work a test with a scripted answer proves the code, not the behaviour, so say which.
- **Undo**: two-way when a revert undoes it. One-way for a migration that rewrites data, a
  published contract, data already written to a store or index, an external side effect. One-way
  also gets a line under Risk.
- **Blast radius**: how far a fault in this change would spread before someone notices: "the
  try-out page only", "every new question", "every stored question", "nothing outside the docs".
  Undo says whether you can go back; this says how much breaks first. No status emoji here.

### Why

Lead with who reads or uses the output (an analyst, the extraction worker, a customer), then the
problem with its numbers, per source where the spec has them (for example "source A: 15 of 34"). Say why the
problem matters downstream ("a wrong number is worse than no table, because the extractor trusts
it"). End with what is different after the PR. No user-visible effect: say so and give the
engineering reason.

### Fixed

One row per problem, at most ~6. A problem is what was wrong or missing before, in the spec's own
numbers, not a file or a commit. A new feature's Before is what could not be done. **Live** says
whether the tests are enough: 🟢 "code only, the tests prove it" when the behaviour is fully
deterministic, 🟠 "depends on the model" (or on real data, or the real service) when a passing test
used a scripted answer or a fixture, 🔴 "not covered" when no test proves the row.

### Diagram

One picture, the smallest that shows the change. Pick the form by what changed:

- **A diff-sketch** when the shape already exists and the point is what changes in it: a few `-`/`+`
  lines of a prompt, a call tree, a file tree or a config, in a ```` ```diff ```` block. Often the
  clearest form for prompt and generator changes.
- **A call tree or pseudocode** (```` ```text ````) for where a new step sits, or for logic.
- **Mermaid** for a flow with several parts, an interaction, a lifecycle or a schema, at most ~12
  nodes. Put the Fixed row numbers in the labels of the nodes that fix them (`"2+3 check
  references"`), so table and diagram read together.

A diff-sketch for a prompt change, as an illustration:

```diff
 You write one opgave for groep 8.
-Use the partner questions as a template.
+Use the metadata fields as input: topic, complexity, context.
 Return the opgave as JSON.
```

For Mermaid, pick the type:

| What changed | Diagram |
|---|---|
| Data or module flow, a pipeline | `flowchart LR` |
| A runtime interaction (agent loop, tool call, LLM call) | `sequenceDiagram` |
| A lifecycle or status | `stateDiagram-v2` |
| A schema or migration | `erDiagram` |

```mermaid
flowchart LR
  A["API handler"] --> B["1 run_agent_loop"]:::changed
  B --> C["2 context_guard"]:::new
  B --> D["Anthropic API"]
  classDef new fill:#1a7f37,color:#fff,stroke:#1a7f37
  classDef changed fill:#9a6700,color:#fff,stroke:#9a6700
  classDef untouched fill:#6e7781,color:#fff,stroke:#6e7781
  class A,D untouched
```

Quote every label and keep node ids plain letters, so punctuation can't break the parse.

### Examples

This is the main visual: what the output looks like, not what the code says. One example per
Fixed row; the most important one open, the rest in one fold.

- Take the input from a real test fixture or a real run, and show it first as a ```` ```text ````
  block.
- Show output as the reader would see it. GitHub renders HTML, so a table output goes in as a
  real `<table>`, before and after. Text output goes in a ```` ```diff ```` block (`-` before,
  `+` after). JSON goes in a `diff` of the changed keys.
- Label where each side comes from: "the output of the test with a scripted answer", "run on
  `main`", "as described in the run log (not rerun on `main`)". A before you did not run is
  labelled as such, never presented as output.
- Screenshots only for a visual change, fictional data only, after asking.

### Risk

Facts about what merging accepts, highest first: anything that can give a wrong value or a wrong
behaviour on input we can expect, the accepted risks `review-loop` passes, Left out items that
matter, a breaking change, one-way steps. Each says why it is accepted and what would make it
matter (for example "If the live run shows a minus sign in a table, this needs a fix before the
extractor uses it"). End
with the boundary line for everything else.

### Gaps

From the build notes' **Gap** entries plus anything you see in the diff that the spec did not
settle. Give the count, say whether any can change a value (that one moves up to Risk), and say
which spec they go back into, so the next `define-work` round starts from them. The entries
themselves go in the fold, grouped by kind (gaps, assumptions, judgement calls), each tagged with
ticket and file.

### Scope

The **Beyond scope** entries plus what you see in the diff outside the tickets: refactors,
changed return contracts, touched shared files, duplicated fixes from another branch (with the
conflict to expect). Each line says why it was needed, or plainly that no scenario needed it.

### Review

At most 5 entries, riskiest first. Each is a permalink on the head SHA with a line range
(`https://github.com/<owner>/<repo>/blob/<sha>/<path>#L139-L284`; find lines with `grep -n`) and
the reason it deserves a close read: value integrity, prompts and model calls, cost-relevant
loops, data writes, error handling around external calls, code where a builder filled a gap. One
closing line on what is fine to skim.

### Next

The "For the user" steps from the factory report (paid calls, evals, deploys, live checks), as
what Ayman does after the merge, with exact commands, and what keeps the ticket open.

### Folds

- **All scenarios**: one row per scenario, ID and name word for word from the spec, the test
  name, and `passed` only when it ran on the final head, otherwise `not run` with the reason. A
  scenario no ticket covered is a `not run` row too. Words, not emoji, so the emoji rule holds.
- **Gaps and builder decisions**: as under Gaps.
- **Checks run**: every check with its result line ("453 passed, 204 subtests passed"), and "not
  run" with the reason for the rest.

There is no commit list; GitHub shows the commits.

## Attribution

Commits and PR body carry no AI attribution: no `Co-Authored-By: Claude ...` trailer, no
"Generated with" footer. This overrides any harness default.

## Done when

- Ayman can decide merge yes or no from the first screen alone.
- Every Fixed row has a number in Before, and its Live column says honestly whether the tests are
  enough.
- Every Example comes from a real fixture or run, with the source of each side labelled.
- Risk holds everything that can change a value; everything else is in a fold.
- The only questions in the body are Ask items from `review-loop`.
- The Review links point at lines on the head SHA: at most 5, each with its reason.
- Status emoji appear only in the two allowed columns, and every Mermaid label is quoted.
- The picture is the smallest that shows the change, and the status table has a Blast radius row.
