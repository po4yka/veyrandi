## 1. Requirement

- [x] 1.1 Remove the focus spot from the stored values of the requirement "Chip light contrast" of `color-system`. Verify: `./tools/openspec.sh validate remove-chip-focus-spot-value --strict --no-interactive`, `./tools/check-specs.sh`, and `python3 tools/color_tokens.py --check --gate`.
  - Evidence (2026-11-30): `validate --strict` valid; token gate exit 0; `./tools/check-specs.sh` exit 0 after the archive.
