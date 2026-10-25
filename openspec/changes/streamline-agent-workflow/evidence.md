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
