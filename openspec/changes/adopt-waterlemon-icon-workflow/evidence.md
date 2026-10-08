# Evidence

## Scope and TDD

Implemented the repository skill, export CLI, archive verifier, and design
contract. No app source, production artwork, dependency, deployment target,
commit, or push changed during initial implementation. Production TDD does not apply to instructional prose.
Tool and review-default behavior was tested at its public CLI/template boundary.

Observed red/green slices:

- `python3 -m unittest tools.tests.test_skill_integrity.SkillIntegrityTests.test_archive_source_passes_without_license_field`
  failed with `Unknown source: ios-build-test`; passed after archive support.
  The isolated-copy fixture changes only its test source metadata.
- `WATERLEMON_TEST_ORIGINAL=.local-output/waterlemon-red/original.sh python3 -m unittest tools.tests.test_icon_export.IconExportTests.test_source_is_required_even_with_newer_images`
  failed because the unmodified archive exporter returned success without a
  source. This temporary test adapter was removed after reproduction.
  The same test against the new CLI passed with a required explicit source.
- `python3 -m unittest tools.tests.test_design_index`
  failed after the expected default changed to Harbor and before the index
  changed; passed after implementation.
- `python3 -m unittest tools.tests.test_design_index.DesignIndexTests.test_adopted_artwork_defaults_remain_distinct_from_proposals`
  failed on `applied` versus `accepted`; passed after accepted statuses and
  consistent widget defaults were added. Ink remains a proposal.
- `python3 -m unittest tools.tests.test_icon_export`
  exposed successful sips conversion of a PNG with valid container checksums but
  invalid compressed pixel data. After compressed-stream and scanline validation,
  all nine exporter tests passed, including real sips output and all 24 styles.

Exporter tests cover explicit-source identity, dimensions, transparent versus
opaque white pixels, Unicode names, shell-like text, simultaneous exports,
preserved destinations, malformed containers, invalid compressed pixels, absent
sources/decoder, failed conversion, invalid intent, and target defaults. Palette
and subject tests check faithful manifest values; they do not prove generated
pixel colors for every style.

## Skill and design checks

- The original ZIP SHA-256 matches the archive source in `skills-lock.json`.
  Its 24 style names match the 24 reference files exactly.
- `python3 tools/verify-skills.py`: passed for 24 repository skills.
- Skill-creator `quick_validate.py .agents/skills/ios-app-icons`:
  passed. No imported license/rights files or global script dependencies added.
- `python3 -m unittest tools.tests.test_skill_integrity`: seven tests passed.
- Final affected checks: `mise exec -- python3 -m unittest tools.tests.test_icon_export tools.tests.test_skill_integrity tools.tests.test_design_index tools.tests.test_root_mockup_annotations tools.tests.test_widget_mockup_context tools.tests.test_widget_mockup_privacy`:
  33 tests passed. Log: `.local-output/waterlemon-targeted-final.log`.
- `python3 -m unittest tools.tests.test_design_index tools.tests.test_root_mockup_annotations tools.tests.test_widget_mockup_context tools.tests.test_widget_mockup_privacy`:
  17 tests passed after the final default/status changes.
- `./tools/openspec.sh validate adopt-waterlemon-icon-workflow --strict --no-interactive`:
  passed before implementation and again after implementation.
- `git diff --check`: passed.

Existing mockup and test edits were preserved. A starting copy under
`.local-output/waterlemon-baseline` separates this task's narrow edits from prior
work. Root-screen copy also changed externally during the task. The five existing
modified action/adaptive/audit/localization test files were unchanged by this task.
Mockup checks are source/template evidence; browser rendering remains unverified.

## Illustration smoke

The built-in image-generation tool created a transparent Linepop travel bag.
Prompt: a small travel bag with handle and front pocket, no text/logo, precise
Detail `#1C1C1E` contours, opaque `#F2F2F7` faces, solid Harbor `#1F6F7F` accents,
balanced square composition and small-size recognition. Exclude gradient,
texture, baked lighting, shadow, and sticker presentation.

One targeted image-tool repair simplified the bag, removed the side straps and
small seams, increased margins, and restated uniform solid colors. The exact
returned PNG was exported; no latest-image search was used. The final source
also passed the stronger compressed-pixel validator.

Artifacts:

- `.local-output/icon-art/linepop-travel-bag-final-validation-l58p35uq/artifacts`:
  source, final PNG, three previews, and manifest.
- `.local-output/icon-art/linepop-travel-bag-simplified-834gu0fb/artifacts/review-light-dark.png`:
  inspected 180/60/32-pixel previews on both backings, from the same selected source.

The bag remains recognizable and unclipped at small sizes; alpha and opaque white
art survive. Slight tonal variation remains despite the flat-color prompt.
This is observed workflow evidence, not approved production artwork or proof of
an exact generated hex palette.

## Native Composer smoke and remaining gap

Used `/Applications/Icon Composer.app`, version 27.0, build 129. Created the real
`.local-output/icon-art/composer-smoke/VeyrandiStudy.icon` document through its UI.
Imported two original SVG layers, selected iOS Only, separately disabled watchOS,
and verified two layers in one group. The background was changed from the default
gradient to Solid, then to neutral System Light. Color-preset clicks did not apply
reliably through accessibility; the documented Kind menu did.

Observed Default, Dark, and Mono at 60 pt and effects generations 26 and 27.
The silhouette and separate detail remain visible. Saved, closed, and reopened
the document; both named layers and its group survived. Native group controls
included Individual, Automatic specular, Blur, Refraction, Translucency, and Shadow.

**Unverified:** separate clear/tinted Light/Dark combinations. Apple's current
guide describes Mono > Options, but the installed UI exposed no Options control
in the accessibility tree, screenshot, View menu, or selected Mono context.
The skill states that a single Mono preview does not prove all four combinations.
Task 3.2 stays open; the change is not archived. Next check: open this document in
a Composer build exposing Mono > Options, inspect Light/Dark with Tinted off/on,
and record the observed result. No software update or app integration was performed.

## Repository gate

The initial bare-shell command stopped at missing `actionlint` on PATH. The pinned
tools were already installed. `mise exec -- build-gate -- ./tools/check.sh` then
passed: 277 tooling tests, all Swift package suites, and 96.45% line coverage.

After the pixel validator and documentation corrections, a rerun failed two
settings tests in the existing untracked test file, which was extended
concurrently during this task. Both tests then passed together in isolation.
The final full rerun exited 1: 283 tooling tests ran with one failure:

- `test_one_term_one_row_name_and_whole_phrases_in_en_and_ru`, line 1112:
  no Russian root row started with `Приватность и блокировка` and ended with
  `Без блокировки`.

Final log: `.local-output/waterlemon-check-final.log`. The final run stopped before
Swift package tests. This task did not edit the settings test file or routes.
The cause of the isolated/full-suite discrepancy is not established. The earlier
full pass does not establish a final full-gate pass for the changed checkout.
The 33 affected tests passed separately, as listed above.

Task 3.3 stays open. Next full check after the settings assertion is resolved:
`mise exec -- build-gate -- ./tools/check.sh`. The final scoped diff, skill lock,
strict OpenSpec validation, and whitespace checks passed; the remaining gate is
the full-suite settings failure. No change was committed or pushed.

## Skill pull request scope

The owner requested the `ios-app-icons` name and a pull request on 2026-10-08.
The directory, frontmatter, display name, invocation, export example, test path,
registration, and content lock now use that name. No alias for the old name remains.

The pull request uses an isolated worktree from `origin/main` at
`4f6e929ada3c7d1be0106d6d3ba1dec576199120`. It includes the skill, exporter and
verifier tests, skill registry, design contract, and related skill guidance.
HTML mockup edits and their tests remain in the original checkout. The previous
settings assertion failure describes that checkout, not this isolated branch.
The illustration and Composer observations above remain the original smoke
evidence; the missing clear/tinted controls remain unverified.

Isolated branch validation:

- Skill-creator validation and `python3 tools/verify-skills.py`: passed.
- `mise exec -- python3 -m unittest tools.tests.test_icon_export tools.tests.test_skill_integrity`:
  16 tests passed after the rename.
- `mise exec -- build-gate -- ./tools/check.sh`: 225 tooling tests and all 2,027
  Swift tests passed. The final coverage check failed: 18,394/19,073 production
  lines (96.44%) against the unchanged 96.45% floor. Log:
  `.local-output/ios-app-icons-check.log` in the isolated worktree.
- The prior checkout coverage report had 18,396 covered lines. The differing
  file totals were PortfolioReturnExchange.swift (10 to 7) and
  RationalComparison.swift (39 to 40). This branch changes no Swift source,
  Swift tests, coverage configuration, or build graph. This comparison does not
  establish the cause of the coverage difference. Task 3.3 remains open for
  the full gate; no assertion or threshold was weakened.
- Strict OpenSpec validation and staged `git diff --check`: passed.

## Review fixes

A pull request review on 2026-10-08 found five defects. Each fix is on this branch.

- Design status: DESIGN.md accepted Harbor while the index and mockups called it a
  proposal. The Harbor and sticker status text, defaults, and the matching
  `test_design_index` and `test_root_mockup_annotations` assertions moved from the
  original checkout. The two settings-lane decision rows did not move.
  `python3 -m unittest discover -s tools/tests -p 'test_design_index.py'`: 8 passed;
  `-p 'test_root_mockup_*.py'`: 112 passed; `-p 'test_*widget*.py'`: 7 passed.
  `root-screens.handoff.md` and one `root-screens.html` comment had the same
  stale status, which a separate review pass found.
- Harbor dark ink: white on `#4FB0BF` is 2.53:1. DESIGN.md and the visual system
  now name the `#062A30` ink that the mockups use (6.00:1).
- Upscaling: a 1023-pixel source exported successfully to a 1024-pixel artwork.
  `test_undersized_source_fails_instead_of_upscaling` failed for both targets,
  then passed after the exporter required at least 1024 pixels. The shared
  fixture is now 1024 pixels. The manifest is written as UTF-8, and cleanup
  errors no longer hide the original failure.
- ASCII locale: `test_unicode_subject_exports_under_an_ascii_locale` failed with
  `'ascii' codec can't decode` from the `sips` output under `LC_ALL=C` and
  `PYTHONUTF8=0`. It passed after both `sips` calls decoded UTF-8. All 11 exporter
  tests pass.
- Archive license: `test_archive_source_without_license_fails` failed for a
  missing, empty, blank, and non-string value, then passed after the verifier required a
  recorded license. The archive states no license, so the lock records SPDX
  `NOASSERTION`. Redistribution terms remain an owner decision.
- Coverage: the same commit measured 96.44% in the first gate run and 96.46%
  (`swift test --enable-code-coverage` plus `tools/verify-coverage.py`) in a
  rerun. Coverage of the unchanged Swift sources is nondeterministic; this
  branch does not change it. A stable measurement needs a separate change.

After the review fixes, `mise exec -- build-gate -- ./tools/check.sh` exited 0:
229 tooling tests and all 2,027 Swift tests passed, with 96.46% production line
coverage against the 96.45% floor. Skill validation, strict OpenSpec validation,
and `git diff --check` passed. Task 3.2 (clear/tinted Composer variants) and
task 3.4 (archive redistribution terms) remain open, so the change is not archived.

## Identity and material workflow refinement (2026-10-08)

The owner requested subagents and a stronger icon workflow. Two bounded workers
updated discovery/exploration and the catalog, shared art direction, and all 24
profiles. The parent reviewed the combined instructions, reconciled DESIGN.md
and Composer/generation boundaries, and updated only this skill's lock entry.
The PNG exporter is byte-identical to the start of this follow-up. Production
TDD is not applicable: this follow-up changes instructions and contracts only.

A separate read-only evaluator exercised four decision paths: open tactile
Veyrandi exploration; one exact cat-ear edit; user-reserved selection; and a
review-only request. The evaluator derived a source-backed brief, selected
proportional actions and stopping points, and reported no material contradictions
in the core flow or the Ceramic, Clay, Pebble, and Glass profiles. Missing source
images in the evaluation were correctly left as retrieval requirements. This was
an instruction dry run, not image generation, rendered comparison, or native
validation. No new visual-quality claim is made.

Observed checks:

- `python3 /Users/po4yka/.codex/skills/.system/skill-creator/scripts/quick_validate.py
  .agents/skills/ios-app-icons`: passed.
- `python3 tools/verify-skills.py`: passed for all 24 repository skills,
  including links, hashes, and discovery. All 24 icon profiles are present.
- `./tools/openspec.sh validate adopt-waterlemon-icon-workflow --strict
  --no-interactive`: passed before instruction changes and after reconciliation.
- `git diff --check`: passed.
- First `mise exec -- build-gate -- ./tools/check.sh`: 307 tooling tests ran;
  two skill-integrity success cases failed because their miniature repository
  omitted the newly linked README.md. The real checkout link was valid. Added
  README.md to the existing fixture copy list without changing assertions.
- `mise exec -- python3 -m unittest tools.tests.test_skill_integrity`: all seven
  tests passed after that fixture correction.
- Final `mise exec -- build-gate -- ./tools/check.sh`: exit 0. All 307 tooling
  tests and all Swift groups (9 + 180 + 1,693 + 54 + 91 = 2,027 tests) passed.
  Production line coverage was 96.46%, above the unchanged 96.45% floor.
  This observed full pass closes task 3.3's earlier repository-gate gap.
  Logs: `.local-output/icon-skill-refinement-check.log` and
  `.local-output/icon-skill-refinement-check-final.log`.
- Final scope review: changes are limited to the icon skill, its inventory/lock,
  the launcher-art exception in DESIGN.md, this existing OpenSpec change, and
  the README.md fixture copy. Existing application/mockup work was preserved.
  No image generation, native app operation, commit, push, or PR update occurred
  in this follow-up.

Earlier native clear/tinted verification gaps remain open; this instruction-only
follow-up does not close task 3.2 or claim production artwork acceptance.

## Identity workflow PR integration

Integrated the identity/material follow-up on top of review-fix commit
`826b67231481a806692301aadb0bb097e3bf110a`. Three text overlaps were reconciled
while retaining the minimum-1024 export rule, recorded archive metadata, Harbor
contrast corrections, and existing mockup status corrections. Exporter code and
its review-fix tests were unchanged. Unrelated original-checkout edits stayed out.

On the combined PR branch, `mise exec -- build-gate -- ./tools/check.sh` exited 0:
229 tooling tests and all 2,027 Swift tests passed; production line coverage was
96.46% against the unchanged 96.45% floor. Log:
`.local-output/icon-identity-pr-check.log`. Skill validation, integrity, strict
OpenSpec validation, and diff whitespace checks passed. The smaller tooling count
than the original checkout reflects the PR's narrower mockup scope. Existing
open tasks remain open; no new generated icon or native visual check is claimed.

## Corrections after the generated concept trial (2026-10-08)

Two bounded workers updated workflow instructions and style construction checks.
The parent reconciled the source contracts, export boundary, metadata prompt,
and all 24 profiles. Instructions now carry actual reference inputs, prioritize
observable qualities, inspect graphic studies before finish, compare complete
tiles and optical weight, reject weak batches, and distinguish concept revision
from local repair. Existing flat illustration and native preparation boundaries
remain. Production TDD is not applicable to the prose; exporter behavior uses TDD.

- `test_app_icon_requires_explicit_style_without_creating_output` failed because
  export returned success without a style; it passed after the explicit-style
  requirement. Illustration exports retain their tested Linepop default.
- Independent review found that noncatalog graphic directions also need an honest
  export route. `test_custom_app_icon_style_is_not_replaced_by_a_catalog_profile`
  failed with `Unknown style: custom`, then passed after the explicit custom
  value was supported. Unknown/path-like styles remain rejected. The final
  `mise exec -- python3 -m unittest tools.tests.test_icon_export` passed 13 tests.
- A separate evaluator inspected the previous proposal/reference pixels and
  rejected the batch rather than recommending its least weak member. It also
  exercised a fixed-palette exploration with user-reserved selection, a scoped
  ear edit, and private-reference text fallback. Its anatomy-wording ambiguity
  was corrected. These are observed instruction decisions, not audience research.
- A live trial generated three independent one-color graphic studies with an
  actual supplied reference image attached. Source alpha, not color thresholds,
  supplied the geometry previews at 180/60/32 pixels. G1 retained a clear stepped
  V; G2 read as a broken pair of panels and did not advance; G3 retained a curious
  hourglass outline and two distinct eye openings at 32 pixels. One selected G3
  treatment used its exact source plus a second supplied material reference.
  Its ivory face, narrow enamel edges, and blue-teal field were inspected at full,
  180, 60, and 32 pixels on light/dark surrounds. Source prompts, reference roles,
  exports, and review sheets remain in `.local-output/icon-quality-trial/`.
  This is a bounded workflow trial, not user approval or a production icon.
  Photographic surrounds, exact native mask, and native appearance variants were
  not verified. Existing Composer task 3.2 remains open.
- `quick_validate.py .agents/skills/ios-app-icons`, `python3 tools/verify-skills.py`,
  strict OpenSpec validation, and `git diff --check` passed. Only this skill's
  lock entry changed. The archive provenance and existing license metadata were
  preserved; no reference artwork or trial images enter the repository commit.
- `mise exec -- build-gate -- ./tools/check.sh` exited 0: 231 tooling tests and
  2,027 Swift tests passed; production line coverage was 96.46% against the
  unchanged 96.45% floor. Log: `.local-output/icon-quality-fixes-check.log`.
  A final independent static review reported no remaining actionable findings.

Instruction checks and this sample do not guarantee future aesthetic quality;
they make the observed failure modes actionable before selection and delivery.

### Hosted Unicode stdout regression

The previous-head Apple CI run `37783249302` failed in
`test_unicode_subject_exports_under_an_ascii_locale`: the completed artifact path
could not be printed through ASCII stdout. Local inherited `PYTHONIOENCODING`
had masked the condition. The test now explicitly sets `PYTHONIOENCODING=ascii`;
`mise exec -- python3 -m unittest tools.tests.test_icon_export.IconExportTests.test_unicode_subject_exports_under_an_ascii_locale`
reproduced the same encoding failure before the fix. The CLI now emits its path
as UTF-8, and the test caller decodes that declared output encoding.

`mise exec -- python3 -m unittest tools.tests.test_icon_export` then passed all
13 tests. Independent static review found no actionable issues.
`mise exec -- build-gate -- ./tools/check.sh` exited 0 with 231 tooling tests and
2,027 Swift tests passing; production line coverage was 96.45%, meeting the
unchanged 96.45% floor. Log: `.local-output/icon-utf8-check.log`.
