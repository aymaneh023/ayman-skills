# Writing

- For English explanations, documentation, specs, plans, project and ticket descriptions, use the `clear-english` skill by default.
- For messages I send as myself (email, Teams, Slack), use the `ayman-tone` skill instead.

# Issues and agent skills

- A repo's `docs/agents/` files say where its issues, triage labels and domain docs live. When a repo has none, default to: issues in Linear, team `STE`; the five triage labels `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`; the glossary in `GLOSSARY.md` at the repo root, decisions in `docs/adr/`.

# Testing and scope

- While you work, test only what you changed. Run the full suite once, at the end.
- A test or benchmark that passed stays passed: run it again only when I ask, or when you changed code it covers.
- For migrations and hard-to-reproduce bugs, check as much as needed.
- When you notice other issues, list them in your final message and leave them unfixed.
