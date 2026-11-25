# 0068. Decisions in WhatsNew

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: What's new

- An update that skips a version still shows the notes of the skipped version. Without a last seen version, the notes are those of the current one. (`Sources/VeyrandiApplication/WhatsNew/NativeReleaseNotes.swift`)

### VeyrandiUI: What's new

- The sheet shows once after an update with visible changes. It never shows at first launch, over the Add sheet or another sheet, or over the app lock. A deferred sheet shows when the obstacle clears. (`Sources/VeyrandiUI/WhatsNew/NativeWhatsNewSheet.swift`)
