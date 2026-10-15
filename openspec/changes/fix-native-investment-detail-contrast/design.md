## Context

The real installed screenshot `.local-output/native-inventory/subscription-v2-native-commit/.local-output/quote-current-progress.png` shows a synthetic holding with quantity 10, ownership 50%, full cost EUR 100 and market value EUR 100. Independently sampled original right-only glyph regions have RGB 138/138/142 on white, contrast 3.4388767892. The flat core samples contain 421 through 3066 glyph pixels, not only antialias edges. This is actual visual failure evidence.

DESIGN.md requires 4.5:1 for regular text; the native system's LabeledContent default gray does not meet that floor here. Read `docs/design/mockups/root-screens.handoff.md` and the Capital reference at this snapshot's baseline. Use native semantic styles, not copied mockup RGB values.

## Decisions

Apply `foregroundStyle(Color.primary)` at necessary read-only Text leaves. Keep action tint and disabled states independent. Do not change fonts, frame, numbers, original price facts, quote selection, hidden projection or financial calculation. Add stable combined context identifiers only where the native test must identify quantity-unit, cost-currency and position-date rows. Existing value identifiers remain unchanged.

Use main's existing `NativeExactValuePixels` to recognize the exact value range and crop its glyphs before the contrast measurement, so a black left label cannot conceal a gray right value. Verify actual light canvas and complete visible row geometry, retain leaf images and numerical readings. Extend the real owner/quote lifecycle test without removing any original financial or correction/relaunch assertion. Root must compile and run the installed fixture; source checks are not visual green.

## Non-goals

No arithmetic, precision, amount scaling, full Capital acceptance, or new contrast helper algorithm. Russian/largest/iPad remain separate unverified rendering cases until run.
