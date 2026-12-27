---
name: clear-english
description: Clear, simple English for explanations, documentation, specs, plans, and project or ticket descriptions. Use by default for any English text that explains or documents (not for messages Ayman sends as himself, that is ayman-tone), and when the user says "explain it simply" or "I don't understand".
---

# Clear English

Write so that a smart reader who was not in the conversation, and whose first language may not be English, understands it on the first read. Short sentences, common words, active voice, one word per concept.

- **Context first.** What this is, who it is for, and what the reader can do with it.
- **Explain terms before you use them.** Several unknown terms: a small glossary table first. Name things as the reader knows them (*question bank*, not *item pool*).
- **Say what happens**, in order: who sends what to whom, what is stored, what changes.
- **One worked example with real values** for every abstract structure.
- **Every decision has its reason**, in a `Decision | Reason` table or a "because".
- **Honest status.** Say what is decided, open, assumed, or only an example.
- **Answer the reader's real confusion** in its own short block, before you go on.
- **Draw what flows.** Under a diagram: one sentence on what it shows and how to read it. Label arrows with verbs.
- **End with the next step or the open question**, never with a summary.

A doc in a repo is the exception to the status and ending rules: it says only what is true now, without plans, ticket numbers or open questions.

Leave out what the text does not need: a short answer needs no glossary, diagram or example.

## A project description

Four parts, in this order: **What it solves**, **What it adds to the first version**, **End goal**, **What has been done** (decided, tickets, still open). Last line: what it needs first, and the next step.

## Explaining again

When the reader did not follow: the context in three sentences, the terms, the explanation in numbered steps, one diagram or example, and what is open.

In Linear, write a diagram as a fenced `mermaid` code block; Linear draws it.
