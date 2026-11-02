## Context

Closed original phone outcome `.local-output/russian-phone-chrome-current/outcome.json`, SHA256 `b300dd9ba01c6324ca6d17f1e83a8a891d009a0d71afa2e9886ce3451399c3de`, records the original method failing240.287s at `ShellIPadTests.swift:165`. Portrait passed its empty-result wait; Landscape failed after the Search/keyboard assertions. Source: HEAD24477ad, source6565/becb1b. The exact Russian empty text remains “Подходящих операций нет”.

Original failure AX `1622DB21-874A-47F1-A074-7E94179D9453.txt` shows empty focused Search, Close, native results List(0,212,874,224), and keyboard top222. Select, Filters and Trash precede the lazy result. The existing root viewport correctly rejects the residual10points. Original movie247EC087-72BC-4C89-B366-0B0572C161AF.mp4 and its full unchanged PTS230 frame show the disabled empty-query submission button. Return is not an established route here. This does not establish an SDK defect or a query/data defect.

## Decision

The owner explicitly approved moving the original empty-result check past the existing Close. Preserve every original assertion, its expected value and timeout, the one Search tap and one native Close, selected-root/header checks and both poses. After the existing Close and root-content wait, use `positionNativeRootControl(result, root: .transactions, towardEndWhenAbsent: true)` with its unchanged eight-movement limit, geometry predicate and native gestures. Keep the exact empty-result wait, capture the resulting original full screen and AX, then continue the original header check. Failed arrangement still records failure and returns without earning journey credit.

This changes when one oracle runs. It no longer claims that the empty row is readable while the keyboard is open. Search activation, keyboard presence, hidden space Menu and unique reachable native Close are still required before the original Close. No second Close, Return, keyboard-hiding action, query edit, production reordering or financial mutation is added.

### Scenario: Active empty Search

WHEN the unchanged chrome journey opens Search, THEN require its field, active keyboard, hidden space Menu and exact unique native Close before the existing single Close. Do not infer active-keyboard empty-result readability from these assertions.

### Scenario: Empty result after native Close

WHEN the original Close returns to the same Transactions root, THEN arrange the original exact empty row using at most eight existing native movements, require the original exact text within its unchanged timeout, retain original screen/AX and continue the existing root header checks.

### Scenario: Result cannot be arranged

WHEN the root, geometry or exact empty row cannot be reached within that bound, THEN fail the fixture. Do not replace the text, hide commands, change data, extend a timeout or claim a complete native journey.

## Validation and limits

Production TDD is not applicable to this test-only ordering correction. Preserve the observed original native red. Strictly validate both affected changes before test application; inspect the exact held patch and run scoped format/lint/diff checks. Both complete original phone methods must then qualify under the same600-second per-method cap and1200-second two-method command cap, normal signed build, exact strict inventory, SDK[], actual emitter0/events0, source/toolchain/products/config/56-signature guards and owned cleanup. Static checks are not native green. Broader Search, active-empty-keyboard readability, full Simulator and final composed acceptance remain open.
