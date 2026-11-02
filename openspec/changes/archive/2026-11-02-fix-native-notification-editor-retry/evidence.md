# Atomic integration evidence

Fresh committed base: `c302033ae088f877c224e5419aba8ae0031c8ec4`. Snapshot copies only intended paths, with a patch against that base; it does not copy the live working tree or the composite as a whole.

The exact Root NativeNotificationTesting.swift is included. NativeAppView changes only wrap preferences.notifications under DEBUG; all other App content comes from committed HEAD. No production permission prompt or schedule mutation is added by reading/retry. No catalog change.

## Observed behavior

Original public TDD (A): `a-settings-public-red.log`, successful build75.77s, 2 methods/2 suites, 5 actual expected issues across entry privacy and notification editor. Defining-module import compiler failure has no behavior credit. Corrected final `a-settings-current-green.log`: 5 methods/4 suites, zero warnings, including entry projection, actual notification-session retry and unchanged entry settings regressions. Exact original command is preserved in `original-public-evidence.md`; relevant atomic filter is `NativeNotificationEditorTests|NativeNotificationRetryBoundaryTests`.

Root's current compiled Simulator method `NativeNotificationRetryTests/testInitialLoadFailureRetryInitializesAcceptedEditorAndAllowsExplicitSave` passed in 26.760s, logged at `subscription-v2-native-commit/.local-output/audit-privacy-recovery-positive-2.log`. This is bounded native evidence. Other methods in that batch are separate; this snapshot does not claim aggregate native, full repository, VoiceOver, RU/large or iPad acceptance.

Integration copies accepted behavior; no additional business behavior is introduced, so a new TDD red is not applicable. Root's controlled DEBUG composition was exercised by the exact native retry test. Scoped strict format/lint, strict OpenSpec and patch checks are recorded separately after snapshot assembly. Root must run a fresh package/SDK integration on this committed-base candidate, regenerate the project for new files, and make the two commits separately.

## Current visual inspection and integration-only extraction

B independently inspected kept screenshot `532AE5DC-67FD-4E8A-8497-6D0AEF8D332A.png` from the accepted26.760s method. The native retry has enabled controls showing daily logging off, 8:00PM and UTC, with Save daily schedule reachable and complete permission-not-requested/off statements. No clipping or new blocker in the affected controls; no delivery/authorization claim. Gray unrelated section headings/footers remain outside this bounded retry fix.

The fresh Main wrapper pushed NativeAppView to201lines. Only the configure function was moved, with identical body, into a same-file private extension to meet the200-line type limit; no cross-file visibility change. No other App/Data code was imported from the composite. Strict scoped lint/format finish exit0. A fresh SDK integration must compile the exact final extension; prior composite SDK `audit-recovery-geometry-sdk` terminal0 and native26.760s remain bounded evidence.

Final rebase preserves Root Account %lld · %@ catalog key and current generated graph reference; no graph file is copied by this overlay.

Separate graph.patch generated with tools/verify-project.py --write in temporary committed-base source trees, exit0. Entry patch is relative to c302033a graph; Notification patch is relative to graph after Entry. The diffs add only their own public/native tests and Notification test wrapper. Shared graph was not edited. Do not wholesale copy when other graph work has advanced; regenerate current integration instead. No build cache or extra compiler lane created.

Root fresh SDK audit-accepted-sdk.log completed TEST BUILD SUCCEEDED, including the exact same-file configure extension and DEBUG-only read-failure wrapper.
