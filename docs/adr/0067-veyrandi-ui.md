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
- Tracking is the em value times the size times the Dynamic Type scale of the text style. It is 0 when Geist is missing, because the system font keeps its own tracking. (`Sources/VeyrandiPresentation/VeyrandiTypography.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`ui-bundle-module`](../rules.md#source-rules).
