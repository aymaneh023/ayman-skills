# Scenario page

`serve.py` shows scenarios one by one in the browser and saves every answer to a file. Any agent can use it: it reads one JSON file and writes another. It needs only Python 3.

## The questions file

```json
{
  "title": "Export invoices",
  "items": [
    {
      "id": "AS-4",
      "kind": "open",
      "situation": "A customer has no invoices and presses Export. What happens?",
      "options": ["They get an empty file", "They see a message and get no file"],
      "scenario": "The customer sees a message that there is nothing to export, and gets no file.",
      "gherkin": "Scenario: AS-4 ..."
    },
    {
      "id": "AS-1",
      "kind": "check",
      "scenario": "Anna exports her invoices. The file holds only Anna's three invoices.",
      "gherkin": "Scenario: AS-1 ..."
    }
  ]
}
```

- `open`: the user answers first and sees the scenario after that. `check`: the user agrees or disagrees.
- `gherkin` is optional and sits folded under the card.

## The answers file

```json
{
  "done": true,
  "items": {
    "AS-4": { "answer": "They get an empty file", "verdict": "disagree", "feedback": "" },
    "AS-1": { "verdict": "agree", "feedback": "Also for old invoices" }
  },
  "missing": "What if the export takes very long?"
}
```

- `verdict` is `agree` or `disagree`. An item that is not there, or has no `verdict`, is not answered.
- `missing` is what the user misses in the list. `done` is `true` only after the user pressed Done.
