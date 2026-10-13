# Design

## Context

The audit report of 2026-10-12 lists the P2 findings. DESIGN.md and the
ios-html-mockup visual-system reference own the expected values. Owner decisions
of 2026-10-12: Fees uses olive (light `#6A7B27`, dark `#BCD155`); a block header
pushes its detail page and sheets stay for tasks; the calendar and widget
artifacts get EN and RU.

## Decisions

- **Text tokens.** `--label2` and `--lead-ink2` use the iOS secondary label
  (`rgba(60,60,67,.60)` / `rgba(235,235,245,.60)`) in every artifact, as the
  visual-system reference and the index token table state. Financial captions and
  the hero currency use the caption token (`--cap` / `--lead-cap`:
  `rgba(60,60,67,.80)` / `rgba(235,235,245,.60)`). Connective words in a summary
  sentence stay in the secondary label; they are large text.
- **Fees.** Hue 120° in OKLCH: at least 25° from every category and status hue
  and far from all palette tints. Light 4.69:1 on white; dark 10.04:1 on
  `#1C1C1E`.
- **Root CSS leaks.** Scope each rule to its component instead of adding
  overrides.
- **Navigation.** Envelopes, Upcoming, and Subscriptions headers push pages, like
  Plans. Entry, edit, filters, pickers, and previews stay sheets.
- **Localization.** The calendar and widgets read the shared `lang` key and keep
  EN and RU copy in one table each, as the catalogs do.

## Lanes and integration

Root fixes are serial in the main checkout. The calendar, widget, and catalog
fixes run in separate worktrees with explicit file ownership; each fix is one
commit on a lane branch. The parent reviews each commit, cherry-picks it onto main
with explicit paths, owns `tasks.md` and `evidence.md`, and runs the final gate in
a detached worktree. Per-fix evidence goes to `evidence/<id>.md`.

## Public test boundaries

`tools/tests/mockup_runtime.cjs` for generated content, labels, and actions;
headless Chrome for computed colors and geometry. Observe red, implement, observe
green, update the handoff, then commit. Tests that encode an audited defect are
updated to the owning rule only. Production Swift TDD is not applicable.

## Risks and limits

Another session commits in the same checkout; stage and commit explicit paths.
Browser checks prove HTML states only. No migrations or compatibility paths.
