# Failure signatures

Read this reference when you inspect a render of the selected cases. Each row gives
a symptom that you can see, a likely SwiftUI cause, and the smallest correction. A
cause stays "likely" until a render or the source confirms it. Where a row names
an owner, that skill owns the rule; the row gives only the symptom.

## Truncate, wrap, or clamp

Select the behavior for each field, not for the whole screen:

- **Wrap** a value that identifies something: a payee, an account, a category, a
  record title.
- **Truncate at the end** for secondary metadata whose start carries the meaning:
  a note or a description. Keep a route to the full value.
- **Truncate in the middle** for identifiers that differ at the end: file names,
  IBANs, and email addresses on one domain (`.truncationMode(.middle)`).
- **Clamp** a multi-line preview to a fixed line count.
- **Never truncate** an amount, a date, or a compared figure
  ([financial cases](financial-cases.md#values-and-labels),
  [spec 02](../../../../docs/design/spec/02-native-foundation-and-identity.md)).

## Symptoms

| What you see | Likely SwiftUI cause | Smallest fix | Owner |
| --- | --- | --- | --- |
| A category disc or icon is squeezed into an oval | The `HStack` compresses a view with no fixed size | A fixed frame or `.fixedSize()` on the disc; the title takes the flexible width | |
| The trailing amount moves off the row, wraps, or is cut | The amount competes with the title for width | `.fixedSize()` on the amount; the title wraps; at accessibility sizes the row stacks | [ios-amount-display](../../ios-amount-display/SKILL.md) |
| A figure shows "…" or breaks onto two lines | A `.lineLimit` or a frame limits the figure | A hero figure shrinks as one unit to its floor; if it still does not fit, it moves to its own line (a compact surface shows whole units). A row figure moves under the text at accessibility sizes | [ios-amount-display](../../ios-amount-display/SKILL.md), [spec 11](../../../../docs/design/spec/11-iphone-ipad-accessibility-and-localization.md), [spec 02 Number display](../../../../docs/design/spec/02-native-foundation-and-identity.md#number-display) |
| Two file names, IBANs, or emails look identical | End truncation hides the part that differs | `.truncationMode(.middle)` | |
| Text ends in "…" and no screen shows the full value | `.lineLimit` with no detail route | Wrap the value, or keep the full value in the detail and the accessible value | |
| Digits move sideways when a value updates | Proportional digits | `.monospacedDigit()` | [ios-amount-display](../../ios-amount-display/SKILL.md) |
| "nil", "NaN", "0", or extra fraction digits for a missing value | The formatter receives an optional or a `Double` | Show the state word of the unavailable value | [ios-amount-display](../../ios-amount-display/SKILL.md) |
| An orphan " · " or an empty line where an optional field was | The separator joins the parts unconditionally | Join only the parts that are present; omit an empty line | |
| A leading disc floats at the center of a three-line title | Default center alignment of the `HStack` | `.firstTextBaseline` or `.top` alignment when the text can wrap | |
| "1 records" or the wrong Russian form | An interpolated count with no plural variant | A String Catalog plural variant | [ios-localization](../../ios-localization/references/review-and-testing.md) |
| A Russian button label is cut or ends in "…" | A fixed width on the button | Width from the content; a native button style | [ios-localization](../../ios-localization/SKILL.md) |
| Diacritics or tall glyphs are cut at the top or bottom | A fixed frame height or `.clipped()` on text | Remove the fixed height; the text sets the height | |
| The last row is cut at a hard edge | A fixed-height container with `.clipped()` | Let the container grow, or scroll it | |
| A pasted newline shows two lines in a one-line row | The value keeps the newline | Report it; the input contract decides whether to remove the newline | |
| Text clips or overlaps at AX3 or AX5 | Fixed sizes, or an `HStack` that does not reflow | Follow the accessibility patterns | [ios-accessibility](../../ios-accessibility/SKILL.md#validation-matrix) |
| The layout breaks at the narrowest iPhone or a narrow iPad window | A fixed width or a device-name check | Use the available width | [ios-accessibility](../../ios-accessibility/SKILL.md#validation-matrix), [ipados-adaptive](../../ipados-adaptive/SKILL.md) |
| Scrolling stutters with a large history | An eager `VStack` in a `ScrollView` | `List` or `LazyVStack`; measure before and after | [ios-performance](../../ios-performance/SKILL.md) |

## Provenance

Project-authored, PolyForm-Noncommercial-1.0.0. The symptom table and the truncation rule adapt
ideas from [emilkowalski/skills `skills/break-ui`](https://github.com/emilkowalski/skills/tree/f1090bec277140d02ed202440185ad9d02ac1490/skills/break-ui)
(MIT, Copyright 2026 Emil Kowalski) at commit
`f1090bec277140d02ed202440185ad9d02ac1490`. The text is rewritten for SwiftUI;
no table is copied.
