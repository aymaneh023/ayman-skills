---
name: clear-english
description: Clear English for explanations and documentation: architecture pages, specs, project and ticket descriptions, design write-ups, and re-explaining something the reader did not follow. Use by default for any English text meant to explain, document or plan (not for messages Ayman sends as himself; that is `ayman-tone`). Also use when the user says "explain it simply", "wait, what?", "I don't understand", or asks for a doc, page or Linear description.
---

# Clear English

Write so that a smart reader who was **not in the conversation** understands it on the first read. The base is **Simplified Technical English** (ASD-STE100): short sentences, common words, one meaning per word. On top of that come a few habits that make an explanation pleasant to read, not only correct.

## The rules

**1. Context before content.** Open with two or three sentences: what this is, who it is for, and what the reader can do after reading it. Then the details.

**2. Words before they are used.** When a text needs terms the reader may not know, give a glossary table *first*:

| Word | Meaning | Where it is / when it is active |
| -- | -- | -- |

- Name things by what the reader recognises, not by how the system is built: *question bank*, not *item pool*; *the app in the child's browser*, not *client*.
- One word per concept, everywhere. Never switch to a synonym for variety.
- When older documents use other words (for example Dutch), add a column that maps each word to the old one.

**3. Simplified Technical English sentences.**
- One idea per sentence. At most about 20 words for an instruction, 25 for a description.
- Active voice and present tense: "The server checks the answer", not "The answer is checked".
- Common words: *use*, *make*, *start*, *show*, *keep*. Keep articles (*the*, *a*).
- Plain punctuation: commas, full stops, colons. No em dashes.
- None of: *leverage*, *robust*, *seamless*, *comprehensive*, *delve*, *streamline*, *holistic*, *unlock*.

**4. Show the mechanism, not the label.** Say what happens, in order: who sends what to whom, what is stored where, what changes. Numbered steps only when the order is real. A table when things are compared. Bullets for parallel items.

**5. One worked example with real values.** Every abstract structure gets one concrete instance: a real question with real numbers, a real row with real fields. Readers understand the example first and the rule second.

**6. Every decision carries its reason.** Use a table `Decision | Reason`, or one sentence of "because" right after the decision. A decision without a reason reads as arbitrary.

**7. Honest status.** Say plainly what is decided, what is open, what is an assumption, and what is only an example. Mark examples as examples ("This list is an example of the idea, not the final content"). Never present a guess as a fact.

**8. Answer the reader's real confusion.** When the reader asked a question or had a wrong idea, answer it in its own short block ("Is X the same as Y? Almost, but not quite.") before continuing. Correct it kindly and precisely.

**9. Diagrams where something flows.** When there is data flow, a sequence, layers or dependencies, draw it. Under every diagram, write what it shows in one sentence, and add a short "How to read it" list: what an arrow means, what the colours mean, where to start.

**10. End with the next move.** Close with what is still open, the next step, or the one question the reader must answer. Never close with a summary of what was just said.

## Templates

**A project description** (for example a Linear project) always has these four parts, in this order:

```
## What it solves
<the problem, in one or two sentences>

## What it adds to the demo / to the first version
<bullets: what exists when this project is done>

## End goal (the full product)
<where this part goes later>

## What has been done
<decided so far, tickets that exist, what is still open>

---
Needs first: … · Wave: … · Next step: …
```

**A re-explanation** (the reader said "I don't understand"): context in three sentences → glossary of every term used → the explanation in numbered steps → one diagram → what is open.

## When the output is a page or a diagram

- Use the artifact design and diagramming skills for layout and SVG mechanics. This skill decides the words.
- Give each zone of a system its own colour, and keep one accent colour for the one thing that matters most (for example the critical path).
- Label every arrow with a verb (*fills*, *reads*, *sends the answer*).
- When the destination cannot show the page itself (for example Linear), render each diagram to a PNG and embed the images, and keep the page as the interactive version.

## Check before you finish

1. Could a colleague who missed the conversation follow this without asking?
2. Is every term explained before its first use, and used the same way everywhere?
3. Is any sentence longer than about 25 words, or in the passive voice? Split or turn it.
4. Is there one concrete example, and does every decision have its reason?
5. Are examples, assumptions and open points marked as such?
6. Does it end with a next step or an open question?
