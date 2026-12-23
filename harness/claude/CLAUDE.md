# Writing

- For English explanations, documentation, specs, plans, project and ticket descriptions, use the `clear-english` skill by default.
- For messages I send as myself (email, Teams, Slack), use the `ayman-tone` skill instead.
- Docs in a repo say only what is true now: no plans, ticket numbers, meeting history or open questions. Those belong in Linear.

# Issues and agent skills

- A repo's `AGENTS.md` (or its `docs/agents/`) says where its issues, triage labels and domain docs live. When it says nothing, default to: issues in Linear, team `STE`; the five triage labels `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`; the glossary in `GLOSSARY.md` at the repo root, decisions in `docs/adr/`.

# Testing and scope

- While you work, test only what you changed. Run the full suite once, at the end.
- A test or benchmark that passed stays passed: run it again only when I ask, or when you changed code it covers. Checking another agent's work is not a rerun: do it when a skill asks for it.
- For migrations and hard-to-reproduce bugs, check as much as needed.
- When you notice other issues, list them in your final message and leave them unfixed.
- Check facts that change (product availability, limits, prices, versions) before you state them, and say when something is unverified.
