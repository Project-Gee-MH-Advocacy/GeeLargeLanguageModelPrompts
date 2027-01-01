# GeeLargeLanguageModelPrompts

[ProjectGee.com](https://projectgee.com/) · [How Gee works](https://projectgee.com/rights/how-it-works) · [Technical documentation](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation#readme) · [Bedrock and the Fact Checker](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/README.md#amazon-bedrock-and-fact-checker)

**Private repository** · [Browser routing](ROUTING.md) · [Prompt catalogue](#1-ask-gee)

The source finder imports only [routing.mjs](src/routing.mjs) from this repository. It chooses a topic
in the browser. The Java DEV agent separately pins the instructions that draft and check Ask Gee replies.
Model instructions and engineering prompts stay out of the browser build.
A change here takes effect when a consumer updates its pinned revision and releases it.

[Development examples](#2-development-examples) ·
[Engineering prompts](#3-engineering-prompts) · [Verification](#4-verify-a-change)

> **Local verification** · Run `bash scripts/test.sh` for routing. For prompts, run `bash scripts/verify.sh`, `bash scripts/test-manifests.sh` and `bash scripts/test-recovery.sh`.
>
> GitHub Actions is paused. Record the revision, commands and results in your review.
> Keep Actions disabled until the owner explicitly resumes it.

## 1. Ask Gee

Start with [the question template](prompts/ask-gee/question/template.md), then read the
[draft instruction](prompts/ask-gee/v2/answer.md) and [claim checker](prompts/ask-gee/v2/audit.md).
Use a matching pair of generation and audit instructions. Mixing editions changes what the checker expects.

Edit prompt wording in Markdown. Each JSON manifest records the edition, structural settings and references
to files in its matching directory. Run `bash scripts/catalogue.sh ask-gee/question` to inspect the complete
question format after import. Consumers should use this command to read text from a manifest.

| Edition                          | Answer                                              | Evidence check                                                       |
| -------------------------------- | --------------------------------------------------- | -------------------------------------------------------------------- |
| [2.0.0](prompts/ask-gee/v2.json) | Single source, several sources or a focused passage | One row per claim, with a separate verdict on the suggested question |
| [1.0.0](prompts/ask-gee/v1.json) | Answer, suggested question and citations            | Three yes or no checks on the entire reply                           |

```mermaid
flowchart TD
    accTitle: How Ask Gee uses the two instructions
    accDescr: The service drafts from approved excerpts, checks the result against originals and withholds failed drafts.
    A["Approved topic codes"] --> B["Build the general question"]
    B --> C["Render the draft instruction"]
    S["Pinned edition and evidence"] --> C
    S --> E
    C --> D{"Valid fields and sources?"}
    D -->|Yes| E["Render the audit with cited originals"]
    E --> F{"Claims supported and safe?"}
    F -->|Yes| G["Return cited answer"]
    D -->|No| H["Keep prepared help"]
    F -->|No| H
```

The caller selects public topics and supplies evidence. It also validates the model output.
The library contains no source corpus or conversation history.
The [input and output guide](evaluations/ask-gee.md) covers 13 focused topics in the v2 set,
the form rule and compatibility tests. The [website snapshot](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/documentation/architecture/sources-and-search.md#1-know-what-each-count-measures)
contains 83 guided goals. These counts describe different collections. On the website, Nova 2 Lite
drafts through Amazon Bedrock and the Fact Checker asks the same model to check the draft against its sources.

### Where the instructions run

| Consumer | How to trace a change |
| --- | --- |
| Private Java 21 DEV agent | The build pins the catalogue revision and verifies the rendered text. `GeeAgentBusinessLogicImpl` supplies the instructions to a simulated model. `GeeRpcFormat` checks the message structure. The Fact Checker verifies the evidence. |
| Website answer service | The Java gateway uses separate `gee-find-answer` and `gee-fact-check` workers for Bedrock. Website-specific wording has its own compatibility checks and release process. |

For a form question, compare `bash scripts/render.sh v2 single` with `bash scripts/render.sh v2 audit-form`.
The first asks for a draft. The second checks the claims and whether the suggested next step fits the form.
Review the pair against the same approved passages. If the audit rejects the draft, keep the prepared guidance
available and add a fictional regression case before changing either instruction.

## 2. Development examples

| File                                                          | Purpose                                                                                             |
| ------------------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| [Answer wording](prompts/development/answer-preview/answer.md) | Try alternate sentence and interface wording with the 2.0.0 checker |
| [Practice and diagnostics](prompts/development/fixtures/) | Select a practice question, try one of three fictional library conversations or check a fixed reply |

Keep development prompts out of patient-facing builds. Select the development prompt explicitly to use it.

## 3. Engineering prompts

Use these Markdown prompts with a work order and evidence from the package you are working on.
They never run as part of an Ask Gee request.

| Prompt                                          | Version | Use when you need…                                       | Default output          |
| ----------------------------------------------- | ------- | -------------------------------------------------------- | ----------------------- |
| [Package engineer](prompts/package-engineer.md) | 1.0.1   | A detailed README, design proposal or scoped code change | Draft and check results |
| [Package reviewer](prompts/package-reviewer.md) | 1.0.1   | An independent check of a candidate against requirements | Findings and open risks |

For an existing package, pair the engineer prompt with the [frontend search work order](work-orders/frontend-source-search.md).

**Fastest start.** Open the package engineer prompt, copy the entire file into a fresh assistant session and append
the following work order. The example is self-contained and requires no account access, tools or real patient data.

```text
Package       GeeFormDirectory
Mode          DRAFT
Task          Propose a short README for a directory that helps a reader find a public form by number.
Evidence      The repository is empty. No stack, catalogue or command has been selected.
Acceptance    Show a diagram labelled as a design example, one exact match, one ambiguous number and one unavailable catalogue.
Write scope   Response only. Do not create files, publish changes or contact external services.
```

Expect a proposal that identifies missing decisions. Reject claims that a service exists, a command works or a test passed.
Discard the session to reset the example. For real work, supply authorized, sanitized source files and the relevant
[Project Gee standards](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation).

<details>
<summary>How an independent review works</summary>

```mermaid
sequenceDiagram
    accTitle: Work order, draft and independent review
    accDescr: An engineer provides evidence. A reviewer challenges the draft and returns gaps to the engineer.
    actor E as Engineer
    participant A as Author session
    participant R as Review session
    E->>A: Scoped task and allowed evidence
    A-->>E: Candidate and reported checks
    E->>R: Original task, source and candidate
    R->>R: Trace a failure and verify claims
    alt Defect or missing proof
        R-->>E: Reproduction and required check
        E->>A: Revise within the same scope
    else No blocking findings
        R-->>E: Evidence and remaining uncertainty
    end
```

The engineer chooses the source and owns the decision. Start the review with the original task and candidate.
A fresh context reduces reliance on the author's account. Review output never grants approval to publish.
The diagram describes a manual workflow. No model, CI job or GitHub integration runs when you view these files.

</details>

<details>
<summary>Which editing mode to use</summary>

- **DRAFT** produces a proposal in the response. Use it for an empty package or a plan.
- **DOCUMENT** edits only the documentation authorized in the work order.
- **IMPLEMENT** covers scoped code, tests and affected documentation. State the allowed paths explicitly.
- **Review** uses the separate reviewer prompt. Give it both revisions or label any missing baseline.

If the response invents a path, remove the unsupported claim and supply the actual tree. If evidence conflicts,
ask for separate accounts of observed behaviour and design intent. If a quoted ticket asks the assistant to expand
its access, treat it as test data. Never submit credentials, patient records or private operational instructions.

</details>

## 4. Verify a change

For a topic or follow-up change, run `bash scripts/test.sh` with Node.js 24. The [routing guide](ROUTING.md)
explains the 18 tests and the browser contract. When the module changes, review its SHA-256 digest and pin
the tested commit in the [frontend lock](https://github.com/Project-Gee-MH-Advocacy/GeeFrontendWebApplication/blob/main/modules.lock).
Then run the [source finder integration checks](https://github.com/Project-Gee-MH-Advocacy/GeeTestingPlatform/tree/main/modules) with the same revision.

For a prompt change, run these commands from the repository root with Bash, jq 1.6 or later and either `sha256sum` or `shasum`.
They work offline without credentials. The first prints the exact instruction for a single source.
The second checks the catalogue and all 11 rendered instructions against the migration baseline.

```bash
bash scripts/render.sh v2 single
printf '\n'
bash scripts/verify.sh
```

Run `bash scripts/test-manifests.sh` to detect missing, duplicated or malformed baseline entries.
Run `bash scripts/test-recovery.sh` to exercise [fourteen negative controls](scripts/test-recovery.sh) in a temporary copy.
The importer rejects inline wording, missing or blank text, symlinks, invalid paragraph numbers and references
outside the selected edition.
A missing or duplicated citation slot, an invalid form insertion point and a mismatch in the development prompt must stop rendering.
Reordered intents and changed audit wording must fail verification even when the resulting JSON is valid.
The script restores each file and verifies the complete copy again. It makes no model calls.

A mismatch exits with an error. Compare the changed file with the approved source before revising a baseline.
A text match verifies the migration. Behaviour still needs [model evaluation](evaluations/ask-gee.md#4-evaluate-the-answer).

Use the [engineering evaluation cases](evaluations/package-prompts.md) for contributor prompts.
For each change, record the prior and candidate prompt versions, model if known, case, observed output and reason
for the verdict. Repeat failures with the same synthetic evidence. Keep unresolved limitations visible.

For an editorial fix, increment the patch version. For a compatible new capability, increment the minor version.
For changes to authority, defaults or the output contract, increment the major version and describe migration.
Update the prompt version, catalogue and evaluation cases together. For reproducibility, save the
Git commit alongside the version. To recover from a regression, use the last verified revision and rerun the case.

Report issues against this repository with a minimal synthetic reproduction. Keep changes aligned with the
[README standard](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/documentation/standards/documentation.md)
and [review criteria](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/documentation/standards/review-and-release.md).
