# Project skills

Skills are tracked in `.agents/skills`. The relative directory link
`.claude/skills -> ../.agents/skills` exposes the same files to Claude Code.
No skill depends on a global installation or an absolute host path. New skills
are available on the next agent turn or new session after discovery refreshes.

Read a skill only when its description matches the task. Repository instructions,
the current task, the installed SDK, and official Apple or Swift documentation
have priority over skill advice. Verify availability before using an API from a
reference file. A vendored reference is guidance, not proof of platform support.

## Inventory

| Skill | Use | Source and license |
| --- | --- | --- |
| `swiftui-expert-skill` | State, composition, navigation, layout, rendering, performance | [AvdLee/SwiftUI-Agent-Skill 4.2.0](https://github.com/AvdLee/SwiftUI-Agent-Skill/tree/9692ec5c3e78a0acc7757de2dbe8e64e519a72fb/skills/swiftui-expert-skill), MIT |
| `swift-concurrency` | Swift 6 isolation, tasks, actors, Sendable, cancellation | [AvdLee/Swift-Concurrency-Agent-Skill](https://github.com/AvdLee/Swift-Concurrency-Agent-Skill/tree/d5770817d2622e1585b1f7eaebc791a9cb0959c8/skills/swift-concurrency), MIT |
| `swift-testing-expert` | Swift Testing, async tests, isolation, parameterized tests | [AvdLee/Swift-Testing-Agent-Skill 1.2.0](https://github.com/AvdLee/Swift-Testing-Agent-Skill/tree/798e9b1a2bcac164d4f0c781908199e754f0bab6/swift-testing-expert), MIT |
| `ios-build-test` | Local check, XcodeGen, unsigned builds, dedicated Simulator tests | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-accessibility` | Dynamic Type, VoiceOver, focus, contrast, motion, adaptive layout | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-privacy` | Permissions, data flows, SDK declarations, diagnostics | Project-authored, PolyForm-Noncommercial-1.0.0 |

The three upstream folders were installed with the `skill-installer` GitHub
helper at full commit revisions. Each folder includes the upstream `LICENSE`
with its copyright notice. The three local skills were written for this project;
they use the repository's [PolyForm Noncommercial 1.0.0 license](../LICENSE).

The `cartory-ios` skill inventory was used to identify useful workflow categories.
Its owner SDK, Stratum, location capture, and staged input procedures do not apply
here. Its accessibility restriction does not apply: Cost Of Live supports Dynamic
Type from the start. Data-layer and cloud skills can be selected after a concrete
persistence and synchronization contract exists.

SwiftUI 4.2.0 was selected for its iOS 26 guidance. Later upstream revisions add
platform-specific APIs beyond this project's initial scope. The pin avoids
introducing those procedures during setup. Upstream recording scripts are
optional tools; use them only for a requested profiling task and an authorized
target. Their presence does not grant device or process access.

## OpenSpec integrations

The core profile of OpenSpec 1.14.0 adds six generated shared skills:
`openspec-propose`, `openspec-explore`, `openspec-apply-change`,
`openspec-update-change`, `openspec-sync-specs`, and `openspec-archive-change`.
The same generation creates six Claude commands under `.claude/commands/opsx/`.
Codex uses the skills directly. All tools read the same repository specs.

Generation used the locked project CLI with `init --tools claude,codex
--profile core` in a temporary project. The canonical copies retain their
MIT license and generator version. `skills-lock.json` records the npm package
integrity and the upstream v1.14.0 commit
`94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5`.
The `.openspec-target` discovery marker is tracked and hashed separately.
[Generator source](https://github.com/Fission-AI/OpenSpec/tree/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5).

Use `./tools/openspec.sh` for every CLI example in these generated files.
Keep TDD, authority, and pre-release rules in `AGENTS.md`,
`openspec/config.yaml`, and `docs/development-workflow.md`. They take priority
over generic generated examples. Regeneration must preserve the directory link
and existing skills; use the upgrade procedure in the development workflow.

## Integrity and updates

`skills-lock.json` records full GitHub commit revisions, source paths, licenses,
file SHA-256 hashes, and tree SHA-256 hashes. A tree hash is SHA-256 of the UTF-8
concatenation of sorted `relative-path`, NUL, file hash, and newline records.
File hashes include all regular files, including scripts, assets, and licenses.
Local skills have project provenance and the same hash rules. Generated skills
record their CLI version, profile, source revision, and npm package integrity;
the verifier checks these against the development manifest and package lock.

Run `./tools/verify-skills.py` after installation, local edits, or an upstream
update. The check validates the inventory, provenance, hashes, frontmatter,
resource paths, and the local discovery link. It checks content integrity;
it does not certify every recommendation or run Instruments recording.

For an update, inspect the upstream diff and license at a full commit revision.
Install into a temporary directory with the GitHub helper and `--dest`, then
replace only the approved skill folder. Keep the upstream license. Review
scripts and resource links, regenerate the affected lock entry with the hash
rules above, and run the integrity check. Commit the folder and lock together.
Avoid moving branch refs, automatic downloads at agent startup, and global
symlinks. Keep project procedures in local skills so upstream files can remain
unchanged.
