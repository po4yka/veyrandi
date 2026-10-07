# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F26 | not applicable (dead-code removal) | `rg NumericResultPolicy Sources Tests docs` and `swift build --build-tests --jobs 3 -Xswiftc -warnings-as-errors` | declaration was the only reference | build complete, no matches |
