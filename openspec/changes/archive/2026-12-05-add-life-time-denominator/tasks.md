## 0. Owner decisions

- [x] 0.1 Get the owner's answers to the four questions in `design.md` and update the design and the spec delta. Check: no open owner question remains. Done 2026-12-05: free time is the survey leisure category; a country with no entry gets a labelled cross-country estimate; the counter and the day count stay in calendar time; the waking base uses Apple Health sleep when allowed, else the survey sleep, and the US enters through ATUS (design "Owner decisions").

## 1. Data

- [x] 1.1 Read the ESMS notes of `tus_20_esms` and `tus_00_esms` (diary days, reference periods, pandemic notes), any dataset-level notice, and ATUS tables 3 and 11 (sleep by sex, leisure age bands, whether leisure splits by sex and age). Check: the result is recorded in `evidence.md`; a blocking term stops the change.
- [x] 1.2 Add `tools/time_use.py` with a Python test on a JSON-stat fixture and an ATUS fixture. Check: the test passes; the tool keeps one wave per country and sex under decision 3, writes the US entry under decision 8, and writes the estimate entry under decision 4 (spec scenario "Estimate entry").
- [x] 1.3 Download `tus_20age` and `tus_00age`, run the tool, and commit `Sources/VeyrandiApplication/Resources/TimeUse.json`. Check: the file lists each covered country and sex with its wave; sample values match the API (DE 2020 male 45-54 sleep 8:16).

## 2. Core and application

- [x] 2.1 Add the time-use table type and `LifeTimeBase` in `Sources/VeyrandiCore/Domain/Longevity/`, and the base hours sum in the engine. Check: Swift Testing covers the spec scenarios "Share in waking hours", "Free hours across two bands", and "Top band" with synthetic tables.
- [x] 2.2 Add the `TimeUse.json` loader, the estimate fallback, and the `base` field of the profile record in `Sources/VeyrandiApplication/Longevity/`. Check: the loader test reads the bundled file; the store test saves and reads the base; a test covers "Country without time-use data" and "Younger than 15".
- [x] 2.3 Add the Apple Health sleep reader behind a protocol in `Sources/VeyrandiIntegrations/` (asleep samples of the last 30 nights, mean per night with samples, at least 14 nights), the HealthKit capability in `project.yml`, and `NSHealthShareUsageDescription` in English and Russian. Check: Swift Testing covers "Sleep from Apple Health", "Too few nights", and "Access not allowed" with a fake reader; `python3 tools/verify-project.py --write` is clean.

## 3. Interface

- [x] 3.1 Add the base picker to the life-time page, the Apple Health line of the waking base, the unavailable state with its reason, the share text for each base, and the source line (survey, estimate, or Apple Health), in English and Russian. Check: the screen text test in `DESIGN.md` section 1; UI tests for the default base, a waking share, a country without data, and hidden personal sleep.
- [x] 3.2 Add the Eurostat and BLS attribution to About. Check: a UI or unit test finds the attribution.
- [x] 3.3 Run the design review and the accessibility review for the changed states, and the privacy review (`veyrandi-automation:privacy-reviewer`) for the Health read, the entitlement, the usage description, and the privacy manifest. Check: no blocking finding.

## 4. Verification

- [x] 4.1 Run `./tools/lint.sh`, package tests, and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [x] 4.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [x] 4.3 Run `./tools/openspec.sh validate add-life-time-denominator --strict --no-interactive`. Check: exit code 0.
