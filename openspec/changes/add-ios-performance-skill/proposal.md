# Proposal

## Why

The review of `levabond/ai-mobile-system-design-skills` and
`levabond/iOS-ai-performance-skills` found three gaps in the project skills:
app launch with field metrics, memory, and networking and Swift code
performance. Those repositories have no license and summarize commercial books,
so the project cannot copy them. The user requested that the gaps be closed.

## What Changes

- Add the project-authored skill `ios-performance` with a measurement procedure
  and four references: launch and field metrics, memory, networking, and Swift
  code. The content comes from the Xcode 27.0 SDK, Apple developer
  documentation, the Swift optimization notes, and the owning project documents.
- Route performance work from `ios-build-test` and its Swift boundaries
  reference to the new skill.
- State in `ios-privacy` that MetricKit reports and signposts are diagnostics,
  and that sending a report off the device is collection.
- Add the inventory row, the task route, and the owner statement to
  `docs/skills.md`, and record the hashes in `skills-lock.json`.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

One new local skill, small changes to two local skills, the skill lock, and the
skill inventory document. No app code, dependency, test lane, or tool changes.
The skill states that a performance lane, a signpost, or a MetricKit consumer
needs its own OpenSpec change.
