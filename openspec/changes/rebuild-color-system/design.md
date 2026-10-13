# Design

## Context

**Direction.** On 2026-10-13 the owner supplied four reference palettes:

- Obsidian Chrome: `#0A0A0A`, `#536878`, `#E5E4E2`.
- The Silver Tree / Ebony Blue tonal scales.
- An off-white to off-black grey ramp.
- A row of chrome glass capsules.

Measured in OKLCH, the references share these properties:

- Chroma is 0.036 or less.
- Hues are slate (about 240°) and sage (about 192°).
- Off-black and off-white replace pure black and white.
- The light values are slightly warm and the middle values are cool.
- The colors form even tonal scales, not sets of unrelated brand colors.
- Character comes from material and light, not from hue.

For comparison, the current Harbor tint has a chroma of 0.078 and the current palettes are more saturated.

**Owner decisions on 2026-10-13:**

- Four muted palettes from one recipe, with Slate as the default.
- System colors for surfaces.
- A failing WCAG AA contrast gate.

**Rules.** `docs/color-palette-research.md` gives the Apple HIG and WCAG 2.2 rules:

- System semantic colors first.
- Light, dark, and increased-contrast values for each custom color.
- Tint only the one prominent control on Liquid Glass.
- No meaning by color alone.
- 4.5:1 for text and 3:1 for UI and graphics.
- OKLCH for ramps.

**Current state (inventory of 2026-10-13):**

- Six hand-made token copies: `root-screens.html` is the source, and widgets, calendar, cards, and difference card copy it at build time. The index holds the sixth copy.
- Six `PALS` arrays.
- The index `PALETTES`, `TOKEN_HEX`, and `CAT_HEX` mirrors.
- The `visual-system.md` tables.
- Two native colorsets.
- About 25 test files that pin hex values or palette ids.
- The copies drift: the Copper tint differs between files, and only Harbor has a dark on-tint value.
- The category identity set is not in DESIGN.md.

## Goals / Non-Goals

**Goals:**

- One color architecture that holds in light, dark, and Increase Contrast.
- Values derived from a recipe and checked by a gate.
- One token source that every copy is generated from.
- DESIGN.md as the complete human contract.
- Every mockup on the new tokens with no literal app-layer colors that bypass them.

**Non-Goals:**

- Native SwiftUI color adoption beyond the shell tint colorsets that the parity test requires.
- App icon artwork.
- Merchant brand colors: these are logo identity, not palette.
- System-drawn widget looks and StandBy night red.
- Display P3 values: the tokens stay sRGB. P3 is an open question.
- The in-app Light/Dark setting: see Open Questions.

## Decisions

### D1. Four color layers

| Layer | Tokens | Source | Changes with palette |
| --- | --- | --- | --- |
| System | `--bg`, `--lead`, `--label`, `--label2`, `--label3`, `--cap`, `--sep`, `--fill`, `--fill2`, glass tokens | Apple semantic colors (system grouped background, secondary grouped background, label, separator, fill) | No |
| Palette | `--tint`, `--on-tint`, `--ink`, `--neutral`, `--track`, `--cv-deep`, `--cv-mid`, `--cv-pale`, `--cv-ink` | Recipe (D3) | Yes |
| Status | `--pos`, `--warn`, `--neg` | Recipe (D4) | No |
| Identity | `--c-housing` … `--c-health`, `--c-uncat`, tile mix | Recipe (D5) | No |

**Why:** the surfaces stay native, so Increase Contrast and future iOS changes come from the system. The references' character enters through a slight palette hue in ink, neutral, and track (chroma 0.012 or less), through the tint, and through the cover scales. Status and identity colors stay fixed so that their meaning is stable across palettes, as DESIGN.md requires.

**Alternative rejected:** custom slate surfaces. Each surface would need hand-made Increase Contrast values, and the app would leave Apple's semantic colors.

### D2. Palette family

There are four palettes from one recipe. Each takes a hue and a chroma; the other values come from the lightness steps in D3.

| Palette | Hue | Chroma | Character |
| --- | --- | --- | --- |
| Slate (default) | 245° | 0.060 | Blue slate, from Obsidian Chrome and Ebony Blue |
| Sage | 185° | 0.045 | Grey-green, from Silver Tree |
| Stone | 65° | 0.030 | Warm grey, from Alabaster and the cream end of the ramp |
| Graphite | none | 0 | Pure monochrome, from the grey and glass capsules |

The old ids are removed with no alias, under the pre-release policy. An unknown `pal` value falls back to `slate`.

### D3. Palette recipe: OKLCH lightness per role

| Role | Light | Dark | IC light | IC dark | Gate |
| --- | --- | --- | --- | --- | --- |
| tint | 0.47 | 0.76 | 0.40 | 0.84 | 4.5:1 text on every surface (IC: 7:1) |
| on-tint | `#FFFFFF` | L 0.20, hue of the palette | same | same | 4.5:1 on tint (IC: 7:1) |
| ink | 0.24 | 0.95 | 0.18 | 0.98 | 7:1 |
| neutral | 0.53 | 0.70 | 0.45 | 0.78 | 4.5:1 |
| cover deep / mid / pale | 0.30 / 0.55 / 0.88 | same | | | white on deep 7:1; white on mid 4.5:1; deep on pale 7:1 |
| track | ink at 16% (light) / 28% (dark) | | | | 1.1:1 visible against surface |

The tint now passes 4.5:1 as text in both appearances. Because of this, `--tint-text`, `--tint-lead`, and the `color-mix(var(--tint) 86%,#000)` darkening are removed, and every tint use reads `--tint`. `--deep` becomes `--cv-deep`.

**Candidate values** (sRGB, from `candidate-generator.py`; 0 gate failures; final values come from task 4):

| Palette | tint L / D | tint IC L / D | on-tint L / D | ink L / D | neutral L / D | cover deep / mid / pale |
| --- | --- | --- | --- | --- | --- | --- |
| Slate | `#3D5E7A` / `#92B6D5` | `#2A4B66` / `#ABCFF0` | `#FFFFFF` / `#0A1723` | `#1B2025` / `#EBEFF3` | `#666D72` / `#989FA6` | `#173044` / `#537693` / `#C8DAEA` |
| Sage | `#3C635E` / `#92BBB5` | `#29504B` / `#ABD5CE` | `#FFFFFF` / `#041A18` | `#192120` / `#EAF0EF` | `#656E6C` / `#97A19F` | `#163430` / `#537A75` / `#C8DDD9` |
| Stone | `#675849` / `#BFAE9E` | `#534537` / `#D9C7B7` | `#FFFFFF` / `#1F1307` | `#221F1C` / `#F1EEEB` | `#6F6B67` / `#A29D9A` | `#362B21` / `#7E6E60` / `#DFD6CD` |
| Graphite | `#5B5B5B` / `#B1B1B1` | `#484848` / `#CACACA` | `#FFFFFF` / `#161616` | `#1F1F1F` / `#EEEEEE` | `#6C6C6C` / `#9E9E9E` | `#2E2E2E` / `#717171` / `#D7D7D7` |

Measured Slate tint contrast:

| Tint on | Ratio |
| --- | --- |
| white | 6.82:1 |
| `#F2F2F7` | 6.11:1 |
| `#1C1C1E` | 8.00:1 |
| `#000000` | 9.87:1 |

On-tint ink on Slate tint is 6.82:1 in light and 8.51:1 in dark.

### D4. Status colors

| Token | Hue / chroma | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| `--pos` | 150° / 0.15 | `#057836` | `#64CF80` | `#035D28` | `#7CE695` |
| `--warn` | 65° / 0.15 | `#8E5300` | `#F59E3B` | `#6F4000` | `#FFBB77` |
| `--neg` | 25° / 0.19 | `#B71824` | `#FE9088` | `#940015` | `#FEB5AE` |

- **Contrast:** each value is 5:1 or more as text on every system surface, and 7:1 or more in Increase Contrast.
- **Chroma:** the status colors have more chroma than any palette tint, so the tint never reads as a status.
- **Meaning:** a status keeps its symbol and word, as now.

### D5. Category identity set

There are eight hues for the categories plus a system grey for Uncategorized. One lightness level is used per category. The levels were searched to give the largest worst-case separation under protanopia, deuteranopia, and tritanopia (Machado 2009 simulation, OKLab distance).

| Category | Hue / chroma | Level | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- | --- |
| Housing | 45° / 0.07 | middle | `#8E5F49` | `#D4A089` | `#794B36` | `#E8B39C` |
| Eating out | 85° / 0.12 | light | `#A1790C` | `#F2C86C` | `#856302` | `#FCD176` |
| Fees | 115° / 0.10 | dark | `#545B04` | `#90994E` | `#474D01` | `#A9B267` |
| Groceries | 175° / 0.10 | light | `#2B937D` | `#82E3CA` | `#007B66` | `#8CEDD4` |
| Transport | 225° / 0.11 | middle | `#027797` | `#54BCE2` | `#04617C` | `#68D0F6` |
| Travel | 280° / 0.12 | light | `#7377C6` | `#C4C9FE` | `#5C5FAC` | `#CFD4FE` |
| Subscriptions | 320° / 0.13 | dark | `#743981` | `#B576C3` | `#652A72` | `#CF8FDE` |
| Health | 355° / 0.13 | dark | `#892F59` | `#CF6E96` | `#79204B` | `#EA86AF` |
| Uncategorized | system grey | | `#6C6C70` | `#8E8E93` | `#48484A` | `#AEAEB2` |

Lightness levels in OKLCH:

| Level | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- |
| dark | 0.45 | 0.66 | 0.40 | 0.74 |
| middle | 0.53 | 0.75 | 0.46 | 0.81 |
| light | 0.60 | 0.85 | 0.52 | 0.88 |

**Gates:**

- 3:1 or more on every system surface and on the category's own tile, which keeps the 14% light and 22% dark tile mix.
- 4.5:1 or more in Increase Contrast.
- At least 20° of hue from each status color and palette tint. A pair can pass with less if the chroma ratio is below one half and the lightness difference is 0.05 or more, which is the `token-matrix` rule. Achromatic colors (chroma 0.02 or less) are excluded from the hue rule.

**Measured worst-case separation:** 0.061 in light and 0.069 in dark across normal vision and the three deficiency types. With equal lightness for all categories, it was 0.005. Category color stays a third cue after the icon and the name; category text never uses the category color.

### D6. Increase Contrast in the mockups

The mockups put the IC values in `@media (prefers-contrast: more)` blocks. This is the web equivalent of iOS Increase Contrast, and Chromium DevTools and Safari can emulate it. This adds no review state key. `token-matrix.py` learns to read these blocks.

**Alternative rejected:** a new shared `hc` hash key. It would add state to every artifact and every hash test.

### D7. Contrast gate

`token-matrix.py --gate` exits with code 1 when a token pair is below its floor. It prints the token, the context (appearance × IC × palette × lead), and the ratio.

**Floors:**

| Pair | Floor | IC floor |
| --- | --- | --- |
| Text (`--label`, `--label2`, `--cap`, status, `--tint`) on its surface | 4.5:1 | 7:1 |
| Large text | 3:1 | |
| Graphics (`--ink`, `--neutral`, `--c-*` on surface, tile, and track) | 3:1 | 4.5:1 |

The system label colors are used exactly as given and are measured, not tuned. The default mode (no `--gate`) keeps the current advisory output and exit 0, so other uses keep working. `tools/check.sh` runs the gate on every artifact.

### D8. Single token source

| File | Role |
| --- | --- |
| `docs/design/color-tokens.json` | Holds the recipe parameters (hues, chroma, lightness levels, the category level map) and optional per-token overrides from visual review |
| `tools/color_tokens.py` | Derives every value, runs the D3/D5/D7 gates, and writes the outputs |

**What `tools/color_tokens.py --write` writes:**

- the token CSS between `/* color-tokens:begin */` and `/* color-tokens:end */` markers in the five mockups and the index;
- the `PALS`, `PALETTES`, `TOKEN_HEX`, and `CAT_HEX` arrays between JavaScript markers;
- the `ShellTint` and `ShellTintInk` colorsets.

Without `--write`, it checks every output and names each drifted file and token, then exits 1.

**Precedent:** `tools/embed-thinking-orbs.py`. The mockups stay self-contained (`file:` URL, no runtime fetch).

**Tests:** DESIGN.md keeps human tables of the same values, and one test compares them with the JSON. Tests read expected values from the JSON instead of literal hex values.

**Why:** the six hand copies have already drifted. A generator removes this class of defect and makes a later palette change a one-file edit.

### D9. Tint, glass, and affordance rules

- **The tint marks:** the one prominent action (its glass background, not its symbol), links, selection, toggles, focus, the current period of a trend line, and context covers. This is the same role list as now, with the HIG glass rule stated.
- **Toolbars and tab bars:** monochrome, using the system glass.
- **Glass emulation tokens:** stay neutral.
- **Affordance:** a muted tint is a weaker color cue. In every palette, interactive text keeps a non-color cue: a chevron, an underline for an inline link, or a button shape. Graphite depends on this rule completely.

### D10. Covers, artwork, and leads

- **Covers:** use the palette's deep, mid, and pale scale as solid fills, with no gradient. Text on a cover uses only the validated pairs in D3.
- **Stickers:** keep their 2026-10-08 treatment, with ink on the new values.
- **Ink lead proposal:** stays a proposal. Its lead tokens are regenerated from the recipe: `--lead` at L 0.17 with the palette hue at chroma 0.006 or less, and the leads take the dark-appearance status and category values.

## Risks / Trade-offs

- **[Low-chroma tints read as grey text]**
  - Mitigation: the D9 non-color cues.
  - Mitigation: the task 4 visual review of each palette, which can raise a palette's chroma through a JSON override within the gates.
- **[Eight category hues cannot be fully safe for every color-vision deficiency]**
  - Mitigation: lightness levels lift the worst separation to 0.061.
  - Mitigation: the icon and name stay mandatory.
- **[Large mechanical edit across files of up to 2.7 MB]**
  - Mitigation: the generator writes the token regions.
  - Mitigation: literal colors are replaced one artifact at a time, with `rg -n` and bounded reads per `docs/design/AGENTS.md`.
- **[About 25 test files change at once]**
  - Mitigation: the tests read from the JSON.
  - Mitigation: each test file changes with the artifact it covers, and the full suite runs at the end.
- **[Conflicts with in-flight work]**
  - Mitigation: start only after the staged `complete-plan-workflows` work lands.
  - Mitigation: update the open Harbor tasks of `add-app-navigation-shell` in the same change.

## Public test boundaries

| Boundary | Covers |
| --- | --- |
| `tools/color_tokens.py` CLI | Exit codes, gate failures, drift report. Tested in `tools/tests/test_color_tokens.py`. |
| `token-matrix.py --gate` CLI | Exit 1 with named pairs, IC media blocks, achromatic hue exclusion. Tested in `tools/tests/test_token_matrix.py`. |
| Mockup runtime | `pal` fallback, Settings palette list, and rendered token use. Tested by the template tests through `mockup_runtime.cjs`. |
| Browser render | Light, dark, and emulated `prefers-contrast: more`, at normal and one larger text size. Recorded in the handoffs and evidence. |
| `ShellTintTests` | The colorset values and the 4.5:1 on-tint contrast. |

## Open Questions

- **In-app Light/Dark override.** The HIG advises against an app-specific appearance setting, but DESIGN.md §9 allows one. This is an owner decision outside this change.
- **Display P3 tint values.** These stay sRGB for now.
- **`ios-app-icons` references.** These name Harbor as the icon artwork tint. Task 6 replaces the name with Slate, but the icon art direction itself is out of scope.
