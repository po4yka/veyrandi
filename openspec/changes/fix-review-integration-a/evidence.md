# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to refactors and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F566 | ConnectionRecordsTests.uniqueExternalAccountBinding | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ConnectionRecordsTests | compile error: type ExternalAccountBinding has no member requireUnique | 3 tests passed |
