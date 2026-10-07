# Tasks

## 1. Restore the card catalog contract

- [x] 1.1 Observe the existing design-index tests fail for missing links and address state.
- [x] 1.2 Restore integration in both catalogs and verify all seven design-index tests pass.
- [x] 1.3 Inspect both catalogs in a browser; verify initial address state, control writes, address changes, and index links.

## 2. Apply the accepted security exception

- [x] 2.1 Add policy regression tests and observe expected failures before the policy exists.
- [x] 2.2 Implement the exact accepted-risk policy and connect Security; verify tests and the live npm audit policy.
- [x] 2.3 Document the accepted risk, unchanged dependencies, and upstream removal criteria in docs/dependency-security.md.

## 3. Integration validation

- [x] 3.1 Run the repository check, strict change validation, and git diff --check; review the final diff and record evidence.
