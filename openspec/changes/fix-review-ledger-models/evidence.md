# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-field removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F121 | none (dead-field removal, TDD not applicable) | `rg netWorth Sources Tests`; `swift build --build-tests --jobs 3 -Xswiftc -warnings-as-errors` | field read nowhere outside AccountModels.swift | build complete, rg finds nothing |
