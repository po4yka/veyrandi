# Evidence

At discovery, the ten exact literal keys in the delta were absent from the package catalog. Source contexts and the package `Text.shell` lookup were reviewed. Existing original-operation and record terminology is consistent with the specified Russian translations.

The isolated clone contains committed Main `8e30618a2b01b7bf72629f1528810b21a188e77d` plus the nine pending Select paths. Data, Select, Done, all original tests and UI source files were preserved. The same public command was used for red and green:

```sh
swift test --jobs 4 -Xswiftc -warnings-as-errors --filter ShellCatalogTests.nativeCommandsResolveInBothLanguages
```

Actual red: exit1 after132.283s, one parameterized method with ten arguments and ten expected Russian `Localizer` expectation issues at `ShellCatalogTests.swift:81:9`. English expectations passed. The build completed without compiler errors or warnings. The first orchestrator then returned1 because its log parser expected a different parameterized-issue spelling. It did not publish a catalog candidate or execute green. The original log and outcome remain retained; the parser failure is separate from the genuine public red.

A reviewed post-red continuation revalidated the exact ten unique argument pairs, expectation expression, source3791 and original artifact hashes before publication. It did not rerun red. It added only the ten manual translated entries, with comments and English values equal to the source keys. A semantic comparison preserved every earlier entry, including Data, Select and Done. The identical command returned0 after30.374s: one method, ten arguments, zero issues; Swift Testing reported0.012s. The warnings-as-errors build completed without warnings. All3791 source guards passed before and after green and in final cleanup; only the catalog digest changed.

Retained actual red log SHA256: `7cf3b260a633cf4953d46321ecbcb9a0f694e00c1bf403e381f57f420f89713f`. Original red outcome: `daf8d3429d17bc1e2b7d657cd465a646806a889f55e65bf8850028e63620e3c8`. Post-red driver: `0e8eb4b6658f8ddd495b3b8ee0cb598e981a6cef06503f58e57b9faa2961af48`. Green catalog: `86eea14173808ce54c28d5c5b7c4942328af0803d4b8f94138e1092a121048ab`; source-green manifest: `346705f1cd196af2c40f033832ae5a61d48b573d797e2a692b6d079b5b0c225e`. Full logs and bounded owned-command receipts remain under `.local-output/command-localization` and `.local-output/command-localization-post-red` in the isolated clone.

Scoped validation returned0: bundled `xcrun swift-format lint --strict`, SwiftLint strict, strict OpenSpec validation and `git diff --check`. The handoff guards the test/spec paths against current Main and supplies a semantic catalog-entry patch; it does not publish the stale whole catalog. An accidental lint attempt with the unrelated Homebrew SwiftFormat produced existing-style diagnostics; it changed no files and is not the repository formatter or an acceptance gate.

This proves package string resolution only. Native Russian control reachability, full-frame text, phone/iPad geometry, the final composed repository checks, semantic analysis and full Simulator lane remain open. No provider, device publication, snapshot-baseline or native acceptance follows from this catalog test. Admission-only waits and interruptions are not TDD failures or acceptance evidence.

## Current-Main composition limit

After this frozen-source green, Main advanced to `4ff21edae019052fbc853727b449821494581116` with151 catalog keys absent from this candidate. Its existing manual `From date` entry already resolves to the valid Russian “Начальная дата”, and its `in progress` translation also differs. Preserve both entries and all foreign catalog metadata. The parent approved merging only the nine still-missing entries and preserving “Начальная дата”. The integration-only public test therefore expects that current value. The observed test/catalog bytes are retained separately; the earlier ten-case red/green does not qualify this new composed expectation. The current-composition public regression and native checks require separate qualification before final acceptance. No whole-catalog replacement is authorized by this handoff.


## Current-Main public regression qualification

The composed candidate based on Main `4ff21edae019052fbc853727b449821494581116` passed `build-gate -- mise exec -- python3 <reviewed-driver>` running the normal `./tools/check.sh` on 4,139 guarded inputs. The actual complete source check returned 0 in 737.162 seconds. It ran the public warnings-as-errors package tests: 2,754 methods in 555 suites across eight bundles. `Native command labels resolve in both supported languages` passed all ten cases in 0.108 seconds, including the preserved `From date` value. The separate selection regression also passed. Python validation passed all 2,966 tests across 186 workers. Coverage was 94.05%, above the unchanged 94.02% floor.

This normal source check includes the same public command regression and compiler warning policy as the focused command, with additional tests and coverage flags. It subsumes the queued focused repetition; that repetition was deliberately canceled before admission and supplies no compiler evidence. The earlier observed red and green remain unchanged. The signed iOS 27 Simulator build also returned 0 and compiled the current catalog and UI helpers. Native interaction checks are still running and are not accepted by this catalog qualification.

Retained full source-check log SHA256: `d4fdf7e35d4f3500f17fda3547a89edcfe7f7e2afa5ce1eceb0fb139b7184952`. The source manifest SHA256 is `99808a76dd322b337b65e005013d2760133c0ab8d70bdd40a99a0094395e4551`; approved driver SHA256 is `88fdfba0678f76cb25ca78c0c4185ee0c1eb32ae42b1f019cd562a4c2c15e3ba`. Actual phase receipts and logs are under `.local-output/native-current-fixture-preparation-v2/.local-output/native-current-qualification/` in the isolated audit checkout. Native geometry, semantic analysis, full Simulator validation, and the independent visual review remain separate gates.
