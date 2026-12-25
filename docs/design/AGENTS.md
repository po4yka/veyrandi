# Design documentation guide

This directory holds the written design rules of Veyrandi. The root `AGENTS.md`
stays in force. This guide adds the rules for this directory only.

## Authority

[DESIGN.md](../../DESIGN.md) owns design decisions. The product contracts and
`docs/specs/` own financial meaning and behavior. SwiftUI code is the only
design source: do not add HTML, CSS, or JavaScript screen mockups here or
elsewhere in the repository.

| Path | Role |
| --- | --- |
| `spec/*.md` | Sections 2 to 17 of DESIGN.md, one file per section. Read the files that the section map in DESIGN.md names for the change. |
| `decision-log.md` | The dated owner decisions. Add an entry when an owner decision changes a rule. |
| `word-list.md` | The one home of the visible words for money in English and Russian. Read it before you add or change a string that names money. |
| `chart-recipes.md` | Long chart recipes of section 5. |
| `overview-visual-foundation.md` | The Lumen foundation: the light, the veil, the surface components, and the Lumen values that are exceptions to sections 2, 9, and 10. It is the one home of those values. |
| `shader-motion-research.md` | Research of 2026-10-17 for the shader effects of section 10. It is a dated record, not a rule. |
| `generated-look-research.md` | Research of 2026-12-22 on the AI-generated look. It is a dated record, not a rule; the taste review of the design-review skill owns the checks. |
| `light-optics-research.md` | Research of 2026-11-28 for the light optics direction of the Lumen foundation. It is a dated record, not a rule. Read it before a shader, Metal, or device motion change of the light or the veil. |
| `app-icon/` | The app icon documentation. `app-icon/README.md` maps its files by task. Read it before a change to an `App/*.icon` document, to the icon choice, or to an icon drawing. The contract `docs/specs/application-icon.md` owns the required behavior. |
| `tab-symbols/` | The drawings of the five tab symbols and of Review in the Mac sidebar. `docs/iconography.md` owns the steps from a drawing to a symbol. |
| `surface-symbols/` | The drawings of the widget symbols. `docs/iconography.md` owns the steps from a drawing to a symbol. |
| `category-symbols/` | The Veyrandi drawings of category symbols; the other category symbols are Lucide icons. `docs/iconography.md` owns the steps from a drawing to a symbol. |
| `service-symbols/` | The drawings of the marks of subscription services, and of the frame of the letter. `docs/iconography.md` owns the steps from a drawing to a mark. |
| `settings-symbols/` | The drawings of the row symbols of the Settings root and of Setup guides. `docs/iconography.md` owns the steps from a drawing to a symbol. |
| `row-symbols/` | The drawings of the row symbols of Planning, Connections, Personal facts, batch edit, and What's new. `docs/iconography.md` owns the steps from a drawing to a symbol. |
| `color-tokens.json` | The color token source. Edit values here only; never edit a generated color set by hand. |
| `README.md` | Map of this directory and the steps to design a screen. |

## Change checklist

1. Read the DESIGN.md section and its section file before an edit.
2. Keep one home for each rule: a rule lives in DESIGN.md or in one section
   file, and other files link to it.
3. Write new English text in ASD-STE100 Simplified Technical English.
4. After a `color-tokens.json` edit, run
   `python3 tools/color_tokens.py --write --target colorsets`, then
   `python3 tools/color_tokens.py --check --gate`.
