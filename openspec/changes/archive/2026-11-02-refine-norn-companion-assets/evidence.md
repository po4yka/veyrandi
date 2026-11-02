# Evidence

Date: 2026-10-16. Scope: selected Norn artwork and the isolated HTML review. App behavior and native source were not changed by this work. Production TDD is not applicable; gallery behavior was checked at its public DOM boundary.

## Gallery red and green

Before edits, `gallery-regression.js` failed at a 390-pixel viewport for exact 208-pixel dimensions, dark appearance across all twelve cards, compact source selection, exact 64-pixel dimensions, and common light backgrounds. Horizontal overflow did not fail.

After edits, the same assertions plus unsupported-address fallback passed at 390 and 1440 pixels: `passed: true`, `failures: []`, `wrong208: []`. All 14 image placements decoded. An unsupported `artSize=999` address selected and displayed 144 pixels. The tests use selectors, public controls, rendered dimensions, source changes, and computed card backgrounds.

Local outputs: `.local-output/icon-art/veyrandi-norn/ui-companion-norse/refined/gallery-red.json`, `gallery-green-390.json`, and `gallery-green-1440.json`. The reusable browser function is `../gallery-regression.js` relative to the refined folder.

## Artwork review

- Selected identity: the twelve compact outputs retain the hood, side braid and white thread, light tunic, dark garment, and recognizable face. Identity was inspected visually; generative editing is not pixel-identical preservation.
- Compact money and thread: all twelve compact poses were viewed at 64 CSS pixels on light and dark cards. The spool, coins, pouch, white thread, calendar, and review list are larger and distinct from clothing. Captions remain visible.
- Regular framing: the explanation and thread images were regenerated against the newer waist-up reference. The full regular set was inspected together at 144 pixels; these two poses no longer appear farther away.
- Narrow layout: the 390-pixel viewport at 208-pixel artwork shows one card per row and the full image without page-width overflow.
- Source integrity: 24 PNG files passed chunk CRC checks, RGBA header checks, full zlib decompression, and byte equality with their generation/source files. SHA-256 values are in `refined/manifest.json`. Original files were preserved.

## Commands and delivery

- `python3 .local-output/icon-art/veyrandi-norn/ui-companion-norse/build-preview.py` — passed.
- `python3 tools/color_tokens.py --check --gate --target .local-output/icon-art/veyrandi-norn/ui-companion-norse/context-preview.html` — passed.
- `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py .local-output/icon-art/veyrandi-norn/ui-companion-norse/context-preview.html --gate --fail-only` — 0 failures; 1 unused-token warning. The study embeds the complete shared palette but does not render every role.
- `./tools/openspec.sh validate refine-norn-companion-assets --strict --no-interactive` — passed before artwork edits and at final validation.
- `git diff --check` — passed.
- `veyrandi-companion-refined.zip` — archive CRC test passed; contains all 24 PNGs, a self-contained preview, prompt and hash records, and selected source/design references. Static and generated PNG links resolve inside the archive.

DESIGN.md now contains the dated, character-only shading exception. UI surfaces, charts, control icons, and tokens keep their current rules. This work adds no native integration, production dependency, commit, or push. Native point-size rendering, VoiceOver, and device behavior were not tested. Fine source texture remains visible at full resolution; the intended small UI compositions were reviewed.

## Repository delivery (2026-10-17)

The owner requested archival, a commit on main, and a remote push. The complete
study tree is retained at `artwork/veyrandi-norn/studies/`, including the refined
24-PNG bundle and the existing browser evidence. The complete archive index
records byte equality with all 342 local files. The generation source index
covers all 121 original outputs; 14 previously unretained PNGs were added.
Archiving changes no native application behavior. Historical builder scripts
are preserved source records, not newly installed repository tooling.

Archive validation passed: 342 original-file SHA-256 comparisons, 121 generation
source mappings, full PNG decompression and chunk CRCs for 244 PNGs, CRC tests
for 10 ZIPs, and 47 local links in rendered galleries. Source templates were
excluded from rendered-page link checks because they are not standalone pages.
The repository-path gallery passed its existing DOM assertions at 390 and 1440
pixels, and all 14 image placements decoded. The compact light presentation was
visually inspected after the copy. `gitleaks dir artwork/veyrandi-norn/studies
--no-banner --redact --exit-code 1 --config .gitleaks.toml` reported no leaks.
Strict OpenSpec validation, color-token checks, and staged whitespace checks
passed. Native compilation and Simulator tests are not applicable to this
archival change.
