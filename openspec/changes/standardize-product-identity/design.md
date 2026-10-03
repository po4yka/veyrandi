# Identity change design

## Context

See proposal.md. AppIdentity is the public Swift unit boundary. HomeView exposes
its name through the native navigation title. project.yml owns the graph.

## Decisions

- Change the existing identity test first, observe its two expected failures,
  then update the public constants and rename technical paths together.
- Regenerate from project.yml. Preserve the package lock and workspace contents
  while moving the project directory; do not replace user-owned workspace state.
- Change only naming in existing files. Preserve unrelated feature catalogs.
- Update hashes only for the three changed project-local skills. Keep generated
  and upstream skills unchanged.
- Save historical evidence originals in ignored output and label current-name
  equivalents. This satisfies consistent current naming without inventing a run.
- Use a new dedicated Simulator. Retain prior applications and data. Record
  candidates in each exact profile, inspect them, then run comparison mode.
- The owner also requested Xcode 27 throughout. Use build 27A266a and SDK 27.0.
  CI selects the official xcode-27 ARM64 image. Add its iOS 27 runtime profile
  from observed inventory. Preserve retired baseline files in ignored output.
  Keep dependency versions and the deployment floor unchanged.
- Test the public rendering-policy boundary: supported profiles use the selected
  toolchain, and a retired toolchain is rejected without a fallback.

## Test boundaries and state

Swift Testing verifies shared identity. XCTest UI and lifecycle tests verify the
actual app title. Existing five renders verify the intended appearance change,
with the existing largest-text reading check. Tool regression tests verify lanes
and recording validation. This rename adds no asynchronous state or persistence.

## Limits

No release, signing, migration, compatibility adapter, commit, or push is part of
this change. Image review proves the shell title, not the future product design.
