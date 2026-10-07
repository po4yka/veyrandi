# Tasks

Groups follow the issue order of `integration-a.json`. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-integration-a` worktree. Task 20.2 creates the text helper that groups 13 and 19 reuse, so write the group 13, 19 and 20 tests together and see them red first. Groups 3, 4 and 13 change `AnalysisRun.validate`, `ConsentScope.requireAuthorized` and `AnalysisScope`; update the existing tests that call them in the same task. Focused tests use `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter '<Suite>'`.

## 1. F566 Duplicate external account binding

- [x] 1.1 Add tests in `Tests/VeyrandiCoreTests/Integration/ConnectionRecordsTests.swift`: two active bindings with the same `ExternalAccountIdentity` and different accounts fail `requireUnique` with `duplicateIdentity`; a trashed twin and an archived twin pass; different account IDs for one connector pass. Red: the API does not exist, so write the call and see the compile failure, then stub nothing.
- [x] 1.2 Add `ExternalAccountBinding.requireUnique(_:)` in `AccountBinding.swift`. Check: focused `ConnectionRecordsTests` pass.

## 2. F527 Run lifecycle and run state

- [x] 2.1 Add tests in `AnalysisRecordsTests.swift`: an archived or trashed run, an archived or trashed conversation, and each run state cancelled, failed, refused, validated and unknown fail with `invalidState`; preparing, authorized, generating and provisional pass. Red: the cancelled run validates today.
- [x] 2.2 Add the lifecycle and run-state checks to `AnalysisRun.validate`. Check: focused `AnalysisRecordsTests` pass.

## 3. F550 AI profile, provider and funding binding

- [x] 3.1 Add tests in `AnalysisRecordsTests.swift`: a profile funded by a user account with an application-funded request fails; a profile ID different from the conversation profile fails; a provider different from the profile provider fails; a provider-hosted route with empty recipients, or without its `serviceID` in the recipients, fails; a local route with empty recipients passes. Red.
- [x] 3.2 Replace the `AnalysisRun.validate` parameters with `validate(_ records: RunAuthorizationRecords, principal:, at:)`, where `RunAuthorizationRecords` groups the consent, conversation, AI profile and provider profile as in design.md, and update the existing tests that call it. Check: focused `AnalysisRecordsTests` and `AnalysisScopeTests` pass.

## 4. F752 Acting principal

- [x] 4.1 Add tests in `AnalysisRecordsTests.swift`: a consent owned by another identity fails; an equal principal passes; a provider credential owned by another identity fails; a user-account payer different from the consent owner still passes (payer and authority stay independent). Red.
- [x] 4.2 Add the `principal` parameter to `AnalysisRun.validate` with the owner and credential-owner checks. Device and settings owner fields are in integration-b files and stay unchanged. Check: focused `AnalysisRecordsTests` pass.

## 5. G-integration-a-2 Manifest names the disclosed domains

- [x] 5.1 Add tests in `AnalysisRecordsTests.swift`: a snapshot disclosing activity and attachments with an input that lists only activity fails with `scopeMismatch`; an input that lists both passes; an empty `domains` set fails at construction. Red: `domains` does not exist, so the first red is the compile failure; record the old behavior (a single-domain input validates) from the unchanged code.
- [x] 5.2 Replace `SnapshotReference.domain` with `domains` and require equality with the resolved disclosure domains in `ContextManifest.validate`; update every test call site. Check: focused `AnalysisRecordsTests` pass.

## 6. F530 Manifest cutoff

- [x] 6.1 Add tests in `AnalysisRecordsTests.swift`: a cutoff earlier than a snapshot's `calculatedAt` fails with `invalidState`; a cutoff equal to it passes. Existing tests that use `Date()` must build the snapshot with an explicit `calculatedAt` earlier than the cutoff. Red.
- [x] 6.2 Compare each resolved snapshot's `definition.calculatedAt` with `cutoff` in `ContextManifest.validate`. Review follow-up: also reject a snapshot whose `query.dates.cutoff` is later than the UTC day of `cutoff` plus one day (test `manifestFinancialCutoff`). Check: focused `AnalysisRecordsTests` pass.

## 7. F552 Manifest overlap in init (uncertain)

- [x] 7.1 Add a test in `AnalysisRecordsTests.swift`: an input for activity plus `omittedDomains: [.activity]` fails at `ContextManifest.init` with `scopeMismatch`. Run it against the unchanged code first. If it is green, record that in evidence.md and skip 7.2.
- [x] 7.2 Only if 7.1 is red: reject the overlap in `ContextManifest.init`. Check: focused `AnalysisRecordsTests` pass.

## 8. F529 Manifest domain coverage

- [x] 8.1 Add tests in `AnalysisRecordsTests.swift`: a request over activity and budgets with a manifest covering only activity fails with `missingReference("context domain")`; adding budgets to `omittedDomains` passes; no inputs with every domain omitted passes; no inputs and no omission fails. Red: the empty manifest validates today.
- [x] 8.2 Require input domains ∪ omitted domains == request scope domains in `ContextManifest.validate`. Check: focused `AnalysisRecordsTests` pass. Update the manifest paragraph of `docs/architecture/ai-and-insights.md`.

## 9. F553 Manifest lookup cost

- [x] 9.1 TDD is not applicable: a refactor with no behavior change. Run focused `AnalysisRecordsTests` before the change and record the count.
- [x] 9.2 Build a dictionary of resolved inputs by scoped snapshot reference once in `ContextManifest.validate`. Check: focused `AnalysisRecordsTests` pass with the same count.

## 10. F531 Proposal consistency and run link

- [x] 10.1 Add tests in `AnalysisProposalTests.swift`: classification on a category target, a funding amount on an event target, empty evidence and duplicate evidence fail at construction; the compatible pairs from design.md pass; `validate(run:)` fails for a generating run, a different run ID, an inactive run and a scope without a target domain, and passes for a validated run. Red.
- [x] 10.2 Add the compatibility check, the evidence rules and `validate(run:)` to `AnalysisProposal`; update the existing proposal test to include evidence. Check: focused `AnalysisRecordsTests` pass. Update the proposal paragraph of `docs/architecture/ai-and-insights.md`.

## 11. F554 Usage funding

- [x] 11.1 Add tests in `ServiceOutcomeTests.swift`: a user-account usage record against an application-funded run fails; equal funding passes; another run ID fails; cost currencies EUR and USD in one `UsageAmounts` stay valid. Red.
- [x] 11.2 Add `UsageRecord.validate(run:)`. Check: focused `ServiceOutcomeTests` pass.

## 12. F535 Private documents need attachments

- [x] 12.1 Add a test in `AnalysisScopeTests.swift`: `includesPrivateDocuments: true` without `.attachments` fails with `invalidValue`; with `.attachments` it passes. Red.
- [x] 12.2 Add the check to `AnalysisScope.init` and fix the existing test that builds a private scope without attachments. Check: focused `AnalysisScopeTests` and `AnalysisRecordsTests` pass.

## 13. F533 Recipient normalization

- [x] 13.1 Add tests in `AnalysisScopeTests.swift`: recipients "  " and one with a control character fail in `ConsentTerms` and `AnalysisRequest`; " provider " is stored as "provider" and matches consent "provider"; "Provider" does not match "provider". Red.
- [x] 13.2 Use `IntegrationValidation.requireNonblank` (task 20.2) for recipients, `modelID` and language codes in `AnalysisScope.swift`. Check: focused `AnalysisScopeTests` pass.

## 14. F556 Consent failure axes

- [x] 14.1 Add tests in `AnalysisScopeTests.swift`: scope outside consent throws `scopeMismatch`; an unlisted recipient throws `invalidValue("unconsented recipient")`; other funding throws `invalidValue("unconsented funding")`; revoked and expired consents still fail first. Red: all three collapse to `scopeMismatch`.
- [x] 14.2 Split the guard in `ConsentScope.requireAuthorized`. Check: focused `AnalysisScopeTests` pass.

## 15. F536 Automation profile authority

- [x] 15.1 Add tests in `ServiceOutcomeTests.swift`: archived and trashed profiles fail for both posting policies; an active unattended profile accepts a deterministic write; a query under unattended posting and a reviewed write fail with different messages. Red.
- [x] 15.2 Add the state check and the two messages to `AutomationProfile.validate`. Check: focused `ServiceOutcomeTests` pass. Update the unattended-posting paragraph of `docs/automation/action-contracts.md`.

## 16. F539 Invocation access currency

- [x] 16.1 Add tests in `ServiceOutcomeTests.swift`: `requireCurrent(access:)` throws `conflict` for a newer generation and for another space, and passes for an equal revision. Red: compile failure.
- [x] 16.2 Add `ActionInvocation.requireCurrent(access:)`. Check: focused `ServiceOutcomeTests` pass.

## 17. F538 Review checkpoint

- [x] 17.1 Add tests in `ServiceOutcomeTests.swift`: approved with an empty map fails; needsReview with an empty map passes; `requireCurrent` fails with `conflict` for a changed and a missing revision and with `invalidState` for a rejected, invalidated or archived checkpoint; it passes when all revisions match. Red.
- [x] 17.2 Add the approval rule and `requireCurrent` to `ReviewCheckpoint`. Check: focused `ServiceOutcomeTests` pass. Update the review paragraph of `docs/automation/action-contracts.md`.

## 18. F537 Automation outcome consistency

- [x] 18.1 Add tests in `ServiceOutcomeTests.swift`: a saved outcome with a rejected command, an unresolved command and a command of another operation fails; a saved outcome with the committed command of the same operation passes; a blocked outcome with a committed command fails; partial, failed and unknown outcomes accept a rejected command. Red.
- [x] 18.2 Add `AutomationOutcome.validate(invocation:command:)`. Check: focused `ServiceOutcomeTests` pass.

## 19. F565 Provider authentication and route

- [x] 19.1 Add tests in `ConnectionRecordsTests.swift`: a direct and a provider-hosted route with a `.localOnly` credential fail with `invalidValue`; a direct route with a native OAuth credential and a provider-hosted route with no credential pass. Red.
- [x] 19.2 Reject a `.localOnly` credential in `ProviderProfile.init`. Check: focused `ConnectionRecordsTests` pass.

## 20. G-x-invariants-api-10 Blank identifiers

- [x] 20.1 Add tests: whitespace-only values fail in `ProviderProfile` (service, label), `CredentialReference`, `SourceCapability` (connector, contract revision), `ExternalAccountIdentity`, `FeedProgress` cursors, `ActionDefinition.stableID`, `LocalizedLabel`, and `AuthorizationResult.providerReference`; " service " is stored as "service"; a zero-width character fails. Red.
- [x] 20.2 Add `IntegrationValidation.requireNonblank` over `DomainText.label` and use it in the owned records except those handled by their own groups. Check: focused `ConnectionRecordsTests`, `ServiceOutcomeTests` and `AnalysisScopeTests` pass. Records in integration-b files are not changed here.

## 21. F545 Source region codes

- [x] 21.1 Add tests in `ConnectionRecordsTests.swift`: a `supports` truth table over availability (supported, conditional, unavailable, disabled), operator backend, dataset and region; " us " matches "US"; eligibility with " ", "USA" or "1A" fails; "EU" does not support "DE". Red for the region cases.
- [x] 21.2 Normalize region codes in `SourceEligibility.init` and `SourceCapability.supports`. Check: focused `ConnectionRecordsTests` pass.

## 22. F839 Missing accepted-path tests

- [x] 22.1 Add accepted-path and boundary tests in the owned test files for `FeedCheckpoint.requireCurrent` (match, mismatch), `AutomationProfile` (active deterministic write accepted) and `ActionOutcomeEvidence` (confirmed result with evidence accepted). The `supports` table is task 21.1 and the invitation tests are groups 27 and 28. Records of integration-b stay with that change. No fix task: this is a test-gap issue.

## 23. G-integration-a-13 Feed scope against capability

- [x] 23.1 Add tests in `ConnectionRecordsTests.swift`: a scope with another connector, another connection ID, a profile service different from the connector, an unsupported dataset or an unsupported region fails `validate` with `scopeMismatch`; a matching scope passes. Red: compile failure.
- [x] 23.2 Add `FeedScope.validate(capability:profile:region:)`. Check: focused `ConnectionRecordsTests` pass. Add the naming convention (connector identifier equals the service identifier) to `docs/architecture/integrations.md`.

## 24. G-integration-a-14 Scope generation (uncertain)

- [x] 24.1 (not reproduced: green on unchanged code) Add a test in `ConnectionRecordsTests.swift`: a checkpoint recorded at generation 1 fails `requireCurrent` at generation 2 after a scope change, and passes at generation 1. Run it against the unchanged code; it is expected green, so no code fix follows. Record the result in evidence.md.
- [x] 24.2 Add to `docs/architecture/integrations.md`: one connection generation covers scope changes, and a scope change, pause or unlink bumps it. Check: `git diff --check`. If 24.1 is red, stop and re-plan with the design decision.

## 25. F544 Feed progress and checkpoint state

- [x] 25.1 Add tests in `ConnectionRecordsTests.swift`: complete with a staged-page cursor fails with `invalidState`; staged with no cursor fails; staged with a batch-start cursor passes; complete without cursors passes; a trashed or archived checkpoint fails `requireCurrent`. Red.
- [x] 25.2 Add the cursor rules to `FeedProgress.init` and the active-state check to `FeedCheckpoint.requireCurrent`. Check: focused `ConnectionRecordsTests` pass.

## 26. F811 Role grant and grant interval tests

- [x] 26.1 Add tests in `IdentityAccessTests.swift`: an `allows` matrix over a missing permission, a suspended member, another member ID, another space, an archived or trashed member, an archived or trashed grant, a revision mismatch, an instant before `issuedAt`, at `expiresAt` and before it; a `GrantValidity` with `expiresAt` equal to or before `issuedAt` fails. Test-only: the gate code is correct, so no red is expected.

## 27. F526 Invitation expiry

- [x] 27.1 Add tests in `IdentityAccessTests.swift`: `InvitationTerms` without `expiresAt` fails with `invalidValue`; with an expiry it passes; an expired invitation fails `requireAcceptable` with `expired`; accepted, revoked and trashed invitations fail with `invalidState`. Red for the open-ended case.
- [x] 27.2 Require `expiresAt` in `InvitationTerms.init`. Check: focused `IdentityAccessTests` pass. Update the invitation paragraph of `docs/architecture/security-and-recovery.md`.

## 28. F525 Invitation authority

- [x] 28.1 Add tests in `IdentityAccessTests.swift`: `validate` fails when the inviter lacks `.invite`, when requested permissions exceed the inviter grant, when the inviter is revoked, when the access revision is stale, and with `scopeMismatch` when another identity accepts a named recipient; it passes for an open invitation accepted by anyone and for the named recipient. Red: compile failure.
- [x] 28.2 Add `SpaceInvitation.validate(inviter:inviterGrant:accepting:accessRevision:at:)`. Check: focused `IdentityAccessTests` pass.

## 29. F541 Quote expiry

- [x] 29.1 Add tests in `ProviderActionTests.swift`: an exchange intent whose quote expiry is not later than `metadata.createdAt` fails; `requireQuoteValid(at:)` fails with `expired` at the expiry, passes one second before, and fails with `missingReference` without a quote. Red: compile failure for the check.
- [x] 29.2 Add the creation check to `ActionIntent.init` and `requireQuoteValid(at:)`. Check: focused `ProviderActionTests` pass.

## 30. F559 Provider action terms

- [x] 30.1 Add tests in `ProviderActionTests.swift`: 10.005 USD fails with `precisionLoss`; payment, transfer and exchange without an amount or a source account fail; a quote expiry on a payment and an amount on a card control or a cancellation fail with `invalidValue`; a dispute and a mandate accept an optional amount; a complete exchange with a quote passes. Red.
- [x] 30.2 Add the precision and per-kind rules to `ProviderActionTerms.init`. Check: focused `ProviderActionTests` pass.

## 31. F542 Authorization result reference

- [x] 31.1 Add tests in `ProviderActionTests.swift`: confirmed and pending results without a reference or with a blank reference fail; a draft result fails; handed-off, failed, cancelled and unknown results without a reference pass; confirmed with " ref-1 " stores "ref-1". Red.
- [x] 31.2 Add the reference and state rules to `AuthorizationResult.init`. Check: focused `ProviderActionTests` pass. Update the provider-reference sentence of `docs/architecture/integrations.md`.

## 32. F543 Provider outcome evidence

- [x] 32.1 Add tests in `ProviderActionTests.swift`: an accepted event without evidence fails at construction with `missingReference`; a trashed confirmed result fails `validate` with `invalidState`; an active confirmed result with evidence passes. Update the existing confirmation test, which builds an accepted event without evidence. Red.
- [x] 32.2 Add the evidence rule to `ActionOutcomeEvidence.init` and the lifecycle rule to `validate`. Check: focused `ProviderActionTests` pass.

## 33. Final checks

- [x] 33.1 Run the full tests: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`. All pass.
- [x] 33.2 Format changed Swift files with `xcrun swift-format format -i <files>`, then run `./tools/lint.sh`. No finding.
- [x] 33.3 Run `./tools/openspec.sh validate fix-review-integration-a --strict --no-interactive`. Valid.
- [x] 33.4 Search the changed files for placeholder notes, skipped or focused tests and stub branches; none remain. Complete evidence.md with the real commands and red and green results.
