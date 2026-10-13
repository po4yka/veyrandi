# Color palette research

Research date: 2026-10-13. Scope: Apple color guidance for iOS 26 and iOS 27, general rules for mobile color palettes, accessibility numbers, and a Material 3 comparison. This is research, not a design decision. Decisions stay in `DESIGN.md`.

Method and limits. Apple pages were read from Apple's own page data (the JSON behind developer.apple.com), because the pages need JavaScript. WWDC pages were read from the session transcripts. The Material 3 site (m3.material.io) also needs JavaScript and could not be read directly, so Material claims come from search-engine extracts of the m3.material.io pages, from developer.android.com, and from the `material-foundation` and `material-components` GitHub repositories. Each claim below links to the page that owns it. A claim marked "Recommendation" is my synthesis and has no single source. Section "Open questions / not confirmed" lists what could not be confirmed.

## Summary

1. Prefer system colors and semantic colors. They already define light, dark, and Increase Contrast variants. Do not hard-code system color values, and do not change what a semantic color means ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).
2. Every custom color needs a light variant, a dark variant, and an increased-contrast option for each. This applies even when the app ships in one appearance, because Liquid Glass adapts to the appearance ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).
3. Use color sparingly on Liquid Glass. Reserve it for primary actions and status. Color the background of the one prominent control, not its symbol or text, and do not color the background of several controls ([HIG Color, Liquid Glass color](https://developer.apple.com/design/human-interface-guidelines/color#Liquid-Glass-color)).
4. Put brand color in the content layer, where it scrolls under the glass controls and is picked up by them. Minimize accent color on controls ([HIG Branding](https://developer.apple.com/design/human-interface-guidelines/branding), changed 2026-09-09; [WWDC26 session 251](https://developer.apple.com/videos/play/wwdc2026/251/)).
5. Use one meaning per color. Never use the same color for an interactive element and for a non-interactive element ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).
6. Never use color alone. Add text, a symbol, or a shape. This also applies to charts ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility); [HIG Charts](https://developer.apple.com/design/human-interface-guidelines/charts); [WCAG 1.4.1](https://www.w3.org/TR/WCAG22/#use-of-color)).
7. Contrast floors: text 4.5:1 (3:1 for large text), UI components and meaningful graphics 3:1. Apple says "no lower than 4.5:1" and "strive for 7:1" for small custom text in Dark Mode ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode); [WCAG 1.4.3 and 1.4.11](https://www.w3.org/TR/WCAG22/)).
8. Test Dark Mode with Increase Contrast and Reduce Transparency, separately and together. Dark text on a dark background can lose contrast with Increase Contrast on ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)).
9. Build ramps in a perceptual space (OKLCH or OKLab, or Material's HCT), not in HSL. In OKLCH, hue changes keep lightness, so contrast is predictable ([CSS Color 4](https://www.w3.org/TR/css-color-4/)).
10. Keep the palette small: neutrals, one accent hue, and status colors. Material 3 starts from one source color and derives five key colors and 13-tone palettes ([Android dynamic color](https://developer.android.com/develop/ui/views/theming/dynamic-colors)).
11. iOS 27 changed the glass material and added a user slider from "ultra clear" to "fully tinted". Test labels on glass at both ends. Apps pick up the change without a rebuild ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/)).
12. Do not rely on APCA for compliance. WCAG 3 is a draft and its contrast algorithm is "yet to be determined" ([WCAG 3.0 draft, 2026-09-10](https://www.w3.org/TR/wcag-3.0/)). Use the WCAG 2.2 ratio.

## Apple iOS 26/27 color guidance

### System colors and semantic colors

The system defines colors that look good on many backgrounds and appearances and adapt to vibrancy and accessibility settings ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)). The documented color values are for reference only. Actual values "may fluctuate from release to release", so call the API (for example SwiftUI `Color`) and do not copy hex values ([HIG Color, System colors](https://developer.apple.com/design/human-interface-guidelines/color#System-colors)).

Dynamic system colors are defined by purpose, not by value. Two examples from Apple: do not use the separator color as a text color, and do not use the secondary label color as a background ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#System-colors)).

iOS has two sets of background colors, system and grouped. Each has primary, secondary, and tertiary variants. Use primary for the overall view, secondary for groups inside it, and tertiary for groups inside secondary elements. Use the grouped set with grouped table views ([HIG Color, iOS](https://developer.apple.com/design/human-interface-guidelines/color#iOS-iPadOS)).

iOS foreground colors are label, secondary label, tertiary label, quaternary label, placeholder text, separator, opaque separator, and link ([HIG Color, iOS](https://developer.apple.com/design/human-interface-guidelines/color#iOS-iPadOS)). The twelve named system colors are red, orange, yellow, green, mint, teal, cyan, blue, indigo, purple, pink, and brown, plus the gray ramp ([HIG Color, Specifications](https://developer.apple.com/design/human-interface-guidelines/color#Specifications)). In SwiftUI, `Color.primary` and `Color.secondary` are the semantic content colors and `Color.accentColor` follows the app or system accent ([SwiftUI Color](https://developer.apple.com/documentation/swiftui/color)).

iOS 26 adjusted the system color family "across Light, Dark and Increased Contrast appearances" to work with Liquid Glass and "improving hue differentiation" ([WWDC25 Get to know the new design system](https://developer.apple.com/videos/play/wwdc2025/356/)). The HIG change log records "Updated system color values" on 2025-06-09 ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).

SwiftUI resolves a color only just before use, in the current environment. This is why a color set or a system color can have different light and dark values ([SwiftUI Color](https://developer.apple.com/documentation/swiftui/color)). For colors that differ by scheme and contrast, Apple says to put them in the asset catalog ([colorSchemeContrast](https://developer.apple.com/documentation/swiftui/environmentvalues/colorschemecontrast)).

### Accent and tint color

Apple wants the accent color to mark meaning, not decoration. In WWDC26 session 251, Apple says to "aim to use color in ways that create meaning such as portraying hierarchy, groupings, or indicating interaction", and that this is why color is often on controls and actions. The same session says to exercise restraint and to use color "sparingly and with intention" ([WWDC26 Communicate your brand identity on iOS](https://developer.apple.com/videos/play/wwdc2026/251/)).

The HIG Branding page says to apply the accent color judiciously, because using the brand color too broadly "can overwhelm your interface and dilute its impact". It says to minimize its use on controls and use it for primary actions or status indicators, such as unread badges or the selected tab icon. It also says to consider moving brand color into the content layer. The change log shows this guidance was refined on 2026-09-09 ([HIG Branding](https://developer.apple.com/design/human-interface-guidelines/branding)). I could not compare it with the earlier text, so I cannot say what exactly changed.

Prominent buttons: use a prominent style for the most likely action, so the system applies the accent color to the button background. Keep prominent buttons to one or two per view ([HIG Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons)). For toolbars, the `.prominent` style separates and tints the key action; specify only one primary action, on the trailing side ([HIG Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)). Toolbars: reduce custom backgrounds and tinted controls, and let the content layer inform the toolbar color ([HIG Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)).

Do not use the same or a similar color for a control label and the content behind it. If the content is colorful, prefer the monochrome look of toolbars, tab bars, and button labels, or choose an accent color with enough difference ([HIG Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons); [HIG Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars); [HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#Liquid-Glass-color)). In an app with mostly monochrome content, choosing the brand color as the accent is an effective way to show identity ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#Liquid-Glass-color)).

### Color on and behind Liquid Glass

Liquid Glass "has no inherent color" and takes color from the content behind it. You can tint some elements, which gives a stained-glass look. Apple recommends tint "to draw emphasis to a specific control, like a primary call to action" ([HIG Color, Liquid Glass color](https://developer.apple.com/design/human-interface-guidelines/color#Liquid-Glass-color)).

Rules from the same section:

- Small elements such as toolbars and tab bars can switch between light and dark appearance based on the content below. By default their symbols and text are monochrome. Larger elements such as sidebars look more opaque to protect legibility.
- Apply color sparingly. For primary actions, color the background and not the symbols or text. Do not add color to the background of multiple controls.
- Avoid overlapping similar colors between the content layer and controls. Colorful content may scroll under controls, but its resting state (for example, the top of a scroll view) must stay legible.

Tinted glass is a new technique in iOS 26. The tint "generates a range of tones" that are mapped to the brightness of the content under the element, like colored glass in the real world. It keeps the intended hue and improves legibility and contrast. Apple says tint only primary elements, and "when every element is tinted, nothing stands out". A solid fill instead of the built-in tint is "completely opaque and breaks the visual character of Liquid Glass" ([WWDC25 Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/)). In SwiftUI, tint a glass with `Glass.tint(_:)` and pass the glass to `glassEffect(_:in:)` ([Glass](https://developer.apple.com/documentation/swiftui/glass); [glassEffect](https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:))).

Variants and legibility ([HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)):

- Do not use Liquid Glass in the content layer. Use standard materials there.
- Regular glass blurs and adjusts luminosity to keep text legible. Use it when background content may cause legibility problems or the component has much text, such as alerts, sidebars, and popovers.
- Clear glass is highly translucent. Use it only over visually rich media backgrounds. If the content under it is bright, consider a dark dimming layer of 35% opacity. No dimming layer is needed if the content is dark enough or if AVKit provides its own.
- Standard materials: choose a material for its meaning, not for the color it appears to give, because system settings change it. Use system vibrant colors on top of a material. Avoid quaternary vibrancy on the thin and ultra-thin materials, because the contrast is too low. Thicker materials give more contrast for fine text.

Apple also says: "Make sure all your app's colors work well in light, dark, and increased contrast contexts" and "Even if your app ships in a single appearance mode, provide both light and dark colors to support Liquid Glass adaptivity" ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)). The Adopting Liquid Glass overview says to be judicious with color in controls and navigation, and to use system colors or custom colors with light, dark, and increased-contrast variants ([Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)). For content that scrolls under bars, use `scrollEdgeEffectStyle(_:for:)`; system bars do this by default ([Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)).

### App icon appearances

On iOS, iPadOS, and macOS, people choose default, dark, clear, or tinted Home Screen icons. The specification table lists "Default, dark, clear light, clear dark, tinted light, tinted dark". The system generates any variant you do not provide ([HIG App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)).

Rules from the same page:

- Keep the icon's core features the same across appearances. Do not swap elements in and out per variant.
- You can keep the default palette in dark, clear, and tinted icons, but dark icons are more subdued, and clear and tinted are more subdued still.
- Base the dark icon on the light icon. Use complementary colors and avoid excessively bright images. "Color backgrounds generally offer the greatest contrast in dark icons."
- Icon Composer supports solid colors and gradients for background layers. An imported background must be full-bleed and opaque.
- Supported color spaces: sRGB, Gray Gamma 2.2, and Display P3 (wide gamut) on iOS, iPadOS, macOS, tvOS, and watchOS.
- Alternate app icons need their own dark, clear, and tinted variants.

In iOS 26, tinted glass has two modes: a dark tint that adds color to the foreground, and a light tint where color is infused into the glass. Apple recommends "leaning more into colored backgrounds" because of the success of Dark Mode, and offers System Light and System Dark gradients "designed to ensure contrast" ([WWDC25 Say hello to the new look of app icons](https://developer.apple.com/videos/play/wwdc2025/220/)).

### Dark Mode

Apple's rules ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)):

- Do not offer an app-specific appearance setting. People may think the app is broken if it ignores the system choice. (This is relevant for any app that adds its own Light/Dark switch.)
- Dark Mode colors are dimmer backgrounds and brighter foregrounds. They are not always inversions of the light colors.
- For custom colors, add a Color Set in the asset catalog with bright and dim variants. Avoid hard-coded values.
- Contrast: "no lower than 4.5:1". For custom foreground and background colors, "strive for a contrast ratio of 7:1, especially in small text."
- On iOS and iPadOS, the system uses a base set and an elevated set of backgrounds. Base is dimmer and recedes. Elevated is brighter and advances (popovers, modal sheets, multitasking). Prefer the system backgrounds, because a custom background makes these cues harder to see.
- Soften white backgrounds inside images so they do not glow.
- Use SF Symbols with dynamic colors or vibrancy. Make separate light and dark art where a shape only works on one background.

### Increase Contrast and Reduce Transparency

With Increase Contrast on, system color differences "become far more apparent" ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)). Liquid Glass accessibility modes ([WWDC25 Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/)):

- Reduced Transparency makes glass frostier and hides more of the content behind it.
- Increased Contrast makes elements mostly black or white and adds a contrasting border.
- Reduced Motion lowers effect intensity.

These apply automatically to the standard material and standard components. For custom UI, read the SwiftUI environment values: `colorSchemeContrast` reports `.standard` or `.increased` and depends on user settings ([colorSchemeContrast](https://developer.apple.com/documentation/swiftui/environmentvalues/colorschemecontrast)). `accessibilityReduceTransparency`, when true, means backgrounds "should not be semi-transparent; they should be opaque" ([accessibilityReduceTransparency](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducetransparency)).

The HIG accessibility minimums, from the table Accessibility Inspector uses (WCAG AA): up to 17 pt, 4.5:1; 18 pt, 3:1; bold at any size, 3:1. If the app does not meet the minimum by default, "ensure it at least provides a higher contrast color scheme" when Increase Contrast is on. Check both light and dark ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)). Apple names both WCAG and APCA as standards and tells you to use standard contrast calculators; its own inspector uses the WCAG AA values.

### Differentiate Without Color

"Convey information with more than color alone." People with color blindness may have trouble with red-green and blue-orange pairs. Offer distinct shapes or icons, and consider letting people customize chart colors ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)). The same rule is in Inclusive color ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#Inclusive-color)). For charts, supplement color with different shapes or patterns, and add visual separation between contiguous colored areas such as stacked bars ([HIG Charts](https://developer.apple.com/design/human-interface-guidelines/charts)). The SwiftUI environment value `accessibilityDifferentiateWithoutColor` is true when the user setting is on, and then "UI should not convey information using color alone and instead should use shapes or glyphs" ([accessibilityDifferentiateWithoutColor](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilitydifferentiatewithoutcolor)).

### Wide color (Display P3)

Wide-color displays support P3, which produces richer, more saturated colors than sRGB, and Apple notes it can make "visual data and status indicators" more meaningful. For images use the Display P3 profile at 16 bits per channel in PNG. P3 colors generally look fine on sRGB displays, but two similar P3 colors can be hard to tell apart on sRGB and gradients can clip. If needed, supply color-space-specific variants in the asset catalog ([HIG Color, Color management](https://developer.apple.com/design/human-interface-guidelines/color#Color-management)). In SwiftUI, `Color.RGBColorSpace` has `sRGB`, `sRGBLinear`, and `displayP3` ([Color.RGBColorSpace](https://developer.apple.com/documentation/swiftui/color/rgbcolorspace)). Also test in different lighting and on different devices; colors look darker and more muted in bright light, and True Tone changes the white point ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).

### Changed in iOS 27

Confirmed in primary sources. iOS 27 is the current release; Apple's developer news lists 27.2 betas and says iPhone Duo will run 27.1 ([Apple Developer News](https://developer.apple.com/news/?id=rfb1rooi)). I did not verify the exact iOS 27.0 release date.

- Glass material tuned. Apple tuned Liquid Glass "so it more effectively diffuses complex content behind it" and added "a darkened edge along with brighter specular highlights". Apps already using Liquid Glass get this without recompiling ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/); [WWDC26 What's new in SwiftUI](https://developer.apple.com/videos/play/wwdc2026/269/)).
- New user slider. Settings has a new slider that adjusts Liquid Glass "anywhere from ultra clear to fully tinted". Standard components respond to it automatically ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/); [WWDC26 What's new in SwiftUI](https://developer.apple.com/videos/play/wwdc2026/269/)). Consequence for a palette: labels and tints on glass must stay legible across that range. I found no documented contrast values for the slider ends.
- Accessibility settings still apply. Apple says Liquid Glass "seamlessly adapts" to reduced transparency and increased contrast ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/)).
- Sidebar icons regain color. On iPad and Mac, sidebar icons use the app accent color again, and `List` and `Label` support a per-item tint ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/); HIG Sidebars was updated for "sidebar icon colors" on 2026-06-08, see [HIG Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars)). This is for iPad and Mac sidebars. It does not change the iPhone tab bar guidance that I found.
- Scroll edge. When content scrolls under floating bars, a uniform toolbar appears at the top "and keeps the text legible while improving contrast". It is automatic for standard toolbars and can be customized with the existing scroll edge effect APIs ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/)).
- App icons. Glass in icons is sharper and more defined for all app icons. New options include refraction, and Icon Composer can build icons from several Liquid Glass layers ([WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/)). In the Icon Composer group lab, Apple says iOS 26 icons render in the new style when opened in the new Icon Composer, Apple "reduced translucency this year", and that change is not automatic, so review each icon ([WWDC26 Icon Composer for Beginners Group Lab](https://developer.apple.com/videos/play/wwdc2026/8012/)). In the same lab, an Apple designer says clear-mode icon glass is pinned and does not respond to the system slider. For tinted icons, keep at least one foreground part white or close to white to hold contrast on light tint colors such as yellow. For color-blind users, rely on shape and contrast, not hue. These are lab remarks by Apple staff, not written HIG rules.
- HIG changes in 2026: App icons (2026-06-08, "Refined guidance for Liquid Glass"), Branding (2026-09-09, "Refined guidance for using brand color"), Menus (2026-06-08, menu item icons), Sidebars (2026-06-08), Layout (2026-09-09, "current best practices"). The Color, Materials, Dark Mode, and Accessibility pages show no 2026 entry. The latest Color entry is 2025-12-16, "Updated guidance for Liquid Glass" ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color); [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)).
- Design kits for iOS, iPadOS, and macOS 27 (Figma and Sketch) include "Updates to Liquid Glass" ([Apple Developer News](https://developer.apple.com/news/?id=e2lxw9l1)).
- API: the iOS 27 release notes list `.toolbarColorScheme(_:for: .statusBar)` for a preferred status bar color scheme. I found no other color or glass API change in them ([iOS & iPadOS 27 Release Notes](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes)).

Do not read the iOS 26 rules above as new in iOS 27. The tint-sparingly rule, the content-layer rule, and the four icon appearances were all stated in 2025.

## General palette construction rules

Palette structure. Apple's model is neutral system surfaces and labels, one accent for interaction, and system status colors, with brand color pushed into content ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color); [HIG Branding](https://developer.apple.com/design/human-interface-guidelines/branding)). Material 3 uses five key colors (primary, secondary, tertiary, neutral, neutral variant) plus error, derived from one source color ([Android dynamic color](https://developer.android.com/develop/ui/views/theming/dynamic-colors); [Material roles](https://m3.material.io/styles/color/roles)). Recommendation: for a utility or finance app, use three groups. (a) Neutrals: backgrounds, fills, separators, labels (system). (b) One accent hue with light and dark steps, for controls and selection. (c) Status colors (positive, negative, warning, info), each paired with a symbol and word. Add a categorical set only if the product needs category identity.

Number of colors. No primary source sets a count for an iOS palette. Apple's guidance is qualitative: "sparingly", "judiciously", "restraint". Material fixes the structure instead: five key colors, each a 13-tone ramp ([Android dynamic color](https://developer.android.com/develop/ui/views/theming/dynamic-colors)). Recommendation: count only the hues that carry meaning (accent, status, categories), and keep each hue to a small number of named steps.

Roles and tokens. Both systems name colors by role, not by hue. Apple: background, grouped background, label levels, separator, link ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#iOS-iPadOS)). Material: every role has a paired `on-` role for content, for example `--md-sys-color-primary` and `--md-sys-color-on-primary`, plus surface containers, outline, and outline variant ([material-web color tokens](https://github.com/material-components/material-web/blob/main/docs/theming/color.md)). Recommendation: define tokens by role (for example `accent`, `onAccent`, `positive`, `negative`, `categoryFood`), store light, dark, and increased-contrast values in one asset-catalog color set, and never reference a hex value in views. Apple's own guidance for variants is the asset catalog ([colorSchemeContrast](https://developer.apple.com/documentation/swiftui/environmentvalues/colorschemecontrast)).

Light and dark variants. Dark colors are not inversions. Dark has dimmer backgrounds and brighter foregrounds ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)). Material maps different tones in dark: for example, Material baseline surface is neutral98 in light and neutral6 in dark ([Material Components Android color roles](https://github.com/material-components/material-components-android/blob/master/docs/theming/Color.md)). In practice the dark step of an accent is a lighter tone of the same hue. Recommendation: keep one hue across appearances, and pick the lightness of each step by contrast against the real surface, not by eye.

Perceptual spaces. HSL hue changes also change visual lightness. CSS Color 4 states that "a disadvantage of HSL over OkLCh is that hue manipulation changes the visual lightness", and that Oklab and (less so) Lab "are designed to be perceptually uniform". For evenly spaced steps, use Oklab. To keep chroma through a mix, use OkLCh ([CSS Color 4](https://www.w3.org/TR/css-color-4/)). OkLCh Chroma "ranges to 0.5 or so" in that spec. CSS Color 5 adds `color-mix()` and relative colors for deriving ramps ([CSS Color 5](https://www.w3.org/TR/css-color-5/)). A color can be valid but outside the display gamut and then needs gamut mapping, which gives a similar color with lower chroma ([CSS Color 4](https://www.w3.org/TR/css-color-4/)). Recommendation: generate ramps in OKLCH by fixing hue, stepping lightness, and clamping chroma to the sRGB or Display P3 gamut; then measure the real WCAG ratio, because OKLCH lightness is not the WCAG luminance. Material's own space is HCT, built from CAM16 hue and chroma and CIELAB L* as tone ([material-color-utilities](https://github.com/material-foundation/material-color-utilities)).

Chart and categorical palettes. Apple's chart rules are: do not rely on color alone, add shapes or patterns, separate touching areas, and write accessibility labels about meaning and not about color ([HIG Charts](https://developer.apple.com/design/human-interface-guidelines/charts)). WCAG 1.4.11 treats chart slices as graphical objects that need 3:1 against adjacent colors, unless the same information is available as text labels, as another form such as a table, or the slices have borders ([Understanding 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)). The Okabe-Ito group says a color-blind-safe palette should not use color only, and should combine shapes and alternate warm and cool colors ([Color Universal Design, Okabe and Ito](https://jfly.uni-koeln.de/color/)). Recommendation: for categories, vary lightness as well as hue, so the set still separates in grayscale and under simulated color-vision deficiency. Test with a simulator before you ship. Keep a name or icon next to every category color.

Color blindness. About 1 in 12 men have color vision deficiency ([National Eye Institute](https://www.nei.nih.gov/learn-about-eye-health/eye-conditions-and-diseases/color-blindness)). Apple singles out red-green and blue-orange pairs ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)). Status pairs such as red and green are the common failure.

Brand color adaptation. Apple: do not apply the brand color widely, keep brand color out of controls where possible, put it in the content layer, keep standard components, and let branding defer to content ([HIG Branding](https://developer.apple.com/design/human-interface-guidelines/branding); [WWDC26 Communicate your brand identity on iOS](https://developer.apple.com/videos/play/wwdc2026/251/)). Apple also names an exception: with mostly monochrome content, the brand color as the app accent works well ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#Liquid-Glass-color)). Material goes the other way: it can derive the whole scheme from the brand or a user source color, and Material custom roles must be tied to a palette and reference tone for light and dark ([Material how the system works](https://m3.material.io/styles/color/system/how-the-system-works)). Cultural meaning also matters; Apple notes red means danger in some cultures and not in others ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#Inclusive-color)).

## Accessibility and contrast

WCAG 2.2 numbers ([WCAG 2.2](https://www.w3.org/TR/WCAG22/)):

| Criterion | Level | Requirement |
| --- | --- | --- |
| 1.4.1 Use of Color | A | Color is not the only visual means of conveying information, indicating an action, prompting a response, or distinguishing an element |
| 1.4.3 Contrast (Minimum) | AA | Text and images of text: at least 4.5:1. Large-scale text (at least 18 point, or 14 point bold): at least 3:1 |
| 1.4.6 Contrast (Enhanced) | AAA | Text: at least 7:1. Large-scale text: at least 4.5:1 |
| 1.4.11 Non-text Contrast | AA | UI component parts and states, and graphics needed to understand content: at least 3:1 against adjacent colors |

Formula. Contrast ratio is `(L1 + 0.05) / (L2 + 0.05)`, with L1 the relative luminance of the lighter color and L2 of the darker color. Ratios range from 1:1 to 21:1 ([WCAG 2.2, contrast ratio](https://www.w3.org/TR/WCAG22/#dfn-contrast-ratio)). Do not round: 4.499:1 does not meet 4.5:1 ([Understanding 1.4.3](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)). Exemptions: inactive components, pure decoration, and logotypes. Contrast is measured against the background the text is rendered on in normal use, and backgrounds that do not give enough contrast are a listed failure ([Understanding 1.4.3](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)).

Apple's numbers: 4.5:1 for text up to 17 pt, 3:1 at 18 pt and for bold ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)); 4.5:1 minimum and 7:1 target for custom Dark Mode colors ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)); 35% dark dimming layer behind clear glass over bright content ([HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)).

APCA. Apple names APCA beside WCAG as a contrast measure ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)). The WCAG 3.0 Working Draft of 2026-09-10 says "The contrast algorithm used in WCAG 3 is yet to be determined", does not name APCA in the part I could read, and carries the warning that it should not be cited as other than a work in progress ([WCAG 3.0 draft](https://www.w3.org/TR/wcag-3.0/)). So APCA is not a compliance standard today. It can help as a second opinion, but ship against the WCAG 2.2 ratio.

Material's contrast model, for comparison: a tone difference of 40 is stated to guarantee at least 3:1 and a difference of 50 at least 4.5:1, and users can choose standard, medium (3:1 minimum for the pairs), and high (7:1) contrast levels ([Material how the system works](https://m3.material.io/styles/color/system/how-the-system-works), via search extract). My check with the WCAG formula gives a worst case of 3.17:1 for a 40-tone gap and 4.48:1 for a 50-tone gap (tone 50 on tone 100), so treat the 50 rule as approximate and measure.

Worked ratios for the Veyrandi Harbor tint, computed with the WCAG formula (my calculation, not from a source): `#1F6F7F` on white 5.77:1, on `#F2F2F7` 5.17:1, and on `#1C1C1E` 2.95:1; `#4FB0BF` on `#1C1C1E` 6.72:1, on black 8.29:1, and on white 2.53:1; white on `#1F6F7F` 5.77:1.

## Material 3 comparison

- Method. Material starts from a source color (user wallpaper or brand), derives five key colors (primary, secondary, tertiary, neutral, neutral variant), makes a 13-tone palette for each, then maps tones to named roles. Dynamic color means the wallpaper drives this on Android 12 and later ([Android dynamic color](https://developer.android.com/develop/ui/views/theming/dynamic-colors)). Tones are 0 to 100 in steps of 10, plus 95, 98, 99 ([Material how the system works](https://m3.material.io/styles/color/system/how-the-system-works), via search extract).
- Roles. Roles come in container and `on-` pairs. Surfaces use a set of container tones (lowest to highest) and bright and dim, replacing elevation overlays ([material-web color tokens](https://github.com/material-components/material-web/blob/main/docs/theming/color.md); [Material Components Android color roles](https://github.com/material-components/material-components-android/blob/master/docs/theming/Color.md)). Error is static in dynamic schemes ([Material how the system works](https://m3.material.io/styles/color/system/how-the-system-works), via search extract).
- Variants. Android 13 added wallpaper variants (Neutral, Vibrant, Expressive) beside Tonal Spot, and apps use the same tokens ([Android dynamic color](https://developer.android.com/develop/ui/views/theming/dynamic-colors)).
- Material 3 Expressive. Google's blog and docs describe a wider range of colors, with the guidance to mix primary, secondary, and tertiary roles to sharpen hierarchy (search extract of [Start building with Material 3 Expressive](https://m3.material.io/blog/building-with-m3-expressive); I could not read the page itself).
- Contrast. Material measures it as tone difference and offers user contrast levels. Apple relies on system variants plus Increase Contrast.
- Difference in philosophy. Material generates the whole scheme and lets the user's wallpaper change app color. Apple keeps system semantic colors fixed, tells apps to keep the accent for interaction, and has no wallpaper-derived scheme for third-party apps in the sources I read. For an iOS app, Material is useful as a method for generating tonal ramps and role pairs, not as a rule for how much color to use.

## How to choose colors: a finance app on iOS

This is a recommended procedure. Each step cites the rule behind it. The numbers in steps 4 and 5 are WCAG values.

1. List the meanings that need color. In a finance app these are usually: interactive control, income or positive, expense or negative, warning, and (if needed) category identity. If a meaning is not on the list, it gets no color. Apple: "avoid using the same color to mean different things" ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).
2. Start from system neutrals. Use system backgrounds, grouped backgrounds, label levels, fills, and separators for everything else ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#iOS-iPadOS)). Do not hard-code system values.
3. Choose one accent hue. Test it as (a) a button fill with white text, (b) text and symbols on the base background, and (c) a tint on glass. Keep one hue across appearances ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)). Prefer a hue that is not close to the status hues, so a control does not read as a status (Apple: same-meaning rule; inclusive color).
4. Build the accent ramp in OKLCH. Fix the hue, vary lightness, and clamp chroma to the gamut ([CSS Color 4](https://www.w3.org/TR/css-color-4/)). Pick the light step so it reaches at least 4.5:1 on the light surfaces. Pick the dark step so it reaches at least 4.5:1 on the dark surfaces, and aim for 7:1 if the text is small ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)). Check button fills against their label at 4.5:1 too.
5. Choose status colors. For positive and negative, do not rely on red versus green; add a sign, symbol, or word, and vary lightness ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)). Use the system red, green, orange, and yellow as the starting point because they have light, dark, and increased-contrast variants. For amounts, a minus or plus sign and a label keep meaning without color. Check 4.5:1 for text and 3:1 for icons and chart marks ([WCAG 1.4.3, 1.4.11](https://www.w3.org/TR/WCAG22/)).
6. Add categories only if needed. Give each category a name and icon first, then a color. Choose colors that differ in lightness as well as hue, keep them distinct from the accent and the status colors, and check each against its background at 3:1 for marks, or add labels or borders ([Understanding 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)). Offer a fixed, tested set, because a free picker can create inaccessible choices; Apple says to prefer the system color picker when people do choose colors ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)).
7. Store tokens in the asset catalog as color sets with light, dark, and increased-contrast values. Use Display P3 values only where the extra saturation helps and check the sRGB fallback ([HIG Color, Color management](https://developer.apple.com/design/human-interface-guidelines/color#Color-management)).
8. Keep color off the glass chrome. Leave toolbars and tab bars monochrome by default. Tint at most the one prominent action, and color its background and not its symbol ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color#Liquid-Glass-color)). Put brand color in the content layer ([HIG Branding](https://developer.apple.com/design/human-interface-guidelines/branding)).
9. Verify. Run: light and dark; Increase Contrast on and off; Reduce Transparency on and off; Differentiate Without Color on; largest Dynamic Type; the iOS 27 glass slider at "ultra clear" and "fully tinted"; a bright content background under the bars at the resting scroll position; grayscale and color-vision-deficiency simulation for charts ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode); [WWDC26 Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/)). Measure each text and graphic pair with the WCAG ratio and record the numbers.
10. Check the app icon in default, dark, clear, and tinted. Keep a shape that works without hue, keep one near-white foreground part for tinted mode, and keep the same core features in all appearances ([HIG App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons); [Icon Composer lab](https://developer.apple.com/videos/play/wwdc2026/8012/)).

## Open questions / not confirmed

- iOS 27 system color values. The Color page change log has no 2026 entry, and the iOS 27 release notes mention none. The swatch values on the HIG page are images, so I could not read them. Not confirmed whether the 27 system colors differ from 26.
- The iOS 27 Liquid Glass slider: no documented contrast values for its ends, no SwiftUI environment value to read it, and no statement of how it interacts with Reduce Transparency. Source for the slider is only the two WWDC26 sessions.
- What exactly changed in the HIG Branding page on 2026-09-09, and in Layout on 2026-09-09. I have only the change-log lines and the current text.
- The clear-icon "pinned glass" and "keep a near-white foreground" remarks come from a group lab transcript with Apple staff. They are not in the written HIG.
- Material 3 and Material 3 Expressive claims are from search-engine extracts of m3.material.io, which cannot be fetched without JavaScript. Confirmed directly: the Android dynamic color page, the `material-color-utilities` README, and the `material-web` and `material-components-android` docs. Not directly confirmed: the exact tone-difference guarantees (my check gives 4.48:1 for a 50-tone gap in the worst case) and the specific Expressive color changes.
- APCA: no numeric APCA targets from a primary source. The WCAG 3.0 draft text I read leaves the algorithm undecided; the part of the draft I did not read may say more.
- Okabe-Ito eight-color hex values: the cited page shows the palette as an image and gives only the vermilion value in text. I did not confirm the full list from a primary source.
- Women's rate of color vision deficiency: the NEI page gives only the male figure (about 1 in 12).
- Widget tinted and accented rendering modes, SF Symbols color modes, and Apple's own guidance on categorical chart palettes (beyond the chart rules above) were not researched.
- No primary source gives a number of colors for an iOS app palette.

## Sources

Apple Human Interface Guidelines:

- [Color](https://developer.apple.com/design/human-interface-guidelines/color)
- [Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)
- [Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- [App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- [Branding](https://developer.apple.com/design/human-interface-guidelines/branding)
- [Charts](https://developer.apple.com/design/human-interface-guidelines/charts)
- [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons)
- [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)
- [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- [Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars)

Apple developer documentation and news:

- [SwiftUI Color](https://developer.apple.com/documentation/swiftui/color)
- [Color.RGBColorSpace](https://developer.apple.com/documentation/swiftui/color/rgbcolorspace)
- [Glass](https://developer.apple.com/documentation/swiftui/glass)
- [glassEffect(_:in:)](https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:))
- [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [colorSchemeContrast](https://developer.apple.com/documentation/swiftui/environmentvalues/colorschemecontrast)
- [accessibilityReduceTransparency](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducetransparency)
- [accessibilityDifferentiateWithoutColor](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilitydifferentiatewithoutcolor)
- [iOS & iPadOS 27 Release Notes](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes)
- [Design kits for iOS, iPadOS, and macOS 27](https://developer.apple.com/news/?id=e2lxw9l1)
- [Get ready with the latest beta releases (27.2, iPhone Duo on 27.1)](https://developer.apple.com/news/?id=rfb1rooi)

WWDC sessions:

- [WWDC25: Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/)
- [WWDC25: Get to know the new design system](https://developer.apple.com/videos/play/wwdc2025/356/)
- [WWDC25: Say hello to the new look of app icons](https://developer.apple.com/videos/play/wwdc2025/220/)
- [WWDC26: Platforms State of the Union](https://developer.apple.com/videos/play/wwdc2026/102/)
- [WWDC26: What's new in SwiftUI](https://developer.apple.com/videos/play/wwdc2026/269/)
- [WWDC26: Communicate your brand identity on iOS](https://developer.apple.com/videos/play/wwdc2026/251/)
- [WWDC26: Icon Composer for Beginners Group Lab](https://developer.apple.com/videos/play/wwdc2026/8012/)

Standards and science:

- [WCAG 2.2](https://www.w3.org/TR/WCAG22/)
- [Understanding SC 1.4.3 Contrast (Minimum)](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)
- [Understanding SC 1.4.11 Non-text Contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)
- [WCAG 3.0 Working Draft (2026-09-10)](https://www.w3.org/TR/wcag-3.0/)
- [CSS Color Module Level 4](https://www.w3.org/TR/css-color-4/)
- [CSS Color Module Level 5](https://www.w3.org/TR/css-color-5/)
- [National Eye Institute: Color blindness](https://www.nei.nih.gov/learn-about-eye-health/eye-conditions-and-diseases/color-blindness)
- [Color Universal Design (Okabe and Ito)](https://jfly.uni-koeln.de/color/)

Material Design:

- [Material 3: how the system works](https://m3.material.io/styles/color/system/how-the-system-works)
- [Material 3: color roles](https://m3.material.io/styles/color/roles)
- [Material 3 Expressive blog](https://m3.material.io/blog/building-with-m3-expressive)
- [Android: dynamic color](https://developer.android.com/develop/ui/views/theming/dynamic-colors)
- [material-color-utilities README](https://github.com/material-foundation/material-color-utilities)
- [material-web color tokens](https://github.com/material-components/material-web/blob/main/docs/theming/color.md)
- [Material Components Android color roles](https://github.com/material-components/material-components-android/blob/master/docs/theming/Color.md)

## Relevance to Veyrandi DESIGN.md

Compared with `DESIGN.md` sections 1, 9, and 11 (read only; not changed).

**Update, 2026-10-13.** The change `rebuild-color-system` resolves the challenges below, and the comparison that follows stays as the record of the earlier state (Harbor, Lagoon, Verdant, Twilight, and Copper no longer exist). The contrast decision of 2026-10-06 is replaced by failing floors (4.5:1 for text, 3:1 for graphics and large text, 7:1 for text with Increase Contrast, and an Increase Contrast value never lower than the normal value). Every custom color has light, dark, Increase Contrast light, and Increase Contrast dark values, stored in `docs/design/color-tokens.json` and checked by `tools/color_tokens.py --gate` and `token-matrix.py --gate`. The five palettes become four muted palettes (Slate by default, Sage, Stone, and Graphite) with their own light, dark, and Increase Contrast steps. The category set is checked against the status colors, the tints, and color-vision deficiency, and the Fees-to-olive reasoning is replaced by the accepted-neighbors decision of 2026-10-13. The in-app Light/Dark override stays an open owner decision.

Agrees:

- Neutral first, tint on controls only. Apple says sparingly and judiciously, minimize accent on controls, and restraint ([HIG Branding](https://developer.apple.com/design/human-interface-guidelines/branding); [WWDC26 session 251](https://developer.apple.com/videos/play/wwdc2026/251/)). The "one prominent action" tint matches the Liquid Glass rule to color one primary control background.
- Palette color only on context covers and artwork. This fits Apple's advice to put brand color in the content layer. It is stricter than Apple, which also allows colored content backgrounds in general.
- One tint hue in both appearances with a lighter dark step. Apple wants one meaning per color and separate light and dark values. The numbers support the split: Harbor `#1F6F7F` is 5.77:1 on white but only 2.95:1 on `#1C1C1E`, and the lighter `#4FB0BF` is 6.72:1 on `#1C1C1E`. Both steps pass 4.5:1 on their own surfaces. Neither reaches Apple's 7:1 target for small custom text in Dark Mode, but the dark step is close to it.
- Status always has a symbol and a word, and category identity is icon plus name plus color. This matches Differentiate Without Color and WCAG 1.4.1.
- No gradients in content, with system glass left native. Matches Apple's rule not to use glass in the content layer.
- A fixed validated category set and no free picker. Consistent with the contrast and distinctness concerns for chart marks (3:1 for graphical parts, or labels).
- The Fees-to-olive change (a category hue too near the control tint). This is the same-meaning rule in practice.
- The default Harbor deep teal is a blue-green hue, which works with the neutral-first scheme. The HIG gives no rule about which hue to pick. The risk to watch is closeness to system green and mint (positive status) and to system blue (links); the symbol-and-word rule covers that.

Challenges:

- Contrast decision of 2026-10-06 ("no mandatory numeric ratio or token gate"). Apple names numbers: 4.5:1 minimum for text, 7:1 target for small custom text in Dark Mode, and Accessibility Inspector uses WCAG AA ([HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility); [HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)). WCAG exempts only inactive, decorative, and logotype elements, so "secondary labels" and "category rings" that carry meaning would need 4.5:1 and 3:1 respectively unless a text or symbol alternative carries the information ([Understanding 1.4.3](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html); [Understanding 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)). Option: keep the report-only approach, but report these floors, and mark the system tertiary and quaternary labels as not for essential text.
- "System appearance is the default; Settings permits Light or Dark" (section 9). The HIG Dark Mode page says to avoid an app-specific appearance setting, because people must then adjust two settings and may think the app is broken ([HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)). The default already follows the system, so the conflict is only the optional override.
- "Separate colors for Increase Contrast are optional." The HIG says each custom color needs an increased-contrast option, and Accessibility says to provide a higher-contrast scheme if the default misses the minimum ([HIG Color](https://developer.apple.com/design/human-interface-guidelines/color); [HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)). Harbor passes 4.5:1 in default, so the Accessibility condition may already be met for the tint. The category colors and the other four palettes (for example Lagoon middle `#087F8C` at 4.75:1 and Copper deep `#A45C43` at 5.01:1 on white; pale `#78DEC7` at 1.61:1 is for covers only) need a check.
- "Palette tint kept in both appearances" with five selectable palettes. The sources do not cover user-selectable palettes. The risk is that each palette needs its own light, dark, and increased-contrast steps and its own distance from the status and category hues. The 2026-10-12 olive change shows this risk is real.
- Monochrome-first app icon. Apple says dark icons do best with color backgrounds and tinted icons need a near-white foreground part. This is compatible with a monochrome-first design if the icon keeps a strong shape and one light foreground part. Check the clear and tinted renderings in iOS 27, where Apple reduced icon translucency and changed the rendering.
- iOS 27 glass slider. DESIGN.md does not name it. The tinted-glass look and "ultra clear" setting change what is behind the controls. Add the slider ends to the visual check list for the prominent tinted action and for labels on glass.
- Wide color. DESIGN.md uses sRGB hex values. This is fine (Apple says P3 colors usually look fine on sRGB and sRGB is accurate on most displays), but if P3 is wanted, use asset-catalog color-space variants.
