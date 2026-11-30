## 1. Workflows and tools

- [x] 1.1 Move every job to a GitHub-hosted label and select Xcode 27.2 by path
- [x] 1.2 Remove `tools/ci-host/`, the review workflows, and `build-gate` from workflows
- [x] 1.3 Add `prepare --plan-from` and `finalize --inputs` to `tools/ci-ios.py`, and pass discovery and receipts as artifacts
- [x] 1.4 Update the tool tests that assert workflow content

## 2. Documents and specifications

- [x] 2.1 Rewrite `docs/ci.md` and update the related documents
- [x] 2.2 Delete the OpenSpec changes that describe the earlier CI
- [ ] 2.3 Apply the spec deltas through the archive procedure after the evidence below exists

## 3. Evidence

- [ ] 3.1 Run the nightly workflow on a hosted runner after the repository is public; record the run URL. Not run on a hosted runner yet.
- [ ] 3.2 Record the lane times, the disk space of one lane, and the snapshot comparison result
