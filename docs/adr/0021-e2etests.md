# 0021. Decisions in E2ETests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### App switcher privacy test

- The system card AX frame excludes the SpringBoard app-name label above the snapshot. Its identifier includes the app bundle and a scene identifier, so no other card can satisfy the query. The cover also applies to an inactive scene, and XCTest need not report the app as background, so capture waits for the system container and the visible card. (`E2ETests/ShellPrivacyCoverTests.swift`)
- The crop is rectangular, so a neighbouring card can show through its rounded corners. Text whose centre lies outside the card contour belongs to that card. (`E2ETests/SwitcherImageInspection.swift`)
- assertCover checks the flat edges and the interior. It excludes only the rounded corners, a four-pixel boundary for crop rounding and antialiasing, and the bounds of the one allowed phrase. The reviewed system decoration is compared exactly. (`E2ETests/SwitcherImageInspection.swift`)
- pixelResult uses the native continuous corner shape calibrated to the captured 826-pixel card contour. It excludes three pixels for antialiasing without removing broad white corner content. (`E2ETests/SwitcherImageInspection.swift`)

### UI test scrolling

- The settings list creates a row only when it scrolls into view, so the test swipes until the row is hittable. (`E2ETests/ShellPrivacyCoverTests.swift`)
- Vision can read the adjacent keyboard glyph in the same observation as Manual. The test matches the word Manual among the phrases. (`E2ETests/ShellPrivacyCoverTests.swift`)
- Drafts follow every method row. On a half-height chooser they start below the fold and are not realized, so revealDraft scrolls to them. (`E2ETests/ShellPrivacyCoverTests.swift`)
- Slow drags stop where they end. A swipe keeps moving and can carry the draft past the window. (`E2ETests/ShellPrivacyCoverTests.swift`)
- After the form has grown, the note starts below the Save footer, where a tap gives it no focus. The test scrolls until the note is above the footer. (`E2ETests/ShellPrivacyCoverTests.swift`)
- The lazy form builds only the rows near the visible part. The test reveals the note first, then the top rows. (`E2ETests/ShellPrivacyCoverTests.swift`)
- After the note scrolls into view, the lazy form can drop the top row. Slow drags bring it back. (`E2ETests/ShellPrivacyCoverTests.swift`)
