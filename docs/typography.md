# Geist font resources

Geist is the display typeface for Veyrandi hero figures and summary sentences;
other content uses the system font (DESIGN.md section 2). These files are
unchanged from the official v1.7.2 release. The owner authorized this asset dependency.
The font files add 510,404 bytes; the license adds 4,383 bytes. There is no
executable dependency, network request, or runtime download.

Source: [official release](https://github.com/vercel/geist-font/releases/tag/v1.7.2).
Specimen: [Geist](https://fonts.google.com/specimen/Geist).
License: [OFL 1.1](../Sources/VeyrandiPresentation/Resources/Fonts/OFL.txt), retained unchanged and included in the resource bundle.

Use `VeyrandiTypography.font` for content. Its title, headline, body, callout,
caption, `cardCaption`, `stateWordLead`, and `stateWord` styles use the system font;
its `heroLead` (48), `hero` (34), `heroLeadSymbol` (28), `heroSymbol` (20), `summary`
(22), and `summaryCard` (20) styles use Geist. The name in a summary chip uses the
style of its sentence. All styles scale with native semantic styles. Keep native navigation and
system-owned controls. Use `monospacedDigit()` on financial columns that need
aligned figures. Keep system glyph fallback enabled.

The typography code registers each face on first use. A face that is already registered counts as available, and one failing face does not stop the others. When the resource bundle or a face is missing, the style uses the system font; the app does not stop.

## File integrity

| File | SHA-256 |
| --- | --- |
| `Geist-Regular.ttf` | `5c8968eafb98a4c4f47033daf29e38e284a6f2a82eb017d171ab040fe7c4b615` |
| `Geist-Medium.ttf` | `0090e004725f6f64b841715b4167920580f883fcf9b67fc6d744089103fec101` |
| `Geist-SemiBold.ttf` | `612ec98df33935354f39e81e54101656961ab6e5549f64b63eb57868ba7bab8d` |
| `Geist-Bold.ttf` | `e866b423b755233cae8bce6a37519f6fe630be9772fa08fc3114bff15bc8580f` |
| `OFL.txt` | `c683bfbcc7e087f5d37a54ef628f10387c451a83ddc459b151403a164ac46c90` |
