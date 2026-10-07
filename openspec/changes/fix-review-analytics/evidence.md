# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to performance-only and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F515 | BracketedRootSolverTests.evaluationFailureKeepsTheCauseOfTheThrownError; PortfolioReturnTests.longHorizonUnderflowReportsTheNonfiniteCause | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'BracketedRootSolverTests|PortfolioReturnTests' | 4 issues with a stub cause that is always nil | 17 tests passed |
