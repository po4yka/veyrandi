# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only decisions (F592, G-integration-b-5, G-integration-b-10 removal); note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F572 | EvidenceMatchingTests.removedAndReversedObservationsFormNoCandidateButStayInGroups | swift test --filter EvidenceMatchingTests | 4 issues: removed and reversed observations gave amountAndDate and stableIdentity candidates | passed |
| F573 | EvidenceMatchingTests.groupObservationsFollowInstantThenRevisionThenId | swift test --filter EvidenceMatchingTests | order followed the id string, expectation failed | passed |
| F568 | EvidenceMatchingTests.decisionSuppressesOnlyItsOwnPair | swift test --filter EvidenceMatchingTests | pair and triple expectations failed (all members silenced) | passed |
| F122 | EvidenceMatchingTests.decisionsFollowStableIdentityAcrossProviderRefreshes | swift test --filter EvidenceMatchingTests | refreshed observation paired with the decided partner; correction-linked identity still paired | passed |
| F569 | EvidenceMatchingTests.merchantLabelsChooseTheBasisAndNeverRemoveACandidate | swift test --filter EvidenceMatchingTests | 2 issues: one-sided and different labels gave no candidate | passed |
| F575 | EvidenceMatchingTests.largeEvidenceSetFindsTheOnePairQuickly | swift test --filter largeEvidenceSetFindsTheOnePairQuickly | same result, but 14.29 s against a 1 s bound (time-only red) | passed in 0.165 s |
| F571 | EvidenceMatchingTests.identityGroupFlagsChangedAmountOrFinancialDate | swift test --filter identityGroupFlagsChangedAmountOrFinancialDate | 2 issues: date change did not set the flag | passed |
| F570 | EvidenceMatchingTests.evidenceWithoutAFingerprintIsListed | swift test --filter evidenceWithoutAFingerprintIsListed | property did not exist (compile error); with an empty list the expectation failed | passed |
| F574 | EvidenceMatchingTests.contradictingDecisionsAreRejected | swift test --filter contradictingDecisionsAreRejected | 3 issues: no error thrown for the single-item, two-event and separate-and-matched sets | passed (consistent set accepted); MatchDecision stays in the ledger-models area |
| F608 | EvidenceMatchingTests.matchingRecordsDefaultToEmptyAndTheResultEchoesThem (requiresReview true and false are covered by identityGroupFlagsChangedAmountOrFinancialDate; basis values by merchantLabelsChooseTheBasisAndNeverRemoveACandidate) | swift test --filter EvidenceMatchingTests | test-only group, no red expected | passed |
| G-integration-b-10 | ExperienceRecordsTests (weekdayRange, settingsValues, entitlements) | swift test --filter ExperienceRecordsTests; rg TargetMarket Sources Tests docs App | validator tests pass on current code (coverage gap); TargetMarket removal is dead-code, checked by the build and by rg finding no match | passed |
| F696 | ExperienceRecordsTests.defaultWeekStart, foundationWeekday | swift test --filter ExperienceRecordsTests | defaultWeekStart: expectation failed (default was 2); the conversion property did not exist | passed (5 tests) |
| F590 | ExperienceRecordsTests.timeZone, ReminderRecordsTests.scheduleTimeZone | swift test --filter ExperienceRecordsTests/ReminderRecordsTests | EST, PST and IST accepted by both records (3 issues in each test) | passed; Foundation omits UTC from knownTimeZoneIdentifiers, so the helper adds it |
| F592 | none (not reproduced) | rg -i "app settings\|person settings\|entitlement" docs openspec/specs | no rule says these records carry a revision, metadata or an app owner, so no test can be red; decision documented in docs/data-model.md (local, non-versioned singletons); no code change | not reproduced |
| F591 | ExperienceRecordsTests.dashboardKinds, defaultLayoutOrder | swift test --filter ExperienceRecordsTests | dashboardKinds: 2 issues (set and count of the old ten kinds; CaseIterable added first so the test compiles) | passed (8 tests) |
| F607 | ExperienceRecordsTests.layoutValidation | swift test --filter ExperienceRecordsTests | 2 issues: duplicate kinds accepted; equal inputs differed by the random block id | passed (9 tests) |
| F604 | RecordFamilyCoverageTests.everyEntityHasExactlyOneFamily | swift test --filter RecordFamilyCoverageTests | guard test; temporary red checks: removing isTarget(Tag.self) gave "missing.isEmpty" failed; listing Place twice gave "repeated.isEmpty" failed | passed on the unchanged file |
