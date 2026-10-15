# Evidence

Base: `1b7f3a3417fdaa246104e0b4e258f904ce960606` in an isolated candidate. Main, its index and foreign work remain untouched.

The first diagnostic run changes only observations around the existing helper. This is not a production behavior change. A test-positioning implementation requires actual failure evidence before its red/green claim.

Dedicated Simulator: `CE50DF22-FE01-4B6F-BB31-F6781AF90D1F`, released by its previous owner and observed shutdown in the inventory. The full-gate device `B02ABC36-F51E-4F69-B40C-E16CBC78DC94` is outside this task.

## Diagnostic compilation

The first gated diagnostic attempt stopped with exit 65 at 14:24:35 UTC. The new attachment code concatenated an optional `XCTAttachment.name`; no UI method executed. Both diagnostic helpers now use a local nonoptional name. This compiler failure is not the original test red. Its log and result remain in `.local-output/analysis-diagnostic/run.log` and `original-russian.xcresult`.

The corrected diagnostic-only run was queued but never admitted. Once the original full-gate bundle became readable, its actual failure recording supplied the missing evidence. Only the verified owned queued process was canceled; session 83535 ended with exit 75. No diagnostic UI method executed. Process and missing-admission checks are saved in `.local-output/analysis-diagnostic/queue-cancellation.json`.

## Original observed red

The original bundle is `.local-output/native-inventory/audit-full-native-gate/.local-output/tests-all-20261015T131724Z-23872.xcresult` in the parent checkout. The aggregate was explicitly interrupted after its failures; it is not a passed gate. Its Russian contrast method failed at line 90 with `Measure complete visible text.` before contrast sampling.

Original exported evidence is in `audit-full-native-gate/.local-output/full-native/original-reds/analysis-ru` and sibling `analysis-ru-activities.json`. Recording `3674C0D7-44C1-45A6-932A-0460E2C14CDA.mp4` begins at epoch 1792071527.990. The eight native swipe activities alternate down/up at epochs 1792071617.679, 1621.000, 1624.139, 1627.439, 1630.587, 1633.871, 1637.026 and 1640.285. The containment failure follows at 1643.557.

Decoded unmodified recording frames at 89, 92, 95 and 98 seconds show the same two-line `Данные счетов` header alternating above the navigation area and near the bottom. They are saved in this candidate's `.local-output/original-geometry-evidence/analysis-*.png`. The original generic UI snapshots contain only an application frame, not the target AX frame. The recording and alternating gestures establish scroll overshoot; they do not establish a production layout or color defect.

## Minimal correction and observed green

The helper now uses the repository's existing bounded slow coordinate-drag pattern, inside the collection that contains the actual target. It moves by 15–35% of that viewport according to overflow. The eight-attempt bound, original window-inset-100 full-frame assertion, pixel algorithm and 4.5:1 floor remain unchanged. Production source and launch configuration remain unchanged.

The same English and Russian AX5 class ran through `build-gate -- mise exec -- bash .local-output/run-positioning-validation.sh`, which invokes the repository's existing Xcode flags with `-only-testing:VeyrandiUITests/NativeAnalysisContrastTests`. The analysis result and log are `.local-output/analysis-diagnostic/fixed-analysis-class.{xcresult,log}`.

Actual admission was 14:56:52 UTC with inherited `BUILD_GATE_HELD=1` and slot 1. The English method passed in 81.855 seconds and the Russian AX5 method passed in 187.950 seconds. The result summary records 2 passed, 0 failed and 0 skipped. Xcode and the analysis wrapper exited 0 at 15:02:13 UTC.

The Russian attachment export shows the completed header frame `(16, -29.333, 370, 145.333)` before the first drag, then y=90 before the second, then y=181 at the successful boundary. The unchanged viewport is `(0, 100, 402, 674)`. History detail is fully contained at y=116 with height 145.333. The actual boundary screenshots `E2B159E9-1068-444E-B630-FB53FFFF4581.png` and `8097F5E2-7844-4B8E-A4A9-9F690C4E3148.png` were inspected. Their full headers are visible. Captures and exact geometry are under `.local-output/analysis-diagnostic/fixed-russian-attachments/`.

`mise exec -- ./tools/lint.sh`, both owned strict spec validations and `git diff --check` passed. The final source diff preserves all contrast and containment assertions.

## Acceptance limits

The first pass is focused acceptance on committed base `1b7f3a34` and its captured assets. Other work changed color assets on Main during that run. The separate backup run in that gate failed at the initial setup spinner before reaching restore; it does not invalidate the two executed analysis methods and does not prove the backup fix.

## Current composed assets and startup correction

The parent authorized a guarded fast-forward of this isolated candidate to `054b751be818574b6c596e1b4e65ffe15fce2cb0`. Both owned test preimages were identical; their edits and new specs were preserved. All five current color assets and the current graph are included. Only the separately reviewed notification-startup correction's three code files were then copied under exact preimage guards. `.local-output/current-composition.json` records those paths and hashes; no diagnostic production instrumentation was copied.

`build-gate -- mise exec -- bash .local-output/run-current-positioning-validation.sh` admitted at 15:14:46 UTC with inherited slot 1. The complete analysis class passed again: English 96.259 seconds, Russian AX5 202.628 seconds, 2 passed, 0 failed, 0 skipped, Xcode and analysis wrapper exit 0 at 15:21:59 UTC. Exact logs, result and summary are `.local-output/analysis-diagnostic/current-analysis-class.{log,xcresult}` and `current-summary.json`.

The current-assets completed header remains fully contained at `(16, 181, 370, 145.333)` inside `(0, 100, 402, 674)`. The current screenshot `DCFD8834-BCDF-4FA8-8B41-0F2430227563.png` was inspected and shows the complete two-line header. It and exact hierarchy geometry are under `current-russian-attachments/`.

This proves the bounded analysis positioning correction against those current composed assets and reviewed startup correction. It does not prove full-app, physical-device or VoiceOver acceptance. The parent owns final combined source and full Simulator gates.
