# F-166 — AI run history, cancellation, and result control

Status: In the app.

## Purpose

Let users understand and control each analysis attempt and its retained results.

## Scope

- Show preparation, approved submission, generation, completion, failure, cancellation, and unknown external outcomes.
- Preserve the chosen scope, input cutoff, provider/account/model, result status, and disclosed usage without secrets or raw prompt logs.
- Separate partial streaming text from a validated final result. Support inspect, save, dismiss, delete, and reviewed export of results.
- Invalidate retained results after source edits, deletion, changed access, or incompatible provider/context changes; manage history retention.

## Acceptance

- Cancelling a request stops local delivery and eligible work but does not claim that a remote charge or retained provider data was undone.
- A late response cannot overwrite a cancelled run or expose a revoked book; deleted local history is distinct from provider-side retention.

## Dependencies and decisions

Uses F-025, F-074–F-078, F-162, F-165, F-195. A run has one request identity and separate visible attempt identities. Saved validated results remain until deletion and use the 30-day trash policy. Partial text is session-only by default; retained attempt/usage metadata supports uncertain charge recovery without raw prompt logs. Source changes mark results stale; old scope or removed access cannot present them as current. Synchronized history requires [end-to-end protection](../../architecture/security-and-recovery.md). Export is an explicit disclosure. Retries are new visible attempts with possible additional cost.
