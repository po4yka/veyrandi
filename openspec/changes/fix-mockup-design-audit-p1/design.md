# Design

## Context

The audited revision is a6c9a9bd. DESIGN.md owns the expected behavior:
§3 (space menu, owner decision 2026-10-08), §4 (one chip per sentence),
§7 (AI change preview), §9 (Harbor tokens, stickers, neutral first), and §16
(widget markers). docs/design/AGENTS.md owns the HTML rules.

## Decisions

- **Spaces.** The owner chose a review gate. The default app layer has the
  Personal space only: the space menu lists it with a checkmark and Settings, and
  Settings has no New space, Join, or New shared space. The review panel adds
  "Persisted spaces (later change)", which restores the Home space and the
  existing create, join, switch, member, and invitation flows. The address key
  `spaces=persisted` opens that scenario directly. Other spaces wait in memory
  while the gate is closed; nothing is deleted.
- **Harbor covers.** Remove `--cv-mid` and `--cv-pale` for Harbor. Covers fall
  back to the deep tint with neutral white artwork. The other palettes keep
  their accepted middle and pale colors.
- **AI change preview.** Open the preview at the large detent. Cancel and
  "Apply N changes" move to a pinned footer. Apply validates the current
  records, locks the include controls, and shows one result for each row: Saved,
  Not saved with the reason, or Not changed. Derived rows show recomputed totals.
  Done closes the sheet and focuses the applied banner.
- **Sticker glyphs.** The root sentence chip tile uses the same mark ink as the
  catalogs and the root `.st-stk` stickers: white in light appearance, `#1C1C1E`
  in dark appearance.
- **Card catalog chips.** Do not delete the boards. Tag each board that shows a
  chip kind other than category, account, or trip, or more than one chip, as
  "Not accepted", and remove "default" from them.
- **Widgets.** Add an explicit empty-marker rule for the tinted look. On the dark
  Control Center platter, the Add glyph uses white in both appearances.

## Public test boundaries

Use `tools/tests/mockup_runtime.cjs` for generated content, labels, and actions.
Use headless Chrome for computed colors (sticker glyph, widget marker, control
glyph). For each fix: observe red, implement, observe green, update the handoff or
notes and the per-fix evidence, then commit that fix. Existing tests that rely on
the multi-space fixture enable the review scenario explicitly. Production Swift
TDD is not applicable because no native behavior changes.

## Risks and limits

Another session commits to the same branch; stage only the paths of each fix.
Browser checks prove HTML states only, not native rendering, VoiceOver, or
device behavior. No migrations or compatibility paths are added.
