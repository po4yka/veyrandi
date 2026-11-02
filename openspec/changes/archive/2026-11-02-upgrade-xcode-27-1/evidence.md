# Evidence

Qualification workspace: `/Users/po4yka/.codex/worktrees/native-remediation-qualification-20261020/veyrandi`. Log paths below are relative to that workspace.

On 2026-10-20, read-only metadata returned `Xcode 27.1`, `Build version 27A9275` and Simulator SDK `27.1`. The previous qualification analysis referenced the removed SDK 27.0 path. It cannot receive complete semantic acceptance. The owner approved the exact replacement toolchain; historical compiler/native results remain scoped to their original environment.

The initial preparation had no new native or snapshot result. Later observed checks are recorded below. Existing snapshot references remain byte-identical. Runtime iOS 27.0 / 24A434 remains required.

## Observed tooling red and green

After contract strict validation, updated the public metadata/snapshot tests first. `python3 -m unittest tools.tests.test_ci_ios.MetadataInspectionTests tools.tests.test_snapshot_environment` exited 1 with six tests, two failures and two errors against the unchanged old active pins: the new tuple was rejected and the retired snapshot tuple was still accepted. This is the expected tooling red, not a compiler or product failure.

After updating active pins, the same command passed all six tests, exit 0. `python3 tools/verify-project.py --write` and `python3 tools/verify-project.py` exited 0. The generated toolchain changes are LastUpgradeCheck and LastUpgradeVersion 2700 to 2710. The isolated qualification also has separate Budget helper registrations; those are not part of this toolchain commit. Strict OpenSpec validation and `git diff --check` passed. Runtime versions/builds, app source, deployment targets and every snapshot reference remain unchanged.

The broader command `python3 -m unittest tools.tests.test_ci_ios tools.tests.test_snapshot_environment tools.tests.test_analysis_platforms` passed all 81 tests, exit 0 (63.667 seconds). This tooling result does not replace native acceptance. Full check, fresh semantic analysis, normal native results and actual unchanged-reference snapshot comparison remain pending. No global Xcode selection, Simulator action, reference recording or heavy build was run for this preparation.

The original no-export host `DifferenceCardRenderTests` passed on the approved toolchain: two methods, including all ten card variants and the narrow/wide layout, exit0 after76.247s. The helper and assertions were unchanged; no backend workaround or source fix is credited. Log `.local-output/remediation-host-ocr-xcode271/test.log`, SHA1419a450252edddd2feebb8959f492becb18fc7a0ce502f91b3ad246603e482b. This result does not identify the prior e5rtError13 cause or replace the full check. The fresh normal native build also passed all eleven targets; its selected largest Investment test stopped at the lazy Capital fixture precondition, not the changed toolchain contract.

Strict SwiftLint and bundled swift-format passed through `mise exec -- ./tools/lint.sh` on the unchanged isolated qualification source, exit 0. Toolchain pins are integrated separately; task 1.5 stays open until the full check, fresh analysis and required native and snapshot qualification finish.

## Closed as superseded (2026-11-02)

- Owner decision 2026-11-02: close this change and archive it with `--skip-specs`.
- Superseded by `upgrade-xcode-27-2`. The installed and pinned toolchain is Xcode 27.2 (27B52); `tools/ci-ios.py` requires build 27B52 and SDK 27.2.
- Task 1.5 (full qualification on Xcode 27.1) was not run. No result is claimed for it.
