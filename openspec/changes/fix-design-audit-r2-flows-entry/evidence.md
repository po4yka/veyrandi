# Evidence

Production TDD is not applicable to this offline HTML artifact. Template tests run the real artifact script through tools/tests/mockup_runtime.cjs; layout checks use headless Chrome renders (motion=reduced for sheets). Native behavior, VoiceOver, and device checks are not run.

## AI change preview (R2F-05, R2F-06, R2F-12, R2F-17, R2F-18, R2F-27 part)

- Red first: `python3 -m unittest test_root_mockup_audit_r2_flows_entry` in tools/tests ran 10 tests with 9 failures (no pn-out class, no edit control, no totals label, no past tense, Russian pattern unchanged). After the edit the module passes (10 tests).
- Regression modules: `test_mockup_design_audit_p1.AiChangePreviewTests`, `test_root_mockup_audit_oct14_as`, `test_mockup_readiness_ai`, `test_ai_session_workflows`: 54 tests pass. `Apply 0 changes` in the P1 test became `Apply` (R2F-17).
- R2F-12: `pn()` marks a period with `pn-out`; a colon keeps hanging into the chip (CC-09, CC-10). The other chip sentences end with a plain period or a colon: no change.
- R2F-05: the After row is a button (`an-ai-cat:<id>`) that pushes a Category level with Back; the choice sets the target and returns to the preview.
- R2F-27 for the AI preview is declined: the owner decision of 2026-10-04 (DESIGN.md section 7) makes the change preview a large sheet.
- Renders (motion=reduced, frame=1, iPhone large): `.local-output/fix-r2f/aip-en.png`, `aip-ru.png`, `aip-cat.png`.

## Export result (R2F-10)

- Red first: `ExportResultTests` (4 tests) failed on the old text ("File prepared", "The share sheet opens in the app.", "Close the share sheet"). After the edit the 4 tests pass.
- The records export, the Settings export page, and the PDF result no longer describe the system share sheet. The records and Settings results read "File ready" with Share (primary) and Done. The simulated "closed share sheet" phase and its "Create file again" action are removed: the native share sheet opens over the result and the result stays. The PDF "share" result reads "Ready to share."
- Updated tests: `test_root_mockup_records` (File ready, PDF text, the Russian export levels; the closed-share-sheet test is removed with the phase) and `test_root_mockup_settings` (File ready). `python3 -m unittest -k export -k pdf test_root_mockup_records test_root_mockup_settings`: 24 tests pass.
- Share is a no-op in the prototype: the native share sheet is system UI.
