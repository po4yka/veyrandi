# Evidence for add-life-time-scenarios

## Verified data (task 1.1, read on 2026-12-02)

| Source | What was read | Result |
| --- | --- | --- |
| Eurostat `hlth_hlye`, API `https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/hlth_hlye?lang=EN` (updated 2026-07-17) | The dimension list and the 2024 values | Ages only 0, 50, 65 (`HLY_Y0`, `HLY_Y50`, `HLY_Y65`); sexes T, F, M; 2004 to 2024; 33 areas. SHA-256 of the file read: `afd99d08e2a50f7410c832d583e8da4ecd3533e921662b6e1185c91d868725ab` |
| Eurostat `hlth_silc_12`, the same API with `unit=PC&quant_inc=TOTAL&lev_limit=SM_SEV&time=2024` and the eight age bands | Prevalence of some or severe activity limitation | 46 areas; each of the 28 bundled countries has all eight bands for T, F, M. SHA-256: `6374184a3851a2b9b4c0b23a952369850d3ba4f44163cd5080d2513505d681ac` |
| Eurostat copyright notice, `https://ec.europa.eu/eurostat/web/main/help/copyright-notice` | General principles and exceptions | Commercial and non-commercial reuse authorised provided the source is acknowledged; a modification must be stated with a non-responsibility disclaimer |

Method and calibration gate: `design.md` decision 2. The bundled file `Sources/VeyrandiApplication/Resources/HealthyYears.json` comes from `python3 -I tools/healthy_years.py --prevalence hlth_silc_12.json --published hlth_hlye.json --terms-read 2026-12-02 --output Sources/VeyrandiApplication/Resources/HealthyYears.json` (28 countries, 84 tables). Before the bundle, a prototype of the Sullivan calculation against the published 2024 values gave a largest difference of 0.66 years at 50 (Cyprus, total) and 0.63 years at 65 (Cyprus, male).

## Interface (task 3.1)

Revision 8ab8a3f1c. `python3 tools/screen_text_lint.py --check` exits 0 (one finding fixed before: a signed percent without a comparator, now "Not available: The real return loses all savings").

UI run: `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeScenarioTests VeyrandiUITests/NativeLongevityTests VeyrandiUITests/NativeLifeTimeUnitTests/testThePurchaseCheckShowsTheLifeTimeWithNoQuestion` on the dedicated Simulator "iPhone 17 iOS 27.0 life-time-scenarios" (FD9CBA7A-36FF-4607-B972-7A6BEB2660D3). Result: 23 tests, 0 failures, `** TEST SUCCEEDED **`. Log `.local-output/tests-ui-20261202T064507Z-93618.log`; result bundle `.local-output/tests-ui-20261202T064507Z-93618.xcresult`; screenshots exported to `.local-output/life-time-scenarios/run4/`.

| UI test | What it shows |
| --- | --- |
| `testPersonalFactsShowsTheTargetTheTimeAndTheDelayOfACost` | Target €600,000.00, time 25.0 years, delay of a 2,000 cost "37 days later" |
| `testTheScenarioSpeaksRussian` | "25,0 года", "на 37 дней позже" |
| `testThePurchaseCheckShowsTheDelayWithEachAssumption` | The purchase check line with spending, saving, savings, 4%, 0% |
| `testHideAKnownDelay` | Personal facts and the purchase check show "Amounts are hidden"; no delay, input or amount in the visible or spoken label |
| `testHealthyYearsShowForAnApprovedCountry` | Germany 1980: healthy years and the Eurostat statement |
| `testHealthyYearsAreUnavailableWithoutASourceAndTheEstimateStays` | United States 1990: the stated reason, and the remaining life time stays |

## Accessibility (task 3.2)

Checked with `.agents/skills/ios-accessibility/SKILL.md` on the changed screens. Findings and fixes:

| Finding | Fix | Proof |
| --- | --- | --- |
| A filled input lost its name: the label was only the placeholder | Each input is a `LabeledContent` with a visible label and a trailing field | Screenshot `run4/C9B6D41B-…png`; UI tests find each field by identifier |
| VoiceOver read the purchase-check row as separate parts | `.accessibilityElement(children: .combine)` on the row | `testThePurchaseCheckShowsTheDelayWithEachAssumption` reads all assumptions in one label |
| The currency of an amount input was not visible or spoken | The currency code shows after each amount field | Screenshot `run4/C9B6D41B-…png` |
| Hidden amounts must stay hidden in speech | The page and the row show only "Amounts are hidden" | `testHideAKnownDelay` checks the spoken label |

Dynamic Type: the page uses only `LumenForm` sections, `LabeledContent`, `TextField`, and `Toggle` with text styles; no fixed size or fixed height. The 37-day and assumption text wraps in the purchase check (screenshot `run4/817894D6-…png`). Gap: no render at the largest text size and no live VoiceOver session; the spoken labels are checked through XCTest only.

## Spec scenarios (task 4.2)

| Scenario | Test or check |
| --- | --- |
| Hide a known delay | `NativeLifeTimeScenarioTests.testHideAKnownDelay` (both screens) |
| One-time cost with zero real return | `IndependenceDelayTests.oneTimeCostWithZeroRealReturn`; `NativePurchaseIndependenceTests` "A one-time price delays the target of 600,000 by 0.1 years"; UI `testPersonalFactsShowsTheTargetTheTimeAndTheDelayOfACost` |
| Cost leaves savings above the target | `IndependenceDelayTests.costLeavesSavingsAboveTheTarget`; `NativePurchaseIndependenceTests` "A cost that leaves savings above the target has no delay" |
| Cost takes savings below the target | `IndependenceDelayTests.costTakesSavingsBelowTheTarget` |
| Reachable target at a negative return | `IndependenceDelayTests.reachableTargetAtANegativeReturn` (0.904 610 years) |
| Invalid withdrawal rate | `IndependenceDelayTests.invalidWithdrawalRateHasNoTarget` |
| Target reached only in the limit | `IndependenceDelayTests.targetReachedOnlyInTheLimitIsUnavailable` |
| No positive saving | `IndependenceDelayTests.noPositiveSavingIsUnavailable`; `NativePurchaseIndependenceTests` "No scenario, no saving left, …". No goal contribution or cash allocation: code check, `IndependenceEngine` is a pure function and `NativeIndependenceInputs.delay` only reads settings; the only write is `settings.independence` on Save |
| Country without an approved healthy-years source | `HealthyYearsTests.countryWithoutAnApprovedSourceIsUnavailable`; UI `testHealthyYearsAreUnavailableWithoutASourceAndTheEstimateStays` |

Package tests at e5a8853fa: Core 56 tests in 4 suites, Application 43 in 6 suites (with the calibration gate), Persistence 11; logs `.local-output/test-core.log`, `.local-output/test-app.log`, `.local-output/test-pers.log`.

## Design review (task 3.3)

`veyrandi-automation:design-reviewer` ran on diff base 1a372b68f, revision 8ab8a3f1c, with the screenshots in `.local-output/life-time-scenarios/run4/`. Verdict: no blocking finding. Deterministic checks: `python3 tools/screen_text_lint.py --check` exits 0; `./tools/lint.sh` exits 0 at 9297b9396 (it found the composition length, an off-scale spacing, a `try?`, and a money-named `Double`, fixed in 442f41559 and 9297b9396).

| Finding | Class | Outcome |
| --- | --- | --- |
| A failed Save showed no state (major) | introduced | Fixed in 9297b9396: the page names each cause, including "The scenario could not be saved. Try again." |
| One invalid-input message for every cause | introduced | Fixed: separate messages for no reporting currency, an amount, and a percent |
| An empty field repeated its label as the placeholder | introduced | Fixed: the prompt is "0" |
| The purchase check named "Set a scenario in Personal facts" with no control | introduced | Fixed: a "Set a scenario" action pushes the page; UI test `testThePurchaseCheckOpensTheScenarioWhenNoneIsSet` |
| With amounts hidden, an unavailable reason could show the scale of the saving | introduced | Fixed: the row shows "Amounts are hidden" for each reason except "no scenario" |
| The hidden page has no Show amounts action | introduced, matches other hidden captions | Not changed: the app has no in-page reveal on any hidden caption; Settings owns Hide amounts. Sent to the owner |
| The healthy-years share sits inside the Time row's value | pre-existing structure on a touched element | Recorded as debt: the life-time share lines of stage 2 use the same value stack; a move is a separate layout change |

Owner questions from the review: should the assumptions caption stay in the purchase-check row (the spec asks to show each assumption next to the result), and should the rounded-up target show ".00" (it uses the house money format). Evidence gaps: no xxL or dark renders and no live VoiceOver session; the Delay row is under the keyboard in the screenshots, and the UI tests read its label.
