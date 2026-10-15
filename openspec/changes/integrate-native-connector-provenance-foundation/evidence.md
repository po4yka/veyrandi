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


## Current Main terminal acceptance

Root `audit-followup-final-main/.local-output/current-main-check-4.log` completed with exit 0: 2,705 Python tests / 170 worker batches, zero failed workers or import errors; all eight Swift bundles passed 2,664 methods / 542 suites, zero issues (Typography 7/1, Shell 193/41, Persistence 177/85, UI 41/9, Integrations 275/45, Core 1710/285, Calculations 68/17, Application 193/59). Production line coverage is 93.87% (37,155/39,583), meeting the unchanged 93.08% floor. Root compared 1,418 tracked compiler/resource inputs against current Main: no content difference except semantically equal catalog JSON key order. The fresh Main history scan covered 1,621 commits with zero leaks. These terminal observations supersede earlier pending full-check status; earlier failed commands remain failed evidence.

The current composed unsigned Simulator SDK build passed with the Foundation source on Main. The separately reviewed Foundation commit is `c628bd08`; Data provenance remains its separate `5e96ad0c` integration. Root reviewed the bounded source/diff and compared the checked composition's tracked compiler/resource inputs against current Main as above. Task 2.3 is complete. Task 2.2 remains open while current fullcheck session 91383 is pending. The earlier complete semantic run reported six unused imports; the committed correction, scoped semantic pass and later full fresh semantic/package passes are recorded below. Those component results do not establish the complete current package/quality/semantic conjunction. Actual local stores and controlled adapter contracts are covered; live provider transport, credentials, ingestion and remote authority remain unproved.

Root current strict OpenSpec validation passed 91/91 changes. A foreign orphaned ignored `rebuild-color-system/__pycache__/candidate-generator.cpython-315.pyc` was preserved under `.local-output/native-inventory/archived-openspec-cache`; no file was deleted and that preservation made no Git changes. This is validation hygiene, not feature acceptance.


## Subsequent composition and terminal follow-up

The completed fullcheck4 and bounded native results above accept their captured source and remain valid historical positives. The later complete 1,365-file semantic run reported six unused imports. Main commit `8a3365282678a6f0d268b82581e9bb7e80afc8be` removes those imports. The separate connector Host/replay correction is committed as `5aaed40614184a99bb44db58e7755cb379ebe274`. Root verified the other 1,357 Swift files byte-identical; the documented changed-since-15e8 scope selected exactly eight existing Swift files.

Changed semantic session 75704 completed with exit 0: fresh full compilation/compiler coverage 1,365, exactly eight iOS semantic inputs, four two-file all-rules groups with zero violations, and verifier success. That result was a scoped eight-file pass. Full retry session 93969 was interrupted before completion and has no full-run acceptance. Fullcheck session 20380 completed with exit 1: 2,705 Python tests / 170 worker batches, two failed workers and zero import errors. These interrupted and failed runs remain historical failures.

The restarted full fresh semantic run, session 87183, subsequently completed with exit 0. Log: `connector-concurrent-authorization/.local-output/concurrent-authorization/full-final-analyze-2.log`. Fresh unsigned SDK/test and host builds passed; compiler and semantic verifiers cover all 1,365 first-party Swift files. All eight groups reported zero violations: iOS 339/339/338/338 and host 3/3/3/2. This is one complete fresh semantic pass, superseding the earlier pending full-semantic status.

The complete standalone package run passed with exit 0: 2,672 tests / 542 suites / eight bundles. Merged production line coverage is 93.86% (37,242/39,677), above the unchanged 93.08% floor. These component results do not establish a complete current repository check. At this handoff, current fullcheck session 91383 on committed Main `ea584e83` remains pending separately. The earlier bounded native task closures remain valid for their recorded source and tested boundary; no wider appearance, device, provider or complete current fullcheck acceptance is claimed here. This update changes no task checkbox.
