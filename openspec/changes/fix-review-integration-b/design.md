# Design

## Context

See proposal.md for motivation. The review file `integration-b.json` holds 39 findings: 33 confirmed and 6 uncertain (F592, F579, F583, G-integration-b-4, G-integration-b-5, G-integration-b-3). Each confirmed behavior fix starts from a failing public-boundary test. Each uncertain finding starts from a test and keeps its fix only if the test is red; where no behavior can be red, the finding is closed by a documented decision and the task says so. Pure Core code only: no store, network, UI or concurrency change; all types stay immutable and `Sendable`. Pre-release policy applies: initializers and fields change directly, with no migration, legacy decoder or compatibility shim, and every call site changes in the same commit.

Public test boundaries:
- Evidence matching: `EvidenceMatchingEngine.candidates` and `EvidenceIdentityGroup` in `Tests/VeyrandiCoreTests/Analytics/EvidenceMatchingTests.swift`.
- Experience: `CalendarPreferences`, `DashboardLayout`, `AppSettings`, `PersonSettings`, `EntitlementEvidence` in `Tests/VeyrandiCoreTests/Integration/ExperienceRecordsTests.swift`.
- Record families: `RestoreReview.validate(archive:)` and a source scan in `Tests/VeyrandiCoreTests/Integration/RecordFamilyCoverageTests.swift`.
- Reminders: `ReminderDefinition`, `ReminderDelivery`, `ReminderDeliveryState` in `Tests/VeyrandiCoreTests/Integration/ReminderRecordsTests.swift`.
- Resolved context: `ResolvedContextInput` in `Tests/VeyrandiCoreTests/Integration/AnalysisRecordsTests.swift`.
- Security: `ProtectedPayload`, `SpaceKeyEpoch`, `KeyGrant`, `EncryptedEnvelope` in `Tests/VeyrandiCoreTests/Integration/SecurityRecordsTests.swift`.
- Statistics: `StatisticalObservation`, `SavedFact` in `Tests/VeyrandiCoreTests/Analytics/StatisticalComparisonTests.swift` and a new `Tests/VeyrandiCoreTests/Integration/StatisticsRecordsTests.swift`.
- Transfers: `CoverageManifest`, `ExportDefinition`, `ExportJob`, `EncryptedArchiveDescriptor`, `RestoreSelection`, `RestoreReview` in `Tests/VeyrandiCoreTests/Integration/TransferRecordsTests.swift` and `ServiceOutcomeTests.swift`.

When docs do not settle a rule, the conservative option wins: fail closed or report a gap; never invent money.

## Goals / Non-Goals

- Goal: every record in the owned files rejects the inconsistent states in the findings at construction or in its named check, and evidence matching proposes a candidate for every unreviewed pair of live observations that share amount and date.
- Goal: no stored type or setting without a reader (`TargetMarket`, random block ids, the duplicate archive format).
- Non-goal: the restore executor, the settings feature, saved facts, a reminder scheduler and the key rotation protocol. They do not exist in Sources; this change adds the pure checks they will call. Per-reference restore revisions, an overwrite set, a restore preview and restore authority (G-integration-b-3), the missing settings fields (region, palette, entry mode, haptics, notifications; G-integration-b-10), the saved fact owner (G-integration-b-5), the reminder opt-in storage and a destination rule for full backups (F582) wait for those features.
- Non-goal: a sync or archive rule for `ConsentScope` and `EntitlementEvidence`. They stay in the settings and analysis families as today.

## Decisions

### Evidence matching (groups 1 to 10)

- Pair review key (F568, F122): each evidence item gets a review key, which is its stable identity when it has one and its own id otherwise. A decision suppresses the unordered pairs of review keys inside the decision. A candidate is skipped only when its pair of review keys is suppressed. This fixes the flat set (F568) and the provider refresh (F122) with one structure. Correction-linked evidence keeps its current rule: its review key forms no candidate at all, because a user correction must not be overwritten; this is the existing tested rule and stays. Broad silencing is kept on purpose: a correction records the user's final word on the identity, so any candidate that involves a correction-linked key is dropped, not only the pair with the link target. Narrowing it to one pair would let a duplicate suggestion return for the same corrected item.
- Eligibility (F572): candidates use evidence with `hasFinancialEffect` and a status that is not removed or reversed. Removed and reversed observations stay in identity groups so the lifecycle remains visible. A reversed observation no longer states a live financial claim, so it is not paired; this is the conservative reading and the spec says so.
- Group order (F573): sort by observation instant, then `externalRevision` (nil first, compared as text), then id string. `externalRevision` is a provider string with no documented order, so it only breaks ties between equal instants.
- Conflict flag (F571): include differing financial dates. The flag stays a raw data-state flag; decisions do not clear it. Clearing needs a per-group resolution record, which no document defines, and showing a stale flag is the safe failure.
- Buckets (F575, F569): compute one fingerprint per evidence item, then make two bucket maps: by review identity and by amount and date. For each item in sorted order, the candidate partners are the later items from its two buckets, sorted and de-duplicated. The 4096 row cap and the candidate cap stay. The merchant is not in the bucket key; it only picks the basis. Different non-empty labels still give a candidate with the amount and date basis, because candidates are review suggestions and a label can be written differently by two providers; a reviewer can separate them with a decision.
- Not fingerprintable (F570): the result gains `notFingerprintable`, the sorted references of live evidence with no non-zero amount or no financial date. Evidence with a stable identity but no fingerprint can still form identity candidates, and is still listed.
- Decision consistency (F574): validated in the engine, not in `MatchDecision`, because `MatchDecision` belongs to the ledger-models area. Rules: separate needs two or more evidence items; one evidence item cannot be matched to two events; a pair cannot be both separated and matched. Conflicts throw `conflict`; a short separate decision throws `invalidValue`.
- Test gap (F608): add boundary tests for `EvidenceIdentityGroup.requiresReview`, `EvidenceMatchingRecords` defaults, `EvidenceMatchingResult.records` and the candidate basis values.
- Order: groups 1 to 9 edit `EvidenceMatchingEngine.swift` and its result type. Implement 1, 2, 4 and 3 (one pair-key change), 7, 5, 6, 8, 9 in this order, then 10.

### Experience records (groups 11 to 16)

- `TargetMarket` (G-10) has no reader and its docs row only repeats the type list, so it is deleted. The missing settings fields are not added now: DESIGN.md names them, but no feature, product decision or data model row says where default account and region live, and an unread field is the dead code this finding removes. The tasks add validator tests for the existing records.
- Weekday numbering (F696): `CalendarPreferences.firstWeekday` is an ISO weekday, Monday 1 to Sunday 7, default 1. `foundationFirstWeekday` converts with `iso % 7 + 1` and is the only conversion. `docs/financial-engines.md` already fixes ISO weekdays for recurrence, so this follows the documented convention.
- Time zone (F590): one helper `IntegrationValidation.requireTimeZone` checks `TimeZone.knownTimeZoneIdentifiers`. `CalendarPreferences` and `ReminderSchedule` both call it. The default argument `TimeZone.current.identifier` stays; a device whose current identifier is not in the known list now fails loudly instead of storing an ambiguous value.
- Local settings (F592, uncertain): no behavior can be red, because no rule says these records carry revisions. Decision: they are local singletons without `RecordMetadata`, not synced and not versioned. Entitlement evidence is re-read from the store. `docs/data-model.md` says so. The `.settings` family keeps them; a restore keeps its current definition until the restore executor is designed.
- Dashboard kinds (F591): the enum follows the DESIGN.md table (cash flow, accounts, upcoming payments, categories, context, insights, capital, plans) plus the optional budget, subscriptions, goals and debt blocks that the design text names. `activity`, `facts` and `analysis` are removed: activity is the cash flow block, facts are insights, and analysis has no block.
- Dashboard layout (F607): blocks are identified by kind, so `DashboardBlock.id` is removed and duplicate kinds throw `duplicateIdentity`. Empty and all-hidden layouts stay valid because DESIGN.md defines a state for a dashboard with every block hidden. A kind with no id also removes the random default id.

### Record families (groups 17 and 18)

- Guard (F604): a source scan test reads every `*.swift` file under `Sources/VeyrandiCore` and collects type names that declare `DomainEntity`. It then reads `RecordFamilyCoverage.swift` and counts `isTarget(Name.self)` per name. Each entity name must occur exactly once. A test-local allow list is empty. The scan uses `#filePath` to find the package root. The test is a guard and passes today; the red check is a temporary removal of one entry, recorded in evidence.md.
- Non-restorable set (F579, uncertain): the test is red today, because a device authorization pointer validates when the access family is in the manifest. Decision: a second list `isNonRestorableTarget` holds `DeviceAuthorization`, `ReplicaCheckpoint`, `SyncConflict`, `KeyGrant`, `EncryptedEnvelope`, `FeedCheckpoint`, `ProviderProfile` and `StatisticalObservation`, and no family contains them. Restore review then rejects them with `scopeMismatch`, the same error as an unknown target. `SpaceKeyEpoch`, `RecoveryDescriptor`, `LocalIdentity`, `SpaceMember`, `RoleGrant`, `SpaceInvitation` and `Space` stay in the access family: they are user-held access records, not device or credential state. The family order test and F604 count both lists.

### Reminders (groups 19 to 21)

- Topic (G-6): `ReminderTopic` has obligation, subscription, plan and warranty. Allowed targets: obligation takes `Obligation` and `Occurrence`; subscription takes `Subscription` and `SubscriptionTerms`; plan takes `PlannedSpending`, `Milestone` and `PaymentStage`; warranty takes `OwnedItem` and `WarrantyTerms`. The pairing table lives on the topic. The per-topic opt-in value belongs to the settings feature and is not stored here. Daily logging reminders have no target and are out of scope until that feature exists.
- Delivery check (F593): `ReminderDelivery.validate(definition:)` requires the same definition id and space, an enabled definition unless the state is blocked, and, for a `.day` schedule, the scheduled day and time. A recurrence schedule cannot be checked without expanding the rule, so only the id and space are checked for it. `ReminderDeliveryState.canTransition(to:)` holds the table from the spec, and `ReminderDelivery.advancing(to:deliveredAt:)` returns the new record or throws `invalidState`.
- Occurrence (F605): `ReminderOccurrence` holds a `FinancialDate` and a `ReminderTimeOfDay` (hour 0 to 23, minute 0 to 59). `ReminderSchedule.day` takes a time of day. `ReminderDelivery` stores the occurrence; `occurrenceKey` is the definition id with the occurrence, and callers use it to deduplicate. The fire instant is computed by a later scheduler from the date, time and time zone, so DST rules stay in one place.

### Resolved context (groups 22 and 23)

- Space (F578): every reference must have the snapshot space. This is stricter than the old rule and matches the computed `actualBasis`, which already names only the snapshot space. The listed disclosure spaces still may hold more spaces; only references are restricted.
- Period (F577): with a disclosure period, each retained input that has dates must have its selected-basis date and its financial date inside the period, using `CalculationDateValidation.selectedDate`. Inputs without dates are not checked, because no date can be compared and the calculation already reports `missingDate`. The check does not depend on the query period, so a snapshot cannot widen consent through its own query.

### Security records (groups 24 to 29)

- Payload privacy (F585): `ProtectedPayload` implements `CustomStringConvertible`, `CustomDebugStringConvertible` and `CustomReflectable` with only the format id and the byte count. `Hashable` and `Equatable` are unchanged.
- Epoch states (F586): `KeyEpochState` gains `pending`. `SpaceKeyEpoch.validate(epochs:)` is a static collection check. A pending epoch cannot back a grant (`epochPending`).
- Typed errors (F584): `KeyGrantValidationError` has `recipientRevoked`, `recipientSuspended`, `recipientInactive`, `staleAccessRevision`, `epochRetired`, `epochPending`, `epochInactive`, `grantInactive` and `issuedBeforeEpoch`. Missing references and expiry keep `DomainValidationError`. The old tests that expect `conflict` for stale and retired cases change to the new errors; the cases they cover stay.
- Member binding (F606): `KeyRecipientRecord.member` takes the member and its `RoleGrant`. The check requires the same member, the same space, an active role grant and `policy.accessRevision == accessRevision`. Device recipients keep their own revision check. Both recipient kinds require `accessRevision.spaceID == metadata.spaceID`.
- Issue time (G-8): the check `epoch.metadata.createdAt - 300 s <= validity.issuedAt` uses a named constant. Grants come from another device clock, so a strict comparison would reject honest grants; 300 seconds is a conservative round bound and is documented as a tolerance, not a protocol value. Existing fixtures that mix `Date()` and fixed instants get a consistent creation instant. The retired-epoch asymmetry stays: a grant needs a current epoch, an envelope read may use a retired one. `docs/architecture/security-and-recovery.md` records this.
- Envelope purpose (F583, uncertain): the test for a write against a retired epoch is red today, so the fix stays. `require(epoch:purpose:)` has `write` and `historicalRead`. A revision check against a checkpoint is not added: no checkpoint input exists and the method has no callers.

### Statistics (groups 30 to 33)

- Dataset record (G-4, uncertain): a spaceless observation cannot be a per-space calculation input, and the data are public. Decision: keep it spaceless, name it a global published dataset in docs, and make it non-restorable (group 18). The test is red today because the pointer validates in the analysis family.
- Observation validation (F600): the initializer throws and validates the value against the definition. The metric rules are shared with `StatisticalMetricContract` through one internal function `StatisticalValueRules.require(value:definition:)`; `StatisticalMetricContract` calls it too. A date, a quantity with a unit other than money or duration, and `unknown` are rejected. Interval and exact values use their unit.
- Saved fact (F588, G-5): `SavedFact` stores `snapshotRevision`. `validate(profile:snapshot:)` requires matching ids and spaces, the pinned revision, and `StatisticalValueRules` on the result with the profile definition. The owner or local-only flag (G-5, uncertain) is not added: a test cannot be red while no private-fact rule is implemented, and saved facts have no feature yet. Decision: private facts stay in local-only spaces; the field returns with the saved fact feature. Observation provenance stays in the snapshot inputs.

### Transfers (groups 34 to 39)

- Manifest flags (F580): `includesAttachments` becomes a computed property of the family set. `includesDrafts` stays stored and requires `.sourceEvidence`, because drafts are a subset of that family.
- Export (F582): a full backup covers all `RecordFamily` cases. `requestID` has no default. `ExportJob.init` creates a preparing job; `advancing(to:)` checks `TransferState.canTransition(to:)`. A rule about plaintext destinations is not added: no document says which destinations are plaintext, and the archive descriptor holds the encryption.
- Archive format (F581): the archive format is the payload format, so `EncryptedArchiveDescriptor.formatID` becomes a computed property and the init parameter is removed.
- Replace restore (G-3, uncertain): the test with two source spaces is red today. The fix requires exactly one source space for `replaceReviewedSpace`. Per-reference revisions, the overwrite set, preview and authority wait for the restore executor, and so does the decision on `ConsentScope` and `EntitlementEvidence`.
- Empty selection (F603): `RestoreSelection` requires at least one reference. An entire-space restore is not designed, so no special case is added.
- New-space destination (G-1): `validate(archive:)` throws `invalidState` when the mode is new space and the manifest spaces contain the destination.

## Risks

- Bucketing must keep the old candidate order. The tests compare full candidate lists for the cases in the existing suite.
- The source scan test depends on the repository layout. It fails with a clear message when the Sources folder is missing.
