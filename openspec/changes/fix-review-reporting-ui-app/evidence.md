# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation, spec archive, test removal and shell test code that this change cannot run; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F638 | `testRecognizedTextReadsTopToBottomWhateverTheObservationOrder` (HomeSnapshotTests; Simulator not run) | helper `RecognizedText.reading` extracted by sed from the real file and run with swiftc driver in scratchpad; `xcodebuild build-for-testing` for compile | unsorted join returned "build Ready  to Add accounts" | sorted, whitespace-collapsed join returned "Ready to build Add accounts"; build-for-testing succeeded. Hardening only: no failing Vision runtime was shown, so the live OCR test was not run |
