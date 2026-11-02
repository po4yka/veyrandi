# Why

The current iPad Russian largest-text check recognizes an extra bullet before the complete native Вручную title. The original title is visibly clear, but the helper gives Vision the entire title-element image, including the excluded keyboard icon, with only a soft recognition ROI. The actual raster also differs by one pixel from the projected AX grid. The recognition input must enforce the already measured region physically without repairing OCR text.

# What Changes

- Map the existing display-normalized recognition region to integer raw pixels using the actual CGImage dimensions and its native cardinal orientation.
- Give Vision only that native pixel crop with the same orientation; preserve the original PNG/AX and label the derived crop explicitly.
- Reject invalid, empty, unsupported or out-of-raster geometry without implicit clamping, image rotation, resampling, recognition hints or text filtering.
- Cover the observed570-versus571 geometry, all four poses, full captures, one-pixel exclusion and invalid regions with shared deterministic math regressions.

# Capabilities

## New Capabilities

None.

## Modified Capabilities

- test-validation: native full-title recognition physically enforces the measured visible region while retaining exact phrase equality.

# Impact

Only two existing shared Shell test files and UITests/ShellRenderedText.swift. No app production, labels, fonts, pose matrix, model, dependency or project graph change. Existing canvas opacity/appearance checks and exact complete-phrase checks remain. The public CI failure is observed RED; package and native candidate GREEN remain pending.
