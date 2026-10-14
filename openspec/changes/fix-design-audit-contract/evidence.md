# Evidence

TDD is not applicable to the wording changes of this lane: they change a design contract and no production or mockup behavior. The checks are the test modules that read DESIGN.md (`test_design_md_colors.py`, `test_design_index_motion.py`, `test_design_index*.py`), the color gate, and strict OpenSpec validation. Browser and native checks are not run.

- 1.1: DM-01 and owner decision 3: section 4 now has one dated percent rule (whole on compact surfaces, two decimals in full views, spoken equals shown, exact ratio in the detail, one percent-sign rule); the section 5 duplicates point to it. The exact accessible value of 2026-10-12 is marked replaced. Wording only; test_design_md_colors passes.
