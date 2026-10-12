# Design

## Decisions

- **One owner per rule.** DESIGN.md, the feature documents (F-014 to F-018,
  F-022, F-076, F-083, F-089), the architecture documents, and the data model
  own decisions. A skill states how to implement and check them and links to
  the owner. Gaps in the owners are reported in each skill as owner questions.
- **Boundaries between the new skills.** `ios-amount-display` owns money and
  percent-of-money text, hidden amounts, and amount input. `ios-localization`
  owns catalog strings, plural phrases, and date and count formatting.
  `ios-charts`, `ios-mapkit`, `ios-speech`, and `ios-visionkit` link to them.
  Spoken amounts stay in `ios-accessibility/references/swiftui-patterns.md`.
- **Exact values.** No skill sends a shown or parsed amount through `Double`.
  Charts use `Double` only to place marks. Recognized and spoken amounts are
  candidates for review, not values to save.
- **No capability before the feature.** The map, speech, and capture skills
  list the usage descriptions, privacy manifest review, and permissions that the
  feature change must add, and add none now (AGENTS.md).
- **API facts.** Each snippet typechecks for an iOS 26.0 Simulator target with
  the Xcode 27 SDK. iOS 27-only API is marked. Behavior that needs a device, a
  Simulator, or a render is marked unverified.

## Validation

Typecheck of every snippet, host probes where the behavior can run on the Mac,
an independent review of each skill, the skill verifier, the integrity tests,
and `./tools/check.sh`.
