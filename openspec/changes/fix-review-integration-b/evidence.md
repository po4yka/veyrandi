# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only decisions (F592, G-integration-b-5, G-integration-b-10 removal); note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F572 | EvidenceMatchingTests.removedAndReversedObservationsFormNoCandidateButStayInGroups | swift test --filter EvidenceMatchingTests | 4 issues: removed and reversed observations gave amountAndDate and stableIdentity candidates | passed |
| F573 | EvidenceMatchingTests.groupObservationsFollowInstantThenRevisionThenId | swift test --filter EvidenceMatchingTests | order followed the id string, expectation failed | passed |
