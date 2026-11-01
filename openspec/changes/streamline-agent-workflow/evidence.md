# Evidence

## Audit and scope

Reviewed the module graph and sampled typed identities, FX coalescing, decimal
parsing, preferences, card/typography tests, build scripts, CI reuse, shared
instructions, skills, and hooks. The sampled abstractions protect current
contracts; no safe production abstraction or test deletion was established.
CI already reuses compiled products. Its security, signing, inventory, and
ownership checks remain necessary.

Local history was available: 12 recent Claude review sessions, one implementation
session, and three bounded project logs from the other client. Two October 20
sessions each received a 6,657-character startup inventory for 138 changes.
Repeated build/check commands crossed edits and merges, so the sample does not
prove those runs were redundant. Coordination waits alone do not establish waste.
Raw session content remains local.

Architecture guides described Persistence and financial screens as unimplemented,
although the manifest and source already contain them. Those status snapshots now
point to manifests and current sources. The CI description now matches changed-file
analysis on main pushes. Validation ownership stays in docs/testing.md. Its local selection table now
uses affected hook tests and skill/discovery checks for agent-only edits. Executable
skill tools, shared validation scripts, build configuration, and normal CI retain
the repository gate; no new check command or mode was added.

## Observed behavior checks

The public boundary is `tools/agent-hooks.py` with hook JSON on stdin.

- `python3 -m unittest discover -s tools/tests -p test_agent_hooks.py -k SessionStartTests`:
  red, three expected failures; green, three passes after compact startup.
  Covers zero/one/250 changes, archive exclusion, detail command, environment warnings.
- `python3 -m unittest discover -s tools/tests -p test_agent_hooks.py -k test_documentation_stop_checks_whitespace_with_bounded_git_commands`:
  red, eight Git subprocesses; green, five, retaining both tracked and untracked
  whitespace findings. Other stop tests retain Swift marker and session safety.
- `python3 -m unittest discover -s tools/tests -p test_agent_hooks.py`:
  44 tests passed in 10.154 seconds.
- `python3 tools/verify-skills.py`: 47 skills verified, including licenses,
  pinned provenance, content hashes, resource paths, and the Claude discovery link.
- Claude Code 2.1.310, read-only print session with Read/Skill tools, project
  settings only, empty MCP config and no session persistence: discovered all
  three names, invoked the core skill, read all three through `.claude/skills`,
  and confirmed `CLAUDE.md` imports the routing guide.
- CLI 0.164.0, ephemeral read-only session: discovered/read all three through
  `.agents/skills`, loaded the routing guide, and confirmed file identity through
  the Claude symlink. Its preliminary Git status failed because read-only sandbox
  access prevented Git LFS temp writes; skill reads and identity checks passed.
  No client settings were changed. Full plugins, mode persistence, and usage-board
  behavior are outside this skill-only integration.

## Measured changes

On the same 151-directory inventory, the startup inventory line falls from 6,928
to 84 characters; total context falls from 7,191 to 347 characters. Startup no
longer reads individual task files. The count includes this change.
AGENTS.md falls from 188 to 114 lines (1,488 to 919 whitespace words).
docs/agent-workflow.md falls from 181 to 97 lines (1,663 to 675 words).
The docs-only stop case removes three of eight Git calls (37.5%).
These are prompt-size and process-count measurements, not measured time, model
quality, token, or cost savings. Reduced latency and maintenance are expected benefits.

## Integration checks and limits

Production TDD does not apply to documentation and vendored prompts; hook behavior
has observed command-boundary red/green evidence above. No application sources,
Swift tests, permissions, production dependencies, or CI gates changed. The local
acceptance table changed as described above; it does not alter CI enforcement.

`build-gate -- ./tools/check.sh` passed artwork/LFS, exact native icon assemblies
and index, strict active/canonical and 112 archived specs, actionlint, offline
zizmor (seven existing suppressions), and gitleaks (3,677 commits; no leaks).
It then stopped at the missing pinned browser cache in this fresh worktree.
`python3 tools/mockup_browser.py install` installed and verified the pinned cache.
A continuation of the unchanged check script from the Python-suite line was
queued through build-gate. It waited over four minutes for other sessions, then
acquired a slot despite a stop signal and began the broad Python suite. The
continuation process tree was stopped before suite completion (exit 137). No
broad-suite pass is claimed. Passed stages were not repeated.

The selected local checks passed: all hook regressions and client/skill checks
above, strict change validation before implementation and after final contract
edits, documentation path/heading-link review, and `git diff --check`.
The Git-call test was rerun after changing its limit to permit future reductions:
one pass in 1.178 seconds. Independent source review accepted the local-check
scope and found no safety or coverage regression.

The broad Python suite did not finish; generated-project/color/lint checks, Swift
tests, and coverage did not run. They are not selected for this instruction/hook-only
boundary. To run the full gate separately: `build-gate -- ./tools/check.sh`.
No Simulator or app build is selected for this tooling-only change.

The initial structured review was blocked by missing TruffleHog. Independent
source review repaired a stale section reference by retaining the Skill maintenance
heading; it did not replace the structured review.

## Follow-up review, 2026-10-25

After TruffleHog 3.99.7 was installed, ran:
`/Users/po4yka/.codex/skills/autoreview/scripts/autoreview --mode branch --base origin/main --stream-engine-output`
with Markdown and JSON output files in an external temporary directory.
Reviewed commit `c667567310a8d0fbed869382b162cc99a68897c8` against `origin/main`
(`40ea7071992ea03eac402d3523516b801cfcbad1`), covering the complete 23-file PR.
TruffleHog passed in 7.4 seconds. The 94,919-byte bundle used one review pass.
The helper exited 0 with no findings at its default P0 threshold:
`autoreview clean: no accepted/actionable findings reported`.
No findings were accepted or rejected, and no code fix was needed. Lower-severity
findings were outside this run's threshold. The existing 44 hook-test and 47-skill
results remain applicable; source and tests did not change. This follow-up changes
only this evidence text, checked with `git diff --check`; no extra build is selected.

At the reviewed head, all three failed hosted Security jobs report that they did
not start because an Actions budget blocks use. The Apple CI check is still in
progress. These statuses do not establish a code failure or a CI pass. No budget,
workflow, or permission settings were changed.


## Test-suite and policy follow-up

No production behavior changed, so new behavior tests or an artificial red cycle
were not needed. The test-value policy now lives in docs/testing.md; AGENTS.md,
the TDD procedure, and OpenSpec context route agents there. Vendored skills stay
unchanged; the project policy also applies to their suggested temporary checks.

| Removed or simplified check | Retained useful coverage |
| --- | --- |
| Two tests of identity parsers after string replacement | `AppIdentityTests.test_constants_match_project_settings` compares the real identity and project settings; finance category remains checked |
| Duplicate generated-color drift check | `WriteAndCheckTests.test_check_names_drifted_colorsets` still requires CLI exit 1 and names ShellTint; parity, all appearances, and alpha checks remain |
| Exact frame JavaScript spelling and two script-tag counts | Executed frame/no-frame and unchanged-state checks remain, with CSS, offline-resource, and license checks |
| Duplicated FX empty-fetch journey | `FXCacheWritePathTests.emptyRefreshResultDoesNotReplaceCachedObservations` now also checks network origin before empty output and cache fallback |
| Brute-force valid-code generation in the FX query limit test | Literal 200/201 limits and a fixture prerequisite remain; `CurrencyTests.pinnedCodeSet` retains the independent literal accepted-code list |

`PYTHONPATH=tools/tests python3 -m unittest test_app_identity test_color_asset_parity test_design_index test_design_index_screens test_color_tokens`
passed before (53 tests, 8.219 seconds) and after (50 tests, 5.017 seconds).
These are single runs, not a timing benchmark. Deterministic savings: three
Python tests, two color-tool CLI executions, one duplicate Swift journey, and
17,576 trial currency initializations in query fixture setup. No production
abstraction, test runner, coverage floor, or CI inventory was changed.

Strict swift-format lint passed for the three edited Swift test files. Policy
link targets, including `testing.md#test-value`, resolve. Strict OpenSpec change
validation and `git diff --check` passed. The source diff preserves the cache's
empty/nonempty, source-validation, cancellation, and 50-repeat LRU regressions.
`BUILD_GATE_TIMEOUT=300 build-gate -- swift test --jobs 4 --filter 'FXQueryTests|FXCacheTests|FXCacheWritePathTests|CurrencyTests'`
initially exited 75 after waiting 300 seconds: both machine-wide slots remained
occupied by other sessions, so that attempt started no compiler or test process.
The follow-up command used `BUILD_GATE_TIMEOUT=0` with the same gate, Swift
arguments, and filter. It acquired a slot, compiled the package, and exited 0:
37 tests in six suites passed (27 Application, eight Core, two Persistence).
All four requested suites passed. The filter also matched HistoryCurrencyTests
and NativeSubscriptionCurrencyTests. No failures required code changes.
The log is `.local-output/test-value-swift-final.log`. The Swift task is complete.

Local autoreview (`--mode local`) passed its TruffleHog scan (3.6 seconds) and
one 23,314-byte review pass with exit 0 and no P0 findings at its default threshold.
No findings required a code fix. Lower-severity findings were outside that run.

Before publishing the test cleanup, strict change validation and `git diff --check`
passed again. Existing hosted checks on head `a61ff94e` remain separate: Apple CI
failed during source checkout before tests, with missing local-action follow-up
errors; hosted Security jobs were blocked by the Actions budget. These are not
passing CI evidence. No runner, budget, or workflow settings were changed.


## Validation-work follow-up

A bounded session review did not establish pointless clean/full-build reruns with
unchanged inputs. The sampled retries followed changed graph/fixture inputs,
coverage failures, or a gate timeout before compilation. The concrete causes were
eager edit-hook validators, broad local check selection, duplicate build examples,
and a failed token-matrix rerun used only to recover diagnostics.

Edit hooks now only track paths and give cheap migration reminders. Stop/root
safeguards remain. Formatting, project generation, specs, skills, workflow, and
plist checks run explicitly after a batch. No result cache, scheduler, new runner,
hook registration, or permission change was introduced. The local check policy
now reuses results by relevant inputs and avoids an extra unsigned build before
an action that already compiles. Fresh semantic compiler-log builds, full CI,
coverage exports, signing, and exact test inventory remain intact.

- Hook command tests observed red (two expected failures): source was rewritten
  and an eight-path batch started nine eager commands. The same two tests passed
  after the change with zero eager commands, source unchanged, and all paths
  retained for real Stop feedback.
- `python3 -m unittest discover -s tools/tests -p test_agent_hooks.py`:
  39 passed in 6.626 seconds. Migration, path/root, concurrency, and Stop checks remain.
- `PackageCheckCommandTests.test_token_failure_runs_once_and_stops_before_swift`:
  red because the failing page ran twice; green after capturing its first output.
  The complete `test_test_lanes.py` module passed 22 tests in 8.606 seconds.
  It checks retained stdout/stderr diagnostics, one evaluation, and no later stage.
- `bash -n tools/check.sh`, strict change validation, and scoped diff checks passed.
- The existing build skill now routes selection to docs/testing.md; its derived
  lock hashes were updated. `python3 tools/verify-skills.py` verified all 47 skills.
- Runtime code autoreview passed its TruffleHog scan (2.3 seconds) and one
  52,019-byte pass with exit 0 and no P0 findings. Only the local skill's routing
  text/derived hashes and evidence changed after that review; integrity passed.

Deterministic reductions: nine eager commands to zero in the mixed-edit fixture,
and two evaluations to one for a failed token page. These are command counts,
not measured end-to-end time/cost savings. No application build or Simulator
matrix was selected for these hook/orchestration and instruction changes.
Passed test modules were reused across documentation edits; they were not rerun.


## Effective instruction consolidation

README, the shared guide, OpenSpec context/specs, design-scoped rules, and shared
skills now route to docs/testing.md for test value, selected validation, reuse
and stopping. Test-first work is selected rather than a prerequisite for every
edit. Ponytail keeps its pinned MIT source with recorded local adaptations.
Generated skills and Claude commands retain matching batching/authority guidance.
No runtime hook, application code, CI workflow, permission or global setting changed.

- `python3 tools/verify-skills.py`: 47 skills, licenses, resources and shared
  discovery link passed. Claude imports AGENTS.md and reaches the same skill
  tree; both clients use the shared subagent bodies. No fresh client sessions
  were needed for text-only changes; runtime activation was not re-tested.
- `mise exec -- ./tools/openspec.sh validate development-workflow --type spec --strict --no-interactive`
  and `mise exec -- ./tools/openspec.sh validate streamline-agent-workflow --strict --no-interactive`
  passed after correcting a duplicate-section error in the canonical update.
- Final text/link/source review and `git diff --check` passed. A second source
  review found stale generated reread/authorization rules; both paired copies
  were corrected. No new tests, app build or Simulator run was selected.

Read-only global review found Claude's universal compilation rule, task/check-in
rituals and eager Python Ruff hook, plus Codex's generic focused-test prohibition.
These user-level files remain unchanged; the Codex guide gives project rules
precedence. The worktree was removed externally during editing; the same branch
and edits were recovered, with a patch copy kept outside the checkout.


## Investigation and execution follow-up

A bounded review of this project's October 25 Codex trace found 8 direct core
Ponytail reads, 7 root-guide reads, 2 complete skills-guide reads and 34 truncated
output items before this audit. The eight Ponytail loads precede its policy
edit; Git history shows its only prior content change was the initial vendor
commit. These counts identify repeated loading and output pressure, not proof
that every reread was unnecessary. Workspace recovery inventories and reads
after changed inputs remain justified. No duplicate worker implementation was
established, so no concurrency tooling was changed.

Two sampled Claude records (`876add96` and `f8c71f01`) each exposed only a Read
and StructuredOutput call. They do not establish repeated investigation; the
observed waste comes from the richer project Codex trace. Raw histories stay
outside Git.

The shared guide now owns targeted retrieval, bounded output, valid finding
reuse and independent substantial delegation. Ponytail core/review route there
instead of prescribing a fresh broad read. No executable tool, new skill,
or orchestration/monitoring system was added. Expected savings are fewer
unnecessary reads and less output; no elapsed-time or cost improvement was measured.

Source trace: Codex session `01a171b5-2d95-7022-8daa-29bb99630950`.
`python3 tools/verify-skills.py` passed for 47 skills and shared discovery.
Strict validation passed for the canonical development-workflow spec and the
streamline-agent-workflow change through the pinned wrapper under mise.
Final source/link review and `git diff --check` passed. No executable behavior or
discovery path changed, so no build, new test, or fresh client session was selected.


## Publication and CI follow-up

The previous Apple and Security triggers were PRs to main, main pushes, daily
schedules and manual dispatch. Feature-branch push events were already absent.
Apple's event-keyed cancellation kept manual full-scope runs separate from the
same-ref nightly full run, while manual normal validation and manual recording
shared a cancellation group. Default PR activities ran heavy draft jobs and omitted ready_for_review.

No automatic remote push hook/script or subagent publishing instruction was
found. The Git LFS pre-push hook remains necessary for tracked media. The security
guide did require all of check.sh before publication; it now selects the existing
committed-history gitleaks scan and reuses valid results. The shared guide owns
local checkpoints, complete authorized batches, one publishing owner and batched
review fixes, including explicit collaboration/remote-validation exceptions.

Only Apple CI changed: it adds ready_for_review, skips its four normal heavy jobs
on draft PRs, and groups equivalent runs by workflow/ref and record/full/changed
purpose. Source, Release, semantic, native lanes, final exact-union checks, cleanup,
trust predicates, permissions and job names remain. PR/main contexts differ,
nightly semantic analysis covers otherwise unchanged files, and Security's daily
advisories change; those events remain. Both paid review workflows stay opt-in.

- Read-only GitHub API inspection on 2026-10-25: main was not protected (404),
  with no repository rulesets or active branch rules. No merge queue applies and
  no remote configuration was changed. Enabling one needs merge_group triggers.
- Existing workflow contract tests observed the expected red: missing ready event
  plus four missing draft guards (2 tests, 5 failed cases). They passed after the edit.
- `PYTHONPATH=tools/tests python3 -m unittest test_ci_ios.WorkflowContractTests test_ci_phase_budgets`:
  9 passed. These are explicit workflow/security contracts, not app runtime tests.
- `mise exec -- actionlint`: passed. `mise exec -- zizmor --offline --no-progress --strict-collection --collect workflows actions dependabot -- .github`:
  no findings, 7 existing suppressions. No workflow permissions or Action pins changed.
- Focused source review found no confirmed issue. GitHub's current condition,
  pending-check and concurrency docs were checked through Context7; source links
  are in docs/ci.md. No custom filter, scheduler or CI expression framework was added.

Hosted event/cancellation behavior has not run; no push, dispatch, rerun, live
cancellation or remote setting write was performed. No local Apple build was
selected for workflow event/condition and instruction changes. This batch stays local.

Strict canonical development-workflow and active-change validation passed through
`mise exec -- ./tools/openspec.sh validate ... --strict --no-interactive`.
Final `git diff --check` passed. Passed workflow tests/validators were reused
across the later documentation-only edits; no relevant workflow input changed.
