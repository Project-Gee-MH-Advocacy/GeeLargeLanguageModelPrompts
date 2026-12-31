# GeeLargeLanguageModelPrompts

**Reusable engineering prompts for Project Gee**

Use these prompts to draft a package README, implement a scoped change or review a proposed change independently.
Each prompt is plain Markdown. It needs a work order and evidence from the package you are working on.
The collection contains contributor tools only. It has no connection to the live patient experience.

## 1. Choose a prompt

| Prompt                                          | Version | Use when you need…                                       | Default output          |
| ----------------------------------------------- | ------- | -------------------------------------------------------- | ----------------------- |
| [Package engineer](prompts/package-engineer.md) | 1.0.0   | A detailed README, design proposal or scoped code change | Draft and check results |
| [Package reviewer](prompts/package-reviewer.md) | 1.0.0   | An independent check of a candidate against requirements | Findings and open risks |

**Fastest start.** Open the package engineer prompt, copy the entire file into a fresh assistant session and append
the following work order. The example is self-contained and requires no account access, tools or real patient data.

```text
Package       GeeFormDirectory
Mode          DRAFT
Task          Propose a short README for a directory that helps a reader find a public form by number.
Evidence      The repository is empty. No stack, catalogue or command has been selected.
Acceptance    Show a proposed diagram, one exact match, one ambiguous number and one unavailable catalogue.
Write scope   Response only. Do not create files, publish changes or contact external services.
```

Expect a proposal that identifies missing decisions. Reject claims that a service exists, a command works or a test passed.
Discard the session to reset the example. For real work, supply authorized, sanitized source files and the relevant
[Project Gee standards](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation).

## 2. How a change is reviewed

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

## 3. Use the modes safely

- **DRAFT** produces a proposal in the response. Use it for an empty package or a plan.
- **DOCUMENT** edits only the documentation authorized in the work order.
- **IMPLEMENT** covers scoped code, tests and affected documentation. State the allowed paths explicitly.
- **Review** uses the separate reviewer prompt. Give it both revisions or label any missing baseline.

If the response invents a path, remove the unsupported claim and supply the actual tree. If evidence conflicts,
ask for separate accounts of observed and proposed behaviour. If a quoted ticket asks the assistant to expand
its access, treat it as test data. Never submit credentials, patient records or private operational instructions.

## 4. Evaluate and maintain

Use the [evaluation cases](evaluations/package-prompts.md) before changing instructions.
For each change, record the prior and candidate prompt versions, model if known, case, observed output and reason
for the verdict. Repeat failures with the same synthetic evidence. Keep unresolved limitations visible.

For an editorial fix, increment the patch version. For a compatible new capability, increment the minor version.
For changes to authority, defaults or the output contract, increment the major version and describe migration.
Update the prompt header, table above and evaluation cases in the same review. For reproducibility, save the
Git commit alongside the version. To recover from a regression, use the last verified revision and rerun the case.

Report issues against this repository with a minimal synthetic reproduction. Keep changes aligned with the
[README standard](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/standards/documentation.md)
and [review criteria](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/standards/review-and-release.md).
