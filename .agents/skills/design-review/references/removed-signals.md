# Removed signals

A change can delete an accessibility, text, or color signal while its new lines look correct. Search
only the deleted lines, so that additions cannot hide a removal. Adapted from the `interface-review`
skill of jakubkrehel/skills (MIT).

## Search the deleted lines

```bash
git diff -U0 <base> -- Sources/VeyrandiUI App Widgets \
  | grep -E '^-' | grep -vE '^--- (a/|/dev/null)' \
  | grep -E 'accessibility(Label|Value|Hint|AddTraits|RemoveTraits|Hidden|Element|Action|SortPriority|InputLabels|Representation|ChartDescriptor|Focused)|accessibilityReduceMotion|monospacedDigit|lineLimit|minimumScaleFactor|fixedSize|dynamicTypeSize|ScaledMetric|contentShape|frame\([^)]*min|textSelection|privacySensitive|redacted|sensoryFeedback|(foregroundStyle|fill|background|stroke)\(\.|Color\.(primary|secondary|accentColor)|\.tint|(OverviewColors|SystemSurfaceColor|CategoryColor)\.|Button\(|Toggle\(|Link\(|NavigationLink|layoutDirection|flipsForRightToLeft'
```

Use the diff base of step 1. With no head ref, the diff includes uncommitted work. Read the full hunk
of each hit before you judge it: `-U0` hides the view that the modifier was on.

Removed strings have no pattern. For each changed `*.xcstrings` file, read the keys that the diff
deletes, and the `Text`, `Label`, and `String(localized:)` lines that it deletes.

## What a removal can break

| Deleted signal | Owner | Check |
| --- | --- | --- |
| `accessibilityLabel`, `Value`, `Hint`, `InputLabels` | [ios-accessibility](../../ios-accessibility/SKILL.md) | The control or value lost its spoken name, value, or Voice Control name |
| `accessibilityAddTraits`, `RemoveTraits`, `Element`, `Representation`, `SortPriority`, `Action`, `Hidden` | ios-accessibility | VoiceOver order, grouping, or traits changed; a decorative image is now spoken |
| `accessibilityChartDescriptor` | [ios-charts](../../ios-charts/SKILL.md) | VoiceOver lost the chart summary and its audio graph |
| `accessibilityFocused` | ios-accessibility | Focus no longer returns to the control that opened a sheet or page (DESIGN.md section 3) |
| A `Button`, `Toggle`, `Link`, or `NavigationLink` replaced by a view with `onTapGesture` | ios-accessibility | The control lost its trait, keyboard, and pointer behavior |
| `accessibilityReduceMotion` | [ios-motion-review](../../ios-motion-review/SKILL.md) | Motion now ignores Reduce Motion |
| `dynamicTypeSize`, `ScaledMetric`, `lineLimit`, `minimumScaleFactor`, `fixedSize` | ios-accessibility | Text clips, truncates a value, or stops scaling at xxL |
| `monospacedDigit` | [ios-amount-display](../../ios-amount-display/SKILL.md) | Changing amounts lost their aligned digits |
| `contentShape`, `frame(min…)` | ios-accessibility | The touch target is now smaller than 44 pt |
| `privacySensitive`, `redacted` | [ios-privacy](../../ios-privacy/SKILL.md) | A value shows in hidden mode or in the app switcher |
| `textSelection` | DESIGN.md section 6 | A copyable value is no longer selectable (rule S17) |
| `sensoryFeedback` | DESIGN.md section 10 | An action lost its confirmed feedback |
| A semantic style (`.secondary`, `.tint`, `Color.primary`) or a token (`OverviewColors`, `SystemSurfaceColor`, `CategoryColor`) replaced by a literal color | [docs/design/AGENTS.md](../../../../docs/design/AGENTS.md) | The rendered pair can fail contrast or dark mode; measure it |
| `layoutDirection`, `flipsForRightToLeft` | [ios-localization](../../ios-localization/SKILL.md) | Direction-aware layout was dropped |
| A String Catalog key or a visible string deleted or made shorter | [ux-writing](../../ux-writing/SKILL.md) | A label, error, or empty state lost content that the person needs |

## Equivalent replacements

These replacements keep the signal. Drop the hit and route nothing:

- An `accessibilityLabel` removed because the control now has visible text with the same meaning.
- An `onTapGesture` view replaced by a `Button`, `Toggle`, or `NavigationLink`.
- An `accessibilityHidden(true)` removed because the image became `Image(decorative:)`.
- A literal color replaced by a semantic style or token with the same role.
- A `frame(min…)` removed because a native control now supplies the 44 pt target.
- A string moved to a different catalog key with the same text, or into a shared key.
- A modifier that moved to a parent view that still applies it to the same content.

Each remaining hit is a candidate `regressed` finding. Give it to the judge with its hunk; the judge
confirms it or drops it.
