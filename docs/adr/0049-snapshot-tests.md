# 0049. Decisions in SnapshotTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Hosted comparison

- On a GitHub-hosted runner a reviewed image may differ by a perceptual difference of up to 2 percent for each pixel (`perceptualPrecision` 0.98). The virtual GPU there changed 329 anti-aliased pixels of the dark goal image by at most 3 of 255 in one run and none in the next (runs 46736591965 and 46805384320). The owner chose this on 2026-12-02; the owner's Mac still compares exactly. (`SnapshotTests/SnapshotVerification.swift`)

### Day line board

- One image has the nine states of the day line in one column, and the suite has one image for each appearance. A state in its own image makes 45 references for one static mark; a board lets a reviewer compare the states at one scale. The board hosts the mark and not the Transactions root; the UI test covers the mark in the root. (`SnapshotTests/DayLineSnapshotTests.swift`)

### Snapshot tests

- A hosted render cannot draw the system chrome. The software renderer draws no AppShell content, no glass, and no toolbar items, and a prominent toolbar button makes the whole image transparent. ShellSnapshotContent therefore has no tab bar, toolbar, or avatar, and native privacy is tested by the installed-app E2E tests. (`SnapshotTests/ShellSnapshotContent.swift`)
- A hosted render draws no tab bar, sidebar, toolbar items, or glass. The images prove content, text wrapping, tint, and the cover surface. They do not prove native window privacy or system chrome. (`SnapshotTests/ShellSnapshotTests.swift`)
- Vision gives no order guarantee, and its boxes have a bottom-left origin. A line whose vertical centre falls inside the current row belongs to that row, so descenders and mixed heights do not split a visual line. (`SnapshotTests/ShellSnapshotTests.swift`)
- The hem renders with no loop (`loops: false`). The loop layer shows the hot sheet at the place of the loop time, so an image with the loop is not the same in two runs. A hosted render has no light optics responses, so no image shows the band of a tilt. (`SnapshotTests/HemSnapshotTests.swift`)
