# Design

## Context

The audit lists findings AS-2 to AS-27 for Analytics, Ask AI, and the system surfaces. The app layer (`.app`) must show only what the app shows (`docs/design/AGENTS.md`). The review layer (the panel and the notes outside `.app`) holds scenario selectors, simulation facts, and annotations.

## Decisions

- Prototype sentences ("Fixture response", "Preview passcode", "Settled in this preview", "Synthetic ...", "browser demo", "demo ledger") are removed from the app layer. A sentence that states what the real app does is rewritten as product text. A sentence that only describes the simulation moves to the review layer (the panel credits or the notes).
- A test scans the string literals of the page for the prototype words in EN and RU and allows only the review-layer strings that it lists by name, so a new leak fails the test.
- Each other finding follows the process of the fix brief: red template test or render, fix, green, one commit. A false positive or a conflict with DESIGN.md is declined in `evidence.md`.

## Risks / Trade-offs

Many older tests assert the old wording; each changes with the text it names and keeps the strength of its assertion. Layout is checked in headless Chrome renders, not in the native app. VoiceOver and native checks stay unrun.
