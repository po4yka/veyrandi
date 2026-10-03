# J-100 — User-owned key setup and rotation

Status: Planned.

## Goal and linked features

Connect a personal API account and later replace its key without exposing secrets or changing financial data. Links: [F-190](../../features/ai/f-190-secure-byok-profiles.md), [F-194](../../features/ai/f-194-model-capability-contracts.md), and [F-166](../../features/ai/f-166-run-history-control.md).

## Preconditions

The synthetic user has a provider account and an eligible Keychain device. No analysis request is active. The profile has no financial-data consent yet.

## Main path

1. The user chooses a provider, names the profile, and enters a key through a masked field.
2. The app explains local secret storage, provider billing, and the difference between local removal and remote revocation.
3. The user selects Validate. A bounded metadata request uses no financial records and does not generate an answer.
4. The app records accepted account context and validation time, stores the secret locally, and leaves analysis disabled until scope approval.
5. Later, the user enters a replacement key. Validation succeeds before the replacement becomes active.
6. The user removes the old key in the provider's account interface and returns to check the new profile.

## Result

One named profile contains a masked, validated credential. Neither key enters a ledger export, shared space, diagnostic log, or model context.

## Recovery and alternatives

A rejected replacement preserves the previous profile. Offline validation remains pending. A locked device pauses credential access. Local removal stops future runs but does not claim remote revocation. A new device requires setup again.

## Decisions

Native BYOK architecture, Keychain access conditions, validation endpoint, and remote-revocation guidance need review. This scenario uses no credential or authenticated request.
