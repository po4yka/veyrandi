# Evidence

Scope: confirmed P2 findings from the final 2026-10-07 audit. No production app
behavior changes. Prose corrections do not require production TDD. Executable
mockup repairs use test-first generated-content and event checks. Browser rendering,
VoiceOver, native navigation, and visual adaptation remain unrun because the
browser tool denied this task and alternate rendering paths. No workaround used.

## 9. Repayment credit balance

DESIGN.md and F-044 now preview a credit balance and require confirmation for an
overpayment. The text matches domain-model lines 266-268, product-decisions line
73, data-model line 131, and capital-life-models scenarios (100 - 70 - 40 gives
credit 10). Invalid input and failed save remain distinct. Both F-044 local links
resolve. `git diff --check` passed. TDD is not applicable to this prose correction.

Task 9 structured review (`autoreview --mode local --no-web-search --max-priority P2`)
passed on an isolated copy of the staged patch with no actionable findings.
Strict OpenSpec validation passed before implementation and before this commit.

## 4. Recorded entry route

`python3 -m unittest tools.tests.test_upcoming_mockup_audit_p2 -v` first failed
because Add record opened Add subscription (two tests). The separate input and
in-memory save passed those tests. A third test failed for a future actual without
Dated after today; the repaired date label and range passed all three tests.
The parent reran all three successfully. EUR 12.34 on 9 September changes the
Recorded total from EUR 1378.22 to EUR 1390.56 without changing Planned.
An independent agent checked scope, invalid input, comma input, double save,
cancel, and list return. Structured isolated review through P2 passed with no
accepted/actionable findings. The first full check passed 124 Python and 506 Swift
tests; the later future-date regression passed separately. Log:
`.local-output/mockup-audit-p2-check-1.log`. Native and browser checks remain unrun.

## 1. Review settings retain drafts

`python3 -m unittest tools.tests.test_root_mockup_audit_p2 -v` failed with
`entry loses entry-title after mode:dark` before the repair. The same regression
passed after retaining live fields for each non-reset review setting and hash
change. It covers entry, reallocation, search, and AI question drafts across eight
settings/events. The audit, state, and localization suites passed 20 tests.
The parent reran the regression successfully. The first full check passed 124
Python and 506 Swift tests. Isolated structured review through P2 reported no
accepted/actionable findings for this repair. Browser focus remains unrun.

## 6. Widget scope and period

`python3 -m unittest tools.tests.test_widget_mockup_context.WidgetMockupContextTests.test_small_widgets_retain_scope_period_and_freshness -v`
failed with `cash must identify its space`. After the repair the context and
privacy suites passed four tests. Small widgets retain Personal and their period
or as-of date, and stale captions add the update time. The test covers both text
settings and visible/hidden states. DESIGN.md now matches F-084.
The first full check passed 124 Python and 506 Swift tests. A structured review
claim of generic StandBy name disclosure was rejected: the existing generic branch
uses separate templates, and its day/night privacy regression passed again.
Review with that unchanged boundary supplied then passed with no actionable P0-P2
findings. Native speech and normal/larger-text layout remain unrun.

## 7. Accessible freshness

The focused `test_accessible_widget_labels_keep_freshness_scope_and_private_periods`
regression failed with `cash.s freshness` before the repair. All 14 widget layouts
now give Updated 08:12 for stale data in their accessible labels. Hidden labels
retain only safe scope and period information. The context and P1 privacy suites
passed five tests; the parent reran them successfully. Permission combinations
still keep generic StandBy private. Isolated structured review through P2 passed
with no actionable findings. Actual VoiceOver speech remains unrun.

## 2. Explicit draft dismissal

`python3 -m unittest tools.tests.test_root_mockup_audit_p2.RootMockupAuditP2Tests.test_dirty_entry_dismissal_keeps_or_explicitly_discards_fields -v`
failed with `Close must ask before discarding`. After the repair, Close, Cancel,
and Escape share the dirty-entry guard. Keep editing restores fields and form or
review; Discard clears the draft. Date-only edits, clean close, Russian copy, and
Escape from the question are covered. All 91 root mockup tests passed.
The second repository check passed 129 Python and 506 Swift tests
(`.local-output/mockup-audit-p2-check-2.log`). Isolated structured review through
P2 passed with no accepted/actionable findings. Browser focus remains unrun.

## 3. Return to source records

`python3 -m unittest tools.tests.test_root_mockup_audit_p2.RootMockupAuditP2Tests.test_record_back_restores_source_scope_scroll_and_focus -v`
failed with `overview record needs Back to its source list`. The repaired route
stores the parent sheet, scroll, and originating record action. Back restores them
without changing period or space; Close exits the task. Hidden mode drops the
private route. Overview category, selected Cash flow week, Analytics previous-week
Cash flow, and Analytics category routes pass. All 92 root tests passed and
`git diff --check` passed. Isolated structured review through P2 returned no
accepted/actionable findings. Actual browser focus remains unrun.

## 8. Visible row counts

Two context regressions first failed for missing `3 of 6` and a missing count node.
Upcoming medium now states 3 of 6 items beside its full EUR 828.89 period total;
the three listed values remain EUR 756.99. Accounts and the other fitted lists
also report shown/total counts. Tests supply controlled CSSOM bounds to exercise
shrink-to-zero, row restoration, and repeated fitting without duplicate labels.
This tests the algorithm, not rendered geometry. The parent reran the context and
privacy suites: seven tests passed. `git diff --check` passed. Isolated structured
review through P2 returned no accepted/actionable findings.

## 11. One expandable agenda

`test_planning_days_scroll_one_agenda_and_expand_without_changing_scope` failed
with `Planning needs one day-grouped agenda` before the repair. The day button
now requests scroll and focus on one agenda group without opening a dialog.
Expand/Collapse retain selection, records, period, and space; Monday/Sunday order
and month offsets follow the review preference. Empty dates state fixture limits.
All 93 root tests passed; strengthened focused checks passed four tests. An
independent agent also checked October expansion, Rent on 1 October, and hidden
mode. A structured claim that fmt leaks hidden values was rejected against the
existing formatter and private root template; review with those dependencies
confirmed passed with no actionable P0-P2 findings. Actual scroll geometry remains
unrun. This validation used the owned snapshot; later concurrent root-sheet edits
in the shared checkout are outside this repair.

## 5. Subscription draft ownership

Public-event regressions first observed trial reset after repeat/back and loss of
the typed custom name. The repair removes render-time draft regeneration and
keeps explicit review presets separate from navigation. Amount, name, and Note
update the retained draft. Further observed reds covered clean-to-dirty Close and
backdrop dismissal, and initial candidate defaults from picker presets (12.99
instead of 50.50). Current-state dismissal guards and a correct initial selection
flag repair these paths. Subsequent service changes preserve edited values.
A reported Repeat Back defect was rejected: the control explicitly returns to
filled, and the exact event sequence passed an added guard regression without a
behavior change. The isolated task-5 suite passed eight tests; the combined
calendar suite with week-start coverage passed nine. Structured review of the
stable corrected snapshot through P2 passed with no actionable findings. An
intermediate review was invalidated by a changed test snapshot and was rerun.
Saved subscription remains a declared simulation; no native persistence is claimed.

## 12. Summary actions and artifact ownership

The summary regression first failed with `overview summary needs native keyboard
activation` (`P != BUTTON`). Overview, Planning, and Capital sentences now use
single HTML buttons and open matching scoped details. Category context actions
support context-menu and Shift+F10 input without nested controls. Focus returns
to the sentence. The map in docs/design/mockups/README.md assigns composition,
interaction, and remaining native acceptance responsibilities.
The isolated audit suite passed five tests, and all 94 root tests passed. A
stronger Overview check confirms that selecting a chart week does not narrow the
monthly summary; the focused test passed again. Isolated structured review through
P2 returned no actionable findings. Tests establish semantic markup and dispatched
events, not actual keyboard or VoiceOver behavior. A Python regex string escape
was also corrected without changing its JavaScript pattern.

## Integration evidence

The isolated owned set passed `./tools/check.sh`: 138 Python tests and 506 Swift
tests, strict specifications, project generation, skills, manifests, lint, and
security checks. Log: `/tmp/veyrandi-p2-integration-check-final.log`. The first
isolated run passed Python tests but failed project comparison because its
checkout basename was `repo`. Renaming only that temporary directory to
`veyrandi` restored the repository's expected XcodeGen package name; no tracked
project or check was changed to bypass the gate.

Concurrent changes in the shared root mockup redesign sheets and record pages.
An earlier shared-root run observed eight failures at old entry, close, account,
search, date, and hash boundaries. The same 94 root tests pass for the owned set.
Those unrelated edits are preserved and excluded from these P2 commits; this
result does not certify their integration. Concurrent Difference card and private
CI commits are also preserved. No browser or native acceptance was run.
An independent agent mapped all final audit P2 findings to these twelve repairs
and checked 41 owned local Markdown links without a missing target.

## 10. Week-start preference

The calendar regression first failed with `Week-start preference is missing`.
Monday and Sunday controls now rotate weekday headings and cell offsets while
retaining selected dates, labels, records, and totals. The validated weekStart
hash field persists the preference; unsupported values are ignored. DESIGN.md
now treats Monday as the demo default, consistent with product-decisions.md.
The combined calendar suite passed nine tests. Isolated structured review through
P2 returned no accepted/actionable findings. The complete owned set passed the
138-Python / 506-Swift integration gate described above.

## Completion

All twelve atomic repairs correspond to confirmed findings in the final audit.
Each repair has its own commit on main. No push, deployment, native implementation,
or browser-policy workaround was performed. Final strict change validation and
staged whitespace checks passed. Review results are scoped to owned source and
mockup event/generated-content behavior; parallel shared-sheet edits remain
separate from this acceptance.
