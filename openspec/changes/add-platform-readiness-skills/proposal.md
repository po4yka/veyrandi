# Proposal

## Why

The user wants the app to reach iPad and Mac. iPad is a first-release target,
and DESIGN.md section 11 defines its behavior, but no skill turns that into
implementation and checks. macOS is a future stage: no target exists, and the
project rule is to keep boundaries for future platforms without unused targets.
A review of `ehmo/platform-design-skills` found its iPad and Mac skills out of
date for iPadOS 26 and macOS 26, with unclear provenance.

## What Changes

- Add the project-authored skill `ipados-adaptive`: resizable windows, layout by
  width, split views and inspectors, the iPad menu bar and commands, keyboard,
  pointer, drag and drop, the scene count rule, and iPad checks.
- Add the project-authored skill `macos-readiness`: the current portable state,
  rules that keep shared code portable, the three Mac routes as a product
  decision, and the questions that a Mac stage must answer.
- Add the inventory rows and task routes to `docs/skills.md`, link both skills
  from `docs/apple-platform-research.md`, and record the hashes in
  `skills-lock.json`.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Two new local skills and three documentation files. No target, build setting,
entitlement, scene, or app code changes. A Mac target or a second iPad window
needs its own OpenSpec change.
