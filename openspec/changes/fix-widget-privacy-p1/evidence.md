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
