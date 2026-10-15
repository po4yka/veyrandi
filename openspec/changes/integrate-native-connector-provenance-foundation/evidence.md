# Evidence

## Reconstruction

Base: `df50a50f81193fb880a2f53143cfcda8850a932f`.
Source: retained `.local-output/native-inventory/subscription-v2-native-commit`.
The live checkout, Git index, composite and devices are unchanged.

This task reconstructs already prepared source, not a new behavior implementation. New red/green TDD is not applicable to byte-identical reconstruction; fresh integration behavior tests were required at this reconstruction stage; later Root results are recorded below. Previous handoffs reported controlled-adapter public reds and greens, but their removed logs are not fresh evidence for this candidate. No historical numeric results are promoted to a new pass.

No heavy build or test was run here. OpenSpec validation and exact-copy verification results are recorded below. No native, live provider, transport, paging, import or credential-cleanup claim is made.

Observed in this reconstruction:

- `./tools/openspec.sh validate integrate-native-connector-provenance-foundation --strict --no-interactive`: exit 0 before source transfer.
- All twenty-three files copied byte-identically from the retained composite; SHA-256 recorded in `foundation-manifest.json`.
- All twenty-three paths are new relative to the pinned committed base; no tracked base file is changed.

## Current integration reconstruction

Fresh committed base: `ea3f537105f190fa6aaa5a186239b8f73bdbf380`. This candidate is archive-only, not an independent Git checkout. No parent index or live source is changed. Reapply only the owned diff; preserve all current Main imports, App namespace and unrelated fixtures. Historical evidence above remains historical. At the reconstruction point, no new compiler, public test, device or live provider result was claimed. Later composed public results are recorded below.

Observed current reconstruction: strict OpenSpec validation passed before transfer; scoped strict SwiftLint and swift-format passed for the complete 50-path Foundation+Data union. Data fixture import cleanup on Main is preserved. At that reconstruction point, no fresh public, compiler or native test was credited. Later Root results follow.

## Root integration results and current limits

- Root `audit-followup-native/.local-output/recovery-integration-green.log` completed with exit 0 after a 30.50-second warnings-as-errors build: 77 methods / 23 suites / four bundles, zero issues. Bundle results: Shell 26/8, Persistence 6/3, Integrations 32/7, Application 13/5. This targeted run covers the updated Restore, Analysis, accepted-space and navigation boundaries; it is not a complete package or native gate.
- The earlier composed SDK build completed with exit 0 on the pre-color-merge source base. It proves compilation of that captured source only. A fresh SDK build and installed native checks for the current Main composition remain pending. Prior retained-composite native results remain historical and do not close these checks.
- The original composed full-package log `audit-followup-native/.local-output/integrated-check.log` has green Persistence 177 tests / 85 suites (3.181 seconds), Integrations 273 / 45 (4.737 seconds), and Application 193 / 59 (0.231 seconds). These include the copied connector contracts and affected archive/capture/restore/retirement consumers. The Shell bundle failed five AI source-rejection assertions, subsequently corrected and covered by the targeted green above. Therefore this original command is not a whole-check pass.
- Foundation public proof covers actual local stores and controlled adapter boundaries. Data public proof covers mandatory nonempty capture, closing reads, canonical sets, exact first/repeated-copy mappings, substituted-target rejection, and retirement of old local actors. Neither result proves provider transport, credential revocation, active grant restoration, native Connections UI, or financial ingestion.
