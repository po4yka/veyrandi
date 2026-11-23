# Tasks

Slice: the order function of the category chips and its tests. Record each command and its result in `evidence.md`.

## 1. Contract for the current order

- [ ] 1.1 Add or extend the application tests of the chip order for each scenario of the requirement: most used first, equal counts, the other record type, an archived category, no records, and a removed record; verify that they pass with the current code

## 2. Period

- [ ] 2.1 Get the owner decision on the period of "recently" and on the order of a tie; record it in DESIGN.md sections 6 and 15 and in the decision log
- [ ] 2.2 Add the period to the order function and to the requirement, with dated scenarios; verify with the application tests
- [ ] 2.3 Measure the form open time on the large fixture before and after; record both values

## 3. Checks and documents

- [ ] 3.1 Remove the "not built" notes of DESIGN.md section 6 and `docs/product-decisions.md`; verify with `git diff`
- [ ] 3.2 Run `./tools/openspec.sh validate order-category-chips-by-frequency --strict --no-interactive`
