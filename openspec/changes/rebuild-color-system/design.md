# Design

## Context

**Direction.** On 2026-10-13 the owner supplied four reference palettes. Copies are in the ignored `.local-output/color-references/` directory.

| Reference | Recorded values |
| --- | --- |
| Obsidian Chrome | `#0A0A0A`, `#536878`, `#E5E4E2` |
| Silver Tree / Ebony Blue tonal scales | `#95A6A5`, `#A8B6B5`, `#BBC6C5`, `#D3D9D9`, `#182B38`, `#2F3F4C`, `#768289`, `#BAC0C4`, `#EAEAEA` |
| Grey ramp | `#FBFBF3` → `#181818` in 8 even steps |
| Chrome glass capsules | No values; it shows achromatic glass |

Measured in OKLCH, the references share these properties:

- Chroma is 0.036 or less.
- Hues are slate (about 240°) and sage (about 192°).
- Off-black and off-white replace pure black and white.
- The light values are slightly warm and the middle values are cool.
- The colors form even tonal scales.
- Character comes from material and light, not from hue.

**Owner decisions on 2026-10-13:**

| Decision | Choice |
| --- | --- |
| Palettes | Four muted palettes from one recipe, with Slate as the default |
| Surfaces | System surface colors |
| Contrast | A failing WCAG AA gate |
| System text | The secondary and caption label colors are tuned so that they pass the gate |
| Categories and meaning colors | Categories may sit near the status and tint hues. The category color-blindness gate stays. This replaces the hue-distance reasoning of the 2026-10-12 Fees decision |

**Proposed thresholds for owner confirmation in task 4.2:**

- the category color-blindness floor of 0.035; the best reachable is about 0.038
- the IC graphics floor of 3:1, plus "an IC value is never lower than its normal value"

**Rules.** `docs/color-palette-research.md` gives the Apple HIG and WCAG 2.2 rules:

- System semantic colors first.
- Light, dark, and increased-contrast values for each custom color.
- Tint only the one prominent control on Liquid Glass.
- No meaning by color alone.
- 4.5:1 for text (1.4.3), 7:1 for enhanced contrast (1.4.6), and 3:1 for graphics (1.4.11).
- OKLCH for ramps.

**Current state (inventory of 2026-10-13):**

- **Token copies:** each of the five mockups has a hand-made token block (`root-screens.html` is the source), and the index has a `.spec`/`.stage` copy.
- **Mirrors:** five `PALS` arrays (one per mockup), plus the index `PALETTES`, `TOKEN_HEX`, and `CAT_HEX` mirrors.
- **References:** the `visual-system.md` tables, which also hold IC values for status and categories.
- **Native:** two colorsets, `ShellTint` and `ShellTintInk`.
- **Tests:** about 22 test files pin hex values, palette ids, or removed token names.
- **Drift:**
  - The Copper tint is `#97553E` in the mockup CSS but `#A45C43` in the index CSS and in some `PALS` swatches.
  - Only Harbor has a dark on-tint value.
  - Secondary label text (`--label2`) is 3.44:1 on white, which is below 4.5:1.

## Goals / Non-Goals

**Goals:**

- One color architecture that holds in light, dark, Increase Contrast light, and Increase Contrast dark, on every surface, including the Ink lead.
- Stored values that a derivation script produced and that a gate checks.
- One token source that every copy is generated from.
- DESIGN.md as the complete human contract.
- Every mockup on the new tokens.

**Non-Goals:**

- Native SwiftUI color adoption beyond the shell tint colorsets and the native palette selection. Native palette selection arrived on `main` during this change; its `NativePalette` ids follow the token source (task 5.5).
- App icon artwork.
- Merchant brand colors: these are logo identity.
- Shadows and the system-material emulation in the mockups.
- The widget tinted and clear looks: these are system-drawn; the mockups keep emulating them.
- StandBy night red.
- Display P3 values.
- The in-app Light/Dark setting.

## Decisions

### D1. Four color layers

| Layer | Tokens | Source | Changes with palette |
| --- | --- | --- | --- |
| System | `--bg`, `--lead`, `--label`, `--label2`, `--label3`, `--cap`, `--sep`, `--fill`, `--fill2`, glass tokens, Ink lead `--lead` (`#131315`) | Apple semantic colors; `--label2` and `--cap` are tuned (D2) | No |
| Palette | `--tint`, `--on-tint`, `--ink`, `--neutral`, `--track`, `--cv-deep`, `--cv-mid`, `--cv-pale` | Stored values (D3) | Yes |
| Status | `--pos`, `--warn`, `--neg` | Stored values (D4) | No |
| Identity | `--c-housing` … `--c-health`, `--c-uncat`, tile mix 14% / 22% | Stored values (D5) | No |

The surfaces stay native, and no surface changes with the palette; this includes the Ink lead. The references' character enters through four places:

- The tint.
- A slight palette hue in ink and neutral (chroma 0.012 or less).
- The track, which is ink at low alpha.
- The cover scales.

Status and identity colors stay fixed so that their meaning is stable across palettes.

### D2. System label colors (owner decision 2026-10-13)

`--label` stays black and white. `--label2` and `--cap` keep Apple's base colors (`rgba(60,60,67,a)` in light, `rgba(235,235,245,a)` in dark). The alpha is raised to the smallest value that meets the text floor on every surface of the mode and on `--fill` and `--fill2` over each surface:

| Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- |
| `--label2` alpha | 0.77 | 0.65 | 0.95 | 0.91 |
| `--cap` alpha | 0.89 | 0.77 | 1.00 | 1.00 |

The `--lead-ink2` and `--lead-cap` tokens use the dark column on the Ink lead.

`--label3` (tertiary) is allowed only for disabled controls and decorative text, which WCAG exempts. A placeholder uses `--label2`.

`--sep`, `--fill`, `--fill2`, and the glass tokens keep the Apple values that the mockups already use. `visual-system.md` is corrected to match: separator .29 and fill .16.

### D3. Palette family and roles

| Palette | Tint hue | Tint chroma | Character |
| --- | --- | --- | --- |
| Slate (default) | 245° | 0.060 | Blue slate, from Obsidian Chrome and Ebony Blue |
| Sage | 185° | 0.045 | Grey-green, from Silver Tree |
| Stone | 65° | 0.030 | Warm grey, from Alabaster and the cream end of the ramp |
| Graphite | none | 0 | Monochrome, from the grey ramp and the glass capsules |

**Chroma.** The Slate tint chroma (0.060) is higher than the references' maximum (0.036). At 0.036, a link or selection at L 0.47 reads as grey secondary text. Task 4 can lower it.

**Recipe.** The recipe in `candidate-generator.py` derives the values in OKLCH.

| Role | Lightness (light / dark / IC light / IC dark) | Chroma |
| --- | --- | --- |
| tint | 0.47 / 0.76 / 0.38 / 0.90 | palette chroma |
| ink | 0.24 / 0.95 / 0.18 / 0.98 | `min(chroma × 0.25, 0.012)` |
| neutral | 0.60 / 0.62 / 0.52 / 0.70 | `min(chroma × 0.25, 0.012)` |
| on-tint | white in light; L 0.20 (0.16 in IC) in dark | `min(chroma, 0.03)` |
| cover deep / mid / pale | 0.30 / 0.55 / 0.88 | chroma × 0.8 / × 1.0 / × 0.5 |

The track is ink at 8% alpha in light and 14% in dark.

The token source stores the resulting values, not the recipe. The script is provenance only.

| Palette | Role | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Slate | tint | `#3D5E7A` | `#92B6D5` | `#254560` | `#C2E2FF` |
|  | on-tint | `#FFFFFF` | `#0A1723` | `#FFFFFF` | `#030E19` |
|  | ink | `#1B2025` | `#E8F0F6` | `#0D1217` | `#F3F9FF` |
|  | neutral | `#7A8187` | `#80878D` | `#636A70` | `#989FA6` |
| Sage | tint | `#3C635E` | `#92BBB5` | `#244A45` | `#BEE8E2` |
|  | on-tint | `#FFFFFF` | `#041A18` | `#FFFFFF` | `#00110F` |
|  | ink | `#192120` | `#E7F1EF` | `#0C1312` | `#F1FBF9` |
|  | neutral | `#798281` | `#7F8887` | `#626B6A` | `#97A19F` |
| Stone | tint | `#675849` | `#BFAE9E` | `#4E3F32` | `#EDDACA` |
|  | on-tint | `#FFFFFF` | `#1F1307` | `#FFFFFF` | `#160A02` |
|  | ink | `#221F1C` | `#F2EDE9` | `#14110E` | `#FCF7F3` |
|  | neutral | `#837F7C` | `#898581` | `#6C6864` | `#A29D9A` |
| Graphite | tint | `#5B5B5B` | `#B1B1B1` | `#424242` | `#DEDEDE` |
|  | on-tint | `#FFFFFF` | `#161616` | `#FFFFFF` | `#0D0D0D` |
|  | ink | `#1F1F1F` | `#EEEEEE` | `#121212` | `#F8F8F8` |
|  | neutral | `#808080` | `#868686` | `#696969` | `#9E9E9E` |

| Palette | Cover deep | Cover mid | Cover pale |
| --- | --- | --- | --- |
| Slate | `#173044` | `#537693` | `#C8DAEA` |
| Sage | `#163430` | `#537A75` | `#C8DDD9` |
| Stone | `#362B21` | `#7E6E60` | `#DFD6CD` |
| Graphite | `#2E2E2E` | `#717171` | `#D7D7D7` |

**One tint per mode.** The tint passes 4.5:1 as text on every surface and fill of its mode, and 7:1 in IC.

- The tint serves as both text and fill.
- These items are removed:
  - `--tint-text`
  - the `color-mix(var(--tint) 86%,#000)` darkening
  - `--deep`, which becomes `--cv-deep`
- **On-tint rule:** a fill in the dark tint needs dark on-tint ink, because white on the dark tint is about 2.1:1. Every prominent control therefore sets `--on-tint` (native: `ShellTintInk`) explicitly. Task 5.4 audits the system-drawn tinted controls in dark mode and in IC, and sets the on-tint color explicitly where it is low. White on the light tint is 6.6:1 or more.

**The Ink lead.** The Ink lead is a dark sheet in the light appearance. Inside `.app.ink:not(.dark) .lead`, and in the catalogs' `.app:not(.dark) .lead.cs-inkcard`, the generated block sets these tokens to their dark-appearance values (IC dark under IC):

- `--tint` and `--on-tint`
- the status tokens
- the category tokens
- `--on-identity`

`--tint-lead` is removed; the lead uses `--tint`. The Ink lead stays a proposal.

**Covers.** Covers use the same values in both appearances, because a cover is a solid artwork block, like a photo. Cover text sits only on `--cv-deep`, in white, at 7:1 or more. Mid and pale are artwork only. This removes `--cv-ink`.

### D4. Status colors

| Token | Hue / chroma | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| `--pos` | 150° / 0.15 | `#057836` | `#64CF80` | `#035D28` | `#7CE695` |
| `--warn` | 65° / 0.15 | `#8E5300` | `#F59E3B` | `#6F4000` | `#FFBB77` |
| `--neg` | 25° / 0.19 | `#B71824` | `#FE9088` | `#940015` | `#FEB5AE` |

**Contrast.** Each value meets 4.5:1 as text on every surface of its mode, including the Ink lead and `#2C2C2E`. In IC it meets 7:1. Status text does not sit on `--fill` or `--fill2`; on a fill (for example a chip), only the status glyph uses the status color, at 3:1 or more.

**Color blindness.** Positive and negative are close under deuteranopia. Each status therefore keeps its symbol and word everywhere, and chart marks in `--pos` and `--neg` keep a shape cue:

- an income dot
- an Over symbol

The warm Stone tint is near the warning hue. A warning never shows without its symbol.

### D5. Category identity set

**Search.** The search chose a hue, chroma, and lightness level for each category within these limits:

- hue offsets of ±40° from a semantic start hue
- chroma steps from −0.03 to +0.045
- three lightness levels

**Gates.** These hold in all four modes:

1. **Contrast:** 3:1 or more against every surface of the mode, against the category's own tile on each surface, and against the track of every palette. An IC value never has less contrast than its normal value.
2. **On-identity:** `--on-identity` (white in light, `#1C1C1E` in dark, black in IC dark) has 3:1 or more on each category color.
3. **Separation:** OKLab ΔE of 0.07 or more from every status color, and 0.04 or more from every chromatic palette tint (normal vision).
4. **Hue spacing:** 25° or more between any two category hues, measured in every mode.
5. **Color blindness:** for every pair, including Uncategorized, the worst OKLab distance over normal vision and simulated protanopia, deuteranopia, and tritanopia is 0.035 or more. The simulation is Machado 2009.

There is no hue-distance rule between a category and a status color or tint (owner decision 2026-10-13). **Result:** the achieved minimum is 0.038 (Subscriptions and Health).

| Category | Hue / chroma | Level | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- | --- |
| Housing | 15° / 0.115 | dark | `#86323E` | `#D57981` | `#73202E` | `#F19299` |
| Eating out | 90° / 0.15 | light | `#8E7002` | `#F0C543` | `#735A00` | `#FED252` |
| Fees | 140° / 0.07 | light | `#5E7F57` | `#B3D6AB` | `#486741` | `#C0E3B8` |
| Groceries | 200° / 0.10 | light | `#07858A` | `#72DEE4` | `#076B6F` | `#80ECF1` |
| Transport | 225° / 0.095 | middle | `#076E8B` | `#68BEDF` | `#015871` | `#7CD1F3` |
| Travel | 255° / 0.135 | dark | `#0E519A` | `#5B9AEA` | `#004182` | `#7AB4FE` |
| Subscriptions | 305° / 0.10 | dark | `#60437E` | `#A788CA` | `#4F326C` | `#C0A1E4` |
| Health | 335° / 0.10 | dark | `#733B68` | `#BF80B1` | `#612B57` | `#D999CA` |
| Uncategorized | system grey | | `#6C6C70` | `#A1A1A6` | `#48484A` | `#BCBCC0` |

| Level | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- |
| dark | 0.44 | 0.68 | 0.38 | 0.76 |
| middle | 0.50 | 0.76 | 0.43 | 0.82 |
| light | 0.56 | 0.84 | 0.48 | 0.88 |

**Uncategorized** uses Apple system greys. The dark steps are lighter than `#8E8E93` because `#8E8E93` is 2.82:1 on the track over `#2C2C2E`.

**Accepted neighbors (owner decision 2026-10-13):**

| Category | Near | Hue gap |
| --- | --- | --- |
| Housing | negative | about 10° |
| Fees | positive | about 10° |
| Transport and Travel | the Slate tint | 20° and 10° |

These pairs stay readable because:

- a status color always comes with its symbol and word (D4)
- a control always has a non-color cue (D9)
- a category always comes with its icon and name

Category text never uses the category color. Task 4 reviews these neighbors on screen.

**Search limits.** These limits were found while searching:

- With a 20° hue gap from the status colors and the default tint, eight categories do not fit at any color-blindness floor.
- The orange-to-brown band (10° to 85°) cannot hold a category: it reads as warning.
- The best reachable color-blindness minimum is about 0.038.

### D6. Increase Contrast in the mockups

The mockups put IC values in `@media (prefers-contrast: more)` blocks. This is the web equivalent of iOS Increase Contrast; Chromium DevTools can emulate it. For the index only, the generator also writes each IC block under `.spec.ic` and `.stage.ic`, so the board can show IC next to the normal values on one page. `token-matrix.py` reads both forms as IC columns. This adds no shared review key.

### D7. Floors and the gate

The floors are stored once, in the token source. `tools/color_tokens.py` and `token-matrix.py` both read them.

| Pair | Floor | IC floor |
| --- | --- | --- |
| Text: `--label`, `--label2`, `--cap`, `--lead-ink*`, and `--tint` on each surface of the mode and on `--fill` and `--fill2` over it; status on each surface; `--on-tint` on `--tint`; white on `--cv-deep` | 4.5:1 | 7:1 |
| System-drawn bold label (white) on the light tint | 3:1 (large text) | 3:1 |
| Graphics: `--ink`, `--neutral`, `--c-*` (Uncategorized included) on each surface; `--c-*` on its tile and on `--track`; `--on-identity` on each `--c-*`; a status glyph on `--fill` and `--fill2` | 3:1 | 3:1, and not lower than the normal value |
| Category separation and color-blindness distance | D5 | D5 |

**Exempt:** `--label3`, which is disabled or decorative only, and the track against its surface, which is advisory only.

**Surfaces checked:**

| Appearance | Surfaces |
| --- | --- |
| Light | `#FFFFFF`, `#F2F2F7` |
| Dark | `#000000`, `#1C1C1E`, `#2C2C2E` |
| Ink lead | `#131315` |

**`token-matrix.py` changes:**

- Accept `.spec` and `.stage` as well as `.app`.
- Parse rules inside at-rules.
- Add IC columns.
- Replace its check list with the D7 list. Its checks of `--tint-text`, `--tint-lead`, and `--cv-ink` are removed.
- Replace its hue rule with the D5 ΔE rules.

**Exit codes:**

- `--gate` fails (exit 1) on floor, separation, and color-blindness findings.
- Unused-token and equal-literal findings stay warnings.
- Without `--gate`, the tool keeps exit 0.

### D8. Single token source

`docs/design/color-tokens.json` stores:

- the resolved values (four per role, `--on-identity` included)
- the palette ids and the default
- the D7 floor and separation table

`candidate-generator.py` in this change is provenance. Owner adjustments edit values in the JSON directly.

**`tools/color_tokens.py`** only distributes, checks, and gates.

| Command | Result |
| --- | --- |
| `--write --target <file>` | Writes the region between `color-tokens:begin` and `color-tokens:end` markers: the token CSS, the IC media and `.ic` blocks, the Ink-lead overrides, and the `PALS`, `PALETTES`, `TOKEN_HEX`, and `CAT_HEX` arrays |
| `--write --target colorsets` | Writes a tint and an ink set for every palette with light, dark, and high-contrast appearances: `ShellTint` and `ShellTintInk` for the default palette, `Shell<Name>Tint` and `Shell<Name>TintInk` for the others. It removes shell tint sets that have no palette. |
| `--check` (with no target) | Checks every target, names each drifted file and token, and exits 1 |
| `--gate` | Evaluates the D7 pairs on the stored values |

**Why stored values and not a recipe:**

- Tests compare exact strings.
- An owner edit stays one value.
- No floating-point gamut mapping sits inside the contract.

**Why the tool is justified:** the five hand copies have already drifted. The tool follows the precedent of `tools/embed-thinking-orbs.py`. The mockups stay self-contained and work from a `file:` URL.

### D9. Tint, glass, and non-color cues

**The tint marks:**

- the one prominent action, on its glass background and not its symbol
- links
- selection
- toggles
- focus
- in-content icon buttons
- the space monogram disc
- the current period of a trend line
- context covers

This is DESIGN.md's interactive-control role list, with the HIG glass rule stated. Toolbars and tab bars stay monochrome on system glass. The glass emulation tokens stay neutral.

**Non-color cues.** A muted tint is a weak color cue, so in every palette:

- Interactive text keeps a chevron, an underline for an inline link, or a button shape.
- The current period of a trend line keeps a heavier stroke and an end dot.

The tint lightness and the neutral lightness differ by about 0.12 or more in every mode. Graphite depends on these cues completely.

### D10. Stickers

Stickers keep their 2026-10-08 treatment, using the new ink, covers, and category values.

### D11. Follow-up owner decisions (2026-10-14)

1. **Price change in the subscription charge stream.** The mark is drawn in chart ink, not the tint. It has an arrow symbol (`arrow.up` for an increase, `arrow.down` for a decrease) and the new price as text. The tint role list does not change.
2. **Standalone text actions.** A button whose label is text, with or without an icon, and which has no chevron, no inline underline, and no fill of its own, uses a capsule button shape in every palette. The capsule fill is the neutral `--fill` (native: the secondary system fill), and the label uses `--tint`. The gate already checks tint text on `--fill` in every mode (D7).
   - Exempt: toolbar and navigation-bar buttons (system glass gives them a shape), menu items, rows with a disclosure chevron, buttons in system dialogs and confirmation dialogs, and buttons that already have their own fill (a prominent capsule, or a row alone in its own rounded container).
   - Increase Contrast: the system fill is darker (measured alpha .24 light and .40 dark; the dark IC sheet row is `#363638`). Tint text on it drops below 7:1, so under IC the capsule has no fill and a 1 pt tint outline, and only the label color sits on a fill. The token source stores the measured IC fill and surface, and both gates apply this rule.
   - Mockups: the `.act-shape` class.
   - Native: the shared `ActionCapsuleButtonStyle` in VeyrandiUI.
3. **Toolbar Add on the Ink lead.** When the Ink lead is on, the toolbar Add uses the dark-appearance tint and on-tint ink (IC dark under IC). The generated ink-lead rules write these values.
4. **Palette names.** Slate, Sage, Stone, and Graphite are product names. They stay in English in every interface language.

## Risks / Trade-offs

**Low-chroma tints read as grey text.**
- Mitigations: the D9 cues, and the task 4 review, which can raise chroma within the gates.

**Eight category hues against seven anchors.**
- The color-blindness floor is 0.035, not 0.05.
- There are two blue and two purple neighbors.
- Mitigations: the icon and name stay mandatory, and task 4 reviews the set and the accepted neighbors. A later owner decision can reduce the number of chromatic anchors, for example by making Stone achromatic.

**System-drawn controls draw white on the dark tint.**
- Mitigations: the explicit on-tint rule and the native audit in task 5.4.

**Large mechanical edits.**
- Mitigations: the generator writes the token regions one target at a time, and literal colors are replaced with `rg -n` and bounded reads.

**Conflicts with in-flight work.**
- Mitigations: the order in task 0.

## Public test boundaries

| Boundary | Covers |
| --- | --- |
| `tools/color_tokens.py` CLI | `tools/tests/test_color_tokens.py`: write, check, and gate behavior per target, drift names, and exit codes 0, 1, and 2 |
| `token-matrix.py --gate` CLI | `tools/tests/test_token_matrix.py`: floors, IC blocks, `.spec` selectors, ΔE rules, and exit codes |
| Mockup runtime | Template tests through `mockup_runtime.cjs`: the `pal` fallback to `slate`, the Settings palette list, and the Ink-lead tint |
| DESIGN.md parity | A test that compares the DESIGN.md value tables with the token source |
| Native | `ShellTintTests`, `ShellAddInkTests`, and the nesting-aware `test_color_asset_parity.py` |
| Browser render | Light, dark, and emulated `prefers-contrast: more`; normal and one larger text size; Reduce Transparency; Differentiate Without Color states. Recorded in the handoffs and the evidence. |

## Open Questions

- **In-app Light/Dark override.** The HIG advises against an app-specific appearance setting. This is an owner decision outside this change.
- **Display P3 tint values.** These stay sRGB.
- **Palette names in Russian Settings.** Resolved on 2026-10-14 (D11.4): the names stay in English.
