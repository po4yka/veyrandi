
## 1.2 Time-use tool

- `python3 -m unittest tools/tests/test_time_use.py`: 7 tests, exit 0 (2026-12-05). The tests cover the wave choice, the 2010 fallback, no entry for incomplete waves, the code `EL → GR`, the excluded UK, the US entry, and the estimate entry (spec scenarios "Wave choice", "Incomplete wave", "United Kingdom", "US sleep for every band", "Estimate entry").

## 1.3 Bundled table

- Downloaded on 2026-12-05: `tus_20age` (updated 2026-07-29) and `tus_00age` (updated 2024-03-22), unit `TIME_SP`, from the Eurostat dissemination API. Command: `tools/time_use.py --tus20 tus_20age.json --tus00 tus_00age.json --atus tools/time_use_atus.json --terms-read 2026-12-05 --output Sources/VeyrandiApplication/Resources/TimeUse.json`.
- Result: 63 entries. Wave 2020 for AT, BG, DE, EE, FI, HR, HU, NL, NO, PL, RS (each sex and combined); wave 2010 for BE, ES, FR, GR, IT, LU, RO, TR; ATUS 2025 for the US; the estimate entry with a count of 11 for each sex.
- Sample values match the API: DE 2020 male 45-54 sleep 496 minutes (8:16); DE 2020 female 25-34 leisure 281 minutes (4:41); DE 2020 male 65-74 leisure 460 minutes (7:40).
