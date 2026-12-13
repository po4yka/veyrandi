## 1. Workflow and tools

- [x] 1.1 Add the `Merge gate` job and the `ios-build` job to `.github/workflows/ci.yml`
- [x] 1.2 Remove the bot skip from `route` and stop cancelling `main` pushes
- [x] 1.3 Add `ios-build` to `tools/ci-source.py` with tests
- [x] 1.4 Update the rule and workflow tests

## 2. Documents

- [x] 2.1 Record the decisions in `docs/ci.md` and update `docs/rules.md`

## 3. Evidence

- [ ] 3.1 The pull request run shows `Merge gate` and `Build the iOS app` with results; record the run and the added minutes
- [ ] 3.2 After the merge, a push to `main` is not cancelled by the next merge; record the runs
- [ ] 3.3 After the owner applies the ruleset, one test pull request cannot merge before `Merge gate` passes
