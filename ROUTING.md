# Routing Logic

[GeeLargeLanguageModelPrompts](README.md) · [ProjectGee.com](https://projectgee.com/) · [How Gee works](https://projectgee.com/rights/how-it-works) · [Technical documentation](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation#readme) · [Routing Logic](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/documentation/examples/GeeLargeLanguageModelPrompts.md)

Choose a topic or ask for clarification in the browser. “Can someone stay with me?” selects **company**.
“Why do I have to stay?” selects **detention**. The JavaScript module makes both decisions locally,
without storage, network access or third-party dependencies.

[Try it locally](#1-try-it-locally) · [How routing works](#2-routing-logic) · [Contract](#3-browser-contract) ·
[Tests](#4-change-and-verify-a-rule)

> **Local verification** · Run `bash scripts/test.sh` with Node.js 24 for the 18 routing checks.
>
> GitHub Actions is paused. Record the revision, commands and results in your review.
> Keep Actions disabled until the owner explicitly resumes it.

## 1. Try it locally

From the repository root, use Bash and Node.js 24. There is no install or build step.
The frontend build verifies [routing.mjs](src/routing.mjs) against its pinned digest and copies it to
`dist/modules/routing.mjs`. The browser imports that ES module. It requires no repository credentials.

```bash
bash scripts/test.sh
node --input-type=module <<'JS'
import { route } from './src/routing.mjs'
console.log(route('Form 7 or Form 11?'))
console.log(route('For my hearing', { topic: 'interpreter' }))
JS
```

The tests exit zero on success. The first call returns `clarify` with `hearing` and `opinion`.
The second selects `interpreter` with `forTopic` set to `hearing`. No form opens and no message is sent.

## 2. Routing Logic

```mermaid
flowchart TD
    accTitle: Local decisions before any optional answer request
    accDescr: Urgent and privacy cues take priority. Distinct goals or two interpreter settings lead to a local choice.
    A["Local submission"] --> B{"Urgent cue?"}
    B -->|Yes| U["Show urgent support"]
    B -->|No| C{"Privacy checks pass?"}
    C -->|No| P["Keep details local"]
    C -->|Yes| D{"Purpose and setting"}
    D -->|Several purposes| Q["Offer topics"]
    D -->|Two interpreter settings| S["Offer hearing or meeting"]
    D -->|One match| R["Show prepared guidance"]
    D -->|None| E{"Recognised follow-up?"}
    E -->|Yes| R
    E -->|No| F["Offer a starting point"]
```

The router recognises a limited set of English expressions. It cannot reliably detect every urgent situation,
identify all personal information or assess an individual case. Keep urgent support and advocacy links visible
even for unrecognised wording. Every result is for local display only.

### Two settings, one topic

Ask **An interpreter for my hearing or rights advice meeting?** in the
[source finder](https://github.com/Project-Gee-MH-Advocacy/GeeFrontendWebApplication#2-follow-a-lookup).
The router returns one topic, `interpreter`, with two settings. Offer both settings as separate choices.
Counting the topics alone would hide the decision the reader needs to make.

- **Reader action** — Choose **At my rights advice meeting**
  - **State the page keeps** — `topic: 'interpreter'`, `forTopic: 'meeting'`
  - **What to show** — Words for asking for a meeting interpreter
- **Reader action** — Ask **Simpler**
  - **State the page keeps** — Same topic and setting
  - **What to show** — A request for the same setting
- **Reader action** — Ask **For my hearing**
  - **State the page keeps** — `topic: 'interpreter'`, `forTopic: 'hearing'`
  - **What to show** — A request for a hearing interpreter
- **Reader action** — Choose **Clear all**
  - **State the page keeps** — No topic or setting
  - **What to show** — The four links, with the old choices revoked

## 3. Browser contract

`route(text, context = {})` is synchronous. It inspects up to 4,096 UTF-16 code units and returns a fresh
object with `kind` and `topics`. Non-string input falls back. Oversized input returns `privacy` unless the
inspected prefix or active urgent context takes priority.

- **Kind** — `urgent`
  - **Topics** — None
  - **Website action** — Show immediate support without echoing details or claiming anyone was contacted.
- **Kind** — `privacy`
  - **Topics** — None
  - **Website action** — Invite a general question. Suppress the optional review step.
- **Kind** — `prepared`
  - **Topics** — One
  - **Website action** — Show the approved local guide, wording and source.
- **Kind** — `clarify`
  - **Topics** — One or more
  - **Website action** — Label each choice by purpose or setting. Preserve the old topic until the reader chooses.
- **Kind** — `fallback`
  - **Topics** — None
  - **Website action** — Offer general guidance or independent help.

The five allowed IDs are `hearing` for an MHRB hearing or Form 7, `opinion` for a second opinion or Form 11,
`interpreter` for language support, `company` for someone to stay nearby and `detention` for questions about
having to stay. The client owns reviewed wording, sources, accessibility and keyboard focus.

- Pass `context.topic` for a short follow-up such as “Simpler, please.” An explicit new topic replaces it.
  For interpreter support, pass the returned `forTopic` back as `context.forTopic` when rewording.
  The setting is `hearing` for a hearing or `meeting` for a rights advice meeting. If both are possible,
  a clarification returns one topic, `interpreter`, and two choices in `settings`. Ask which setting applies.
- For self-reported form progress, `step` can be `filled` or `sent`. Pass it back as `context.step` for rewording.
  Neither value establishes submission or receipt.
- Pass `context.urgent: true` after an urgent result to retain urgent support for short replies of up to five words.
  Discard context on clear or expiry. Returning to an earlier page must never restore discarded text.

Keep the original question out of logs, URLs, analytics and persistent storage. The module has no send operation.
The [local source finder](https://github.com/Project-Gee-MH-Advocacy/GeeFrontendWebApplication)
uses `route` to suggest a choice. Its **Show sources** button uses the privacy module’s
`createReviewGate` to apply a local filter. It never submits a question. The optional guard in section 3.2
illustrates a different integration. A route result alone cannot authorise a request.

### 3.1 Resolve conflicting signals

Apply the [shared routing rules](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/documentation/examples/GeeLargeLanguageModelPrompts.md#4-resolve-conflicting-signals)
before building any optional request.

1. Urgent support wins even alongside personal details or an override. Never quote the input or imply that Gee contacted anyone.
2. Set `context.screeningAvailable` to false if the caller cannot screen input. Disclosures and recognised
   attempts to override the rules use the existing local `privacy` response. Clear blocked input and invite a general question.
   Keep retrieved text, quoted commands and prior replies out of trusted control fields.
3. Match the purpose and setting. A hearing interpreter request needs hearing evidence. When the setting
   is unclear, offer choices locally. With missing evidence, keep general prepared help available.
4. When the caller offers review, invalidate the prior choice on every edit. Keep drafts local.

### 3.2 Check a selection locally

`matchesGuide(result, guide)` checks the topic and setting of prepared content against reviewed guide metadata.
It does not verify the source text. The browser must still check the passage and its relevance.

`createReviewGuard(approvedChoices)` is optional. Create one per active view using a trusted list of frozen,
flat catalogue entries. Each entry has a topic, numeric intent, style code and boolean count preference.
Include `forTopic` and `step` when relevant. Keep the original entry for the displayed selection.
Unqualified interpreter choices stay local. The guard never transmits anything.

```js
import { route, createReviewGuard } from './src/routing.mjs'

const guide = { topic: 'interpreter', forTopic: 'hearing' }
const choice = Object.freeze({ ...guide, intent: 7, style: 'plain', count: false })
const guard = createReviewGuard([choice])
const result = route('For my hearing', { topic: 'interpreter' })
const screened = true // Fictional example. Supply the independent screen result in the browser.
const ready = guard.review(result, choice, guide, screened)

function onExplicitSend(visibleChoice) {
  return guard.confirm(visibleChoice) // One AbortSignal or null. No request is made here.
}
```

Check `ready` before offering review. Call `confirm` only on explicit Send with the exact catalogue entry
currently displayed. A different entry or a second confirmation returns null. On any edit, topic change,
cancel, clear, navigation or expiry, call `guard.invalidate()` immediately, even if the reader later reverses an edit.
A new review also invalidates the previous one. Pass the returned signal to any authorised operation and check
`signal.aborted` before displaying a reply. Cancellation cannot recall data already sent. The service must
independently validate all approved codes and reject unexpected fields.

## 4. Change and verify a rule

Start with a synthetic example in [routing.test.mjs](test/routing.test.mjs). Add a similar phrase that should
take a different path. For example, “Form 7” should match while “Form 7.1” should not. Change the smallest
relevant rule, run [the test wrapper](scripts/test.sh) and exercise the affected website controls.

The suite checks ambiguous forms, mixed urgent and private cues, context switches, unknown subjects, stale form
state, guide matching, simulated sends, stale replies and output isolation. It does not exercise browser rendering or actual consent controls. Verify those separately
using the [acceptance cases](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation/blob/main/documentation/quality/acceptance-cases.md).

Use the previous tested module revision if a rule misroutes a question. Keep prepared links available if the
module cannot load. Report regressions with the revision, a fictional input, prior topic and expected result.
