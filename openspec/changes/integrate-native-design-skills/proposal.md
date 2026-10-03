# Proposal

## Why

Cost Of Life (CoL) needs native procedures to design motion, review animations,
test difficult UI data, and compare design variants. The current skills cover
SwiftUI APIs and validation, but do not define these four task outcomes.

## What Changes

- Add four local skills for motion design, motion review, UI stress tests, and UI
  prototypes. Use native Apple mechanisms and the approved product design.
- Extend local accessibility, privacy, and validation guidance with the remaining
  native interaction, feedback, toolchain, and data checks.
- Update the inventory and integrity lock. Keep imported specialist skills intact.
- Include the linked project documents in the integrity CLI's test copies.
- Validate discovery, references, and representative skill decisions independently.

## Capabilities

### New Capabilities

None. This change adds agent documentation only.

### Modified Capabilities

None. The development-workflow contract remains unchanged. `skip_specs: true`
applies because no application or validation-tool behavior changes.

## Impact

Changes affect `.agents/skills`, `docs/skills.md`, and `skills-lock.json`.
The integrity test fixture also includes the new referenced documents.
The existing relative Claude skill link exposes the same files. No application
code, dependencies, build settings, model settings, or financial rules change.
