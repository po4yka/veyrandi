# J-044 — AI permission through consent and cancellation

Status: Planned.

## Goal and linked features

Make optional AI processing controllable while preserving the manual path and unchanged ledger. Linked features: [F-076](../../features/experience/f-076-ai-consent-usage.md), [F-078](../../features/experience/f-078-optional-diagnostics.md), [F-089](../../features/experience/f-089-permissions-service-status.md).

## Preconditions

A synthetic user has an unfinished financial input and no remote AI consent. Microphone access is denied. The selected AI operation already defines its review contract.

## Main path

1. Attempt the voice input path and read the permission explanation. Continue with manual text after denial.
2. Select the remote operation and review its recipient, minimized input, period, quota owner, and expected failure treatment.
3. Grant the required consent and submit once. Display the in-progress request without granting it ledger authority.
4. Cancel the request and withdraw future consent. Deliver a synthetic late response, then return to the original input and inspect record and quota status.

## Result

Manual input remains usable. The cancelled response cannot save a transaction or resume processing without new authority. Quota treatment follows the displayed rule rather than an assumed refund.

## Recovery and alternatives

Offline, timeout, unavailable model, and expired entitlement show distinct states. Diagnostics exclude financial payloads. Repeated submission cannot hide multiple active requests or discard the user's draft.

## Selected defaults and activation gates

Model local and eligible direct routes separately, with user-funded/app-funded payer identity, explicit scope, exclusions and usage. Default consent is conversation/run-specific; persistent profiles are opt-in. No embedded shared provider secret or application backend. AI has no ledger/payment authority.

Follow [F-076](../../features/experience/f-076-ai-consent-usage.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
