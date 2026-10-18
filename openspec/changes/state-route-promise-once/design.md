# Design

## Context

See proposal.md. The long sentence is one string in the Settings route group foot (`stAiPage`). The short sentence is appended to the text of the cloud failure banner (`aitFailureBlock`) and of the unavailable block (`aitUnavailableBlock`). The review body (`aitReviewBody`) built a separate foot paragraph from the long sentence.

## Decisions

- **Settings is the home of the long promise.** It is where a person chooses a route, so the sentence answers the question that the choice raises. Alternative rejected: keep it on the review sheet, which already shows the route, the recipient, and a Choose another route cell, and is read at the moment of consent.
- **The failure banner keeps the short sentence only beside a retry or a route action.** After a failure, a person may expect a silent fallback to another provider. The sentence answers that where the person can retry or choose a route. The rejected key offers only Replace the key, which opens the AI analysis page and its long promise, so the banner drops the sentence.
- **No new string.** The two EN strings and their RU values stay in the existing copy tables. The change removes two uses.

## Public test boundaries

Rendered markup through the Node harness: the sentence counts on the Settings page, on the review sheet for each cloud route, on the Ask AI page in each failure state, on a second attempt page, on the canceled state, and in Russian.

## Risks / Trade-offs

- [A person who reaches Replace the key in Settings sees the long promise only after the tap] → accepted; the page shows it as the foot of the route group.
