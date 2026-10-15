## Context
DESIGN.md section16 protects user content in visible and spoken hidden-mode surfaces. Reference: docs/design/mockups/root-screens.html and root-screens.handoff.md at main2af82baa. The current app mounts restored registry book names into ShellSpace.

## Goals / Non-Goals
Validate accepted presentation identity and preserve the stored name. Do not change financial rules, registry order, persistence, access, or provider capabilities.

## Decisions
A throwing ShellSpace.accepted factory requires exact selected space, storeID and principal from NativeLocalRegistryRead plus FinancialEngineRead. The hidden ordinal is the selected descriptor index in all persisted registry books; names and filtered choices never determine identity. ShellState keeps the original presentation immutable and projects space at read-time from its privacy flag. Initial unmounted Personal remains explicit built-in presentation. Captured reviews retain the original name and apply their existing hidden projection before rendering. Locale refresh keeps navigation, privacy and identity.

## Risks / Trade-offs
Ordinals are stable across registry reopen and selection; deletion changes the accepted book list and can change ordinals. They are presentation, never execution identities. App must supply its actual adapter read; a string-only initializer is removed.

## Validation
Observe portable public red then green using real SwiftData ledger, registry restore/selection/reopen and unchanged cash500. Test exact hidden EN/RU ordinal, identity rejection and built-in Personal. Native fixture creates and restores a real named book, hides amounts, checks chrome/Add/form/spoken labels and explicit reveal. Native proof remains separate from portable checks.

## Current Main integration

Reconstruct on Main571e1a01 without pending connector schemas. App obtains an actual `FinancialEngineRead` from the mounted `repository.ledger.read(spaceID:)`, rechecks the exact full registry value after that read, and constructs accepted presentation before publishing the shell. Portable registry fixtures use Main's current `NativeDataBookSnapshot(source:inputs:)`. No Data/connector/wire change is required.
