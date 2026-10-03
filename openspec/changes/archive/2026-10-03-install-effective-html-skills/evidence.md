# Installation evidence

Observed on 2026-10-03. Upstream revision:
`2ac1dfecb0f2474e75260cb6d3c9b9d6d9b5062e`.

## Source and installation

The skill-installer GitHub helper downloaded all six `skills/<name>` folders
with the fixed `--ref` and a temporary `--dest`. Each entry point, agent metadata
file, and reference was inspected. The upstream root MIT license was retrieved
at the same revision and copied into each installed folder.

Installed names: `html`, `design-artifact`, `html-wireframe`, `html-prototype`,
`html-plan`, and `html-diagram`. They share `.agents/skills` and the existing
relative `.claude/skills` link. Byte comparison confirmed that every upstream
file is unchanged and all six license copies match the retrieved license.
Resolved paths confirmed that both discovery routes reach the same entry points.

`skills-lock.json` records the full source revision, source paths, license,
file SHA-256 values, and tree SHA-256 values. Optional sharing commands remain
guidance; this task did not install or run public sharing tools or plugins.

## Observed checks

- `python3 tools/verify-skills.py` passed in the shared working tree with 22
  skills, including four concurrent native skills outside this change.
- `python3 -m unittest tools.tests.test_skill_integrity` passed all four existing
  integrity regression tests.
- An isolated export of the intended Git index passed `./tools/check.sh`:
  25 tooling tests, 18 locked skills, generated Xcode project, privacy plist,
  Swift lint/format, and the shared identity Swift test.
- `git diff --check` and the staged diff check passed.
- Strict OpenSpec validation accepted this tooling change with `skip_specs: true`.

## Scope and limitations

This is skill vendoring and documentation. Production TDD is not applicable;
the verifier and application behavior did not change. No HTML artifact was
requested, so this task does not claim browser-rendered output acceptance.
The new skills become available after agent discovery refreshes on the next
turn or a new session.

Concurrent native skills, typography, snapshots, and their documentation changes
were preserved outside the staged change. No device, signing, publishing, or
live financial data action was needed.
