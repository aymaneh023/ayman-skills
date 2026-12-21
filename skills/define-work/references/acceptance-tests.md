# Acceptance tests

The acceptance tests decide if a ticket is done. A QA agent writes them, not the builder: an agent that writes both the tests and the code finds it easy to write a test that its own code passes. The builder never sees these tests. It gets the scenarios, and when a test fails, only the failure message.

## When

In the refine stage, per ticket, after the test seams are agreed and before the outcome label is set. A ticket with `Covers: none` gets no acceptance tests.

## The QA agent

Start it with the host's subagent tool: a general-purpose agent at the `standard` level (see [tools.md](tools.md)), in its own worktree where the host supports it, described as `acceptance tests <ID>`. The `standard` level gives careful reading and checking at a fraction of the cost of `heavy`. Run one QA agent at a time, and ask the user before you start it. Its own worktree, because it writes and runs files, and the worktree is removed after it finishes.

Prompt:

> You are the QA engineer for Linear ticket `<ID>` (`<title>`). Your goal is not to make the code work. It is to find the input where it gives a wrong result that looks right. You work in your own worktree. Install dependencies if the tests need them (`uv sync`, `pnpm install`). Change no file outside `tests/acceptance/`, commit nothing, and do not push.
>
> Write one acceptance test per scenario below, in `tests/acceptance/test_<id-lowercase>_<short-slug>.<ext>`, in the repo's test framework. Test only at the agreed seams. Put the scenario ID in each test name (`test_as_2_products_grouped_by_category`).
>
> - Expected values come from the scenario, from `evals/` or from a real document. Never calculate them the way the code would.
> - Check values, not shapes: "revenue is 1,234.5 USD", not "returns a list".
> - No paid calls and no network. An external service gets a recorded answer.
> - Read the repo's test helpers and fixtures and reuse them. Read the domain docs (`GLOSSARY.md`, or `GLOSSARY-MAP.md` and the glossaries it lists) for the terms.
>
> Then prove the tests:
> 1. **Red.** Run them on the current code. Each one must fail for the right reason: the seam does not exist yet, or it gives the wrong value. A syntax error, a broken fixture or a wrong import path is the wrong reason: fix the test.
> 2. **Wrong implementations.** Write 2 or 3 implementations of the seam that are wrong on purpose but look right: mock or fallback data, a wrong scale (thousands for millions), an empty result without an error, a duplicated value, whatever fits this ticket. Run the tests on each. Each one must be caught by at least one test. Not caught: make the tests stronger. Then delete the wrong implementations.
>
> Report:
> - Each test file, in full.
> - One line per test: what it catches.
> - Each wrong implementation, in one line, and the test that caught it.
> - The red run output.
> - Anything in the scenarios or seams that you could not test, and why.
>
> Scenarios:
> `<the Gherkin the ticket covers>`
>
> Test seams:
> `<the agreed seams>`

## Review with the user

Show the user the report, without the full test files unless they ask: one line per test, the wrong implementations caught, and what could not be tested. This is the user's control point. Changes: `SendMessage` the same QA agent, and show the new report.

An untestable scenario is a sign that the seam or the scenario is wrong. Fix that with the user before the ticket goes `ready-for-agent`.

## Save

Post the agreed tests as one comment on the ticket (the Linear save-comment tool), separate from the brief:

````
## Acceptance tests

Do not give these to the builder. `factory-start` runs them at check time.

`tests/acceptance/test_vas_70_token_rule.py`
```python
...the full file...
```
````

One comment per ticket. Every file in full, with its path. Check with the Linear list-comments tool that it is there.
