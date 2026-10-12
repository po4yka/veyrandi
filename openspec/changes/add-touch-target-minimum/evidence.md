# Evidence

Observed on 2026-10-12.

- Apple's Accessibility guidelines (JSON at developer.apple.com) list iOS and
  iPadOS controls as 44x44 pt default and 28x28 pt minimum, and state that
  spacing between controls is as important as size. The Buttons guidelines state
  a hit region of at least 44x44 pt.
- `ios-accessibility` states the rule in its layout row. The mockup taste review
  adds A10 Small target, which links to `ios-accessibility`. No repository test
  reads the taste review check identifiers.
- `./tools/verify-skills.py` passed with 38 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed.
- `git diff --check` passed.
- `./tools/openspec.sh validate add-touch-target-minimum --strict --no-interactive`
  passed, with `skip_specs: true`.
- `./tools/check.sh` passed in the working tree, which held only this change.
  Production line coverage was 93.13%, and the floor is 93.08%.

TDD is not applicable: skill text only, with no app or tool behavior change.
Existing screens and mockups were not audited against the new rule.
