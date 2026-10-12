# Adoption evidence

Observed on 2026-10-12. Upstream `rshankras/claude-code-apple-skills`, revision
`9ffb83138209057875698dd11c1720c657c47a92`. `git ls-remote origin refs/heads/main`
returned this revision, and the local clone had no local changes.

## Source and review

The upstream catalog has 183 `SKILL.md` files: 23 category routers and their
nested skills. The license is MIT. The catalog has no symbolic links. The user
selected seven skills from the review.

Folder scan of the seven skills:

- No relative Markdown links. No install, download, or privileged commands.
- `fitness-functions` names `CLAUDE.md`, `APP.md`, and `/apple:review` as rule
  sources. `docs/skills.md` routes it to `AGENTS.md`, the module contracts, and
  OpenSpec specs.
- `widget-generator/templates.md` stores shared data in App Group `UserDefaults`
  and shows a network timeline source. The route forbids these templates without
  an `ios-privacy` review and the F-084 widget rules.
- `foundation-models` describes Private Cloud Compute and third-party models.
  The route applies F-160, F-188, the BYOK provider notes, and F-076 consent.
- `ux-writing`, `typography`, and `sf-symbols` name upstream skills that are
  not installed. The route gives the project replacements.
- `foundation-models`, `widget-generator`, and `app-intents` state iOS 27 as
  the OS version. The existing `#available` rule for iOS 26.0 applies.

## Installation

`git archive` exported each folder at the full revision. Each folder was copied
flat to `.agents/skills/<frontmatter name>`, and the upstream root `LICENSE` was
copied into it. `cmp` confirmed that the license copy is identical.

The `allowed-tools` line was deleted from six `SKILL.md` files. A diff against
upstream shows only that line, at line 4, in each file. `app-intents` is
byte-identical to upstream.

`skills-lock.json` has seven new entries with file hashes, tree hashes, the
upstream path, the revision, and the MIT license. No other entry changed in this
change.

## Observed checks

- `./tools/verify-skills.py` passed with 33 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed.
- `git diff --check` passed.
- `./tools/openspec.sh validate adopt-apple-platform-skills --strict --no-interactive`
  passed, with `skip_specs: true`.
- `./tools/check.sh` passed. Production line coverage was 93.13%, and the floor is
  93.08%. Log: `.local-output/check-apple-skills.log`.

## Scope and limitations

This is skill vendoring and documentation. Production TDD is not applicable;
the verifier and application behavior did not change. The new skills become
available after agent discovery refreshes.

Concurrent work in the shared checkout changes `ios-html-mockup`,
`docs/design/AGENTS.md`, and other lines in `docs/skills.md` and
`skills-lock.json`. That work is not part of this change and was preserved. The
`check.sh` run included it. No device, signing, publishing, or financial data
action was needed.
