## 1. Interface

- [ ] 1.1 Change the spec delta, the purchase check line, the target format, the hidden page, and the share rows, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; UI tests show the short line, the whole target, and Show amounts from the hidden page.
- [ ] 1.2 Run the design review for the changed states. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.

## 2. Verification

- [ ] 2.1 Run `./tools/lint.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [ ] 2.2 Run `./tools/openspec.sh validate refine-life-time-scenarios --strict --no-interactive`. Check: exit code 0.
