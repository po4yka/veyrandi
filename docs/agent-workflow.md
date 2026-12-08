# Agent workflow

## Shared instructions and skills

`AGENTS.md` owns project rules. `CLAUDE.md` imports it with `@AGENTS.md`.
`docs/development-workflow.md` owns OpenSpec mechanics; `docs/testing.md` owns
test value, check selection, result reuse and stopping. Follow those sources
instead of maintaining a second task checklist.

Git authority and publication follow the [shared Git policy](../AGENTS.md#work-and-authority).

Both clients load one tracked skill tree:

```text
.agents/skills/          Codex discovery
.claude/skills          -> ../.agents/skills (Claude Code discovery)
```

Read skills when their descriptions match the task. `docs/skills.md` lists
purpose and provenance; `skills-lock.json` pins content and licenses. After
changes, run `python3 tools/verify-skills.py`. Refresh client discovery in a new
session if needed. Client trust and runtime permissions remain separate from
project authority.

## Concurrent sessions and disk space

Concurrent sessions either share the main checkout or each use a worktree under
`.claude/worktrees/`. In a shared checkout, another session can edit, commit, or
push the same branch while you work: stage explicit paths, commit only your own
files, and never revert a change that you did not make.

A worktree with its builds takes several gigabytes, and full disks stopped
builds with `ENOSPC`. The session that starts worktree sessions owns their
cleanup: after it merges a branch and that session ends, it runs
`python3 tools/clean-worktrees.py`. The script lists each worktree under
`.claude/worktrees/` whose branch or detached commit is merged into `main`, with
its size, and changes nothing. With `--apply` it runs `git worktree remove` and
deletes the merged branch. It keeps a worktree with uncommitted changes, the
worktree that runs it, and a worktree whose commit is on the first-parent line
of `main`, because a new session has no commits of its own yet. Make sure that
the session of each listed worktree ended before `--apply`. The session start
hook names each worktree under `.claude/worktrees/` whose branch is merged, and
warns below 40 GB of free space. Keep logs and results in the `.local-output/`
folder of the checkout that runs the command, never in `.claude/worktrees/` itself.

At most three subagents run at the same time; the client refuses more. Start a
fourth only after one of them ends. A subagent that stops at its turn limit keeps
its context: continue it with `SendMessage` and ask for its report first. Do not
start a new agent for the same task.

Xcode `RenderPreview` fails in a worktree with `SourceFileNotFoundInProjectError`,
because Xcode has the project of the main checkout open. In a worktree, use the
snapshot tests or the app on the Simulator instead (`docs/testing.md`).

A new worktree has no installed tools. Before the Python suite, run
`npm ci --ignore-scripts --no-audit --no-fund` in it, and run commands through
`mise exec --` when the shell does not use the pinned Node. Without this setup the
suite reports import errors that are not defects of the change.
Uncommitted files of another session in a shared checkout also fail the CI cache
guard tests (`test_ci_ios`); run the suite in a clean worktree.

## Ponytail

The shared guide routes coding tasks to `ponytail`.
`ponytail-review` and `ponytail-audit` provide optional review and audit;
they do not add a mandatory review loop. Use `$ponytail-review` or
`$ponytail-audit` in Codex, and `/ponytail-review` or `/ponytail-audit` in Claude
Code. The core skill accepts lite, full, ultra, and off for the current session.

These three prompts and MIT notices originate at commit
`09c434ab73ca43761c5d8b0c5d341926c2fba710`. This follows upstream's
[skill-only installation](https://github.com/DietrichGebert/ponytail/blob/09c434ab73ca43761c5d8b0c5d341926c2fba710/INSTALL.md#skills-cli).
The existing shared guide supplies the load instruction. No plugin installation,
user-level settings, lifecycle injection, usage board, or mode-state file is
required. Local policy adaptations are recorded in
[skill provenance](skills.md#local-audit-corrections).
Project specifications, financial rules, security, accessibility, and explicit
user requests take priority over skill advice.

For installation or discovery changes, run the skill verifier and confirm each
client can discover and read the three skills. Ordinary text edits need integrity
and link checks; they do not require another pair of client sessions. Reading a
file proves loading; it does not prove
better task outcomes. Keep such checks read-only and do not change user settings.
To measure routing after a description change, the owner runs
`python3 tools/skill_trigger_eval.py run --spend-usage` on a committed revision; an
agent does not give that flag. Without it, `run` prints the number of `claude -p`
sessions and starts none; `--dry-run` prints the commands. Each case starts
`claude -p` three times in a detached worktree in the system temporary folder, with
only Skill, Read, Glob and Grep. The results stay under `.local-output/skill-evals/`,
because they depend on the model and account. check.sh and CI do not run it. Do not run the skill-creator `run_eval.py` in this checkout: it
writes a duplicate skill into `.claude/commands`, which competes with the real one.

## Shared automation

`tools/agent-hooks.py` serves both clients. Command tests live in
`tools/tests/test_agent_hooks.py`. Hooks report feedback and never deny a tool
call. The permission rules refuse three commands in both clients: `axe agent`, which
sends the accessibility tree to external model services; the direct OpenSpec CLI,
which skips `tools/openspec.sh`; and they ask before a force push. When the stop hook has a new finding, it blocks the end of the turn one
time and names only the findings that it did not report before.

| Event | Feedback |
| --- | --- |
| Session start | Active change count, changes whose tasks are all done, and on-demand progress command; merged session worktrees and low free space; Simulator, tool, and Swift index warnings |
| Edit (Claude `Edit`, `Write`, `NotebookEdit`, and the Xcode MCP `XcodeWrite` and `XcodeUpdate`; Codex `apply_patch`) | Record session paths; add a pre-release reminder for new Swift migration APIs; report new Swift comment lines (ADR 0001, `tools/swift_comments.py`); on the first screen file of a session (`.swift` or `.xcstrings` under `Sources/VeyrandiUI/`, `App/`, `Widgets/`, `Share/`, `Mac/`), add one note to read the `DESIGN.md` sections, run `design-review`, and use `ios-accessibility`; report new String Catalog text that explains the layout (EN) or reads as generated copy (EN and RU) (`tools/screen_text_lint.py`) |
| Stop | Added snapshot recording, skipped tests, unowned TODO/FIXME in applicable Swift files, new Swift comment lines (ADR 0001), and whitespace errors in edited files |

Edit hooks do not format files, regenerate the project, or start validators.
After related edits, run the selected commands once under
[local acceptance](testing.md#select-local-checks). Regenerate after a graph-edit
batch with `python3 tools/verify-project.py --write`; validate completed spec and
skill batches with their existing tools. CI keeps all required checks.

The stop hook uses session paths in `.local-output/claude-hooks/` and compares
with `HEAD`; concurrent edits to the same path also count. Hook errors report
one stderr line. Repository gates still require their tools.

Claude loads the local `veyrandi-automation` plugin through
`.claude/settings.json` and `.claude/plugins/`. Reload plugins or start a new
session after a change. Codex registers the same events in `.codex/hooks.json`;
review and trust project hooks through `/hooks`. Each worktree is a separate
trusted path. This integration does not bypass trust.

The plugin's `agents/` directory owns `simulator-runner`, `ci-triager`,
`money-reviewer`, `spec-verifier`, `privacy-reviewer`, and `design-reviewer` instructions. Codex's
`.codex/agents/*.toml` files refer to those same files. Assign a subagent only
when authorized; the parent owns combined verification.

The owner explicitly allows all Git, GitHub CLI, and Simulator commands with no
prompt, for the main session and for subagents; [AGENTS.md](../AGENTS.md#work-and-authority)
records this authority. `.claude/settings.json` and `.codex/rules/veyrandi.rules`
allow `git`, `gh`, `xcrun simctl`, and the repository tools. Codex rules have no
globs; add new tool scripts there explicitly. Check a rule with
`codex execpolicy check --rules .codex/rules/veyrandi.rules -- <command>`.

`build-gate` is the machine-wide build slot of the owner's Mac and of the CI
host (`~/.local/bin/build-gate`); the repository does not contain it. Run heavy
work in it, such as Simulator tests, analysis, and the full check, so that
concurrent sessions do not build at the same time:
`build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/<Class>`. Both clients
allow it around the repository tools and Swift package builds. When the command
is not on `PATH`, run the inner command directly.

## Git hooks

`tools/git-hooks/` holds tracked Git hooks for all clients and people. Turn them
on one time for the clone with `git config core.hooksPath tools/git-hooks`. The
setting is in the shared `.git/config`, so it applies to all worktrees at once;
each worktree runs the hooks of its own checkout. Tests live in
`tools/tests/test_git_hooks.py`.

| Hook | Rejects or runs |
| --- | --- |
| `commit-msg` | A subject that is not `type(scope): subject` with a type from `feat`, `fix`, `docs`, `test`, `build`, `chore`, `refactor`, `perf`, `ci`, `style`, or `revert`; the default `Merge branch` and `Revert "..."` subjects; a line that contains `codex` in any case; a `Co-Authored-By` trailer; a CI-skip marker such as `[skip ci]` or `skip-checks: true` |
| `pre-push` | The same message rules for each commit that no remote-tracking ref has, and a branch or tag name that contains `codex`; then `./tools/lint.sh` when Swift files or lint settings changed, and `python3 tools/verify-project.py` when `project.yml` or the Xcode project changed |

The commit hook accepts a `fixup!`, `squash!`, or `amend!` subject on a
Conventional subject, because `git commit --fixup` and `git rebase --autosquash`
need it for local work. The push hook rejects these subjects: squash them before
publication. Each failure prints one line. `pre-push` stops before the checks
when a message fails. `lint.sh` takes no paths, so it checks the whole working
tree (about 100 seconds), not the pushed commits. A push to a remote with no
remote-tracking refs checks all of the history, and old commits can fail. Run Git
from a shell with the mise tools. `--no-verify` skips the hooks; use it only when
the owner asks.

## Language and Xcode tools

For SourceKit-LSP setup, Swift navigation, and index freshness, read
`swift-lsp.md`. The Claude plugin and Codex MCP bridge share the Xcode index.
Verify the runtime tool catalog; configuration alone does not prove availability.

`.mcp.json` and `.codex/config.toml` register `xcrun mcpbridge`. Xcode must run
with external agent access enabled. Select the model and reasoning effort of
the main session in the client. The Claude plugin agents name a default model
in their front matter: `opus` for `design-reviewer` and `money-reviewer`, and
`sonnet` for the other four. A client agent setting overrides it. The Codex
agents set no model. [Shared automation](#shared-automation) lists the command
permissions that the repository allows.

## Skill maintenance

Review upstream diffs and licenses before updates. Keep skill resources inside
the checkout, preserve project adaptations, update the affected lock entry, and
run the verifier. Load detailed references only for their task. Remove stale
status claims and point to manifests and sources for current implementation.
