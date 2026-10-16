# Design

## Context

The native check used the Simulator with iOS 27.0 on iPhone 17 (screenshots in `.local-output/native-tab-check/`). The tab bar renders the shell tint lighter than its value, so the token value cannot be derived from the 4.5:1 floor alone.

## Decisions

- Task 1: the selected item is marked by the lens and the tint only. The tab bar template no longer passes a class to the selected symbol; the 600 label rule and the `.sf-heavy` rule go. The signature motion test filter stays as it is.
- Task 2: pick the new Graphite light tint by measurement. Build an unsigned Simulator build from this worktree, run it on a new dedicated Simulator in an isolated test store with the Graphite palette, screenshot the tab bar in light, and measure the selected label against the lens. Aim for 4.8:1, accept 4.5:1 or more. Check Graphite dark, Slate light, and Slate dark again.
- Only the Graphite light tint changes, plus what must follow from it. All generated output comes from `tools/color_tokens.py`.

## Non-goals

No Swift source edit, no other palette change, no change to the Graphite dark tint.
