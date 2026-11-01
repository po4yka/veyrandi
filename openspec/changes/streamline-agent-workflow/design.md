# Design

## Decisions

Keep one shared skill tree and the existing Claude symlink. Copy the three
relevant Ponytail skills from upstream commit
`09c434ab73ca43761c5d8b0c5d341926c2fba710`, with MIT notices, lock provenance, and recorded local policy adaptations.
The shared guide routes coding tasks to the core skill. Review and audit skills
remain on demand. Plugin lifecycle hooks and the optional usage board are not
needed; they add state outside this checkout.

Count active change directories without reading tasks at startup. Detailed
progress remains available through the pinned OpenSpec wrapper. Keep environment
warnings and archive exclusion. Retain all stop-hook safety checks; classify
paths once and avoid added-line scans where no marker patterns apply.

The local check table separates agent-only edits from shared tooling/build edits.
A prompt or hook edit has no app compilation or artwork-render boundary; those
checks remain in normal CI. Select command regressions for bounded tooling
changes and the full gate for broad impact or shared build inputs. This avoids a new command, check mode, or custom runner.

Use command-boundary hook tests for red/green and existing skill integrity checks
for discovery and content loading. Documentation and vendored prompts do not
change app behavior, so production Swift TDD does not apply. Preserve existing
Swift coverage and CI gates; no app build or Simulator run is needed.

## Test-suite follow-up

Keep test-value policy in docs/testing.md. Route the agent guide, implementation procedure,
and adapted skill guidance there. Existing
coverage can satisfy generic skill advice to add a test or assertion.

Remove the two identity-helper self-tests while retaining real project/identity
comparisons; retain the color-token CLI drift case instead of a second copy.
Remove exact JavaScript spelling and script-count assertions where the same
contracts already run in Node. Keep CSS, offline-resource and attribution checks.
Merge the duplicated FX empty-refresh journey into its existing write-path test,
including network origin, and use the catalog as query-boundary fixture input.
Keep the independent literal currency-catalog check and the 200/201 limits.

This is a test refactor and policy change, not new production behavior. No new
red/green test is required; run retained affected tests. No production abstraction,
coverage floor, test runner, application code, or CI inventory is changed.

## Validation-work follow-up

Keep edit hooks limited to session-path tracking and cheap migration reminders.
Formatting, project generation, lint, specs, skills, workflow and plist checks run
explicitly after an edit batch. Preserve stop safeguards and all required CI
checks. Removing eager commands avoids partial-spec failures and source rewrites
between edits without adding result caches, timers, or a validation scheduler.

Use docs/testing.md for input-based reuse and narrow local acceptance. A test
action already builds its products; an extra unsigned build is not required.
Normal builds/tests remain incremental. Fresh semantic builds remain necessary
for complete compiler logs, and normal CI retains its full inventory.
Capture the first token-matrix result on failure instead of running it again.
Extend existing command-boundary tests for these changed tool behaviors; no app
or Simulator build is needed for this workflow-only slice.

## Risks

Client discovery refresh may need a new session. Static path checks prove shared
files are readable, not that each installed client activated a skill. Report
client loading checks separately. Sampled session counts establish prompt size,
not cost or latency. Do not archive other changes based on checked tasks.

## Instruction consolidation follow-up

The shared guide owns authority and routing; docs/testing.md owns coverage,
validation and stopping; the development workflow owns OpenSpec mechanics.
Replace conflicting mandates where they load, including native scoped guidance,
shared skills and generated integrations. Preserve skill licenses and pins, and
record local adaptations in docs/skills.md with updated integrity hashes.
Instruction-only changes use text/link review, strict specs, shared discovery
and skill integrity checks. No application TDD or compilation is selected.

## Investigation follow-up

Keep investigation policy in the shared guide, with short routes from Ponytail
core and review. Existing Git/search/file tools are sufficient. Use the existing
workflow change to record bounded session evidence and text/integrity checks.

## Publication and CI follow-up

No push hook or local script needs removal. Keep publication policy beside Git
authority in AGENTS.md, and route workflow guidance there. Replace the security
guide's full check.sh-before-push instruction with its existing committed-history
scan, reusing valid scan results without requiring a full local CI cycle.

PR and main events validate different revision contexts and remain. The Apple
nightly run checks all semantic files, unlike normal changed-scope analysis, so
it remains. Security's daily audit has changing advisory inputs and remains.
Job-level draft conditions retain named check conclusions; ready_for_review
starts full normal acceptance. Avoid top-level path filters and keep current job
names, Mac trust predicates, Release/semantic/native checks and final union gate.
Scheduled and manual full-scope validation share workflow/ref cancellation;
changed-scope validation and explicit recording each have separate groups. No protected rule or merge queue is configured
in the read-only branch-rule inspection; no remote setting is changed.

Extend the existing workflow contract tests for these event, draft and
cancellation guarantees. Check their expected failure before the workflow edit,
then run affected contract/budget tests and existing actionlint/zizmor checks.
No app build is selected for trigger/policy changes.
