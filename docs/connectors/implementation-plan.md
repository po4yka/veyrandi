# Connector implementation backlog

Status: Planned. The actionable TDD task list is
[OpenSpec tasks](../../openspec/changes/define-financial-connector-plugins/tasks.md).
No implementation task is marked complete by this planning request.

## Delivery order

| Slice | Public outcome and acceptance |
| --- | --- |
| Registry and capabilities | Reject invalid registration; users see only eligible bundled adapters and truthful capabilities |
| Authorization and account mapping | Cancel safely, retain secrets in Keychain, limit rights, select and bind accounts without guessing |
| Bank evidence import | Normalize exact money, dates and balance basis; preview and accept data through existing import owners |
| Resumable refresh | Persist pages/checkpoints safely; retries, interruption and expiry preserve coverage and records |
| Source changes and overlap | Resolve stable identity and pending/settled changes; uncertain matches and user corrections remain reviewable |
| Exchange data | Preserve asset identity and linked trade/fee legs; unsupported/unvalued data is explicit |
| Lifecycle and security | Pause/disconnect invalidate work; remote revocation status is truthful; output, origins and logs stay scoped |
| Contributor acceptance | Add a second independent adapter through the same contract without ledger or generic-host provider branches |

The first host slice uses a synthetic adapter as a test tool, not a shipped
integration. Before a real-source slice, select its official contract, access
rights, supported datasets, and credentials route. A backend-dependent source
is unavailable under the accepted no-operator-server architecture. A supported
provider-hosted direct client route needs its own cost, privacy and authority
evidence. Do not create a backend or acquire access in this task.

## Data flow review

| Data | Source, purpose, storage and recipient | User control |
| --- | --- | --- |
| Authorization codes/API keys | User/provider login, scoped access; Keychain handles; selected direct/intermediary route | Cancel, reconnect, restricted-key setup, local removal and remote revocation status |
| Accounts and balances | Selected provider accounts; mapping and fresh-state display; protected local data | Choose accounts, inspect basis and age, pause, unlink |
| Transactions/trades/transfers | Authorized source range; protected staging/evidence and reviewed ledger records | Review partial/corrected data, reconcile, choose retention/deletion |
| Sync checkpoints | Account/dataset progress; protected local state and selected source requests | Manual refresh, interruption recovery, inspect gaps |
| Diagnostics | Sanitized state/coverage only; protected bounded local output | Inspect/delete without exposing private source data |

No implicit cloud synchronization, remote diagnostic upload, AI sharing, or
provider credential transfer follows from connecting an account. Review privacy
manifest, usage descriptions, SDK required-reason APIs and disclosures when the
selected implementation actually changes these flows.

## Future validation

Unit tests cover exact normalization, scoped identity, registration, origin
policy, revocation races, checkpoint/commit failure, retries, corrections, and
unvalued assets. UI/e2e tests cover eligibility, authorization cancellation,
mapping, review, partial sync, reconnect, and disconnect with synthetic data.
Screenshots cover loading, empty, unsupported, stale and error states with
Dynamic Type and VoiceOver. Verify provider/device behavior only with authorized
access; distinguish it from local tests. Run all applicable repository lanes.
