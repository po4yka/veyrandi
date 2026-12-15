# Future AI implementation slices

Status: Planned. This document sets implementation boundaries. It does not
authorize paid requests, application registration, account changes, or a new
production dependency.

## Shared data and execution boundary

Build one permission-checked snapshot per run. Record selected spaces, financial
domains, periods, currencies, source versions, missing inputs, and valuation
dates. Keep scheduled events, confirmed transactions, estimates, and scenarios
distinct. Removing access or changing the scope invalidates cached retrieval
and prevents pending output from appearing under the new scope.

The finance core owns decimal calculations and statistical comparisons. Local
retrieval selects aggregates and bounded evidence. Treat notes, imported files,
receipts, and model responses as untrusted data. Enforce tool authorization,
argument validation, result limits, and read-only access outside the model.
An explanation can link to a separate user-reviewed budget or record draft; it
cannot apply that draft.

Use a provider boundary that preserves meaningful differences: local readiness,
account identity, model permission, language, context capacity, input types,
structured output, tool support, usage, refusal, and final completion. Preserve
provider-native states rather than treating a compatible message format as
identical capability. Keep UI state on the main actor; use structured tasks for
retrieval and generation, honor cancellation, and reject stale completions.
Do not add modules or protocols until the first selected use case needs them.

## Privacy and data movement

| Boundary | Data and recipient | Controls and retention decision |
| --- | --- | --- |
| On-device analysis | Selected context and read-only tool results remain in the app's local route | System model readiness; protected local history; scoped deletion; no network-enabled analysis tools |
| Apple cloud analysis | Minimized approved context to Apple PCC | Separate cloud consent; eligibility and quota checks; local history is separate from Apple's stated service policy |
| ChatGPT plan request | Approved context plus scoped authorization to the public eligible service | Verify granted permission and identity; protected rotating credentials; current preview contract; no access to ChatGPT history or memory |
| Direct API request | Approved context to the chosen OpenAI or Anthropic endpoint | Resolve native credential architecture; show account, applicable retention and funding; distinguish local deletion from remote deletion |
| Routed API request | Approved context through OpenRouter to a permitted upstream endpoint | Identify both recipients; restrict routing and fallback; check both policy layers; disclose upstream BYOK separately |
| Optional retrieval service | Selected text or documents for embeddings, indexing, or reranking | Requires its own recipient and field consent; local retrieval is the initial candidate; no external service selected |
| Diagnostics and notifications | Minimum run status without finance content or credentials | Redacted errors; no raw prompts in logs; lock-safe previews; optional diagnostics remain separate |

Exclude API keys and authorization tokens from prompts, URLs, backups, exports,
shared spaces, screenshots, and logs. Plan Keychain storage for approved local
credentials, with no synchronization; choose its access class with the actual
foreground or background path. The accepted architecture has no operator
proxy. Anthropic App Attest is a separate app-funded direct candidate, with
workspace billing rather than personal-key billing. Implement user-funded and
app-funded profiles separately; follow the [provider notes](byok-providers.md)
for native auth, entitlement, spending enforcement and usage gates.

Provider policy descriptions are dated evidence, not a universal privacy badge.
Do not equate `store=false`, routing controls, or local deletion with universal
zero retention. Resolve the documented Anthropic retention conflict for the
selected account and model before any user-facing retention claim.

## Bounded implementation order

1. **Deterministic context and one explanation.** Choose one period-spending
   question. Implement the permission snapshot, exact aggregate, evidence links,
   ordinary report alternative, and output validation. Use synthetic finance
   data for checks before adding a provider.
2. **Apple on-device path.** Check EN/RU language support and hardware. Add
   runtime readiness, bounded sessions, structured output, read-only tools,
   cancellation, and supported OS/model checks. Validate on an eligible device;
   a Simulator build cannot prove model generation.
3. **One approved remote adapter.** Choose a direct BYOK route or another
   eligible route after its architecture decisions. Add recipient disclosure,
   secret handling, capability discovery, request policy, usage, and failure
   states. Expand to the other APIs only through separate reviewed slices.
   Add the app-funded direct variant only after provider registration, token
   renewal, supported-device attestation, entitlement, abuse/spending limits,
   and charge reconciliation satisfy the same read-only/consent boundaries.
   Unsupported backend-dependent variants remain visible as unavailable.
4. **Conditional ChatGPT plan path.** Confirm native callback and application
   eligibility first. Then implement official authorization, identity isolation,
   grant validation, session renewal, compatible inference, and usage recovery.
   Published desktop examples do not prove this iOS path.
5. **Conditional Apple cloud path.** Confirm OS availability and developer
   access first. Add explicit cloud selection, separate consent, quota recovery,
   and supported runtime tests. Do not raise the app's minimum OS for this path.
6. **Long-history conversation and periodic review.** Add bounded retrieval,
   coverage-aware summaries, invalidation, follow-up isolation, saved results,
   and optional scheduling under explicit route and spending policy. System
   background opportunities do not guarantee an exact review time.

The order is a candidate sequence, not a release commitment. Each slice needs
a spec update with WHEN/THEN scenarios and public test boundaries in the same
commit as the code, following the [development workflow](../development-workflow.md).

## Observable states and spending

Separate preparation, readiness, authorization, generation, partial output,
validation, completion, cancellation, refusal, failure, and uncertain remote
completion. Streaming text remains provisional until the adapter confirms
completion and financial validation passes. Tool calls cannot exceed the
approved scope even when generation continues.

For paid routes, show dated cost estimates and reported usage separately from
settled charges. Include input/output, cache, reasoning, tools, endpoint, and
tier dimensions when available. A local cap cannot guarantee a provider bill.
Retries are bounded and classify transient failures; a timeout can hide a
completed charge. Cancellation stops local work and does not promise zero cost.
Changed recipients, models, or funding require a new selection. Keep secrets
and amounts out of error notifications.

## Required validation before a slice is complete

Test synthetic multi-currency data, transfers, planned versus paid items,
partial valuations, empty data, private/shared permissions, and source changes.
Verify exact numeric claims, evidence references, unsupported statistical
ranks, context limits, prompt injection in imported text, refusal, partial
streams, cancellation, stale results, quota failures, and ambiguous retries.
Use provider-contract doubles for repeatable boundary checks; they do not prove
native authorization or a live provider response.

Run the applicable repository checks and unsigned build. Inspect the actual
selected UI path for consent, hidden amounts, VoiceOver, Dynamic Type, streaming,
and recovery. Live model checks require an eligible route and separate authority
where they involve accounts, credentials, or paid processing. Record model and
OS versions, source date, verified capabilities, and material untested paths.
Re-evaluate prompts and quality after model, API, policy, or OS changes.
