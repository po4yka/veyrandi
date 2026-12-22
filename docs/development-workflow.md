# Development workflow

Living specs in `docs/specs/` state the current product and workflow behavior. `docs/backlog.md` holds planned work. [Testing policy](testing.md) owns coverage, validation, result reuse, and stopping. Use the smallest complete implementation for the authorized scope. The pre-release data policy in `AGENTS.md` remains in force.

## Specs

Each capability has one spec, `docs/specs/<capability>.md`. A spec states behavior that exists in the code now, so that an agent can check its work against it. Planned behavior goes into the backlog, not into a spec.

Before you change behavior, read the spec whose `paths:` front matter covers the files that you change. If the behavior changes, update the spec in the same commit as the code. Derive expected results from the spec, not from the implementation: a spec that follows a wrong implementation hides the defect. Review the spec diff before the code diff.

A spec has this structure; `tools/check-specs.py` checks it:

```markdown
---
paths:
  - Sources/VeyrandiUI/Summary
  - App/NativeSummaryComposition.swift
---
# summary-card Specification

## Purpose
One sentence: what the capability does for the user.

## Requirements

### Requirement: Hero figure

The hero figure SHALL show one value on one line.

#### Scenario: Positive value in English

- **WHEN** the Difference is +2031.78 EUR and the locale is English (United Kingdom)
- **THEN** the hero shows "+€2,031.78"
- Test: `SummaryCardTests/positiveValueInEnglish`
```

- `paths:` lists the folders and files whose behavior the spec owns. A path is a prefix of whole path parts. A new capability gets a new spec with its paths; do not make a second name for the same contract.
- A requirement uses SHALL or MUST. Each requirement has at least one scenario with a **WHEN** line and a **THEN** line with an observable result. Include invalid inputs, failures, boundaries, and privacy controls when they apply.
- A scenario names the test that asserts it with a `Test:` line when such a test exists. Add the line when you write or find the test; the check does not require it yet.

The commit-msg hook warns when a commit changes code that a spec covers and does not change that spec. When the behavior stays the same, for example in a refactor, add the trailer `Spec-Impact: none` to the commit message. The hook also notes a commit that changes the code, its tests, and its spec together: review that spec change with extra care.

## Backlog

`docs/backlog.md` has one section for each planned piece of work: why it exists, the open requirements in the spec format with a `Target spec:` line, and the open tasks. When you implement an item, move its requirements into the target spec and remove the item in the same commit as the code. A requirement whose heading starts with "Check:" needs a code check before work starts: it can be already implemented or no longer wanted.

## Plans and decisions

Keep a plan for one session out of the repository: use plan mode, or a file in the ignored `.plans/` folder.

Record a non-obvious trade-off as an ADR in `docs/adr/`. A plan does not keep the reason for a decision, and without the ADR a later change can undo the decision as an "improvement".

### Long runs

An autonomous run of several hours or more keeps its state in `.work/<task>/progress.md` on its branch: the goal, the done criteria, and a log of decisions and dead ends. The file survives context compaction and a new session; the session start hook names each open file. Delete the folder in the last commit of the branch, so that it does not reach `main`.

## Implement a bounded slice

The user's clear implementation request authorizes its scope. Ask only about ambiguity that materially changes scope, correctness, or external impact. Keep unrelated work outside the change.

SwiftUI code is the only design source. For a screen change, read the DESIGN.md sections that its section map names. To compare design options, use [ios-ui-prototype](../.agents/skills/ios-ui-prototype/SKILL.md); no HTML artifact is made.

Select the authorized behavior and inspect its callers and existing coverage. Apply [test value](testing.md#test-value), make the smallest complete change, and batch related edits before [selected checks](testing.md#select-local-checks). Preserve meaningful assertions and failure handling; fix failures at their cause.

When test-first work is selected, observe the expected behavior failure, make the smallest fix, and observe the same test pass. A compiler error or broken fixture is not a behavior failure. Other work does not need an artificial red/green cycle.

For screen changes, inspect affected behavior and existing references. Snapshot recording does not establish native behavior or a comparison pass.

## Verify

Map each changed scenario to a test or a manual check; several scenarios can share one result. Keep logs in `.local-output/`. Report the commands, the outcomes, and the material gaps in the handoff or the pull request. When a check needs a run that the session cannot do, such as a live device or a complete lane, report the gap and add it to the backlog if it stays open. Review the diff for scope, privacy, incorrect data handling, and the current pre-release policy. The `spec-verifier` agent does this mapping for a larger change.

Use normal Git authority rules after validation.

## Changes without production behavior

Simple wording and link corrections need text and link review plus `git diff --check`. For refactors, tooling, documentation, and dependency edits, select checks by the affected boundary under docs/testing.md, and add `Spec-Impact: none` when covered code changes without a behavior change. Do not add tests or files solely to satisfy a template.

## CI and limitations

CI installs the pinned runtime through mise and npm dependencies through `npm ci --ignore-scripts --no-audit --no-fund`. `tools/check.sh` runs `tools/check-specs.py`, tooling regression tests, and the existing Swift gates. A spec with a broken structure or a covered path that does not exist fails the gate. A change of only `docs/specs/` and `docs/backlog.md` runs the short `specs` scope in CI ([CI](ci.md)).

Report a remote CI pass, signed device build, or App Store publication only after it is observed.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks: [`no-html-design`](rules.md#repository-rules), [`tools/check-specs.py`](../tools/check-specs.py), and the commit-msg hook ([`spec_impact.py`](../tools/git-hooks/spec_impact.py)).

Gate proof 1.

Gate proof 2.

Gate proof 3.
