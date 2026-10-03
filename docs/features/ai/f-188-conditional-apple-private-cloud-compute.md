# F-188 — Conditional Apple Private Cloud Compute analysis

Status: Planned.

## Purpose

Plan optional Apple cloud analysis for eligible installations with explicit authorization.

## Scope

- Gate PrivateCloudComputeLanguageModel behind iOS 27 availability, runtime Apple Intelligence support, and approved developer eligibility and entitlement.
- Require an explicit cloud choice and F-076 consent that names Apple Private Cloud Compute as recipient and shows the selected minimized context.
- Check network availability, model language support, context capacity, and the user quota before each request. Quota availability does not promise completion.
- Apply the same read-only tools, deterministic calculations, source checks, and cancellation boundaries as other analysis paths.
- Preserve the iOS 26 application floor. Explain unsupported, offline, quota, entitlement, and lost-eligibility states without automatic provider switching.

## Acceptance

- A failed local analysis sends no cloud request until the user selects and authorizes this path.
- An eligible authorized request shows its recipient and source scope; offline, quota exhaustion, or unavailable entitlement leaves reports usable.
- Earlier operating systems cannot instantiate the cloud API, and cancelled output cannot modify financial state.

## Dependencies and decisions

Reuse F-160 routing, F-161 scopes, F-165 quality, and F-166 run state. [Foundation Models](../../ai/foundation-models.md) records current Apple conditions. Enrollment, entitlement, deployment, and continuing eligibility are future decisions; this plan performs no account action.
