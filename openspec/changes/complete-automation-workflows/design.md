# Design

## Context
See proposal.md. Settings contains an explanatory route. Existing ledger, capture, planning, funding, statistics and export owners supply working in-session boundaries.

## Goals / Non-Goals
Expose complete positive and recovery journeys in the offline artifact. Native App Intents, real installation, triggers, callbacks, providers and durable persistence remain unimplemented.

## Decisions
Use a single scoped automation workspace and labeled native-style rows/sheets. Bind stable book/account/category IDs explicitly; names are display only. Profiles retain reviewed policy and revisions, never credentials. Imported templates omit bindings and remain inactive until rebound and tested. Synthetic tests do not enable a system trigger.

Use typed invocations with separate operation and attempt identities. Rendering is read-only. Foreground confirmation snapshots payload, access, bindings, profile and affected record versions. Existing ledger validators perform writes. Unknown outcomes resolve the original command before replay; genuine local undo checks versions and uses trash. System checkpoint reset never clears app command results.

Use explicit supported execution modes and simulated protected-data/authentication state outside the app layer. Reviewed background work defers to foreground; complete deterministic writes need active explicit unattended consent. Ambiguous capture and model output always require review. Queries and exports recheck access and mask private output. Planning actions enter their normal owner review without financial side effects from navigation.

Export creation and recipient delivery have separate identities and approved fields. Unknown delivery resolves before retry, and temporary content is cleared after consumption, cancellation or expiry. URL callbacks match a pending request and are untrusted: no returned text can select an entity or assert a saved ledger result.

## Public tests and expectations
Drive real HTML buttons and fields through mockup_runtime.cjs. First slice: install a reviewed expense profile, explicitly select the fresh EUR account/category, perform a no-write synthetic test and activate the local profile. Later slices: EUR 1,000.00 minus reviewed EUR 8.00 equals EUR 992.00; replay and unknown recovery keep one effect. Invalid or stale input, cancellation, denied protection and revoked access keep EUR 1,000.00. Two distinct operations may record identical purchases. Manual batch is atomic; a selected valid import subset is atomic and leaves unresolved rows visible.

## Risks / Trade-offs
Session state resets on reload; it demonstrates semantics, not durable storage or exactly-once device execution. Browser event tests cannot prove layout, native accessibility or system availability. Render EN/RU, phone/iPad, large text, hidden and protected states. The canonical contracts, not browser fixtures, determine native acceptance. No migration is introduced for an unpublished application.
