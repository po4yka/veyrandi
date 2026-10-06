> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Integration model evidence

Scope: pure Core records and public validation only. No storage, credentials,
provider call, crypto protocol, CloudKit access, StoreKit verification, scheduling,
UI write, or external action is implemented. Records are immutable Hashable and
Sendable values; durable target types implement the DomainEntity marker. No
Codable or compatibility decoder is added.

## Inventory

| Boundary | Public records and values |
| --- | --- |
| Identity and access | LocalIdentity, SpaceMember, SpaceInvitation, RoleGrant, AccessRevision, GrantValidity, typed permission/membership/invitation state |
| Encrypted sync shape | DeviceAuthorization, SpaceKeyEpoch, KeyGrant, EncryptedEnvelope, RecoveryDescriptor, ReplicaCheckpoint, SyncConflict, protected bytes and opaque envelope descriptors |
| Connections | ProviderProfile, CredentialReference, SourceCapability, SourceEligibility, ExternalAccountIdentity, ExternalAccountBinding, FeedScope, FeedProgress, FeedCheckpoint |
| Provider actions | ActionIntent, ProviderActionTerms, AuthorizationResult, ActionOutcomeEvidence, explicit external action states |
| AI | AIProfile, ModelCapability, ServicePayer, AnalysisScope, ConsentScope, AIConversation, AnalysisRun, ContextManifest, ResolvedContextInput, SnapshotReference, AnalysisProposal, ProposalTerms, UsageRecord, UsageAmounts |
| Statistics | ComparisonProfile, ComparisonDefinition, StatisticalObservation, StatisticalProvenance, FormulaInput, FormulaValue, SavedFact, FactResult |
| Automation | ActionDefinition, AutomationProfile, ActionBinding, ActionInvocation, ReviewCheckpoint, AutomationOutcome, localized labels and explicit posting policy |
| Experience | AppSettings, PersonSettings, PrivacyPreferences, PresentationPreferences, DashboardLayout, DashboardBlock, EntitlementEvidence, ReminderDefinition, ReminderDelivery |
| Export and restore | ExportJob, ExportDefinition, CoverageManifest, EncryptedArchiveDescriptor, RestoreSelection, RestoreReview, explicit format/destination/purpose/outcome |

CalculationSnapshot belongs to the Life slice; Space and the shared primitives
belong to the parent. ServicePayer is distinct from planning FundingSource.
CredentialReference exposes a device handle only. ProtectedPayload describes
opaque wrapped/ciphertext bytes and a public format ID; checks establish shape,
not encryption authenticity. RoleGrant requires the supplied current member record. KeyGrant requires the
supplied current device or member record and checks local revocation, lifecycle,
identity, scope, epoch, and access generation. These values do not prove remote
rights or cryptographic authenticity. The caller must supply current records.

## Observed TDD cycles

Each selected-package test used symlinks to the actual current production files
and actual tests, without copied implementations or placeholder dependency types.
The scratch manifest defines only VeyrandiCore and its test target. The first
cycles selected primitives and the owned family; later cycles selected all Core
Domain files. It exists under ignored .local-output/integration-domain-tests.

Common command:

```sh
swift test --package-path .local-output/integration-domain-tests \
  --scratch-path .local-output/integration-swift-selected --filter <suite>
```

| Test/suite | Assertion red | Minimal fix and observed green | Logs in .local-output/ |
| --- | --- | --- | --- |
| expiredRoleGrant / IdentityAccessTests | Active current-generation grant still allowed create at its expiry | Check GrantValidity before returning allowed; 1 test passed | integration-access-red.log, integration-access-green.log |
| incompleteFinalCursor / ConnectionRecordsTests | Staged page accepted finalCursor and threw no error | Reject finalCursor until complete source acceptance; 1 test passed | integration-feed-red.log, integration-feed-green.log |
| widenedPeriod / AnalysisScopeTests | Request outside the selected financial period threw no error | Compare bounded periods; an unbounded request cannot fit bounded consent; 1 test passed | integration-consent-red.log, integration-consent-green.log |
| consentIdentity / AnalysisRecordsTests | Another consent ID with the same scope passed a run's recorded conversation | Require conversation's exact consent ID; 1 test passed | integration-run-red.log, integration-run-green.log |
| proposalEvidenceScope / AnalysisRecordsTests | Foreign-space evidence passed proposal construction | Validate every typed evidence reference against proposal space; 2 tests passed | integration-proposal-red.log, integration-proposal-green.log |
| credentialService / ConnectionRecordsTests | A source-b profile accepted the opaque handle scoped to source-a | Require matching stable service identity; 2 tests passed | integration-credential-red.log, integration-credential-green.log |

| newSpaceRestore / ServiceOutcomeTests | Valid source references failed with scopeMismatch when restoring into a new space | Require explicit source-to-destination mapping, preserve typed source references, and validate mapping against the selected archive; 7 tests passed | integration-restore-red.log, integration-restore-green.log |
| nonfiniteIssuance / IdentityAccessTests | Infinite issuedAt with no expiry threw no error | Require finite issuance and finite optional expiry; 2 tests passed | integration-validity-red.log, integration-validity-green.log |
| revokedMember, nonfiniteCheck / IdentityAccessTests | Current revoked member still allowed read; infinite check instant passed open-ended validity | Require actual member identity/scope and active lifecycle/membership, and a finite check instant; 4 tests passed | integration-revocation-red.log, integration-revocation-green.log |
| keyEpoch / SecurityRecordsTests | Matching revoked device still passed key grant validation | Require actual recipient identity/scope, active member/device lifecycle, device generation, and current active epoch; 6 tests across security/consent passed | integration-key-recipient-red.log, integration-key-recipient-green.log |

| resolvedSnapshotPeriod / AnalysisRecordsTests | An all-history resolved snapshot passed bounded context by declaring the authorized period | Bind trusted field/document disclosure to actual query period and input references, then require containment in run scope; 11 tests passed across analysis/outcomes | integration-resolved-context-red.log, integration-resolved-context-green.log |
| excludedRestore / ServiceOutcomeTests | Restore selected a record explicitly excluded from the archive | Reject excluded references and require explicit typed family coverage; document/draft target flags remain required; 11 tests passed across analysis/outcomes | integration-resolved-context-red.log, integration-resolved-context-green.log |

Initial attempts blocked by incomplete concurrent dependencies (Currency,
LedgerEvent, DomainEntity or GregorianDay) are compilation failures only. They
are not recorded as red behavior evidence. The red logs above are reruns after
dependencies were complete and contain assertion failures after successful builds.

## Additional scenario coverage

SecurityRecordsTests rejects empty protected bytes and cross-space epoch links,
and checks the exact current key epoch/access generation. ServiceOutcomeTests
rejects negative usage, saved automation without a command result, unattended
reviewed-write actions, confirmed ledger linkage from an unknown provider outcome,
foreign excluded export references, and precise claims from unknown statistics.
Restore selection maps source spaces explicitly to the destination; archive ID,
source coverage and new-space identity are checked. Finite-instant tests cover
model observation, context cutoff, statistical publication/observation, quote
expiry, archive creation and reminder delivery. Member key grants reject current
revocation and an unrelated member record.
Resolved context checks exact typed snapshot identity/revision, effective snapshot
lifecycle, actual query period, input/selection spaces, and caller-supplied trusted
field/document classification. Attachment targets conservatively require private
document permission and the attachment domain. Tests reject all-history inputs
under period consent, stale revisions, missing identities, trashed snapshots, and
private fields or attachment references outside approved scope. Classification
of additional fields is an explicit trusted-caller obligation; no sensitivity is
inferred from arbitrary field labels. Restore tests also reject wrong families,
excluded records and drafts/documents without their coverage flags. Unknown target
types have no family coverage in the closed current-model mapping.

Unknown usage remains absent rather than zero. These checks use synthetic values;
they do not establish a live integration or crypto guarantee.

## Focused validation

The final full-module focused run used the repository package and compiled all
current Core production and test sources. This command passed 26 tests in 6
owned suites with warnings treated as errors:

```sh
swift test --scratch-path .local-output/integration-swift \
  --filter 'IdentityAccessTests|ConnectionRecordsTests|AnalysisScopeTests|AnalysisRecordsTests|SecurityRecordsTests|ServiceOutcomeTests' \
  -Xswiftc -warnings-as-errors
```

Log: .local-output/integration-full-module-final.log.

Formatting used xcrun swift-format format --in-place --recursive on the owned
source and test directories. Targeted SwiftLint used --strict
--use-script-input-files with 15 owned source paths and 6 owned test paths. It
passed with zero violations in 21 files. Log:
.local-output/integration-lint-final.log.

Earlier directory-based lint expanded the configured repository inventory and
found concurrent worker style issues. Selected-package builds with missing
concurrent dependencies and one misplaced creation-instant check failed to
compile; these attempts do not count as behavioral red or passing gates. Both
were corrected before the runs above.

The parent owns combined repository and Simulator completion gates. This focused
result does not claim storage durability, provider availability, remote
permission enforcement, cryptographic verification, or notification delivery.
