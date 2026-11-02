# Evidence

Scope: offline HTML prototype. No native UI, durable store, encrypted file, cloud/provider request, purchase or signed receipt is implemented or exercised. TDD applies at the public HTML controls; Swift/native persistence and Simulator TDD do not apply to these edits.

## Specification and incremental tests

`mise exec -- ./tools/openspec.sh validate complete-recovery-entitlement-workflows --strict --no-interactive` passed before implementation and after it.

`python3 -m unittest discover -s tools/tests -p test_recovery_entitlement_workflows.py` was run after each slice. The first sync slice was red because Delivery and recovery was absent, then green with 2 cases. Conflict/local-storage cases were red for missing review and full-storage copy, then green with 4 cases. Snapshot/restore cases were red for absent controls, then green with 7 cases. File/deletion cases were red for absent routes, then green with 11. Purchase cases were red for absent purchase routes, then green with 14. Grouped delivery, unknown review, malformed/atomic restore, refund/cancellation, independent Viewer purchase restore, provider confirmation, committed unknown restore and localized review added focused boundary coverage. Fixture corrections used the actual Entry Retry, re-rendered after protected data became available, and navigated through Backups before opening a snapshot; the independent financial/no-authority assertions were retained.

Temporary edit calculations created speculative outbox entries; the public edit-preview regression reproduced this and the trial boundary now suppresses transport tracking. A malformed archive fails before mutation; an injected interruption after commit preparation rolls back all affected session state. Source financial openings and actual records restore once. Replacement of Personal keeps its fresh-store identity and retains the later state in a recovery book. The existing replacement regression now requires the additional book rather than the earlier no-op count.

A Viewer could not restore a personal purchase because the command used book-write authority. Its public regression now passes through a separate protected personal purchase boundary without granting shared write rights. Cancelled/refunded purchases cannot create a renewed verified grant. Unknown restore resolves its original operation rather than making another book. Provider deletion needs a separate bound app-file confirmation.

Restore also overwrote the original book's command receipt. `MOCKUP_PATH="$PWD/.local-output/recovery-before-replay.html" PYTHONPATH=tools/tests python3 -m unittest test_recovery_entitlement_workflows.RecoveryReplayIsolationTests` reproduced the wrong record/book identity. Restored audit receipts now use a separate namespace, preserving the original command result.

Final focused suite: 25 tests passed in `.local-output/recovery-focused-final.log`. `PYTHONPATH=tools/tests python3 -m unittest test_root_mockup_p1.P1HygieneTests`: 10 passed in `.local-output/recovery-hygiene-final.log`. Four affected existing Settings restore/deletion/Russian regressions passed in `.local-output/recovery-legacy-final.log`. No assertion was relaxed to accept a no-op restore or false purchase right.

## Financial and authority examples

- EUR 1,000.00 − 8.00 = EUR 992.00 through full/deferred/unknown delivery; one upload operation and one device receipt.
- One conflict accepts 12.00 instead of 10.00, with 11.00 preserved as the other version: EUR 988.00 and one record.
- Snapshot at EUR 992.00, later expense 3.00: source EUR 989.00, new restore EUR 992.00. Replacement gives EUR 992.00 plus a separate EUR 989.00 recovery book.
- EUR 100.00 transfer without fee gives EUR 900.00 / EUR 100.00, one complete grouped delivery.
- Cloud-only removal, provider-file deletion, purchase and restored rights do not create a financial expense or change book membership.

## Browser and design review

Served the artifact with `python3 -m http.server 8766 --bind 127.0.0.1 --directory docs/design`. Inspected renders in `.local-output/recovery-browser/`: cloud-full light EN, full backup and restore review light EN, actual restored content in compact dark RU xxL, offer and verified rights in 1,210 pt iPad dark RU xxL, final localized human-readable backup scope in 375 pt dark RU xxL, hidden offer price and protected review. Actual browser restore produced one record and EUR 992.00. Pending purchase kept free access; matching simulated verification enabled paid access and kept EUR 992.00 and the Owner role.

No horizontal overflow was found in affected scrollers/value boxes. Large-text rows stack and scroll. A missing Renewal translation was observed and fixed; final RU/hidden price review contains the complete localized terms. Snapshot families now use human labels and the timestamp has localized date plus the explicit UTC review time. Protected review exposes no source names or values. Screenshots before these copy changes remain intermediate evidence. Console errors in the successful runs were limited to the served favicon 404. Taste A–C: no remaining findings on inspected final affected content. Browser geometry does not prove native VoiceOver, Liquid Glass, file protection or cryptography.

Mobbin and 60fps are unavailable in this session. Existing approved Settings/forms and native component guidance supplied the structure. System/provider/Store states and receipt identifiers are synthetic, and no live acceptance claim is made.

## Repository gate

`build-gate -- mise exec -- ./tools/check.sh`: passed, exit 0. The final gate ran 2,191 Python tests in 137 workers with zero failed workers/import errors; 2,150 Swift tests across seven package runs; production line coverage 93.13% against 93.08%. Project/skill validation, privacy manifest, lint, strict specifications and workflow/security scanning passed. Log: `.local-output/recovery-repository-final.log`.

`git diff --check` and final scoped diff review: passed. Unrelated work is preserved; no push is included in the request.
