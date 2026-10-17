# Design

## Context

See proposal.md. `aitProgress` draws the row from the run (`AIR.run` with `phase`, `route`, `sent`, `scope`). The text of the first line comes from `aitPhaseText`. The second line was one message, "Reading {count}". The answer is built by `aieAnswer` when the run is delivered, and `anAiAnswer` already ends with the provenance footer (AV-05). The provisional card (`aitProvCard`) shows the Draft, not checked tag for the `generating` and `validating` states.

## Decisions

- **One helper builds the line.** `aitLine(phase, route, run)` joins the parts. The attempt suffix of a retry stays last. Alternative rejected: store the parts in the run, because the row is a function of the phase and the scope.
- **The phase decides each part.** "Read" shows in every phase. "Sent to" shows in the generating and validating phases of a cloud route, because the request is only sent when the sending phase ends. The sending phase itself keeps the first line "Sending to OpenAI" and the second line "Read 23 records".
- **The amount count comes from the answer builder.** `aitCheckCount` builds the answer for the run scope and counts its claims, so the line cannot disagree with the answer. Building the answer takes the next answer id, so the helper puts `AIE.seq` back. Alternative rejected: repeat the claim rules in a second function.
- **Past tense for the first part.** "Read 23 records" replaces "Reading 23 records" because the line now states what was established. The two existing expectations change on purpose.
- **The Draft tag is unchanged.** It already shows from the generating phase and disappears when the answer is delivered. The change adds tests that no Draft tag remains and that the footer takes its place. No reveal, typing, or stagger is added.

## Public test boundaries

Rendered markup through the Node harness with the hold pace: the first and second line in each phase for a cloud route and the device route, an extra claim, hidden mode, an empty scope, Russian (including the plural), the Draft tag and footer at each step, and the answer id after delivery.

## Risks / Trade-offs

- [The count builds the answer a second time at the validating phase] → accepted for a mockup fixture; the answer is small and the id counter is restored.
- [The sent part appears one phase after the sending phase] → accepted; it states a fact only after it holds.
