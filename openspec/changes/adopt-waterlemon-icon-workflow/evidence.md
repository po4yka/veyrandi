# Evidence

Sections before the 2026-10-09 revision describe earlier implementation and
validation. Their commands, test names, and results are historical; the current
revision has separate evidence below.

## Scope and TDD

Implemented the repository skill, export CLI, archive verifier, and design
contract. No app source, production artwork, dependency, deployment target,
commit, or push changed. Production TDD does not apply to instructional prose.
Tool and review-default behavior was tested at its public CLI/template boundary.

Observed red/green slices:

- `python3 -m unittest tools.tests.test_skill_integrity.SkillIntegrityTests.test_archive_source_passes_with_recorded_license`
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

## Current revision and review fixes (2026-10-09)

The current working diff simplifies the icon instructions and restores Linepop
and Nimble defaults by target. The exporter accepts square sources below 1024
pixels and resizes them; it no longer accepts `custom` as a catalog style.
These changes affect the public tooling boundary. Production Swift TDD is not
applicable because app code and production assets are unchanged.

Restored explicit UTF-8 for both sips output boundaries, manifest writing,
stdout, and stderr. Restored archive `NOASSERTION` metadata and rejection of
absent, blank, or non-string license status. A license file is not required.
Clarified that requested head-only artwork does not acquire a body or limbs.

Observed red/green:

- `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tools.tests.test_icon_export.IconExportTests.test_unicode_subject_exports_under_ascii_locale_and_stdout tools.tests.test_skill_integrity.SkillIntegrityTests.test_archive_source_without_license_status_fails`
  ran two tests with six failing subcases before the fixes: Unicode decoding and
  stdout encoding failed, and four invalid license statuses were accepted.
- The same two tests plus
  `tools.tests.test_skill_integrity.SkillIntegrityTests.test_archive_source_passes_with_license_status_without_license_file`
  passed after the fixes: three tests, including both Unicode environments.
- A separate read-only evaluator exercised open exploration, an exact cat-head
  edit, user-reserved selection, and review-only scope. No material instruction
  conflict remained. This was an instruction dry run, not generated artwork.
- Skill integrity, strict validation of this change, and `git diff --check`
  passed after the fixes. Final repository-gate results are recorded below.

### Native acceptance follow-up

Both installed copies of Icon Composer report 27.0, build 129. Used the
Xcode-bundled copy to save, close, and reopen `VeyrandiStudy.icon`; its two named
SVG layers and one group survived. Inspected Default, Dark, and Mono at 60 pt
with effects generations 26 and 27. The V shape and separate dot remain
recognizable without clipping; the dark rendering has lower visual contrast.

File > Export exposes all six iOS appearances. Exported and inspected the six
native 60-pixel images under
`.local-output/icon-art/composer-smoke/review-26/VeyrandiStudy Exports/`.
Also exported six 1024-pixel native sources under `review-27/` after reopening
the document. The repository exporter validates these exact sources and creates
small previews under `composer-smoke/export-review/`; `export-review.json`
records the source hashes and artifact paths.

Directory names identify the selected preview generation at export time; they
do not prove the static exporter uses that effects generation. Named native
exports do not establish live clear/tinted preview behavior. Mono Options remains
absent in both installed copies. The exported Clear Light and Clear Dark images
look identical; this remains a native-export limitation rather than proof of
distinct live variants. Task 3.2 stays open. Its next check requires a Composer
build exposing Mono > Options: inspect Light/Dark with Tinted off/on and a changed
sample tint. No application update, production integration, or store action ran.

### Final repository validation

- `mise exec -- build-gate -- ./tools/check.sh`: exit 0. All 1,004 tooling
  tests and 2,068 Swift package tests passed. Production line coverage was
  96.46%, above the unchanged 96.45% floor. The gate also passed active and
  archived strict specs, workflow checks, secret scanning, project generation,
  skill integrity, privacy-manifest validation, and Swift lint.
  Log: `.local-output/icon-workflow-completion-check.log`.
- The first sandboxed attempt could not write the machine-wide gate queue.
  The approved retry used the same gate and waited for existing jobs; no slot,
  lock, worker ceiling, or other job was changed.
- Final independent source and scenario reviews found no remaining actionable
  code or provenance issue. The native acceptance gap above remains explicit.
- The owner requested a local commit of the reviewed working diff. No push,
  archive, production icon integration, or publication is included.

## Owner waiver (2026-11-02)

- Waived by owner 2026-11-02: task 3.2 needs a manual layered document in the interactive Icon Composer app. It was not done.
- No Icon Composer result is claimed.
