# Tasks

Slice: the order function of the category chips and its tests. Record each command and its result in `evidence.md`.

## 1. Order function

- [ ] 1.1 Give the order function today as a financial date and count only the records of the last 90 days; extend `NativeEntryCategoryChipTests` for each scenario of the requirement: most used first, a record before the period, the period boundary, equal counts, the other record type, an archived category, no records in the period, and a removed record; verify that they pass
- [ ] 1.2 Pass today from the entry form to the function; verify with the affected analysis lane
- [ ] 1.3 Measure the form open time on the large fixture before and after; record both values

## 2. Checks and documents

- [ ] 2.1 Remove the "not built" notes of DESIGN.md section 6 and `docs/product-decisions.md`; verify with `git diff`
- [ ] 2.2 Run `./tools/openspec.sh validate order-category-chips-by-frequency --strict --no-interactive`
