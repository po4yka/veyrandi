# Evidence

## Scope and artifact location

The modern migration is withdrawn. Its filtered greens are conditional evidence, not a passing normal host gate. The underlying Vision failure remains unlocalized; no external root cause is proved.

Retained logs are under `/Users/po4yka/.codex/worktrees/native-add-fullscreen-20261019/veyrandi/.local-output/difference-vision-ocr-probe/`, except the full-check log under that worktree's `.local-output/`.

## Original red and conditional positive evidence

- Original unchanged narrow test: session 82896, exit 1, one test, 26.326 s, e5rt13 before crops/content checks. Log `original-public-narrow.log`.
- Actual ImageRenderer PNG `difference-vision-original-narrow/long-narrow.png`: 1101 × 768, SHA `051765c24187d56c1bfe698502847f5f9d5a115143e34c20419f8eacdcc7c24c`.
- Modern CPU diagnostic: session 56193, exit 0, revision 3, seven full-image observations and seven successful line crops on the retained actual PNG. Log `modern-cpu-probe.log`. This is not native UI or complete host-test acceptance.
- Modern export-enabled narrow: session 9266, exit 0, 49.941 s; exported PNG retained the same SHA. Log `modern-public-narrow.log`.
- Modern export-enabled filtered suite: session 8698, exit 0, two functions including ten fixtures plus narrow/wide, 2.032 s. Log `modern-public-all.log`. Original assertions ran unchanged.

Those filtered commands used `VEYRANDI_CARD_RENDER_DIRECTORY` and the normal jobs/coverage/warnings-as-errors flags. The modern full check (session 90514) exited 1: all 3133 Python tests passed, Card 70 had 11 OCR issues (first unknownError, then e5rt13), and coverage verification was not reached. Log `.local-output/remediation-current-check-modern-vision-20261020.log` in the ADD worktree.

## Controlled no-export red and rejected candidates

The same narrow selector without export (session 30083) failed e5rt13 after 74.301 s. Other Card suites are not needed to reproduce it. Log `modern-public-narrow-no-export.log`.

| Candidate | Session / exit | Actual first-narrow result | Log |
| --- | --- | --- | --- |
| Full-resolution 8-bit sRGB CPU bitmap | 27552 / 1 | e5rt13, 51.316 s; reference/fidelity check not reached | `modern-public-narrow-cpu-bitmap-diagnostic.log` |
| Lossless in-memory PNG Data | 24534 / 1 | e5rt13, 29.000 s; actual encoded input 96928 bytes; fidelity check not reached | `modern-public-narrow-png-data-diagnostic.log` |
| Concurrent nonisolated request setup | 50963 / 1 | e5rt13, 35.207 s; build 0 in 3.18 s; one test/one issue | `modern-public-narrow-concurrent-no-export.log` |

Each candidate was reversed exactly. The setup probe log SHA is `c52706279104b8d78563a642a96c936a4163d0e4013598239262901a74c1d558`. Its command was:

```sh
env -u VEYRANDI_CARD_RENDER_DIRECTORY BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter 'DifferenceCardRenderTests/aNarrowCardKeepsTheWholeLongSentenceByGrowingVertically'
```

No further backend, interop, model or setup probe is selected. No retry, sleep, fallback, deprecated CPU-only flag, assertion relaxation, or source failure normalization is accepted.

## Withdrawal validation

The current modern preimages were verified before reversal: helper `9e1b64a7ef247702d1b8a29e7bb20285a0ca30444d6a8f84ee2562c7f24a6ba6`, tests `53e10f71738a591327f47abdb4fda145a3dd1a0b91d118b6f7fdaef48d1b9202`. Revised contract strict validation passed before source reversal. Exact source comparison and lightweight checks are recorded after reversal. No fresh host test, full check, analysis, or feature closure is claimed by this withdrawal.

Exact comparison after reversal passed against both files at `13983a9547d6d655debaff07a40837dfa6ce5dc0`: helper SHA `77741f40ae57f227c059a94e099dfd5d1c5878a430900cb472c753c7f2bff268`, tests SHA `dc7264612ba4450b6d8ee10f8bd9584771f3b1b83c66c93a41c436d1697ec6c4`. Scoped strict swift-format, normal nested strict SwiftLint, final strict OpenSpec validation and `git diff --check` passed. The restoration used a preimage-checked inverse patch; no Git restore/reset, staging, commit, or heavy command was performed.
