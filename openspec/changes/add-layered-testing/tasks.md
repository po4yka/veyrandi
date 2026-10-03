# Tasks

## 1. Framework selection and contract

- [x] 1.1 Research primary sources with sub-agents and record choices and sources in docs/testing-research.md.
- [x] 1.2 Validate the testing contract before implementation with strict OpenSpec validation.

## 2. Test lanes and shell checks

- [x] 2.1 Observe an invalid-lane regression test fail before adding argument validation; record red evidence.
- [x] 2.2 Add lane validation and isolated unit, UI, and lifecycle e2e targets; observe the regression test pass.
- [x] 2.3 Document four-layer testing and record real Simulator lifecycle results.

## 3. Screenshot comparisons

- [x] 3.1 Add exact test-only SnapshotTesting, fixed profiles, and five home render tests; verify resolution and compilation.
- [x] 3.1a Observe a public rendered-image readability test fail for the truncated maximum-text title, then make the title wrap and observe green.
- [ ] 3.2 Verify unsupported environments fail, generate explicit candidates, inspect images, and track reviewed baselines.
- [x] 3.3 Verify missing references and a deliberate visual difference fail without accepting baselines; restore the intended references and observe green.
- [x] 3.4 Document baseline review, diagnostics, and separate toolchain profiles.

## 4. Integrated validation and delivery

- [ ] 4.1 Run repository checks, full Simulator tests, and hosted CI with retained results; record commands and material coverage limits.
- [ ] 4.2 Review the scoped diff, complete evidence, validate the change, and verify strict specs before archive.
- [ ] 4.3 Commit intended paths with Conventional Commits on main, push, and verify the remote revision.
