# Validation evidence

Observed on 2026-10-06 in the existing main checkout. Production TDD is not
applicable to the guide edits. The follow-up token command change uses observed
CLI red/green regression tests below.

## Results

- `./tools/openspec.sh validate simplify-change-acceptance --strict --no-interactive`:
  passed before guide edits.
- `./tools/check-specs.sh`: 26 active/spec items and 11 archives passed after sync.
- `./tools/check.sh`: failed in tooling tests; 25 ran, 23 passed, 2 failed.
  Both failures report the existing `ios-html-mockup` integrity mismatch.
  Log: `.local-output/acceptance-policy-ew9wu1o6/check.log`.
- `python3 tools/verify-project.py`: passed; generated project matches its manifest.
- Read-only Python checks: 96 local link targets exist in 13 edited documents;
  all four edited skill document hashes and their lock tree digests match.
- `git diff --check`: passed. Reviewed the changed guidance and canonical specs.

## Scenario review

The guides and specs now agree: simple text corrections need no OpenSpec change;
bounded rule or screen changes use relevant checks; broad app changes use the
full gate. Layout checks use normal and one larger text size. Spoken privacy and
custom controls select assistive checks. Token metrics are optional diagnostics.
Existing financial tests, compiler settings, and normal CI remain unchanged.

## Initial integrity gap, resolved

Before this task, `ios-html-mockup` already differed from the lock. The follow-up
request authorized changing the token reporter; its edited source now has a
matching hash. The generated Python cache was preserved in
`.local-output/contrast-policy-cfdt6kz3/saved-python-cache/` outside the skill.
No source was deleted. The repository check now passes. The change remains active.

## Contrast follow-up

- Red: `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tools/tests -p test_token_matrix.py`
  first failed because low contrast and hue metrics returned 1 instead of 0.
  A boundary run then showed missing-style and palette errors returned 1 instead
  of the specified 2. Logs are in `.local-output/contrast-policy-cfdt6kz3/`.
- Green: the same command passed all 3 tests, including missing input, style,
  tokens, and palette cases. Metrics remain visible as WARN entries; the output
  explicitly gives no acceptance verdict.
- `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py docs/design/mockups/root-screens.html --fail-only`:
  exited 0 with 25 advisory warnings. This is command evidence, not rendered
  readability acceptance. Mockup colors and layout were not edited.
- `python3 tools/verify-skills.py`: all 23 skills passed.
- `./tools/check-specs.sh`: 26 active/spec items and 11 archives passed after sync.
- `PYTHONDONTWRITEBYTECODE=1 ./tools/check.sh`: passed; all 28 tooling tests,
  project/skill/privacy checks, strict lint/format, and host Swift tests passed.
  Log: `.local-output/contrast-policy-cfdt6kz3/check.log`.
- `git diff --check`: passed. Reviewed the contrast policy, report behavior,
  and input error boundary. Existing CI jobs and test assertions remain unchanged.

No app build, Simulator, or remote CI was run: no runtime source or app graph changed.
