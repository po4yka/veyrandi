# Evidence

## Contract and documentation (tasks 1.1 and 1.2)

TDD is not applicable to these tasks: they change the contract, the design documentation, and the HTML review mockups, not production behavior.

| Check | Command or method | Result |
| --- | --- | --- |
| Strict validation | `./tools/openspec.sh validate add-summary-card --strict --no-interactive` | Valid (2026-10-07) |
| Template tests | `python3 -m unittest discover -s tools/tests` | 173 tests passed |
| Whitespace | `git diff --check` | No issues |
| Browser check | Headless Chrome 2026-10-07 on `difference-card.html` and `card-use-cases.html` (en and ru), the other three mockups, and the index | Hero sign at 1.00 of the hero size and weight 700 in all mockups; the Estimate board says "spent an estimated €1,378.22" and "потратили примерно 1 378,22 €"; Incomplete reads "no current rate for 1 record in GEL" and "нет текущего курса для 1 операции в GEL"; the tie board has no Open tag; hidden VoiceOver text includes "in progress"; Future names «Планирование»; no sentence or caption line starts with "·" or "—"; in captions, 87 leading terms use the secondary color and 16 later status words use the label color; the trip share shows "2 people" as a data span and no chip; no page errors |
| Layout audit | Same session: chip height against the line, overflow inside each board, hero scaling, in light, dark, ru, and 440 pt | No chip taller than its line, no overflow; one large-value hero scales to 0.98 |
| Second browser check | Headless Chrome after the second review, en and ru | New board "Hidden mode, Incomplete": hero Incomplete, hidden sentence, Add rate, menu Open Cash flow and Show amounts; Empty, Future, and Error readouts have no status; Loading reads "Difference, Loading, 1–24 Sep."; Estimate shows Conversion basis only outside hidden mode; no page errors |
| Period line breaks | Core Text spike (`CTTypesetterSuggestLineBreak`, Geist SemiBold and the system font, 22 pt, widths from the period width to 400 pt) | Raw system text and the U+00A0/U+202F-only version break inside "1 – 24 Sep" and "1—24 сент.", and Russian starts a line with "—"; with U+2060 around the dash, no break falls inside the period |
| Repository check | `./tools/check.sh` | Exit 0: 173 template tests, all package test runs pass |

Review inputs: two research reports (inline chip; hero typography and motion) and two independent critic reviews (21 findings on the first draft; 13 findings and 2 questions on the second, all applied), all on 2026-10-07. The owner decided the open items listed in proposal.md and DESIGN.md on the same day.
