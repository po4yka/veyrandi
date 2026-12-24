# 0067. Decisions in VeyrandiUI

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Resource bundle

- Bundle.module stops the process when the bundle is missing. resourceBundle checks the places that SwiftPM and Xcode use: the app resources, the app bundle, and the bundle that holds this code. (`Sources/VeyrandiPresentation/VeyrandiTypography.swift`)
- Views use `Bundle.presentation` for the colors, symbols, and fonts, and `Bundle.veyrandiUI` for the strings and the shaders of VeyrandiUI, instead of Bundle.module, which stops the process when the bundle is missing. Each falls back to the main bundle. (`Sources/VeyrandiPresentation/VeyrandiTypography.swift`, `Sources/VeyrandiUI/VeyrandiUIBundle.swift`)

### Typography

- register counts a face that is already registered as available. A missing or failing face does not stop the others. (`Sources/VeyrandiPresentation/VeyrandiTypography.swift`)
- Tracking is the em value times the size times the Dynamic Type scale of the text style. It is 0 when Allo is missing, because the system font keeps its own tracking. (`Sources/VeyrandiPresentation/VeyrandiTypography.swift`)

### Number fields

- A field with a number keyboard uses `fieldKeyboard`, not `keyboardType`. On iOS 27.0 to 27.3 a system text field that contains only digits and separators, and that is not aligned to the trailing edge, shows no text during an edit in a right-to-left layout. `UITextField` and `TextField` both have this defect. `fieldKeyboard` sets the writing direction from the layout, and then the digits show. (`Sources/VeyrandiUI/Input/NativeFieldKeyboard.swift`)
- fieldKeyboard keeps the default direction in two cases. A text field needs the direction of its content, because the layout direction moves the last period of a Latin sentence to its start. A field with trailing alignment does not have the defect, and the layout direction puts its caret before the number. (`Sources/VeyrandiUI/Input/NativeFieldKeyboard.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`ui-bundle-module`](../rules.md#source-rules).
