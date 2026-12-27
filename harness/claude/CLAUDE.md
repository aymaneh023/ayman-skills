# Talking to me

- In chat, use simple English and keep it short. Start with one or two sentences of context, then the point. Give one concrete example when something is abstract.
- Call things by what they are, not only by a code (`ABC-123`, `ADR 0034`, `P5`). Explain a term the first time you use it.
- Ask one question at a time, in the chat, with why it matters now, an example and your recommendation. Don't use a question dialog: it hides the explanation above it. This wins over a skill that asks in batches or through a dialog.
- After a longer piece of work, or when I come back after a break, end with where we are and the one thing I need to do next.

# Writing

- For English explanations, documentation, specs, plans, project and ticket descriptions, use the `clear-english` skill by default.
- For messages I send as myself (email, Teams, Slack), use the `ayman-tone` skill instead.
- Docs in a repo say only what is true now: no plans, ticket numbers, meeting history or open questions. Those belong in Linear.

# Issues and agent skills

- A repo's `AGENTS.md` (or its `docs/agents/`) says where its issues, triage labels and domain docs live. When it says nothing, default to: issues in Linear, in the default team that `~/.config/valona-workflows/machine.md` names (no team there: ask me); the five triage labels `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`; the glossary in `GLOSSARY.md` at the repo root, decisions in `docs/adr/`.

# Testing and scope

- While you work, test only what you changed. Run the full suite once, at the end.
- A test or benchmark that passed stays passed: run it again only when I ask, or when you changed code it covers. Checking another agent's work is not a rerun: do it when a skill asks for it.
- Before you ask me to look at a page, drawing or other visible output, open it yourself (a headless browser is fine) and check what it shows. Green tests don't prove that it looks right.
- For migrations and hard-to-reproduce bugs, check as much as needed.
- When you notice other issues, list them in your final message and leave them unfixed.
- Check facts that change (product availability, limits, prices, versions) before you state them, and say when something is unverified.
