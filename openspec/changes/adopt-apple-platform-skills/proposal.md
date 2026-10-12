# Proposal

## Why

The user requested a review of `rshankras/claude-code-apple-skills` and selected
seven skills for adoption. These skills cover interface text, typography,
SF Symbols, App Intents, Foundation Models, WidgetKit, and architecture tests.
The current skill set does not cover these subjects, and planned work needs them.

## What Changes

- Add `ux-writing`, `typography`, `sf-symbols`, `app-intents`,
  `foundation-models`, `widget-generator`, and `fitness-functions` from revision
  `9ffb83138209057875698dd11c1720c657c47a92`. Copy each upstream folder flat to
  `.agents/skills/<name>`. Do not copy the upstream category routers.
- Add a copy of the upstream root MIT license to each folder.
- Remove the `allowed-tools` frontmatter line from six skills. Upstream lets the
  agent use Write, Edit, or Bash without a prompt while the skill is active.
  `app-intents` allows only Read, Glob, and Grep, and stays unchanged.
- Record the provenance and file hashes in `skills-lock.json`.
- Add the inventory rows, the local change, and the project routes to
  `docs/skills.md`.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Seven shared skill folders, the skill lock, and the skill inventory document.
No app dependency, script, runtime plugin, or global tool changes. The other
upstream skills are not adopted. They repeat existing skills, conflict with
project privacy, sync, or pre-release rules, or address future platforms.
