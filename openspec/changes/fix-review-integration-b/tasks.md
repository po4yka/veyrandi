# Tasks

Groups follow the issue order of the review file `integration-b.json`. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. Group titles name the issue id. Uncertain groups (F592, F579, F583, G-integration-b-4, G-integration-b-5, G-integration-b-3) fix only if their test is red; a group with no possible red test ends in a documented decision. Test-only groups (F608, F604) have one test task. Run commands in the `fix-integration-b` worktree. Order notes: groups 1 to 9 edit `EvidenceMatchingEngine.swift`; implement 1, 2, 4 with 3, 7, 5, 6, 8, 9, then 10. Group 18 (non-restorable set) comes before group 17 is closed, because the guard counts both lists. Group 30 reuses the family list of group 18. Groups 31 and 33 share `StatisticalValueRules`. Group 36 changes the `EncryptedArchiveDescriptor` initializer and every test call site in the same commit.

## 1. F572 Removed and reversed observations

- [x] 1.1 Add tests in `Tests/VeyrandiCoreTests/Analytics/EvidenceMatchingTests.swift`: two observations with equal amount and date where one has status `.removed` (then `.reversed`) give no candidate, and both stay in `result.value.identityGroups` when they share an identity. Red: a candidate is produced.
- [x] 1.2 Filter candidate evidence on status in addition to `hasFinancialEffect`; build identity groups from all observations with financial effect. Check: focused `EvidenceMatchingTests`.

## 2. F573 Group observation order

- [x] 2.1 Add a test: three observations of one identity whose ids sort differently from their `observedAt`, with two equal instants and different `externalRevision`, come back ordered by instant, then revision, then id. Red: order follows the id string.
- [x] 2.2 Sort group observations by `(observedAt, externalRevision ?? "", id)`. Check: focused `EvidenceMatchingTests`.

## 3. F122 Decisions follow stable identity

- [x] 3.1 Add a test: evidence A and B have a separate decision; a new observation A2 with the identity of A and the same amount and date arrives; no pair of A2 and B is a candidate. Add the same case for a correction link on A and an observation A2. Red: A2 and B is a candidate.
- [x] 3.2 Compute a review key per evidence item (stable identity, else its own id) and apply decisions and correction links to the keys, together with group 4. Check: focused `EvidenceMatchingTests`.

## 4. F568 Pair-level suppression

- [x] 4.1 Add a test: A and B have a separate decision, C has the same amount and date as B; the candidates are exactly B with C and A with C. Add a matched decision case with three members. Red: no candidate involving A or B remains.
- [x] 4.2 Replace the flat reviewed set with a set of unordered review-key pairs from each decision; correction-linked keys keep forming no candidate. Check: focused `EvidenceMatchingTests`, including the existing correction and decision tests.

## 5. F575 Quadratic pair scan

- [x] 5.1 Add a characterization test with 4096 evidence rows of distinct amounts plus one equal pair at the end: the result holds exactly that candidate and the call finishes under a bound that the old scan misses. The result is the same today, so TDD red applies to the time only; record the measured seconds before and after in evidence.md.
- [x] 5.2 Precompute one fingerprint per item and generate pairs from the identity and the amount and date buckets, in sorted order. Keep the 4096 and candidate caps and update the limit text in `docs/remaining-financial-calculations.md` only if it changes. Check: focused `EvidenceMatchingTests` including `candidateLimitFailsRatherThanTruncating`.

## 6. F571 Identity group conflict flag

- [x] 6.1 Add tests: one identity, equal amounts, different financial dates gives `requiresReview == true`; equal amounts and dates gives false; two amounts gives true; a decision on the group does not change the flag. Red: the date case is false.
- [x] 6.2 Include distinct financial dates in the conflict test and document the flag as a raw data-state flag in a doc comment and in `docs/remaining-financial-calculations.md`. Check: focused `EvidenceMatchingTests`.

## 7. F569 Merchant label and candidates

- [x] 7.1 Add tests: same amount and date with merchant on one side only gives `.amountAndDate`; different labels give `.amountAndDate`; equal labels after whitespace and case folding give `.amountDateAndMerchant`; no labels give `.amountAndDate`. Red: the first two give no candidate.
- [x] 7.2 Match on amount and date; choose the basis from the labels only. Check: focused `EvidenceMatchingTests`.

## 8. F570 Evidence without a fingerprint

- [x] 8.1 Add tests: live evidence with no financial date, with a zero amount and with no amount appears in `notFingerprintable`; evidence with all three is not listed; removed evidence is not listed. Red: the property does not exist.
- [x] 8.2 Add `notFingerprintable` to `EvidenceMatchingResult`, sorted by evidence id. Check: focused `EvidenceMatchingTests`.

## 9. F574 Decision consistency

- [x] 9.1 Add tests: a separate decision with one evidence item throws `invalidValue`; one evidence item matched to two events throws `conflict`; a pair both separated and matched throws `conflict`; a consistent set passes. Red: all inconsistent sets are accepted.
- [x] 9.2 Add the three checks to the engine validation. Check: focused `EvidenceMatchingTests`. Report to the integrator that `MatchDecision` stays in the ledger-models area.

## 10. F608 Evidence matching model tests

- [x] 10.1 Add Swift Testing cases in `Tests/VeyrandiCoreTests/Analytics/EvidenceMatchingTests.swift` for `EvidenceIdentityGroup.requiresReview` true and false, `EvidenceMatchingRecords` defaults, `EvidenceMatchCandidate` basis values and `EvidenceMatchingResult.records`. Test-only group; the cases pass on the finished code. Check: focused `EvidenceMatchingTests`.

## 11. G-integration-b-10 Dead TargetMarket and settings tests

- [x] 11.1 Confirm with `rg TargetMarket Sources Tests App` that only the declaration and `docs/business-models.md` name it. TDD is not applicable to dead-code removal; the build is the check. Add validator tests in the new `Tests/VeyrandiCoreTests/Integration/ExperienceRecordsTests.swift` for `CalendarPreferences` (range and defaults), `AppSettings`, `PersonSettings` and `EntitlementEvidence` (empty product id, `requireCurrent` for each state and for an expired validity). They pass today.
- [x] 11.2 Delete `TargetMarket`; remove it from the `docs/business-models.md` row. Add a note to the docs that the DESIGN.md settings fields wait for the settings feature. Check: `swift build --build-tests` and `rg TargetMarket Sources Tests docs` finds nothing.

## 12. F696 ISO weekday for the week start

- [x] 12.1 Add tests in `ExperienceRecordsTests.swift`: `CalendarPreferences()` has `firstWeekday == 1`; `firstWeekday: 7` has `foundationFirstWeekday == 1`; `1` gives `2`; `0` and `8` throw `invalidValue`. Red: the default is 2 and the property does not exist.
- [x] 12.2 Change the default to 1, add `foundationFirstWeekday`, and add the numbering to the week-start sentence in `docs/financial-engines.md` and `docs/product-decisions.md` only if they state a scale. Check: focused `ExperienceRecordsTests`.

## 13. F590 Known time zone identifiers

- [x] 13.1 Add tests: `CalendarPreferences` and a `ReminderSchedule.day` with `EST`, `PST` and `IST` throw `invalidValue`; `America/New_York`, `Europe/Berlin` and `UTC` pass. Red: the abbreviations pass.
- [x] 13.2 Add `IntegrationValidation.requireTimeZone` over `TimeZone.knownTimeZoneIdentifiers` and call it from both records. Check: focused `ExperienceRecordsTests` and `ReminderRecordsTests`.

## 14. F592 Local settings records (uncertain)

- [x] 14.1 Try to reproduce: search `docs/` and `openspec/specs/` for a rule that these records carry a revision or an owner. No rule exists, so no test can be red. Record that result in evidence.md.
- [x] 14.2 Document the decision in `docs/data-model.md` (App experience row): app settings, person settings and entitlement evidence are local, non-versioned records without sync metadata. No code change.

## 15. F591 Dashboard block kinds

- [x] 15.1 Add a test that a layout of cash flow, accounts, upcoming payments, categories, context and insights is valid and keeps its order, and that `DashboardBlockKind.allCases` holds exactly the twelve kinds of the spec. Red: the new cases do not exist.
- [x] 15.2 Replace the enum cases and make it `CaseIterable`; update the DESIGN.md mapping in `docs/business-models.md`. Check: focused `ExperienceRecordsTests`.

## 16. F607 Dashboard layout validation

- [x] 16.1 Add tests: two blocks of one kind throw `duplicateIdentity`; an empty layout and an all-hidden layout are valid; two layouts built from the same kinds are equal. Red: duplicate kinds pass and equal inputs differ by random id.
- [x] 16.2 Remove `DashboardBlock.id`, check kind uniqueness. Check: focused `ExperienceRecordsTests`.

## 17. F604 Record family exhaustiveness

- [x] 17.1 Add `Tests/VeyrandiCoreTests/Integration/RecordFamilyCoverageTests.swift`: scan `Sources/VeyrandiCore` for types that declare `DomainEntity` and `RecordFamilyCoverage.swift` for `isTarget(Name.self)`; each entity name occurs exactly once. This is a guard test; to observe red, remove one `isTarget` line temporarily and record the failure in evidence.md. Check: focused `RecordFamilyCoverageTests`.

## 18. F579 Non-restorable records (uncertain)

- [x] 18.1 Add tests in `RecordFamilyCoverageTests.swift`: for each of device authorization, replica checkpoint, sync conflict, key grant, encrypted envelope, feed checkpoint, provider profile and statistical observation, a restore review over an archive that lists its family throws `scopeMismatch`; a space member and a recovery descriptor still validate. Red: all are accepted.
- [x] 18.2 Remove the eight types from the family lists and add `isNonRestorableTarget`; update `docs/architecture/security-and-recovery.md` with the set and its reason. Check: focused `RecordFamilyCoverageTests`, `ArchiveRecordFamilyAuditTests` and `ServiceOutcomeTests`.

## 19. G-integration-b-6 Reminder topic and target

- [x] 19.1 Add tests in `Tests/VeyrandiCoreTests/Integration/ReminderRecordsTests.swift`: each topic accepts its target types and rejects a key grant, a recovery descriptor and another reminder with `invalidValue`; a wrong-space target throws `scopeMismatch`. Red: any target is accepted and no topic exists.
- [x] 19.2 Add `ReminderTopic` with its pairing table and a `topic` field; check the pairing in the initializer. Check: focused `ReminderRecordsTests`.

## 20. F593 Delivery check and transitions

- [x] 20.1 Add tests: `validate(definition:)` fails for another definition id, another space and a disabled definition unless blocked; a day schedule with another day fails; the transition table allows the listed moves and rejects notified to scheduled. Red: neither API exists.
- [x] 20.2 Add `validate(definition:)`, `ReminderDeliveryState.canTransition(to:)` and `ReminderDelivery.advancing(to:deliveredAt:)`. Check: focused `ReminderRecordsTests`.

## 21. F605 Occurrence key and time of day

- [x] 21.1 Add tests: a day schedule with hour 24 or minute 60 throws; two deliveries of one definition with the same occurrence have equal `occurrenceKey`; different occurrences differ. Update the existing `ReminderDelivery` call in `AnalysisScopeTests.swift` for the new parameters. Red: the types do not exist.
- [x] 21.2 Add `ReminderTimeOfDay`, `ReminderOccurrence` and `occurrenceKey`; add the time to `.day`. Update `docs/business-models.md` type lists. Check: focused `ReminderRecordsTests` and `AnalysisScopeTests`.

## 22. F578 Foreign space references

- [x] 22.1 Add a test in `Tests/VeyrandiCoreTests/Integration/AnalysisRecordsTests.swift`: a snapshot with a reference in space B and a disclosure that lists both spaces throws `scopeMismatch`. Red: it is accepted.
- [x] 22.2 Require every reference space to equal the snapshot space. Check: focused `AnalysisRecordsTests`.

## 23. F577 Retained inputs outside the period

- [x] 23.1 Add tests: a disclosure for October with a retained input dated September 30 throws `scopeMismatch`; an input dated October 15 passes; an input without dates passes; a disclosure without a period accepts all. Red: the September case passes.
- [x] 23.2 Check each dated retained input against the disclosure period with `CalculationDateValidation.selectedDate` and the financial date. Check: focused `AnalysisRecordsTests`.

## 24. F585 Protected bytes in descriptions

- [x] 24.1 Add tests in `SecurityRecordsTests.swift`: `String(describing:)`, `String(reflecting:)` and `dump` of a payload and of a `KeyGrant` and `RecoveryDescriptor` that hold bytes 1, 2, 3 contain the format id and the count, and no byte list. Red: reflection output shows the bytes.
- [x] 24.2 Add `CustomStringConvertible`, `CustomDebugStringConvertible` and `CustomReflectable` to `ProtectedPayload`. Check: focused `SecurityRecordsTests`.

## 25. F586 Key epoch lifecycle

- [x] 25.1 Add tests: two current epochs, two epochs with one generation, a retired generation above the current, a pending generation below the current, two pending epochs and mixed spaces each throw `conflict`; a valid current, pending and retired set passes; a grant against a pending epoch throws `epochPending`. Red: the state and API do not exist.
- [x] 25.2 Add `KeyEpochState.pending` and `SpaceKeyEpoch.validate(epochs:)`. Check: focused `SecurityRecordsTests`.

## 26. F584 Distinct key grant errors

- [x] 26.1 Update the two tests in `SecurityRecordsTests.swift` that expect `conflict` or any `DomainValidationError`, and add cases for each cause in the spec: revoked, suspended, inactive recipient record, stale access revision, retired epoch, pending epoch, inactive epoch record, inactive grant record. Red: all give `conflict` or `invalidState` without a cause.
- [x] 26.2 Add `KeyGrantValidationError` and throw it per cause. Check: focused `SecurityRecordsTests`.

## 27. F606 Member access binding and space check

- [ ] 27.1 Add tests: a member grant with a role grant whose access revision differs throws `staleAccessRevision`; another member in the role grant throws `missingReference`; an inactive role grant throws `recipientInactive`; an access revision from another space throws `scopeMismatch` for both recipient kinds. Red: the member cases pass.
- [ ] 27.2 Change `KeyRecipientRecord.member` to carry the role grant and bind it; add the space check. Update `memberRecipient` in `SecurityRecordsTests.swift`. Check: focused `SecurityRecordsTests`.

## 28. G-integration-b-8 Grant issue time and retired-epoch decision

- [ ] 28.1 Add tests: a grant issued 301 seconds before the epoch creation throws `issuedBeforeEpoch`; 300 seconds before passes; after the creation passes. Align the fixture creation instants in `SecurityRecordsTests.swift`. Red: the early grant passes.
- [ ] 28.2 Add the check with the named tolerance constant. Record in `docs/architecture/security-and-recovery.md` that a grant needs a current epoch and an envelope read may use a retired one. Check: focused `SecurityRecordsTests`.

## 29. F583 Envelope epoch purpose (uncertain)

- [ ] 29.1 Add tests: a write against a retired epoch throws `epochRetired`; a write against a pending epoch throws `epochPending`; a historical read against a retired epoch passes; both fail for a trashed epoch record and for another space. Red expected for the write and trashed cases; if none is red, close the group as a documented decision.
- [ ] 29.2 Add `EnvelopePurpose` and `require(epoch:purpose:)`. Check: focused `SecurityRecordsTests`.

## 30. G-integration-b-4 Statistical observation scope (uncertain)

- [ ] 30.1 Add a test in `RecordFamilyCoverageTests.swift`: a restore review that names a statistical observation in the analysis family throws `scopeMismatch`. Red today (see group 18); this group adds no extra code beyond group 18.
- [ ] 30.2 Document `StatisticalObservation` as a global published dataset record in `docs/data-model.md` and `docs/business-models.md`. Check: `rg StatisticalObservation docs` shows the decision.

## 31. F600 Statistical observation validation

- [ ] 31.1 Add tests in the new `Tests/VeyrandiCoreTests/Integration/StatisticsRecordsTests.swift`: a USD money value under an EUR income definition throws `currencyMismatch`; a money value for work time, a duration for income, `unknown` and a date each throw `invalidValue`; matching values pass. Red: all are accepted.
- [ ] 31.2 Add `StatisticalValueRules`, call it from `StatisticalMetricContract` and from a throwing `StatisticalObservation.init`; update the call sites. Check: focused `StatisticsRecordsTests` and `StatisticalComparisonTests`.

## 32. G-integration-b-5 Saved fact owner (uncertain)

- [ ] 32.1 Try to reproduce: no saved-fact rule is implemented, and the docs name the private-fact rule only for the future feature. Record in evidence.md that no test can be red.
- [ ] 32.2 Add a sentence to `docs/data-model.md` that private saved facts stay in local-only spaces and that the owner field returns with the saved fact feature. No code change.

## 33. F588 Saved fact pins its snapshot

- [ ] 33.1 Add tests in `StatisticsRecordsTests.swift`: `validate(profile:snapshot:)` throws `conflict` when the snapshot revision differs from the pinned one, `missingReference` for another profile id, `scopeMismatch` for another space, and `currencyMismatch` for a result in another currency than the profile. Update the existing `SavedFact` call in `StatisticalComparisonTests.swift`. Red: the API does not exist.
- [ ] 33.2 Add `snapshotRevision` and `validate(profile:snapshot:)` using `StatisticalValueRules`. Check: focused `StatisticsRecordsTests` and `StatisticalComparisonTests`.

## 34. F580 Manifest flags

- [ ] 34.1 Add tests in the new `Tests/VeyrandiCoreTests/Integration/TransferRecordsTests.swift`: `includesAttachments` is true exactly when `.attachments` is a family; `includesDrafts: true` without `.sourceEvidence` throws `invalidValue`. Red: the flag is stored and the draft case passes.
- [ ] 34.2 Derive `includesAttachments`, validate `includesDrafts`; update `RestoreReview.validate` and the tests that pass `includesAttachments`. Check: focused `TransferRecordsTests` and `ServiceOutcomeTests`.

## 35. F582 Export purpose, request and state

- [ ] 35.1 Add tests: a full backup over one family throws `invalidValue`; a full backup over `RecordFamily.allCases` passes; `ExportDefinition` needs a request id; a new job is preparing; each allowed transition passes and `preparing` to `complete` throws `invalidState`. Red: the checks and `advancing(to:)` do not exist.
- [ ] 35.2 Add the coverage check, remove the request id default and the state parameter, and add `TransferState.canTransition(to:)` and `ExportJob.advancing(to:)`. Check: focused `TransferRecordsTests`.

## 36. F581 Archive format

- [ ] 36.1 Add a test: an archive descriptor reports `formatID` equal to its payload format. Remove the `formatID:` argument from every `EncryptedArchiveDescriptor(` call in `AnalysisScopeTests.swift`, `ServiceOutcomeTests.swift` and `ArchiveRecordFamilyAuditTests.swift`. Red: the call sites do not compile against the new test until 36.2 (record the compile error).
- [ ] 36.2 Make `formatID` a computed property over `payload.formatID` and remove the init parameter. Check: focused `TransferRecordsTests`, `ServiceOutcomeTests`, `ArchiveRecordFamilyAuditTests` and `AnalysisScopeTests`.

## 37. G-integration-b-3 Replace restore source spaces (uncertain)

- [ ] 37.1 Add a test: a replace restore that maps two source spaces to one destination throws `invalidState`; one source space passes; reviewed merge with two sources still passes. Red: the replace case is accepted.
- [ ] 37.2 Require one source space for `replaceReviewedSpace`. Record in `docs/architecture/security-and-recovery.md` that revisions, overwrite set, preview and authority wait for the restore executor. Check: focused `TransferRecordsTests`.

## 38. F603 Empty restore selection

- [ ] 38.1 Add a test: an empty `references` set throws `invalidValue`. Red: it is accepted. Update any fixture that passes an empty set.
- [ ] 38.2 Require a non-empty set in `RestoreSelection.init`. Check: focused `TransferRecordsTests` and `ServiceOutcomeTests`.

## 39. G-integration-b-1 New-space destination inside the archive

- [ ] 39.1 Add a test: a new-space review whose destination is a second space of the manifest passes the initializer and fails `validate(archive:)`. Red: it passes.
- [ ] 39.2 Throw `invalidState` in `validate(archive:)` when the mode is new space and the manifest spaces contain the destination. Check: focused `TransferRecordsTests`.

## 40. Closeout

- [ ] 40.1 Run the full tests: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`.
- [ ] 40.2 Format changed Swift files with `xcrun swift-format format -i <files>` and run `./tools/lint.sh`.
- [ ] 40.3 Run `./tools/openspec.sh validate fix-review-integration-b --strict --no-interactive`, fill evidence.md and tick every task that was run and observed.
