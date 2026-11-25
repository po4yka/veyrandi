# 0049. Decisions in SnapshotTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Snapshot tests

- A hosted render cannot draw the system chrome. The software renderer draws no AppShell content, no glass, and no toolbar items, and a prominent toolbar button makes the whole image transparent. ShellSnapshotContent therefore has no tab bar, toolbar, or avatar, and native privacy is tested by the installed-app E2E tests. (`SnapshotTests/ShellSnapshotContent.swift`)
- A hosted render draws no tab bar, sidebar, toolbar items, or glass. The images prove content, text wrapping, tint, and the cover surface. They do not prove native window privacy or system chrome. (`SnapshotTests/ShellSnapshotTests.swift`)
- Vision gives no order guarantee, and its boxes have a bottom-left origin. A line whose vertical centre falls inside the current row belongs to that row, so descenders and mixed heights do not split a visual line. (`SnapshotTests/ShellSnapshotTests.swift`)
