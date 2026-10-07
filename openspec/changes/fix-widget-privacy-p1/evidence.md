# Evidence

Scope: the offline widget artifact and its privacy explanation. No application,
entitlement, persistence, or service behavior changes. Production TDD is not
applicable. Artifact behavior uses observed test-first checks at the generated
content boundary. The prose correction uses source and text review.

Before implementation, `./tools/openspec.sh validate fix-widget-privacy-p1 --strict
--no-interactive` passed. Existing canonical requirements remain unchanged.

Browser file navigation was denied earlier in this chat. No alternate browser,
local server, or rendering path was used. Layout, screen-reader speech, device lock,
and native WidgetKit acceptance remain unrun.

## Account subtitle

`python3 -m unittest tools.tests.test_widget_mockup_privacy -v` first failed
`test_account_original_and_reporting_amounts_follow_hidden_mode` with
`Hidden content exposes 2,350.00`. After the repair the same command passed one
test. Parent and independent reviewer each confirmed that result. The test checks
the actual medium Accounts template and its accessible label across visible,
hidden, and visible states. Normal output retains GEL 2350.00 and EUR 822.50;
hidden output contains neither. `git diff --check` passed.

`./tools/check.sh` passed: 118 Python tests and 506 Swift tests, plus specification,
project, skill, manifest, and lint checks. Log: `.local-output/widget-privacy-p1-check-1.log`.
Structured autoreview with `--mode local --no-web-search --max-priority P1` passed
on an isolated copy of the staged paths. It reported no accepted/actionable findings.
The first local review attempt could not include an unrelated large untracked
mockup; that file was left intact and excluded from the isolated review.

## System privacy explanation

DESIGN.md now separates app surface permission from system-controlled redaction.
The generic default and the priority of hidden mode and app lock remain explicit.
It does not claim that `privacySensitive` alone hides data until device unlock.
The text and link were checked against Apple's
[Hide sensitive content](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension#Hide-sensitive-content)
section, retrieved on 2026-10-07 from the official documentation and its Markdown
version. That source states that WidgetKit redacts when the person chooses to hide
privacy-sensitive content. Native enforcement remains a platform validation gate.

TDD is not applicable to this prose correction. `git diff --check` passed, and
the first full repository check already included this exact DESIGN.md edit.
Structured autoreview with `--mode local --no-web-search --max-priority P1`
passed on the isolated staged documentation paths with no actionable findings.

## Lock Screen spending status

`python3 -m unittest tools.tests.test_widget_mockup_privacy -v` first passed the
account test and failed
`test_lock_screen_financial_cues_require_permission_and_visible_amounts` with
`Generic Lock Screen exposes Ahead of pace`. After removing the generic status,
the same command passed two tests; the parent confirmed the result. The new test
covers permission and hidden-mode combinations, safe dates and counts, absence of
financial bars, and generic output invariant under changes to spending and pace.
Permitted visible output retains its financial amount, status, and bar.

The independent reviewer found no in-scope P1 defect and checked stale states,
permission transitions, and invariance under changed financial values.
`./tools/check.sh` passed with 119 Python tests and 506 Swift tests.
Log: `.local-output/widget-privacy-p1-check-2.log`.
Structured autoreview with `--mode local --no-web-search --max-priority P1`
passed on the isolated staged status repair with no accepted/actionable findings.

## StandBy surface permission

`python3 -m unittest tools.tests.test_widget_mockup_privacy -v` first passed the
two existing tests and failed `test_standby_day_and_night_require_surface_permission`
with `Generic StandBy exposes €`. After the repair the same command passed three
tests; the parent confirmed the result. Day and night variants use the same
permission decision. The test checks allowed, generic, and allowed transitions
with hidden mode both off and on. Generic output has safe dates and day counts,
with no financial amounts, names, ratios, or pace status. Permitted visible output
keeps its amount, exact accessible value, and bar. Home Screen amounts remain
independent of the Lock Screen surface permission.

The independent reviewer checked all four P1 repairs, including 12 combinations
of permission, hidden mode, and stale state, reverse transitions, and generic
output invariant under changed financial values. No remaining in-scope P1 defect
was found. Structured autoreview with `--mode local --no-web-search --max-priority P1`
passed on the isolated staged StandBy repair with no accepted/actionable findings.

## Final integration

`./tools/check.sh` passed with 120 Python tests and 506 Swift tests, plus the
specification, project, skill, manifest, and lint checks.
Log: `.local-output/widget-privacy-p1-check-final.log`.
The three widget regressions passed. Strict OpenSpec validation and
`git diff --check` passed. Browser rendering and native acceptance remain unrun
as stated above; generated-content checks do not establish layout or device-lock
behavior. The unrelated Difference card edits were preserved and excluded from
these repair commits.
