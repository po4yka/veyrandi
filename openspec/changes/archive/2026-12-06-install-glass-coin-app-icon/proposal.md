## Why

The owner selected a new app icon on 2026-12-05: a translucent glass coin with a raised dollar sign on a field of thin threads. The installed icon is still the Norn 04 portrait, which the contract of 2026-12-04 no longer requires.

## What Changes

- Replace the icon document `App/VeyrandiNorn04.icon` with `App/VeyrandiCoin.icon` in the iOS and the Mac application targets.
- State what the selected artwork shows, so that a review can check the installed icon against the selection.
- Remove the two requirements that name parts of the Norn portrait (skin, textile, neckline, hair, braid). No installed or retained icon document has those parts.
- Record the owner decision in section 3 of the design specification and in the decision log.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `application-icon` — The selected primary icon is the glass coin on a field of threads; the Norn portrait requirements are removed.

## Impact

`App/VeyrandiCoin.icon` (new), `App/VeyrandiNorn04.icon` (removed), `project.yml` and the generated `Veyrandi.xcodeproj`, `tools/ci-source.py`, the message of the `norn-mark` rule in `tools/swift_rules.py`, `docs/design/spec/03-information-architecture.md`, and `docs/design/decision-log.md`. No application code changes. The app still has one icon; a choice of an alternate icon is a separate change.
