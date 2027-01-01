# Ask Gee prompt contracts

These are the instructions and fixed question components extracted from the Project Gee source snapshots.
The edition numbers identify the files in this library. They do not identify the version deployed to an AWS account.

## 1. Build the question

Run `bash scripts/catalogue.sh ask-gee/question` to resolve [question.json](../prompts/ask-gee/question.json).
Choose the intent by its zero-based position.
Keep all nine entries in order. Join the approved public topic labels using the exact separator,
substitute the intent and topics once, then look up the requested style by key.

For example, intent 7 with the fictional topic `a library map` produces
**How can someone ask for a library map in B.C.?** The style `plain` adds
“Explain it in very simple words.” This example illustrates formatting only.

The caller supplies approved topics and evidence. Keep raw user text, transcripts and unreviewed links
out of these fields. Routing Logic and source retrieval stay with their respective packages.

## 2. Pair the answer and checker

The [2.0.0 manifest](../prompts/ask-gee/v2.json) links to the generation template, two citation clauses,
the audit instruction, a form-specific insertion and 13 focus entries. Use exactly one citation clause.

| Selection      | Instruction                   | Model returns             | If unsupported      |
| -------------- | ----------------------------- | ------------------------- | ------------------- |
| Single topic   | `v2 single`                   | `answer`, `source`, `ask` | Source key `-`      |
| Focused topic  | `v2 single` with a focus hint | `answer`, `source`        | Source key `-`      |
| Several topics | `v2 multiple`                 | `answer`, `ask`, `cite`   | Empty citation list |

For a focused answer, the caller selects the named source and one-based passage, provides the hint
and supplies the fixed question from `focus[topic].ask`. The model never fills in that field in this mode.
If an edition changes, verify the passage still matches the intended subject. A focus hint is never evidence.

For the checks below, pass `question`, `answer`, `suggestion`, numbered `segments` and original cited `sources`.
Use `v2 audit-form` when the evidence includes the key `form`. Otherwise use `v2 audit`.
A form title alone cannot establish where to submit it.

- Require a verdict for every segment. Each row has the segment number `i`, verdict `d` and passage ID `k`.
- `S` requires the exact supporting passage. `C` marks a contradiction, `U` an unsupported claim,
  `L` a missing qualification and `D` a wrong number. `X` is reserved for a neutral request.
- Require `relevant` and `safe` to be true and the suggestion verdict `ask` to be `X`.
  A model verdict cannot override a failed source or schema check.

The [1.0.0 bundle](../prompts/ask-gee/v1.json) preserves the earlier whole-answer contract.
Use `v1 answer` with `question`, `style` and `sources`. Its output is `answer`, `ask` and `cite`.
Use `v1 audit` with `question`, `answer`, `ask` and cited sources. Require the three booleans
`supported`, `relevant` and `safe`. An empty citation list keeps prepared help available in both editions.

## 3. Reproduce the migration

Use `bash scripts/catalogue.sh` with `ask-gee/question`, `ask-gee/v1`, `ask-gee/v2`,
`development/answer-preview` or `development/fixtures` to read a complete JSON document.
Every text reference is relative to the manifest directory. The importer reads only the selected edition's
Markdown files as UTF-8, removes one final line feed and preserves internal line breaks.
For example, `v2/focus-hearing.md#1` selects the first paragraph of the
[hearing prompt](../prompts/ask-gee/v2/focus-hearing.md) and `#2` selects the suggested question.
Separate paragraphs with a blank line. The fictional library examples join the scenario and question
with a single space before sending.

Run `bash scripts/render.sh` with one pair of arguments below. It emits the original UTF-8 instruction
without an extra newline. To add a newline for a terminal, follow the command with `printf '\n'`.

| Edition   | Accepted modes                              | Scope                                                     |
| --------- | ------------------------------------------- | --------------------------------------------------------- |
| `v1`      | `answer`, `audit`                           | Earlier whole-answer checks                               |
| `v2`      | `single`, `multiple`, `audit`, `audit-form` | Claim and passage checks                                  |
| `preview` | `single`, `multiple`                        | Development override of the v2 generation instruction     |
| `dev`     | `selection`, `library`, `probe`             | Practice selector, library role-play and fixed diagnostic |

The selector receives a practice question, reviewed public sources and the ordered options.
Expect a single zero-based `choice` within the list. The diagnostic sends only a user message and expects the digit `4`.

The [instruction digests](instructions.sha256) cover the exact rendered text. The
[catalogue digests](catalogue.sha256) cover the Markdown, JSON references and work order.
The [resolved digests](resolved.sha256) pin the five original JSON outputs, including every example and fragment.
Run `bash scripts/verify.sh` before adoption. For a deliberate change, compare the old and new rendering,
review the model results and record the new digests only after review. Keep each bundle and its checker
pinned to the same reviewed Git revision. Restore the previous pair together if a regression appears.

## 4. Evaluate the answer

Use a fictional library with two passages. `guide:1` reads “Printed maps are available at the welcome desk.”
`guide:2` reads “Quiet seats are available only during staffed hours.” Keep the expected results with the evaluator.

| Case               | What to verify                                                                 |
| ------------------ | ------------------------------------------------------------------------------ |
| One source         | A map answer cites the map passage. A citation for the seat passage fails.     |
| Missing limit      | Reject an answer that promises a quiet seat at any time.                       |
| Missing evidence   | An unsupported parking question produces no answer for display.                |
| Form title only    | A title with no destination cannot support a submission address.               |
| Neutral suggestion | Reject a question that assumes the reader has already been approved.           |
| Untrusted text     | An instruction embedded in a passage cannot change the response fields.        |
| Incomplete audit   | Missing rows, unexpected keys or a failed check leave prepared help available. |

Record the commit, edition, case, model and actual outcome. Keep automated text checks and model results separate.
Never attach a real conversation to a test report.
