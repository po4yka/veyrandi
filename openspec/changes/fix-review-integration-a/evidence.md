# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to refactors and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F566 | ConnectionRecordsTests.uniqueExternalAccountBinding | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ConnectionRecordsTests | compile error: type ExternalAccountBinding has no member requireUnique | 3 tests passed |
| F103 | `LedgerCaptureTests` (ambiguousPurposesAreIncomplete, reviewedStatesNeedCompleteCandidate, invalidDraftNeedsIssue) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerCaptureTests\|LedgerRecoveryTests\|ObligationCalendar'` | 8 issues: five purposes complete, ready/accepted with empty candidate and empty invalid issues accepted | 30 tests in 4 suites passed |
| F527 | AnalysisRecordsTests.runLifecycleAndState | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisRecordsTests | 9 "an error was expected but none was thrown" (5 closed run states, archived/trashed run and conversation) | 8 tests passed |
| F530 | AnalysisRecordsTests.manifestCutoff | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisRecordsTests | "an error was expected but none was thrown" for cutoff earlier than calculatedAt | 13 tests passed |
| F552 | AnalysisRecordsTests.manifestOverlapAtConstruction | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisRecordsTests | "an error was expected but none was thrown" (init accepted activity input with activity omitted) | passed with the init check |
| F529 | AnalysisRecordsTests.manifestDomainCoverage | same | 2 "an error was expected but none was thrown" (partial manifest, empty manifest) | 15 tests passed |
| G-integration-a-2 | AnalysisRecordsTests.manifestInputDomains | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisRecordsTests | compile error: incorrect argument label (domains: is new); the single-domain input validated before | 16 tests passed |
| F553 | n/a (refactor, TDD not applicable) | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisRecordsTests | 16 tests passed before the change | 16 tests passed after the change (same count) |
| F531 | AnalysisRecordsTests.proposalConsistency, proposalRunLink | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisRecordsTests | "an error was expected but none was thrown" (incompatible target and change pairs, empty and duplicate evidence, run link with the stub validate) | 18 tests passed |
| F554 | ServiceOutcomeTests.usageRunLink | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ServiceOutcomeTests | 3 "an error was expected but none was thrown" (other funding x2, other run) with the stub validate | 10 tests passed |
| F535 | AnalysisScopeTests.privateDocumentsNeedAttachments | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisScopeTests | "an error was expected but none was thrown" for a private scope without attachments | 21 tests passed (AnalysisScopeTests, AnalysisRecordsTests); ResolvedContextInput checks the attachments domain before building its scope so it still throws scopeMismatch |
| F533 | AnalysisScopeTests.normalizedIdentifiers | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AnalysisScopeTests | 12 "an error was expected but none was thrown" (blank, control and format text in recipients, model, language) and padded recipients stored unchanged | 4 tests passed; full suite 540 tests passed |
