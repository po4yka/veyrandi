# Design

## Context

See proposal.md for motivation. The area is pure Core validation in `Sources/VeyrandiCore/Domain/Integration/`: immutable `Sendable` records with no store, network, UI or concurrency. Of 32 findings, 30 are confirmed and 2 are uncertain (F552, G-integration-a-14). Each confirmed behavior fix starts from a failing public-boundary test. The pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit.

Public test boundaries (all in `Tests/VeyrandiCoreTests/Integration/`, `import VeyrandiCore`, no `@testable`): `AnalysisRun`, `ContextManifest`, `AnalysisProposal`, `UsageRecord`, `ConsentScope`, `AnalysisScope` in `AnalysisRecordsTests` and `AnalysisScopeTests`; `AutomationProfile`, `ActionInvocation`, `ReviewCheckpoint`, `AutomationOutcome`, `ActionIntent`, `AuthorizationResult`, `ActionOutcomeEvidence` in `ServiceOutcomeTests`; `ProviderProfile`, `SourceCapability`, `FeedScope`, `FeedProgress`, `FeedCheckpoint`, `ExternalAccountBinding` in `ConnectionRecordsTests`; `RoleGrant`, `SpaceInvitation` in `IdentityAccessTests`. The text helper is `internal`; it is tested through the public initializers that use it.

## Goals / Non-Goals

- Goal: every stored safety field in the owned records is either enforced by a validator or removed from the claim of the docs.
- Goal: fail closed. Where the docs do not settle a rule, choose the stricter option and write the choice in the spec.
- Non-goal: records of integration-b (SecurityRecords, TransferRecords, StatisticsRecords, ExperienceRecords, ReminderRecords, EvidenceMatching, ResolvedContextInput, RecordFamilyCoverage). They can call the new text helper in their own change. The `KeyGrant`, `ExportJob`, `RestoreSelection`, `RecoveryDescriptor`, `ReplicaCheckpoint`, `SyncConflict`, `EnvelopeDescriptor` and `ReminderDefinition` part of F839 belongs to that change.
- Non-goal: a sync coordinator, an application-layer store or any caller of the new validators. They are Core gates for later layers.
- Non-goal: owner and principal enforcement for device and settings records (part of F752). Those files are not in this area.

## Decisions

### AI run authorization (F527, F550, F752, F556, F533)

`AnalysisRun.validate` is the single authorization gate. New signature: `validate(_ records: RunAuthorizationRecords, principal:at:)`, where `RunAuthorizationRecords` groups the consent, conversation, AI profile and provider profile the caller loaded (the production parameter budget is five). The old form is removed (no compatibility path); the principal is passed by the caller, not stored. Alternative: store the principal on `AnalysisRun`. Rejected because the run is a record of a request, and a stored principal could go stale after an access change; the caller supplies the principal it authenticated. This replaces the verifier's "add to AnalysisRun or to the signature" choice with the signature. Checks, in order: run and conversation `metadata.state == .active`; `runState` in {preparing, authorized, generating, provisional} (cancelled, failed, refused, validated and unknown fail closed; F-166 says a late response cannot overwrite a cancelled run); conversation and consent identity (existing); `consent.owner == principal` (authority); `profile.id == conversation.profile`; `provider.id == profile.provider`; `profile.funding == request.funding`; credential owner equals the principal when the provider holds one; a non-local provider's `serviceID` is in `request.recipients`; then consent terms. A local provider adds no recipient rule: a recipient set is an upper bound on the consent, so extra recipients never widen disclosure.

Payer is not compared with the consent owner. F556 suggests checking a user-account payer against the consent owner, but the `service-models` spec says payer, recipient and authority stay independent, so that check is not adopted. The consent funding is still compared with the request funding.

`requireAuthorized` keeps one function but throws per axis: `scopeMismatch` for scope, `invalidValue("unconsented recipient")` and `invalidValue("unconsented funding")`. Alternative: new error cases. Rejected because `DomainValidationError` lives in Primitives, which another area owns, and the existing cases express these failures.

Recipient text is trimmed and rejected when blank (F533). Recipients stay case-sensitive because they are opaque identifiers; folding case could merge two distinct identities. Empty recipients remain valid for local routes.

### Context manifest (G-integration-a-2, F530, F552, F529, F553)

`SnapshotReference.domain` becomes `domains: Set<FinancialDomain>` (non-empty). `validate` requires `input.domains == resolved.disclosure.domains`, so the persisted manifest names exactly what the resolved disclosure covered. It requires `inputs.domains` ∪ `omittedDomains` == `request.scope.domains` (missing: `missingReference("context domain")`). Empty inputs are valid only if every request domain is omitted, which satisfies "reports each included and omitted domain" (F-161). The overlap of input domains and omitted domains is also rejected in `init` (F552); this is the cheap structural check. F552 is uncertain: write the init-overlap test first; it is expected red because init accepts the overlap today. If it is green, drop the init change and keep the validate check.

Cutoff (F530): every resolved snapshot's `definition.calculatedAt` MUST be at or before `manifest.cutoff`. Review follow-up: every resolved snapshot's `query.dates.cutoff` MUST also be at or before the UTC calendar day of `manifest.cutoff` plus one day. The slack covers every UTC offset, so the check invents no time zone and rejects only a snapshot that no zone could place before the cutoff. An exact mapping through a calendar and time zone is rejected because the run carries no time zone. Access revision on the manifest is a design extension and is not added.

F553: key the resolved inputs by `ScopedReference<CalculationSnapshot>` once, then look each input up. This is a refactor behind the existing tests plus the new coverage tests.

### Proposal and usage (F531, F554)

`AnalysisProposal.init` requires non-empty, distinct evidence and a compatible target and change. The matrix is: note any target; amount on event, budget, plan, recurrence; date on event, plan, recurrence; classification on event only; funding amount on funding target only; a category target accepts only a note. `validate(run:)` requires the same run ID and space, an active run, `runState == .validated`, and a domain of the target in the run scope. Target domains: event and category activity; budget budgets; plan plans; funding goals or plans; recurrence subscriptions or obligations. The matrix is the conservative reading of "versioned draft for an existing domain command"; the host flow revalidates every command anyway. Money sign and precision stay a command concern.

`UsageRecord.validate(run:)` requires run identity, space and `funding == run.request.funding`. Costs of different currencies are allowed: an estimate in USD and a settlement in EUR are legitimate. No checked token total is added; no code sums tokens.

### Scope text (F535, G-x-invariants-api-10)

`AnalysisScope.init` requires `includesPrivateDocuments` to imply `.attachments`. One new `internal` helper `IntegrationValidation.requireNonblank(_:field:maximumLength:)` trims and delegates to the existing `DomainText.label`, which already rejects control and format scalars. Default bound 256; cursors and provider references use 4,096 because they are opaque server tokens. It is used for the identifier, label, recipient, region, cursor and reference strings of the owned files. Values are stored trimmed.

### Automation (F536, F539, F538, F537)

`AutomationProfile.validate(action:)` requires `metadata.state == .active` first (as `ContextManifest` does; `hasFinancialEffect` would let an archived profile post). Under `completeDeterministic`, a non-write kind fails with `invalidState("posting policy needs a write action")` and a reviewed write with `invalidState("unattended reviewed write")`. The consent-for-draft/export part of F536 is not adopted: `ConsentScope` is AI-analysis consent, and these action kinds need not be AI-backed.

`ActionInvocation.requireCurrent(access:)` throws `conflict` on any difference, like `FeedCheckpoint.requireCurrent`.

`ReviewCheckpoint.init` rejects `.approved` with an empty map (`invalidState`). `requireCurrent(_ revisions: [EntityPointer: Revision])` requires an approved, active checkpoint and equal revisions for every expected key; a missing or changed one is `conflict`. Optional coverage of the binding's references is not added: the checkpoint holds no binding reference, and a caller with the binding can compare key sets.

`AutomationOutcome.validate(invocation:command:)` follows the verifier: `command.identity.operationID == invocation.operationID` (`conflict`); `.saved` needs `.committed`; draftCreated, empty, blocked, cancelled and deferred reject a committed result; partial, failed and unknown stay free, because a rejected or unresolved result can explain a failure.

### Connections (F566, F565, F545, G-integration-a-13, G-integration-a-14, F544)

`ExternalAccountBinding.requireUnique(_:)` is a static check over a binding set: active bindings only, keyed by `ExternalAccountIdentity`, duplicate fails with `duplicateIdentity`. The store boundary that applies it does not exist yet, so the check has no caller. Follow-up for the persistence area: call `requireUnique` with the current active bindings of the space when a binding is saved or restored; until then uniqueness is available and unit tested but not enforced at runtime. The cross-currency claim is unfounded because the identity has no currency.

`ProviderProfile` rejects a credential with `.localOnly` authentication (the local route already holds no credential). A remote route stays free of a mandatory credential because Apple-cloud and app-funded routes use no stored handle.

`SourceEligibility` region codes are trimmed, upper-cased and must be two ASCII letters; `supports` normalizes the caller code. No EU expansion is defined, so "EU" matches only "EU". Alternative: map `TargetMarket` to codes. Rejected as an invented convention.

`FeedScope.validate(capability:profile:region:)` checks connector equality, `source.connection == profile.id`, `profile.serviceID == capability.connectorID` (naming convention: the connector identifier is the service identifier of the connection) and `capability.supports(dataset, regionCode:)`. Failures are `scopeMismatch`.

G-integration-a-14 is uncertain. `docs/connectors/architecture.md` names only a connection generation. Decision: no new field; one connection generation covers scope changes, and a scope change (dataset or account added or removed, pause, unlink) bumps it. The record already compares that generation in `requireCurrent`. The test attempts the reproduction (a checkpoint of an older generation after a scope change) and is expected green; the fix is the docs sentence in `docs/architecture/integrations.md`.

`FeedProgress` rejects `.complete` with a staged-page cursor and `.staged` without a batch-start or staged-page cursor. A cursorless `.complete` stays valid for snapshot sources. `FeedCheckpoint.requireCurrent` also requires `metadata.state == .active`. A checkpoint advance method is not added: cursors are opaque, so monotonicity cannot be checked in Core, and no consumer exists.

### Identity and access (F811, F526, F525)

`InvitationTerms.init` requires `validity.expiresAt != nil`. No lifetime cap is added because no document gives one. `SpaceInvitation.validate(inviter:inviterGrant:accepting:accessRevision:at:)` requires `inviter.id == terms.inviter.id`, `inviterGrant.allows(.invite, ...)` at the instant and revision, `terms.permissions ⊆ inviterGrant.policy.permissions`, `accepting == recipientIdentity` when set, and `requireAcceptable(at:)`. F811 is test-only: the gate code is correct.

### Provider actions (F541, F559, F542, F543)

`ProviderActionTerms.init` calls `amount.requireEntryPrecision()` and applies per-kind rules: payment, transfer and exchange require amount and source account; `quoteExpiresAt` only on exchange; cardControl and cancellation forbid an amount. Dispute and mandate may carry an optional amount (a disputed amount, a mandate limit), which is a conservative reading of "as appropriate". The currency match against the source account cannot be checked here because only a reference is held. `ActionIntent.init` requires `quoteExpiresAt > metadata.createdAt`; `requireQuoteValid(at:)` throws `expired` at or after the expiry and `missingReference("provider quote")` when there is no quote.

`AuthorizationResult` requires a trimmed provider reference for `.confirmed` and `.pending` and rejects `.draft`. `.handedOff`, `.failed`, `.cancelled` and `.unknown` may have none, because the provider may not have answered. A transition check between successive results is not added: the type holds one result and no history, and no consumer exists. The recommendation for the Application layer is to reject a result that moves from a final state.

`ActionOutcomeEvidence.init` requires evidence when an accepted event is set (`missingReference("source evidence")`). `validate` also requires `result.metadata.state.hasFinancialEffect`. Event and amount matching against the intent needs both records and belongs to an application validator.

### Tests (F839, F811)

Add accepted-path and boundary tests for the records in the owned files: `SourceCapability.supports` truth table, `FeedCheckpoint.requireCurrent`, `SpaceInvitation`, `RoleGrant.allows` matrix, `GrantValidity` interval, `AutomationProfile` and `ActionOutcomeEvidence` accepted paths. Each test is written for a behavior fix above when one exists, so F839 adds only what is not covered by the fix tests: the `supports` truth table before the region change, and the role-grant matrix (F811).

## Risks / Trade-offs

- [Wider `validate` signatures break callers] → no caller exists outside tests; update the tests in the same commit.
- [Fail-closed run states may reject a flow that the Application wants for `.provisional`] → provisional is allowed; widen only with a documented reason.
- [Connector equals service identifier is a naming convention] → written in the spec and in `docs/architecture/integrations.md`.
- [Uncertain F552 and G-integration-a-14 may not reproduce] → the plan allows a test-only or docs-only result; evidence.md records the real outcome.

## Migration Plan

None. The app is unpublished; breaking changes edit every call site directly.

## Open Questions

None that block implementation. A provider-to-recipient mapping beyond `serviceID`, and a transition model for successive provider results, wait for their first consumer.
