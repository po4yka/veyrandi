# Evidence

Scope: the quoted fresh personal/shared-space record mockup gap. All writes remain synthetic and session-only. Native UI, durable storage and real shared transport are excluded.

Public boundaries: setup/account/entry, current-space record rows, detail/Edit, Select/batch, attachment/location and supported expense Split/undo actions. Role/failure/hidden states use review-fixture inputs. The checks below distinguish event regressions, browser observations and native gaps.


## First record and correction

- `PYTHONPATH=tools/tests python3 -m unittest test_space_record_journeys.FirstRecordJourneyTests`: row routing failed in both fresh and shared spaces, then passed after current-space lookup and common routed rows.
- Correction preview did not show the space expense change; current-space metrics repaired it. The same class then passed 2 tests covering both spaces, failed save/retry, exact EUR 940.00 to 935.00 account effect and unsaved duplication. Initial duplicate action spelling and the expected existing label punctuation were corrected as test setup, not counted as behavior red.

## Select and recovery

- `PYTHONPATH=tools/tests python3 -m unittest test_space_record_journeys.SelectionJourneyTests`: Select was disabled for both spaces, then the batch scenario passed after removing the demo-only gate and using current-space rows/metrics. The count label follows existing copy (2 selected).
- Current-space Trash was empty after successful batch deletion; the trash/restore regression supplied a red, then the common scoped trash source and settings route repaired it.

## Evidence, classification and Split

- Transfer selection initially counted principal as expense. The regression then passed after excluding transfer rows from selected actual totals; transfer detail and Edit preserve the two account legs.
- Shared saved-place search initially showed Personal saved places. Current-space suggestions and explicit target-space place creation repaired the isolation regression. Attachment replacement failure/retry and removal preserve the payment.
- Split undo initially showed no current-space category effect. Scoped actual metrics repaired the preview. EUR 35.00 plus EUR 25.00 preserves the EUR 60.00 payment and EUR 940.00 balance; the first part retains the attachment and undo restores the source.
- A typed category was absent from detail correction choices. The new category journey supplied red, then passed after using the space category contract in detail, row and batch choices. Existing payee rule review now changes current-space records atomically and respects failure. A single restore now keeps Trash on storage failure and offers retry. Follow-up assertions found a typed category labeled Uncategorized in effect previews and missing from Duplicate; active category labels and the duplicated category ID repaired both red cases.

## Authority and adaptive review

- A late Viewer role wrote the edit, and removed membership defaulted to Owner. Commit authority and missing-membership denial repaired both red cases. Draft EUR 65.00 survives while the original EUR 60.00 effect remains.
- Shared batch Undo was unavailable, then passed after the common notice and guarded write path. Viewer denial and store failure retain the undo; restored authority and storage permit one reversal.
- Foreign record and split routes return no readable record and no mutation. A stale raw Split undo confirmation initially removed foreign parts; the target-space guard then passed the failing regression. A stale category-row command also supplied a null-target failure; it now rejects an unavailable target before building its patch.
- Select initially cancelled itself when an iPad detail was open. Clearing the detail selection when entering Select repaired all four EN/RU fresh/shared red cases. EN/RU larger-text iPad event tests retain current-space list/detail routing and hide the detail values. Viewer attachment reading, unavailable-file metadata, denied location access, location failure and retained text are exercised separately.
- `PYTHONPATH=tools/tests python3 -m unittest test_space_record_journeys`: 15 tests passed before the final stale-undo extension; the updated permission class passed 3 tests afterwards. Each fresh/shared subtest uses the actual setup/account/entry actions. Review-fixture role/store inputs are synthetic.
- The existing shared-space test expected Select to be absent. It now expects the new Select contract while retaining the assertions that switching spaces clears selection and the empty shared fixture has no rows. Its focused run passed.
- A 235-test existing-area run found only that obsolete Select expectation. A 79-test run including the new journeys found the same expectation. These are intermediate runs, not final gate acceptance. The first full gate ran 1933 Python tests and failed only the second obsolete shared menu expectation in `test_root_mockup_settings`. That exact expectation now includes Select and retains privacy, private Trash isolation and invitation assertions; its focused test passed. The final gate is rerun with both contract updates.

- `PYTHONPATH=tools/tests python3 -m unittest test_space_record_journeys test_root_mockup_records.RecordsRecordEditSelectTests test_root_mockup_records.RecordsSplitTests`: 61 tests passed after the classification-effect label repair. Category/rule/attachment regressions: 54 tests passed. Design-index modules: 79 tests passed.

## Browser observations

The actual HTML script was served on loopback port 8765. Setup, entry, detail,
Edit, attachment, location, batch and Split controls were clicked in the browser.
The setup completion and Persisted spaces scenario used the existing synthetic
review inputs. Settled screenshots were stored under `.local-output/space-record-*`.

- Compact EN/light/normal: fresh EUR 60.00 detail and Edit were usable; failed EUR 65.00 correction kept the draft, retry produced EUR 935.00 and focus returned to Edit. Attachment and typed location saved. Split preview for the corrected EUR 65.00 showed EUR 35.00 Groceries and EUR 30.00 Eating out, with the payment unchanged.
- Landscape iPad RU/dark/larger: shared record opens in the detail pane beside its list; attachment and location are readable. Batch category preview names the selected record and both category contributions. Viewer can open Receipt.pdf metadata; Edit is absent.
- Final-source shared iPad Select: from an open record, More > Select clears detail, stays active and Select all selects the saved row. The RU selected expense is EUR 60.00 and the account remains EUR 940.00; the screenshot was inspected. Render audit: 17 visible targets, no findings.
- Render audit at the top of the shared iPad detail: 21 targets, no findings. Batch sheet audit: 4 visible targets, one scrim; only two intentionally clipped `.vh` accessible labels were reported. Screenshots confirm readable visible labels and reachable scroll content.

- Shared iPad hidden: no financial values or signs in the visible app; the detail pane gives the show-values instruction. Audit: 12 targets, no findings. A stale Editor-to-Viewer edit produced the RU Access changed alert and retained the EUR 65.00 draft at EUR 940.00; restored Editor access allowed retry to EUR 935.00.
- Compact EN/dark/larger: detail values and names wrap legibly. The audit reports the scrolled detail row behind the floating tab bar as an overlap; clicking Attachment scrolls it into view and opens its sheet. The sheet audit reports only its intentionally clipped `.vh` Close label, with no small targets or overflow. This is shared scroll chrome, not blocked navigation.

- Accessibility/privacy skill review: synthetic-only data, active-space saved-place filtering and commit authority are retained; no native data flow, protected capability or privacy declaration changes. Actual browser keyboard checks: Select cancel returns focus to More; the Access changed alert starts on Retry, Tab moves to Keep editing and wraps to Retry; Escape dismisses the alert and keeps the draft.

No native code, Simulator, VoiceOver speech, real permission dialogs, real file
reader, durable store, remote role change or provider was exercised. Existing
sample attachment metadata is not proof of real file rendering. Broader product
and first-release acceptance remain open.

## Final validation

- `build-gate -- mise exec -- ./tools/check.sh`: passed with exit 0. Full Python suite: 1933 tests, 121 workers, zero failed workers and zero import errors. Swift package tests: 2150 passed. Production line coverage: 93.13 percent (21178/22740), above the 93.08 percent floor. Specification, workflow, secret, project, skill, privacy-manifest and lint checks passed. Log: `.local-output/space-record-check-final.log`.
- Final focused current-space/record Edit/attachment/Split/category/rule run: 115 tests passed. The subsequent EN/RU iPad Select extension passed both adaptive methods (four space/language subcases plus evidence-reading recovery). The final foreign-origin Trash isolation assertion passed its focused test and changes no source.
- `PYTHONPATH=tools/tests python3 -m unittest discover -s tools/tests -p 'test_design_index*.py'`: 79 tests passed.
- `./tools/openspec.sh validate complete-space-record-journeys --strict`: passed. Staged whitespace and scope review passed; only HTML/design/audit/OpenSpec/test files are included. Native source is unchanged.
- All requested local work is complete. No push, publication, external write or native acceptance is claimed.
