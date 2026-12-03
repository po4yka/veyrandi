## 0. Owner decisions

- [ ] 0.1 Get the owner's answers to the four questions in `design.md` and update the design and the spec delta. Check: no open owner question remains.

## 1. Data

- [ ] 1.1 Read the ESMS notes of `tus_20_esms` and `tus_00_esms` (diary days, reference periods, pandemic notes) and any dataset-level notice. Check: the result is recorded in `evidence.md`; a blocking term stops the change.
- [ ] 1.2 Add `tools/time_use.py` with a Python test on a JSON-stat fixture. Check: the test passes; the tool keeps one wave per country and sex under decision 3.
- [ ] 1.3 Download `tus_20age` and `tus_00age`, run the tool, and commit `Sources/VeyrandiApplication/Resources/TimeUse.json`. Check: the file lists each covered country and sex with its wave; sample values match the API (DE 2020 male 45-54 sleep 8:16).

## 2. Core and application

- [ ] 2.1 Add the time-use table type and `LifeTimeBase` in `Sources/VeyrandiCore/Domain/Longevity/`, and the base hours sum in the engine. Check: Swift Testing covers the spec scenarios "Share in waking hours", "Free hours across two bands", and "Top band" with synthetic tables.
- [ ] 2.2 Add the `TimeUse.json` loader and the `base` field of the profile record in `Sources/VeyrandiApplication/Longevity/`. Check: the loader test reads the bundled file; the store test saves and reads the base.

## 3. Interface

- [ ] 3.1 Add the base picker to the life-time page, the unavailable state with its reason, the share text for each base, and the source line, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; UI tests for the default base, a waking share, and a country without data.
- [ ] 3.2 Add the Eurostat attribution to About. Check: a UI or unit test finds the attribution.
- [ ] 3.3 Run the design review and the accessibility review for the changed states. Check: no blocking finding.

## 4. Verification

- [ ] 4.1 Run `./tools/lint.sh`, package tests, and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [ ] 4.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [ ] 4.3 Run `./tools/openspec.sh validate add-life-time-denominator --strict --no-interactive`. Check: exit code 0.
