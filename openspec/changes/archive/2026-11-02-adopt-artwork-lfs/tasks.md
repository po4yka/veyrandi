# Tasks

## 1. Store and read artwork

- [x] 1.1 Observe failing attribute and inline-gallery checks, then convert existing graphics without changing their bytes; verify canonical staged pointers and relative gallery URLs.
- [x] 1.2 Update gallery generators and validate generated output with repository sources.

## 2. Reproduce checkouts

- [x] 2.1 Add hydration validation and regression tests including missing or damaged payloads; verify local clone and LFS pull.
- [x] 2.2 Pin tooling, hydrate Apple CI before checks, and document setup; run workflow lint and security checks.
- [x] 2.3 Deliver a measured full-history transfer plan with backup, authority, and worktree recovery steps.

## 3. Validate integration

- [x] 3.1 Inspect representative rendered galleries, run the repository check gate, review the final diff, and record actual results and hosted limitations.
- [x] 3.2 Resolve reproduced check failures without weakening assertions or deadlines; validate the updated Node runtime against the failing case.

## 4. Publish and transfer history

- [x] 4.1 Integrate current main, validate the combined tree, commit, upload LFS objects, and publish main.
- [x] 4.2 Back up refs and worktree state, rehearse a full-history conversion, and verify byte identity and all maintained heads.
- [x] 4.3 Publish only inventoried rewritten heads with atomic explicit leases; verify a fresh remote clone and complete LFS hydration.
- [x] 4.4 Obtain hosted acceptance after the account billing and runner checkout/setup blockers are resolved; do not treat local validation as green hosted CI. Waived by owner 2026-11-02: hosted acceptance needs account billing changes; see evidence.md.
