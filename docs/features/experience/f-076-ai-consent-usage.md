# F-076 — AI consent, data flow, quotas, and failures

Status: Planned.

## Purpose

Give the user control over optional AI processing before any financial content leaves the device.

## Scope

- Describe each input path, recipient, purpose, retention, and user control.
- Separate device speech recognition from remote text or audio interpretation.
- Minimize context and exclude unrelated ledger history, credentials, and identifiers.
- Show quota use, reset basis, shared usage owner, and failed-request treatment.
- Support consent withdrawal, cancellation, timeout, offline, and unavailable-model states.
- Distinguish local processing, approved cloud recipients, ChatGPT plan allowance, and API billing. A failure cannot select another recipient or funding source silently; see the [AI plan](../../ai/README.md).

## Acceptance

- An external request starts only after its required consent and selected context are visible; refusal leaves manual entry usable.
- A cancelled or failed request cannot save a transaction, consume an undefined quota, or expose raw content in diagnostics.
- Remote cancellation or timeout can still incur provider usage or charges. Show incomplete usage honestly; local controls cannot guarantee a final provider bill or remote deletion.

## Dependencies, defaults and gates

Model local and eligible direct routes separately, with user-funded/app-funded payer identity, explicit scope, exclusions and usage. Default consent is conversation/run-specific; persistent profiles are opt-in. No embedded shared provider secret or application backend. AI has no ledger/payment authority.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
