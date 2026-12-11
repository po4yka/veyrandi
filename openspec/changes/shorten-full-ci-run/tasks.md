## 1. Workflow and tools

- [x] 1.1 Remove `prepare`; the native group builds, signs and discovers its own products and publishes the discovery
- [x] 1.2 Move iOS analysis part 1 into the `ios-semantic` matrix and run the Mac analysis after Release
- [x] 1.3 Add `tools/ci-analysis-plan.py` and the `analysis-plan` job; let `tools/analyze.sh` combine `--platform`, `--shard` and `--changed-since`
- [x] 1.4 Run part 1 of a full run with two analyzer processes and report the runner processors and memory
- [x] 1.5 Update the workflow, rule and tool tests

## 2. Documents

- [x] 2.1 Update `docs/ci.md`, `docs/code-quality.md` and `docs/testing.md`

## 3. Evidence

- [ ] 3.1 A manual full run passes with the new graph; record its wall time, the native start and the analysis time of part 1 against parts 2 to 4
- [ ] 3.2 A weekday scheduled run selects the changed files and the number of parts; record the run
