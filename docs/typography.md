# Allo font resources

Allo is the typeface of Veyrandi: hero figures, summary sentences, and all other app text (DESIGN.md section 2). It replaced Geist and the system font for content on 2026-12-21. The static OpenType files are unchanged from the official 1.2.5 release. The owner authorized this asset dependency. The font files add 656,653 bytes with the license. There is no executable dependency, network request, or runtime download.

Source: [official release](https://allo.joshpuckett.me/downloads/Allo-1.2.5.zip) of the [Allo site](https://allo.joshpuckett.me); repository [joshpuckett/allo](https://github.com/joshpuckett/allo).
License: [OFL 1.1](../Sources/VeyrandiPresentation/Resources/Fonts/OFL.txt), retained unchanged and included in the resource bundle. The OFL permits embedding in a distributed app. Allo contains Inter Project material; the license file names both copyright holders.

Coverage: Latin, Cyrillic, the narrow no-break space (U+202F), and the lari sign (₾) were checked with Core Text on 2026-12-21. The static faces are the Text size with the Friendly shapes; the variable font is not bundled.

Use `Font.allo(_:weight:)` for content and `VeyrandiTypography.font` for the named styles. `Font.allo` takes a native text style (Footnote, Subheadline, or Body for content) and picks the Regular, Medium, SemiBold, or Bold face; content uses Regular or Medium. The display styles `heroLead` (48), `hero` (34), `heroLeadSymbol` (28), `heroSymbol` (20), `summary` (22), and `summaryCard` (20) set their own sizes. All styles scale with native semantic styles through `Font.custom(_:size:relativeTo:)`. Keep native navigation bars and system-owned controls on system typography. Use `monospacedDigit()` on financial columns that need aligned figures. Keep system glyph fallback enabled.

The typography code registers each face on first use. A face that is already registered counts as available, and one failing face does not stop the others. When the resource bundle or a face is missing, the style uses the system font; the app does not stop.

## File integrity

| File | SHA-256 |
| --- | --- |
| `Allo-Regular.otf` | `6fdf484cca873801945708cc1580eb901d8b06ffc8e67e60e1727bb49522d2d9` |
| `Allo-Medium.otf` | `ae52896b4b9861f1b9c3e3397362f84c150249548e684d8bc1574f105ade6ed1` |
| `Allo-SemiBold.otf` | `b5c8495b5c248286f6beaa08e27a2f24632894eef9f4ec3b7b159f10cd27578d` |
| `Allo-Bold.otf` | `ff0662bf6d893b07c501e538897411a8197912206a45a5e774ca67fa4abe7265` |
| `OFL.txt` | `abd0d6f604be7d1471efaa0bf89bca030d4a666437bfb507b85974d127902690` |
