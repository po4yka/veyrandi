## Context

CI 39482273595 attempt 1, UI2, reports two cells instead of one on Overview. MoreMenu adds native.overview.customize only on Overview when its presentation binding exists. The handoff More table requires Customize Overview there; the other roots do not receive that binding.

## Decisions

Keep the existing public selector and accepted first-account setup. Assert exactly two ordered cells on Overview: shell.more.amounts, then native.overview.customize. Require the English command labels and one matching button per cell. Other roots keep exactly one shell.more.amounts cell and no Customize Overview command. Keep the original Hide amounts first-item and menu dismissal checks. Do not replace exact inventory with a contains-only check.

This corrects a fixture oracle. The actual hosted selector failure is its RED boundary; production TDD is not applicable because app behavior is unchanged. Existing privacy toggle journeys remain independent checks.

## Risks / Trade-offs

The retained UI2 export has setup screenshots only, not a failing-menu screenshot. The exact count failure, current source and handoff establish the mismatch; a current native rerun must prove the corrected inventory and privacy behavior. Static validation does not provide that credit.
