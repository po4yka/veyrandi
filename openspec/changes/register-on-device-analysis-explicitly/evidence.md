# Evidence

Work begins in an isolated snapshot of Main d5b33ce57e7308eede539d61a8e1547a4c3f755c. The public boundary is actual Swift Testing discovery/execution and the unchanged strict native result policy. No app behavior or model eligibility is changed. TDD applies to registration; the existing real skipped native method is the expected red. Compilation errors or queued gate attempts are not behavioral red or green evidence.

## Registration red

The actual retained SDK tree from audit-full-native-gate/.local-output/tests-all-20261015T131724Z-23872.xcresult contains NativeOnDeviceAnalysisTests/realSyntheticAccountsProduceGroundedDurableHistory() with result Skipped. Its native summary has exactly one skip. The normal-inventory absence assertion in .local-output/qualification-registration/verify-normal-registration.py fails with that exact case/result, exit1. The complete native command also had unrelated failures; it is not presented as a passing or isolated native suite. The later complete source-check log likewise records this disabled case as skipped.

The method's source is byte-identical in Main, this candidate, the native-red snapshot and the later package-check snapshot: SHA256 6b3839ae206a1c817fc90f21e579a9b008a3b1e553780859d760088b57b1edda. Strict OpenSpec validation passed before registration edits.

## Observed green

`build-gate -- mise exec -- python3 .local-output/schema-qualification/run-owned.py` in the isolated CI qualification clone performed the fresh signed Xcode 27 build and real compiled enumeration against the frozen registration source (manifest473fe53c, 3,665 paths). The actual SDK raw inventory has 2,827 enabled leaves across all eleven bundles, errors empty and disabledTests empty. The optional real-model method is absent. All 245 discovered SDK Integration methods passed; zero failed/skipped/expected failures. Independent stricter verification matched the exact discovered methods and all 298 Arguments children Passed. Source and signed Products stayed unchanged; owned Simulator shutdown0. This is that source's SDK boundary, not final composed CI acceptance.

The parent genuine gated dispatcher then ran `.local-output/qualification-registration/run-owned.py` in the frozen registration clone. All three commands exited0:

- `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter VeyrandiIntegrationsTests`: 274 methods / 44 suites passed in3.310s, zero skipped.
- `swift test list --skip-build`: the real-model method is absent from actual normal discovery.
- `swift test --jobs 4 -Xswiftc -warnings-as-errors -Xswiftc -DVEYRANDI_RUN_ON_DEVICE_ANALYSIS --filter NativeOnDeviceAnalysisTests`: the unchanged real synthetic-account generation, durable history/reopen, unchanged ledger and replay method passed in2.507s; suite2.508s; one test, one suite, zero skipped.

The registration runner's terminal outcome is0 and all 3,665 frozen source paths were verified before and after. Logs and outcome remain in `on-device-qualification-registration/.local-output/qualification-registration`. The enclosing diagnostic dispatcher remains nonzero because its separate Budget, shell and System experiments failed; this successful child does not turn that aggregate into a pass.

Parent reviewed the exact registration and documentation hunk. Strict OpenSpec, targeted SwiftLint/format and project parity pass. Full current composed repository and semantic checks remain separate; no Simulator real-model, hosted, provider, cloud or complete inventory acceptance is claimed.
