# J-058 — Identity breach check through account recovery guidance

Status: Planned.

## Goal and linked features

Review a source-supported contact-identifier breach result without confusing it with financial fraud. Linked features: [F-089](../../features/experience/f-089-permissions-service-status.md), [F-116](../../features/experience-additions/f-116-external-identity-and-sessions.md), [F-119](../../features/experience-additions/f-119-identity-breach-alerts.md).

## Preconditions

A synthetic user has an email address and a private ledger. No breach-monitoring consent is active. A future provider defines supported identifiers and their verification rules.

## Main path

1. Select the contact identifier and review its recipient, purpose, coverage, retention, and withdrawal effects. Complete any required ownership verification.
2. Consent to the displayed check. Inspect a synthetic breach match with its source date, affected identifier, and known exposed-data description.
3. Open the recommended external account-security route. Keep passwords and authentication codes outside the financial record and support diagnostics.
4. Mark the guidance as reviewed, withdraw future monitoring consent, and inspect the remaining result and retention state.

## Result

The match remains a dated external finding. Review does not prove identity theft, change a password, revoke a session, or alter ledger totals. Only an explicitly confirmed external recovery action has that result.

## Recovery and alternatives

An unavailable lookup preserves local tracking. No match describes limited coverage rather than complete safety. Failed ownership verification cannot expose another person's lookup result.

## Selected defaults and activation gates

Model consented provider observations, identifier-verification references and opt-in alerts. Minimize identifiers and support purge/revocation. Regional rights, permitted native direct access, refresh limits and costs require evidence. No backend, hidden identity lookup or automatic account action.

Follow [F-119](../../features/experience-additions/f-119-identity-breach-alerts.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
