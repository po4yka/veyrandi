# Design prototyping workspace

This directory holds the HTML design prototypes of Veyrandi. It contains offline mockups, their native handoffs, and the design documentation index. The root `AGENTS.md` stays in force. This guide adds the rules for this directory only.

## Authority and purpose

[DESIGN.md](../../DESIGN.md) owns design decisions. The product contracts and `openspec/specs/` own financial meaning and behavior. A mockup shows, connects, and checks a design. It does not accept a proposal, and it does not establish native acceptance. When a mockup and DESIGN.md disagree, DESIGN.md wins, and the mockup has a defect.

| Path | Role |
| --- | --- |
| `index.html` | Design documentation hub: DESIGN.md rules with live specimens, the shared light and dark token table, the Screens wall, open decisions, evidence, and the file map. Its `ARTIFACTS` and `DECISIONS` registries list every mockup. |
| `spec/*.md` | Sections 2 to 16 of DESIGN.md, one file per section. Read the files that the section map in DESIGN.md names for the change. |
| `README.md` | Map of this directory, the shared review state keys, and the checklist for a new artifact. |
| `mockups/*.html` | One self-contained artifact per file. |
| `mockups/*.handoff.md` | The native handoff of the artifact with the same base name. The two card catalogs keep their handoff in their notes panel. |
| `mockups/README.md` | Catalog: the responsibility, fixture limits, and handoff of each artifact. |
| `mockups/thinking-orbs-player.js`, `vendor/thinking-orbs/` | Source files that `tools/embed-thinking-orbs.py --write` copies into the root mockup. Do not edit the copy in the mockup by hand. |

## Skills

- App screens at any fidelity: [ios-html-mockup](../../.agents/skills/ios-html-mockup/SKILL.md). Its visual system has priority over the generic HTML skill defaults.
- Other HTML in this directory (the index, plans, diagrams): the routes in [docs/skills.md](../skills.md#effective-html-artifacts), with the Veyrandi tokens that the index already uses.
- Generic frontend taste skills, such as user-level `design-taste-frontend` or `high-end-visual-design`, do not apply to app screens. Use the adapted checks in the skill's `references/taste-review.md` instead.
- Native SwiftUI work that starts from a mockup: [ios-mockup-implementation](../../.agents/skills/ios-mockup-implementation/SKILL.md).

## HTML rules

- **Self-contained.** Each artifact is one HTML file with inline CSS and JavaScript, embedded fonts, and inline icon outlines. Use no network request, CDN, framework, package, or build step. The page must work from a `file:` URL.
- **Units.** 1 CSS px is 1 pt. Device frames use the measured profiles in the skill's visual system reference.
- **Tokens.** `:root` holds the font stacks and the review color `--review`; each page also holds the `--mo-*` motion tokens it uses there. The token source is `docs/design/color-tokens.json` (light, dark, Increase Contrast light, and Increase Contrast dark values, the palette ids, and the contrast floors). The system, status, identity, and palette tokens (`--bg`, `--label`, `--label2`, `--label3`, `--cap`, `--sep`, `--fill`, `--fill2`, `--seg-thumb`, `--seg-on`, `--pos`, `--warn`, `--neg`, `--c-*`, `--on-identity`, `--tile-mix`, and per `[data-pal]` `--tint`, `--on-tint`, `--ink`, `--neutral`, `--track`, `--cv-deep`, `--cv-mid`, `--cv-pale`) sit in a generated region of each page, between `/* color-tokens:begin css scope=".app" ... */` and `/* color-tokens:end css */`. The `PALS` data and the palette lists come from a second region, between `/* color-tokens:begin js */` and `/* color-tokens:end js */`. Never edit a generated region by hand. To change a color, edit `docs/design/color-tokens.json`, then run `python3 tools/color_tokens.py --write --target <file>` for each page (and `--target colorsets` for the shell tint color sets). `python3 tools/color_tokens.py --check` reports each drifted file and token and exits 1. Component tokens (glass, edge lines, lead-sheet surface aliases) stay hand-written after the generated block. `.app.ink` holds the Ink lead overrides, which the generated `ink-lead` rules write. The motion tokens have the source `docs/design/motion-tokens.json`; each page declares its subset in a generated region between `/* motion-tokens:begin css only="..." */` and `/* motion-tokens:end css */`. Never edit it by hand: edit the source, run `python3 tools/motion_tokens.py --write --target <file>` for each page, then `python3 tools/design_tokens_export.py --write`. The export `docs/design/tokens.dtcg.json` is generated from both sources in the W3C DTCG 2025.10 format, with one color group per appearance. App-layer CSS uses these tokens, not literal colors. Merchant brand colors, shadows, glass emulation, and the widget tinted and clear looks are the only literal colors that stay.
- **Layers.** The app layer (`.app`) shows only what the app shows. Review controls, scenario selectors, failure toggles, annotations, and notes stay in the review layer outside it. Review markers use `--review`. `frame=1` hides the review layer for the index. With `frame=1`, each screen must make sense without a caption that explains its layout. Put such an explanation in the review layer or the handoff; when the screen needs it, change the layout ([Simplicity standard](../../DESIGN.md#simplicity-standard)).
- **State.** Each artifact has one state object `S`, a `readHash` and `writeHash` pair, and a `hashchange` listener. The shared keys (`mode`, `pal`, `size`, `lang`, `weekStart`, `motion`, `frame`) are in [README.md](README.md#shared-review-state). Add an artifact key only for a view that a reviewer must open directly and that the shared keys cannot select. Pushed pages and sheets do not have address keys now.
- **Copy.** The root mockup uses English source text as the key: `tr()` reads the Russian text from `RU_COPY`, and `L10N` holds the tab and space labels. `python3 tools/screen_text_lint.py --check` reports app copy that explains the layout (EN) or reads as generated copy (EN and RU; word lists in `tools/screen-text-rules.json`); `tools/screen-text-allow.json` lists accepted text and recorded debt, each with a reason. Artifacts that read `lang` keep EN and RU. Show user-entered names exactly as typed. Do not change the case of text in code.
- **Fixtures.** Use synthetic data only. Write money as exact decimal strings with a currency code. JavaScript `Number` arithmetic does not prove a financial result. Each artifact has its own fixture. Do not combine values across artifacts. In-memory session writes reset on reload and must stay visibly simulated.
- **Semantics.** Use real `<button>`, `<input>`, and landmark elements with accessible names. The tests read labels and dispatched events.
- **Assets.** Geist, Lucide, and SF Symbols outlines follow the license rules in the skill. Keep research media, screenshots, and exports in the ignored `.local-output/` directory.

## Edit large files safely

`root-screens.html` has about 18,000 lines. Its embedded font lines and its symbol outline table are up to 96,000 characters long. `test_root_mockup_p1.py`, `test_root_mockup_records.py`, `test_root_mockup_settings.py`, and `test_root_mockup_signature.py` are larger than 100 KB.

- Do not read a whole artifact or one of the large test files. Find the location with `rg -n`, then read a bounded line range. Send wide output through `cut -c1-300`.
- Do not reformat or regenerate the `@font-face` lines, the `const SF` and `const LUCIDE` outline tables, or the embedded Thinking Orbs engine.
- Make the smallest edit at an exact location. Keep the existing names, section comments, and dated handoff sections.

## Change checklist

1. Read the owner documents, the catalog row, and the handoff before you change behavior.
2. Change the artifact.
3. Update its handoff in the same change. Add or update a dated section with the sources, states, simulated outcomes, and unrun checks.
4. For a new artifact or a changed responsibility, follow the [new artifact checklist](README.md#checklist-for-a-new-artifact).
5. Apply [test value](../testing.md#test-value): reuse adequate coverage; otherwise extend the relevant test in `tools/tests/` for a concrete behavior gap. `tools/tests/mockup_runtime.cjs` runs the real artifact script in a minimal DOM. It checks generated content, labels, and events. It does not check layout.

## Verification

- During work, run the module for the changed area, for example `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_budget.py'`. Run `-p 'test_design_index*.py'` when the index or a registration changes.
- Select checks and reuse results under [local acceptance](../testing.md#select-local-checks). Use `python3 tools/run-python-tests.py` for broad Python impact or a required full gate; `./tools/check.sh` already includes it. Stop when scoped acceptance is satisfied.
- When the Thinking Orbs sources change, run `python3 tools/embed-thinking-orbs.py`. Without `--write`, it only checks the embedded copy.
- When a page changes, run the visual tell gate of the [taste review](../../.agents/skills/ios-html-mockup/references/taste-review.md#measured-tells).
- When motion or color tokens change, run `python3 tools/motion_tokens.py --check` and `python3 tools/design_tokens_export.py --check`; `tools/check.sh` runs both.
- When colors change, run `python3 tools/color_tokens.py --check --gate` and, for each changed page, `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py docs/design/mockups/<file>.html --gate --fail-only`. Both are failing gates: the matrix output must end with `Gate: 0 failure(s)`. The floors are 4.5:1 for text (7:1 with Increase Contrast) and 3:1 for graphics.
- In a browser, render the changed states at normal and one larger text size. `python3 tools/mockup_shots.py --changed` saves each changed mockup at L and xxL, light and dark, English and Russian, with the review layer hidden, in `.local-output/mockup-shots/`; add `--hash` for a state address and `--setup` for a pushed page, for example `--setup "handleAction('sub-costs', {})"`. Check both appearances when colors change. A `file:` URL is enough for one artifact. To let the index read the own keys of an embed, serve the directory with `python3 -m http.server --directory docs/design`. Record the observed results in the handoff or the OpenSpec evidence. The template tests do not prove geometry, focus, or VoiceOver. The [render check](../../.agents/skills/ios-html-mockup/references/render-check.md) gives the state procedure and an audit script for hit regions, overflow, and clipping.
