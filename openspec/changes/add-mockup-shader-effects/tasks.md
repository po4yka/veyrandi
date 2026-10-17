# Tasks

## 1. Research and contract

- [x] 1.1 Write `docs/design/shader-motion-research.md` with the candidate table, the four motion plans, the Metal signatures, and the open owner decisions. TDD: not applicable (documentation); the catalog tests follow.
- [x] 1.2 Validate this change with `./tools/openspec.sh validate add-mockup-shader-effects --strict --no-interactive`.

## 2. Catalog slice

- [x] 2.1 Observe failing `test_mockup_motion_effects.py` and the `test_design_index*.py` registration checks for `motion-effects.html`.
- [x] 2.2 Add the catalog with the four boards, the review panel, the notes-panel handoff, EN and RU, and the shared keys; register it in the index, the catalog README, the key table, and the color token targets; pass the tests.

## 3. Root frost slice

- [x] 3.1 Observe failing `test_root_mockup_shaderfx.py` for the key, the panel, and the frost guards.
- [x] 3.2 Add `shaderfx` and the frost on show and unlock; pass the tests and the privacy and security suites.

## 4. Root bleed slice

- [x] 4.1 Observe a failing test that one save flips one envelope and plays the bleed once.
- [x] 4.2 Extend the figure-state diff; pass the tests and the budget suites.

## 5. Root lens slice

- [x] 5.1 Observe a failing test that the lens group exists only while the key is on, motion is full, and a pointer is down.
- [x] 5.2 Add the lens to `cashPreview`; pass the tests and the cash flow suites.

## 6. Acceptance

- [x] 6.1 Render the catalog and the root surfaces in both appearances, EN and RU, xxL, and reduced motion; run the render audit; record the results in `evidence.md` and a dated section of the root handoff.
- [x] 6.2 Run `python3 tools/color_tokens.py --check --gate`, the token matrix on the catalog, `python3 tools/run-python-tests.py`, strict OpenSpec validation, and a final diff review.

## 7. Owner decisions of 2026-10-17 (applied in the same change)

- [x] 7.1 Record the decisions in DESIGN.md sections 5, 9, and 10, the decision log, the index decision rows, the research document, and the catalog. TDD: not applicable (documentation).
- [x] 7.2 Observe failing `test_root_mockup_shaderfx.py` (frost on the figures and tiles only, the lead bar bleed, no row bleed) and `test_mockup_motion_effects.py` (one bleeding bar); apply the scope in the root mockup (the new Planning lead bar, `plLeadBar`) and the catalog; pass the tests and the related suites.
- [x] 7.3 Render the Planning lead bar and the scoped frost in the browser; rerun the gates and the full Python suite; record the results.
